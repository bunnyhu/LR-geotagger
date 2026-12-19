-- Cím- és nevezetesség-feloldás cache-eléssel, Google Places, Wikipédia és Overpass támogatással.
-- A helynevek és a nevezetességek nyelve külön állítható.
local Geocoder = require 'Geocoder'
local Scoring = require 'Scoring'
local Cache = require 'Cache'
local GoogleQuota = require 'GoogleQuota'
local Log = require 'Log'

local Resolver = {}
Resolver.__index = Resolver

local OVERPASS_MAX_ERRORS = 3

function Resolver.new(cfg)
  local ua = 'GeoTagger-Lightroom/1.0'
  if cfg.contactEmail and cfg.contactEmail ~= '' then
    ua = ua .. ' (' .. cfg.contactEmail .. ')'
  end
  local self = setmetatable({
    cfg = cfg,
    ua = ua,
    cache = Cache.load(),
    overpassErrors = 0,
    overpassDisabled = false,
    googleBlocked = false,   -- a keret fogytán a Google keresés erre a futásra leállt
    googleCalls = 0,         -- Google kérések ebben a futásban
    stats = {
      addrCache = 0,
      addrNet = 0,
      tileCache = 0,
      tileNet = 0,
      overpassFail = 0,
    },
  }, Resolver)
  return self
end

function Resolver:flush()
  if self.cache then
    Cache.save(self.cache)
  end
end

function Resolver:reverseCached(lat, lon, lang)
  local hit = Cache.findAddress(self.cache, lat, lon, lang, self.cfg.cacheRadius or 150)
  if hit then
    self.stats.addrCache = self.stats.addrCache + 1
    return hit
  end
  local rev, err = Geocoder.reverse(lat, lon, lang, self.ua)
  if rev then
    self.stats.addrNet = self.stats.addrNet + 1
    Cache.putAddress(self.cache, lat, lon, lang, rev)
    return rev
  end
  return nil, err
end

function Resolver:poisAround(lat, lon, radius)
  if self.overpassDisabled then return {} end
  local tile = Geocoder.TILE or 0.02
  local dLat = radius / 111320
  local cosLat = math.max(0.1, math.cos(lat * math.pi / 180))
  local dLon = radius / (111320 * cosLat)

  local iy0 = math.floor((lat - dLat) / tile)
  local iy1 = math.floor((lat + dLat) / tile)
  local ix0 = math.floor((lon - dLon) / tile)
  local ix1 = math.floor((lon + dLon) / tile)

  local out = {}
  for iy = iy0, iy1 do
    for ix = ix0, ix1 do
      local key = string.format('%d:%d', iy, ix)
      local pois = Cache.getTile(self.cache, key)
      if pois then
        self.stats.tileCache = self.stats.tileCache + 1
      elseif not self.overpassDisabled then
        local s = iy * tile
        local w = ix * tile
        local n = s + tile
        local e = w + tile
        local fetched, err = Geocoder.overpassTile(s, w, n, e, self.ua)
        if fetched then
          self.stats.tileNet = self.stats.tileNet + 1
          Cache.putTile(self.cache, key, fetched)
          pois = fetched
        else
          self.stats.overpassFail = self.stats.overpassFail + 1
          self.overpassErrors = self.overpassErrors + 1
          Log.warn('Overpass hiba: ' .. tostring(err))
          if self.overpassErrors >= OVERPASS_MAX_ERRORS then
            self.overpassDisabled = true
            Log.warn('Overpass kikapcsolva erre a futásra')
          end
        end
      end
      if pois then
        for _, p in ipairs(pois) do
          out[#out + 1] = p
        end
      end
    end
  end
  return out
end

-- A tartalék lista azon elemeit adja hozzá az elsődleges listához, amelyek 'maxDist' méteren belül
-- nem esnek egy elsődleges elemre sem (ugyanaz a hely két nyelven nem kerül be kétszer).
local function mergeFallback(primary, fallback, maxDist)
  local out = {}
  for _, p in ipairs(primary) do out[#out + 1] = p end
  for _, q in ipairs(fallback) do
    local dup = false
    for _, p in ipairs(primary) do
      if Scoring.distanceMeters(p.la, p.lo, q.la, q.lo) <= maxDist then
        dup = true
        break
      end
    end
    if not dup then out[#out + 1] = q end
  end
  return out
end

function Resolver:resolve(item)
  local cfg = self.cfg
  local placeLang = cfg.language
  -- A nevezetességek nyelve külön beállítás; ha hiányzik, a helynevekével egyezik
  local poiLang = cfg.poiLanguage or placeLang

  -- 1. Címfeloldás a helynevek nyelvén
  local rev, err = self:reverseCached(item.lat, item.lon, placeLang)
  if not rev then
    return nil, err
  end

  local cc = rev.cc and rev.cc:lower() or ''
  local country = rev.c
  local state = rev.s
  local city = rev.ci

  -- Ha 'hu' a helynevek nyelve, de külföldön vagyunk: az ország marad magyar,
  -- a megye és a város viszont angolul ('en') kerül be.
  if placeLang == 'hu' and cc ~= 'hu' then
    local revEn = self:reverseCached(item.lat, item.lon, 'en')
    if revEn then
      if revEn.s and revEn.s ~= '' then state = revEn.s end
      if revEn.ci and revEn.ci ~= '' then city = revEn.ci end
    end
  end

  local out = {
    country = country,
    countryCode = rev.cc and rev.cc:upper() or nil,
    state = state,
    city = city,
    poiName = nil,
    poiScore = nil,
    usedDir = false,
  }

  -- 2. Nevezetesség-keresés (Google Places / Wikipédia / Overpass) a nevezetességek nyelvén
  if cfg.usePoi or cfg.useWiki or cfg.useGoogle then
    local effPoiLang = poiLang
    -- Külföldön a 'magyar' = magyar név, ha van, különben angol
    local huAbroad = (poiLang == 'hu' and cc ~= 'hu')
    local hasDir = item.dir ~= nil
    local radius = hasDir and cfg.poiRadius or cfg.poiRadiusNoDir
    local cands = {}

    -- A Nominatim saját találata (rev.p) abban a nyelvben van, amelyikben lekértük:
    -- csak akkor jó, ha az a nevezetesség-nyelv; különben a nevezetesség-nyelvű lekérdezésből vesszük.
    local poiRev = nil
    if effPoiLang == placeLang then
      poiRev = rev
    else
      poiRev = self:reverseCached(item.lat, item.lon, effPoiLang)
    end
    if poiRev and poiRev.p then cands[1] = poiRev.p end

    local cacheRadius = cfg.cacheRadius or 150

    if cfg.useGoogle then
      -- A kulcsban a ténylegesen kért nyelvkód is szerepel, így a nyelvbeállítás váltása nem ad vissza régi nyelvű találatot
      local googleSource = 'google:' .. tostring(Geocoder.googleLanguage(effPoiLang, cc) or 'none') .. (huAbroad and ':hu+en' or '')
      local gPois = Cache.findPois(self.cache, item.lat, item.lon, effPoiLang, googleSource, radius, cacheRadius)
      if gPois then
        Log.info(string.format('Google Places CACHE-böl (%d találat, %.5f, %.5f)', #gPois, item.lat, item.lon))
        for _, p in ipairs(gPois) do cands[#cands + 1] = p end
      elseif self.googleBlocked or not GoogleQuota.canCall() then
        if not self.googleBlocked then
          self.googleBlocked = true
          Log.warn(string.format('Google Places leállítva erre a futásra: a hátralévő keret (%d) elérte a tartalékot', GoogleQuota.remaining()))
        end
      elseif cfg.googleApiKey and cfg.googleApiKey ~= '' then
        self.googleCalls = self.googleCalls + 1
        Log.info(string.format('Google Places hívás indul (%.5f, %.5f, %d m, nyelv: %s)',
          item.lat, item.lon, radius, tostring(effPoiLang)))
        local fetched, gErr = Geocoder.googlePlaces(item.lat, item.lon, radius, effPoiLang, cfg.googleApiKey, cc)
        local cacheable = true
        if fetched and huAbroad then
          -- Ahol a Google nem adott magyar nevet, az angolt kérjük le, és a hozzá tartozó helyekre rátesszük
          local needEn = false
          for _, p in ipairs(fetched) do
            if not p.h and not p.e then needEn = true break end
          end
          if needEn and not GoogleQuota.canCall() then
            -- Nincs keret az angol tartalék-lekérdezésre: a találat nem kerül cache-be, hogy később újra próbálható legyen
            needEn = false
            cacheable = false
            self.googleBlocked = true
          end
          if needEn then
            self.googleCalls = self.googleCalls + 1
            local en, enErr = Geocoder.googlePlaces(item.lat, item.lon, radius, 'en', cfg.googleApiKey)
            if en then
              for _, p in ipairs(fetched) do
                if not p.h and not p.e then
                  for _, q in ipairs(en) do
                    if q.e and Scoring.distanceMeters(p.la, p.lo, q.la, q.lo) <= 50 then
                      p.e = q.e
                      break
                    end
                  end
                end
              end
            else
              cacheable = false
              Log.warn('Google Places angol tartalék-lekérdezés sikertelen: ' .. tostring(enErr))
            end
          end
        end
        if fetched then
          if cacheable then
            Cache.putPois(self.cache, item.lat, item.lon, effPoiLang, googleSource, radius, fetched)
          end
          for _, p in ipairs(fetched) do cands[#cands + 1] = p end
        elseif gErr then
          self.lastError = gErr
          Log.warn('Google Places hiba a Resolverben: ' .. tostring(gErr))
        end
      else
        Log.warn('Google Places be van kapcsolva, de üres a googleApiKey!')
      end
    end

    if cfg.useWiki then
      local wikiSource = 'wiki:' .. cc .. (huAbroad and ':hu+en' or '')
      local wikiPois = Cache.findPois(self.cache, item.lat, item.lon, effPoiLang, wikiSource, radius, cacheRadius)
      if wikiPois then
        Log.info(string.format('Wikipédia CACHE-böl (%d találat, %.5f, %.5f)', #wikiPois, item.lat, item.lon))
        for _, p in ipairs(wikiPois) do cands[#cands + 1] = p end
      else
        local fetched, wErr, cacheable = nil, nil, true
        if huAbroad then
          -- Magyar Wikipédia először; ami ott nincs meg, azt az angol Wikipédiából vesszük
          local hu, huErr = Geocoder.wikiGeosearch(item.lat, item.lon, radius, 'hu', self.ua, cc)
          local en, enErr = Geocoder.wikiGeosearch(item.lat, item.lon, radius, 'en', self.ua, cc)
          if hu or en then
            fetched = mergeFallback(hu or {}, en or {}, 50)
            -- Részleges eredményt nem tárolunk a cache-ben, hogy a következő futás újra próbálja
            cacheable = (hu ~= nil and en ~= nil)
          else
            wErr = huErr or enErr
          end
        else
          fetched, wErr = Geocoder.wikiGeosearch(item.lat, item.lon, radius, effPoiLang, self.ua, cc)
        end
        if fetched then
          -- A forrás kulcsában az ország is benne van, mert 'local' nyelvnél az országtól függ a Wikipédia-nyelv
          if cacheable then
            Cache.putPois(self.cache, item.lat, item.lon, effPoiLang, wikiSource, radius, fetched)
          end
          for _, p in ipairs(fetched) do cands[#cands + 1] = p end
        elseif wErr then
          self.lastError = wErr
        end
      end
    end

    if cfg.usePoi then
      for _, p in ipairs(self:poisAround(item.lat, item.lon, radius)) do
        cands[#cands + 1] = p
      end
    end

    local best, score = Scoring.pick(
      { lat = item.lat, lon = item.lon, dir = item.dir, f35 = item.f35 },
      cands,
      { radiusDir = cfg.poiRadius, radiusNoDir = cfg.poiRadiusNoDir, minScore = cfg.minScore })
    if best then
      local name = Scoring.displayName(best, effPoiLang, rev.cc)
      if name and name ~= '' then
        out.poiName = name
        out.poiScore = score
        out.usedDir = hasDir
      end
    end
  end

  return out
end

return Resolver
