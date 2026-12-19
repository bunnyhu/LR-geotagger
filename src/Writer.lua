-- Közös írási segédek: caption összeállítása és kulcsszavak felvétele (a GPS-es és a kézi parancs is ezt használja)
local LrTasks = import 'LrTasks'

local Log = require 'Log'

local Writer = {}

function Writer.isEmpty(v)
  return v == nil or v == ''
end

-- Caption: [nevezetesség, ] város, ország  (a megye/térség nem kerül bele)
function Writer.buildCaption(r)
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

-- Védett hívás, amely a várakozást (yield) is átengedi; visszatér: ok, eredmény
local function tpcall(fn)
  if LrTasks.pcall then return LrTasks.pcall(fn) end
  return true, fn()
end
Writer.tpcall = tpcall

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
-- jobs: lista {photo, name, path}; stats.kwAdded / stats.kwMissing frissül.
function Writer.addKeywords(catalog, kwJobs, stats)
  if #kwJobs == 0 then return end
  stats.kwAdded = stats.kwAdded or 0
  stats.kwMissing = stats.kwMissing or 0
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

return Writer
