-- Főparancs: a kijelölt képek GPS-e alapján ország / megye / város / nevezetesség / title / caption beírása
local LrApplication = import 'LrApplication'
local LrDialogs = import 'LrDialogs'
local LrFunctionContext = import 'LrFunctionContext'
local LrProgressScope = import 'LrProgressScope'
local LrTasks = import 'LrTasks'

local Settings = require 'Settings'
local Config = require 'Config'
local Log = require 'Log'
local Cache = require 'Cache'
local Direction = require 'Direction'
local Resolver = require 'Resolver'
local T = require('I18n').t

local function isEmpty(v)
  return v == nil or v == ''
end

-- Caption: [nevezetesség, ] város, ország  (a megye/térség nem kerül bele)
local function buildCaption(r)
  local parts, seen = {}, {}
  local function add(v)
    if v and v ~= '' then
      local key = v:lower()
      if not seen[key] then
        seen[key] = true
        parts[#parts + 1] = v
      end
    end
  end
  add(r.poiName)
  add(r.city)
  add(r.country)
  if #parts == 0 then return nil end
  return table.concat(parts, ', ')
end

local function run(context)
  local cfg = Config.get()
  Log.setEnabled(cfg.debugLog)
  Log.resetCounts()

  local catalog = LrApplication.activeCatalog()
  local photos = catalog:getTargetPhotos()
  if #photos == 0 then
    LrDialogs.message('GeoTagger', T('no_selection'), 'info')
    return
  end

  if not Settings.showRunDialog(#photos) then
    return
  end
  cfg = Config.get()
  Log.setEnabled(cfg.debugLog)

  local stats = {
    total = #photos, noGps = 0, complete = 0, resolved = 0, written = 0,
    poi = 0, poiWithDir = 0, withDir = 0, failed = 0, canceled = false, setErrors = 0,
  }

  -- 1) Metaadatok egyben
  -- A GPS és az útvonal nyers metaadat, az IPTC helymezők viszont csak formázottként olvashatók
  local md = catalog:batchGetRawMetadata(photos, { 'gps', 'path' })
  local fmd = catalog:batchGetFormattedMetadata(photos, {
    'country', 'stateProvince', 'city', 'location', 'title', 'caption'
  })
  Log.info(string.format('Futás indul: %d kijelölt kép (helynevek: %s, nevezetességek: %s)',
    #photos, tostring(cfg.language), tostring(cfg.poiLanguage)))
  local work = {}
  for _, photo in ipairs(photos) do
    local m = md[photo] or {}
    local f = fmd[photo] or {}
    m.country, m.stateProvince, m.city, m.location = f.country, f.stateProvince, f.city, f.location
    m.title, m.caption = f.title, f.caption
    local gps = m.gps
    if not gps then
      stats.noGps = stats.noGps + 1
    else
      local needs = cfg.overwrite
          or isEmpty(m.country)
          or isEmpty(m.city)
          or ((cfg.usePoi or cfg.useWiki or cfg.useGoogle) and (isEmpty(m.location) or isEmpty(m.title)))
          or isEmpty(m.caption)
      if needs then
        work[#work + 1] = { photo = photo, lat = gps.latitude, lon = gps.longitude, md = m }
      else
        stats.complete = stats.complete + 1
      end
    end
  end

  if #work == 0 then
    LrDialogs.message('GeoTagger', T('nothing_to_do', stats.noGps, stats.complete), 'info')
    return
  end

  local progress = LrProgressScope { title = 'GeoTagger', functionContext = context }
  progress:setCancelable(true)
  progress:setCaption(T('progress_dir'))

  -- 2) Kamera iránya: SDK, majd ExifTool a hiányzókra
  local needExif = {}
  if cfg.useDirection then
    for _, it in ipairs(work) do
      local dir = Direction.fromSdk(it.photo)
      if dir then
        it.dir = dir
        it.f35 = Direction.focal35(it.photo)
      elseif it.md.path then
        needExif[#needExif + 1] = it
      end
    end
    if #needExif > 0 then
      local exe = Direction.findExiftool(cfg.exiftoolPath)
      if exe then
        local paths = {}
        for _, it in ipairs(needExif) do paths[#paths + 1] = it.md.path end
        local res = Direction.batchExif(paths, exe)
        for _, it in ipairs(needExif) do
          local e = res[Direction.normPath(it.md.path)]
          if e and e.dir then
            it.dir = e.dir
            it.f35 = e.f35
          end
        end
      else
        Log.warn('ExifTool nem található, irány nélkül dolgozom a hiányzó képeknél: ' ..
          table.concat(Direction.probeLog or {}, ' | '))
      end
    end
    for _, it in ipairs(work) do
      if it.dir then stats.withDir = stats.withDir + 1 end
      if it.dir and not it.f35 then it.f35 = Direction.focal35(it.photo) end
    end
  end

  -- 3) Feloldás + írás kötegekben
  local resolver = Resolver.new(cfg)
  local pending = {}
  local kwJobs = {}   -- {photo, name, path}: a kulcsszavakat a végén, névenként egy írási műveletben vesszük fel
  stats.kwPlanned, stats.kwAdded, stats.kwMissing = 0, 0, 0

  -- Védett hívás, amely a várakozást (yield) is átengedi; visszatér: ok, eredmény
  local function tpcall(fn)
    if LrTasks.pcall then return LrTasks.pcall(fn) end
    return true, fn()
  end

  local function apply(e)
    local photo, r, m = e.photo, e.result, e.item.md
    local n = 0
    local function setField(key, val)
      local ok, err = pcall(function() photo:setRawMetadata(key, val) end)
      if ok then
        n = n + 1
      else
        stats.setErrors = stats.setErrors + 1
        stats.lastSetError = tostring(err)
        Log.warn('setRawMetadata(' .. key .. ') hiba: ' .. tostring(err))
      end
    end
    local function put(key, val)
      local hasVal = val ~= nil and val ~= ''
      if cfg.overwrite then
        -- Felülírás módban mindig az aktuális értéket írjuk be (nil esetén üresre töröljük)
        setField(key, hasVal and val or '')
      elseif hasVal and isEmpty(m[key]) then
        -- Nem felülírás módban csak az üres mezőket töltjük ki
        setField(key, val)
      end
    end
    put('country', r.country)
    put('stateProvince', r.state)
    put('city', r.city)
    put('location', r.poiName)
    put('title', r.poiName)
    put('caption', buildCaption(r))
    if cfg.writeCountryCode then put('isoCountryCode', r.countryCode) end
    if cfg.addKeyword and r.poiName and r.poiName ~= '' then
      kwJobs[#kwJobs + 1] = { photo = photo, name = r.poiName, path = e.item.md.path }
      stats.kwPlanned = stats.kwPlanned + 1
    end
    if n > 0 then stats.written = stats.written + 1 end
  end

  -- Igaz, ha a fotón megvan az adott nevű kulcsszó; nil, ha nem tudjuk ellenőrizni
  local function photoHasKeyword(photo, name)
    local ok, kws = tpcall(function() return photo:getRawMetadata('keywords') end)
    if not ok or type(kws) ~= 'table' then return nil end
    for _, k in ipairs(kws) do
      local okName, nm = tpcall(function() return k:getName() end)
      if okName and nm == name then return true end
    end
    return false
  end

  -- Névenként egyetlen írási művelet: a kulcsszó egyszer jön létre, majd az összes fotóhoz hozzáadjuk.
  local function addKeywords()
    if #kwJobs == 0 then return end
    local byName, order = {}, {}
    for _, j in ipairs(kwJobs) do
      if not byName[j.name] then
        byName[j.name] = {}
        order[#order + 1] = j.name
      end
      local list = byName[j.name]
      list[#list + 1] = j
    end
    for _, name in ipairs(order) do
      local jobs = byName[name]
      local status = catalog:withWriteAccessDo('GeoTagger keywords', function()
        local kw
        local ok, err = tpcall(function() kw = catalog:createKeyword(name, {}, true, nil, true) end)
        if not ok then
          Log.warn('createKeyword sikertelen (' .. name .. '): ' .. tostring(err))
          return
        end
        if not kw then
          Log.warn('createKeyword nem adott kulcsszót (' .. name .. ')')
          return
        end
        for _, j in ipairs(jobs) do
          local ok2, err2 = tpcall(function() j.photo:addKeyword(kw) end)
          if ok2 then
            stats.kwAdded = stats.kwAdded + 1
          else
            Log.warn('addKeyword sikertelen (' .. name .. ', ' .. tostring(j.path) .. '): ' .. tostring(err2))
          end
        end
      end, { timeout = 60 })
      if status ~= nil and status ~= 'executed' then
        Log.warn('A kulcsszó-írás nem futott le teljesen (' .. name .. '), állapot: ' .. tostring(status))
      end
      -- Ellenőrzés az írás után: tényleg rajta van-e a kulcsszó a fotókon
      local missing, unknown = 0, false
      for _, j in ipairs(jobs) do
        local has = photoHasKeyword(j.photo, name)
        if has == nil then
          unknown = true
        elseif not has then
          missing = missing + 1
          Log.warn('Hiányzó kulcsszó az írás után: "' .. name .. '" -> ' .. tostring(j.path))
        end
      end
      stats.kwMissing = stats.kwMissing + missing
      Log.info(string.format('Kulcsszó "%s": %d fotó, hiányzó: %d%s', name, #jobs, missing,
        unknown and ' (az ellenőrzés nem volt lehetséges)' or ''))
    end
  end

  local function flush()
    if #pending > 0 then
      local batch = pending
      pending = {}
      local status = catalog:withWriteAccessDo('GeoTagger', function()
        for _, e in ipairs(batch) do apply(e) end
      end, { timeout = 60 })
      if status ~= nil and status ~= 'executed' then
        Log.warn('Az írási művelet nem futott le teljesen, állapot: ' .. tostring(status) ..
          ' (' .. #batch .. ' kép)')
      end
    end
    if resolver and resolver.flush then
      resolver:flush()
    end
  end

  for i, it in ipairs(work) do
    if progress:isCanceled() then
      stats.canceled = true
      break
    end
    progress:setPortionComplete(i - 1, #work)
    progress:setCaption(T('progress_item', i, #work))

    local res, err = resolver:resolve(it)
    if res then
      stats.resolved = stats.resolved + 1
      if res.poiName then
        stats.poi = stats.poi + 1
        if res.usedDir then stats.poiWithDir = stats.poiWithDir + 1 end
      end
      Log.info(string.format('%s -> %s / %s / %s / %s (pont: %s, irány: %s)',
        tostring(it.md.path), tostring(res.country), tostring(res.state), tostring(res.city),
        tostring(res.poiName), res.poiScore and string.format('%.2f', res.poiScore) or '-',
        it.dir and string.format('%.0f', it.dir) or '-'))
      pending[#pending + 1] = { photo = it.photo, result = res, item = it }
    else
      stats.failed = stats.failed + 1
      Log.warn('Sikertelen: ' .. tostring(it.md.path) .. ' (' .. tostring(err) .. ')')
    end

    if #pending >= 50 then flush() end
    if resolver.fatal then break end
  end
  flush()
  addKeywords()
  progress:done()

  -- 4) Összegzés
  local s = resolver.stats or {}
  local revCache = s.revCache or s.addrCache or 0
  local revNet = s.revNet or s.addrNet or 0
  local tileCache = s.tileCache or 0
  local tileNet = s.tileNet or 0
  local tileFail = s.tileFail or s.overpassFail or 0

  local lines = {
    T('sum_selected', stats.total),
    T('sum_written', stats.written),
    T('sum_poi', stats.poi, stats.poiWithDir),
    T('sum_nogps', stats.noGps),
    T('sum_complete', stats.complete),
    T('sum_dir', stats.withDir, #work),
    T('sum_cache', revCache, tileCache, revNet, tileNet),
  }
  if stats.failed > 0 then
    lines[#lines + 1] = T('sum_failed', stats.failed, tostring(resolver.lastError))
  end
  if tileFail > 0 or resolver.overpassDown or resolver.overpassDisabled then
    lines[#lines + 1] = T('sum_overpass', tileFail)
  end
  if cfg.addKeyword and stats.kwPlanned > 0 then
    lines[#lines + 1] = T('sum_keywords', stats.kwAdded, stats.kwPlanned)
    if stats.kwMissing > 0 then lines[#lines + 1] = T('sum_kw_missing', stats.kwMissing) end
  end
  if stats.setErrors > 0 then
    lines[#lines + 1] = T('sum_write_err', stats.setErrors, tostring(stats.lastSetError))
  end
  if Log.issueCount() > 0 then
    lines[#lines + 1] = T('sum_issues', Log.issueCount(), Log.path())
  elseif cfg.debugLog then
    lines[#lines + 1] = T('sum_log', Log.path())
  end
  if resolver.fatal then
    lines[#lines + 1] = T('sum_fatal')
  end
  if stats.canceled then
    lines[#lines + 1] = T('sum_canceled')
  end
  local text = table.concat(lines, '\n')
  Log.info('Összegzés:\n' .. text)
  LrDialogs.message(T('done_title'), text, 'info')
end

LrFunctionContext.postAsyncTaskWithContext('GeoTagger.run', function(context)
  LrDialogs.attachErrorDialogToFunctionContext(context)
  -- Minden váratlan hiba a naplóba is bekerül, majd tovább megy a Lightroom hibaablakához
  local ok, err = Log.guard('GeoTag', function() run(context) end)
  if not ok then error(err, 0) end
end)
