-- Helyi JSON gyorsítótár (cache.json) címekhez és Overpass-csempékhez
local LrPathUtils = import 'LrPathUtils'
local LrFileUtils = import 'LrFileUtils'
local JSON = require 'JSON'
local Scoring = require 'Scoring'
local Log = require 'Log'

local Cache = {}

-- Növeld, ha a cache-elt címek/nevezetességek tartalma megváltozik (a régiek ekkor eldobódnak)
local CACHE_VERSION = 2

local function cachePath()
  local dir = LrPathUtils.child(LrPathUtils.getStandardFilePath('appData'), 'GeoTagger')
  if not LrFileUtils.exists(dir) then
    LrFileUtils.createAllDirectories(dir)
  end
  return LrPathUtils.child(dir, 'cache.json')
end

function Cache.load()
  local path = cachePath()
  if not LrFileUtils.exists(path) then
    return setmetatable({ ver = CACHE_VERSION, addresses = {}, tiles = {}, pois = {} }, CacheMT)
  end
  
  local f, ferr = io.open(path, 'r')
  if not f then
    Log.warn('Cache.load: a cache.json nem nyitható meg olvasásra: ' .. tostring(ferr))
    return setmetatable({ ver = CACHE_VERSION, addresses = {}, tiles = {}, pois = {} }, CacheMT)
  end
  local content = f:read('*all')
  f:close()
  local ok, data = pcall(JSON.decode, content)
  if ok and type(data) == 'table' then
    data.addresses = data.addresses or {}
    data.tiles = data.tiles or {}
    data.pois = data.pois or {}
    if data.ver ~= CACHE_VERSION then
      Log.info('Cache.load: régi cache-verzió, a címek és nevezetességek újra lekérdeződnek')
      data.addresses = {}
      data.pois = {}
      data.ver = CACHE_VERSION
    end
    return setmetatable(data, CacheMT)
  end  
  Log.warn('Cache.load: hibás cache.json, új gyorsítótár indul' ..
    ((not ok) and (': ' .. tostring(data)) or ''))
  return setmetatable({ ver = CACHE_VERSION, addresses = {}, tiles = {}, pois = {} }, CacheMT)
end

local CacheMT = {
  __index = {
    save = function(self)
      Cache.save(self)
    end,
  },
}

function Cache.save(cache)
  if not cache then return end
  local path = cachePath()
  local ok, encoded = pcall(JSON.encode, cache)
  if not ok or not encoded then
    Log.warn('Cache.save: JSON kódolási hiba: ' .. tostring(encoded))
    return
  end
  local f, ferr = io.open(path, 'w')
  if f then
    f:write(encoded)
    f:close()
  else
    Log.warn('Cache.save: nem sikerült megnyitni írásra: ' .. tostring(path) .. ' (' .. tostring(ferr) .. ')')
  end
end

-- A gyorsítótár-fájl törlése. Visszatér: true, ha nincs már cache-fájl
function Cache.clear()
  local path = cachePath()
  if LrFileUtils.exists(path) ~= 'file' then return true end
  local ok, err = pcall(function() return LrFileUtils.delete(path) end)
  if not ok then
    Log.warn('Cache.clear: a törlés nem sikerült: ' .. tostring(err))
    return false
  end
  if LrFileUtils.exists(path) == 'file' then
    Log.warn('Cache.clear: a fájl törlés után is létezik: ' .. tostring(path))
    return false
  end
  return true
end

function Cache.findAddress(cache, lat, lon, lang, radius)
  if not cache or not cache.addresses then return nil end
  local maxDist = radius or 150
  local best, bestDist = nil, maxDist + 1
  for _, entry in ipairs(cache.addresses) do
    if entry.lang == lang and entry.lat and entry.lon and entry.rev then
      local d = Scoring.distanceMeters(lat, lon, entry.lat, entry.lon)
      if d <= maxDist and d < bestDist then
        bestDist = d
        best = entry.rev
      end
    end
  end
  return best
end

function Cache.putAddress(cache, lat, lon, lang, rev)
  if not cache or not rev then return end
  cache.addresses = cache.addresses or {}
  cache.addresses[#cache.addresses + 1] = {
    lat = lat,
    lon = lon,
    lang = lang,
    rev = rev,
  }
end

function Cache.getTile(cache, key)
  if not cache or not cache.tiles then return nil end
  return cache.tiles[key]
end

function Cache.putTile(cache, key, pois)
  if not cache or not key or not pois then return end
  cache.tiles = cache.tiles or {}
  cache.tiles[key] = pois
end

-- Nevezetesség-találatok keresése cache-ben (forrás + nyelv + sugár alapján)
-- A nem üres találat mindig előnyt élvez az üressel szemben, távolságtól függetlenül.
function Cache.findPois(cache, lat, lon, lang, source, radius, cacheRadius)
  if not cache or not cache.pois then return nil end
  local normalMaxDist = cacheRadius or 150
  local emptyMaxDist = math.min(normalMaxDist, 20)

  local bestNonEmpty, bestNonEmptyDist = nil, normalMaxDist + 1
  local bestEmpty, bestEmptyDist = nil, emptyMaxDist + 1

  for _, entry in ipairs(cache.pois) do
    if entry.src == source and entry.lang == lang and entry.lat and entry.lon and entry.pois then
      if (entry.r or 0) >= (radius or 0) then
        local d = Scoring.distanceMeters(lat, lon, entry.lat, entry.lon)
        if #entry.pois > 0 then
          if d <= normalMaxDist and d < bestNonEmptyDist then
            bestNonEmptyDist = d
            bestNonEmpty = entry.pois
          end
        else
          if d <= emptyMaxDist and d < bestEmptyDist then
            bestEmptyDist = d
            bestEmpty = entry.pois
          end
        end
      end
    end
  end

  if bestNonEmpty then return bestNonEmpty end
  return bestEmpty
end

function Cache.putPois(cache, lat, lon, lang, source, radius, pois)
  if not cache or not pois then return end
  cache.pois = cache.pois or {}
  cache.pois[#cache.pois + 1] = {
    lat = lat,
    lon = lon,
    lang = lang,
    src = source,
    r = radius,
    pois = pois,
  }
end

return Cache