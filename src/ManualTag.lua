-- Kézi kitöltés: a kijelölt, GPS NÉLKÜLI képekre beírja a megadott helyadatokat
-- (látványosság, térség, város, ország), ugyanazokkal a szabályokkal, mint a GPS-ből visszafejtett adatot.
local LrApplication = import 'LrApplication'
local LrDialogs = import 'LrDialogs'
local LrFunctionContext = import 'LrFunctionContext'

local Settings = require 'Settings'
local Config = require 'Config'
local Log = require 'Log'
local Writer = require 'Writer'
local Countries = require 'Countries'
local T = require('I18n').t

local isEmpty = Writer.isEmpty

local function trim(s)
  s = tostring(s or '')
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

-- Bejelölt ÉS kitöltött mező értéke, különben nil
local function chosen(v, useKey, textKey)
  if v[useKey] then
    local t = trim(v[textKey])
    if t ~= '' then return t end
  end
  return nil
end

local BATCH = 100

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

  -- Csak a GPS nélküli képek érdekesek
  local md = catalog:batchGetRawMetadata(photos, { 'gps', 'path' })
  local targets = {}
  for _, photo in ipairs(photos) do
    local m = md[photo] or {}
    if not m.gps then targets[#targets + 1] = { photo = photo, path = m.path } end
  end
  if #targets == 0 then
    LrDialogs.message('GeoTagger', T('manual_all_gps'), 'info')
    return
  end

  local v = Settings.showManualDialog(#targets, #photos)
  if not v then return end

  local fields = {
    poi = chosen(v, 'manualUsePoi', 'manualPoi'),
    state = chosen(v, 'manualUseState', 'manualState'),
    city = chosen(v, 'manualUseCity', 'manualCity'),
    country = chosen(v, 'manualUseCountry', 'manualCountry'),
    code = chosen(v, 'manualUseCountryCode', 'manualCountryCode'),
  }
  if fields.code then
    fields.code = fields.code:upper()
    if not (fields.code:match('^%a%a$') and Countries.isCode(fields.code)) then
      Log.warn('Érvénytelen országkód: ' .. fields.code)
      LrDialogs.message('GeoTagger', T('manual_bad_code', fields.code), 'warning')
      return
    end
  end
  if not (fields.poi or fields.state or fields.city or fields.country or fields.code) then
    LrDialogs.message('GeoTagger', T('manual_nothing'), 'info')
    return
  end
  local overwrite = v.manualOverwrite and true or false
  Log.info(string.format('Kézi kitöltés: %d GPS nélküli kép (látványosság=%s, térség=%s, város=%s, ország=%s, kód=%s, felülírás=%s)',
    #targets, tostring(fields.poi), tostring(fields.state), tostring(fields.city), tostring(fields.country),
    tostring(fields.code), tostring(overwrite)))

  local photoList = {}
  for _, t in ipairs(targets) do photoList[#photoList + 1] = t.photo end
  local fmd = catalog:batchGetFormattedMetadata(photoList, {
    'country', 'stateProvince', 'city', 'location', 'title', 'caption'
  })
  -- A meglévő országkód lekérdezése külön, védetten (ha a kulcs nem olvasható, üresnek vesszük)
  local codeMd = {}
  if fields.code and not overwrite then
    local ok, res = Writer.tpcall(function()
      return catalog:batchGetFormattedMetadata(photoList, { 'isoCountryCode' })
    end)
    if ok and type(res) == 'table' then codeMd = res
    else Log.warn('isoCountryCode nem olvasható, üresnek véve: ' .. tostring(res)) end
  end

  local stats = { written = 0, setErrors = 0, kwPlanned = 0, kwAdded = 0, kwMissing = 0 }
  local kwJobs = {}

  local function apply(t)
    local photo, m = t.photo, fmd[t.photo] or {}
    local n = 0
    local function put(key, val)
      if val ~= nil and val ~= '' and (overwrite or isEmpty(m[key])) then
        local ok, err = pcall(function() photo:setRawMetadata(key, val) end)
        if ok then
          n = n + 1
        else
          stats.setErrors = stats.setErrors + 1
          stats.lastSetError = tostring(err)
          Log.warn('setRawMetadata(' .. key .. ') hiba: ' .. tostring(err) .. ' -> ' .. tostring(t.path))
        end
      end
    end
    put('country', fields.country)
    if fields.code then
      if overwrite or isEmpty((codeMd[photo] or {}).isoCountryCode) then
        local ok, err = pcall(function() photo:setRawMetadata('isoCountryCode', fields.code) end)
        if ok then n = n + 1 else
          stats.setErrors = stats.setErrors + 1
          stats.lastSetError = tostring(err)
          Log.warn('setRawMetadata(isoCountryCode) hiba: ' .. tostring(err) .. ' -> ' .. tostring(t.path))
        end
      end
    end
    put('stateProvince', fields.state)
    put('city', fields.city)
    put('location', fields.poi)
    put('title', fields.poi)
    -- A caption csak akkor készül, ha a látványosság, a város vagy az ország közül adtunk meg valamit.
    -- A caption a fotón VÉGÜL szereplő értékekből áll: ahol a meglévő mezőt nem írjuk felül, ott a meglévő érték
    -- kerül bele, így a caption nem mond ellent a mezőknek.
    if fields.poi or fields.city or fields.country then
      local function final(key, provided)
        if provided and (overwrite or isEmpty(m[key])) then return provided end
        if not isEmpty(m[key]) then return m[key] end
        return nil
      end
      put('caption', Writer.buildCaption({
        poiName = final('location', fields.poi),
        city = final('city', fields.city),
        country = final('country', fields.country),
      }))
    end
    if v.manualAddKeyword and fields.poi then
      kwJobs[#kwJobs + 1] = { photo = photo, name = fields.poi, path = t.path }
      stats.kwPlanned = stats.kwPlanned + 1
    end
    if n > 0 then stats.written = stats.written + 1 end
  end

  for i = 1, #targets, BATCH do
    local last = math.min(i + BATCH - 1, #targets)
    local status = catalog:withWriteAccessDo('GeoTagger manual', function()
      for j = i, last do apply(targets[j]) end
    end, { timeout = 60 })
    if status ~= nil and status ~= 'executed' then
      Log.warn('Az írási művelet nem futott le teljesen, állapot: ' .. tostring(status))
    end
  end
  Writer.addKeywords(catalog, kwJobs, stats)

  local lines = {
    T('sum_selected', #photos),
    T('manual_sum_nogps', #targets),
    T('manual_sum_gps', #photos - #targets),
    T('sum_written', stats.written),
  }
  if v.manualAddKeyword and stats.kwPlanned > 0 then
    lines[#lines + 1] = T('sum_keywords', stats.kwAdded, stats.kwPlanned)
    if stats.kwMissing > 0 then lines[#lines + 1] = T('sum_kw_missing', stats.kwMissing) end
  end
  if stats.setErrors > 0 then
    lines[#lines + 1] = T('sum_write_err', stats.setErrors, tostring(stats.lastSetError))
  end
  if Log.issueCount() > 0 then
    lines[#lines + 1] = T('sum_issues', Log.issueCount(), Log.path())
  end
  local text = table.concat(lines, '\n')
  Log.info('Kézi kitöltés összegzés:\n' .. text)
  LrDialogs.message(T('manual_done_title'), text, 'info')
end

LrFunctionContext.postAsyncTaskWithContext('GeoTagger.manual', function(context)
  LrDialogs.attachErrorDialogToFunctionContext(context)
  local ok, err = Log.guard('ManualTag', function() run(context) end)
  if not ok then error(err, 0) end
end)
