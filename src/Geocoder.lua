-- Hálózati réteg: Nominatim (cím) és Overpass (nevezetességek), mindkettő ingyenes
local LrHttp = import 'LrHttp'
local LrTasks = import 'LrTasks'
local LrDate = import 'LrDate'

local JSON = require 'JSON'
local Geo = require 'Geo'
local Scoring = require 'Scoring'
local Log = require 'Log'
local GoogleQuota = require 'GoogleQuota'

local Geocoder = {}

local NOMINATIM = 'https://nominatim.openstreetmap.org/reverse'
local OVERPASS = {
  'https://overpass-api.de/api/interpreter',
  'https://overpass.private.coffee/api/interpreter',
}

Geocoder.TILE = 0.01 -- fok (~1.1 km) az Overpass-csempék mérete

local lastCall = {}

-- Legalább minGap másodperc legyen két kérés között ugyanahhoz a szolgáltatáshoz
local function throttle(name, minGap)
  local now = LrDate.currentTime()
  local last = lastCall[name]
  if last then
    local wait = minGap - (now - last)
    if wait > 0 then LrTasks.sleep(wait) end
  end
  lastCall[name] = LrDate.currentTime()
end

local function urlEncode(s)
  return (tostring(s):gsub('[^%w%-_%.~]', function(c)
    return string.format('%%%02X', c:byte())
  end))
end

local function num(x)
  return (string.format('%.6f', x):gsub(',', '.'))
end

local function isRetryableStatus(status)
  return status == 429 or status == 502 or status == 503 or status == 504
end

-- Rövid, olvasható kivonat HTML/XML hibaoldalból a naplózáshoz
local function extractHtmlError(body)
  if not body or body == '' then return 'üres válasz' end
  local title = body:match('<[tT][iI][tT][lL][eE][^>]*>(.-)</[tT][iI][tT][lL][eE]>')
  if title then
    title = title:gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if title ~= '' then return title end
  end
  local text = body:gsub('<[^>]+>', ' '):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
  return text:sub(1, 200)
end

-- Rövid leírás egy sikertelen LrHttp-hívásról (státusz + az SDK hibaadata, ha van)
local function httpErr(status, hdrs)
  local s = 'HTTP ' .. tostring(status)
  if hdrs and hdrs.error then
    s = s .. ' (' .. tostring(hdrs.error.name or hdrs.error.nativeCode or '?') ..
      (hdrs.error.errorCode and (', ' .. tostring(hdrs.error.errorCode)) or '') .. ')'
  end
  return s
end

-- Wikipédia-nyelv a nevezetesség-nyelv beállításhoz. 'local' esetén az ország nyelve (ha ismert), különben angol.
local WIKI_BY_COUNTRY = {
  hu = 'hu', de = 'de', at = 'de', ch = 'de', fr = 'fr', it = 'it', es = 'es', pt = 'pt', nl = 'nl',
  pl = 'pl', cz = 'cs', sk = 'sk', ro = 'ro', si = 'sl', hr = 'hr', rs = 'sr', ua = 'uk', ru = 'ru',
  se = 'sv', no = 'no', dk = 'da', fi = 'fi', gr = 'el', tr = 'tr', jp = 'ja', bg = 'bg',
}

function Geocoder.wikiLanguage(lang, cc)
  if lang == 'hu' then return 'hu' end
  if lang == 'en' then return 'en' end
  return WIKI_BY_COUNTRY[(cc or ''):lower()] or 'en'
end

-- A Google kérésben használt nyelvkód ('local' esetén az ország nyelve, ha ismert; különben nil)
function Geocoder.googleLanguage(lang, cc)
  if lang == 'hu' or lang == 'en' then return lang end
  return WIKI_BY_COUNTRY[(cc or ''):lower()]
end

function Geocoder.userAgent(email)
  local ua = 'GeoTagger-LightroomPlugin/0.3'
  if email and email ~= '' then ua = ua .. ' (' .. email .. ')' end
  return ua
end

local function acceptLanguage(lang)
  if lang == 'hu' then return 'hu,en' end
  if lang == 'en' then return 'en' end
  return nil
end

local function firstOf(a, b, c, d, e)
  return a or b or c or d or e
end

-- Fordított geokódolás. Siker: entry tábla (c=ország, cc=országkód, s=megye/állam, ci=település,
-- p=esetleges nevezetesség-jelölt, e=1 ha a hely nem címezhető). Hiba: nil, üzenet
function Geocoder.reverse(lat, lon, lang, ua)
  local url = NOMINATIM .. '?format=jsonv2&addressdetails=1&extratags=1&namedetails=1&zoom=18&lat=' .. num(lat) ..
      '&lon=' .. num(lon)
  local al = acceptLanguage(lang)
  if al then url = url .. '&accept-language=' .. urlEncode(al) end
  local headers = { { field = 'User-Agent', value = ua } }

  local lastErr = 'unknown error'
  for attempt = 1, 3 do
    throttle('nominatim', 1.1)
    local body, hdrs = LrHttp.get(url, headers, 30)
    local status = hdrs and hdrs.status
    if status == 200 and body then
      local ok, data = pcall(JSON.decode, body)
      if ok and type(data) == 'table' then
        Log.info('Nominatim válasz: ' .. body:sub(1, 600))
        if data.error then return { e = 1 } end
        local a = data.address or {}
        local entry = {
          c = a.country,
          cc = a.country_code and a.country_code:upper() or nil,
          s = firstOf(a.state, a.province, a.region, a.state_district, a.county),
          ci = firstOf(a.city, a.town, a.village, a.municipality, a.hamlet) or a.suburb or a.county,
        }
        -- Nominatim saját találata, ha turisztikai/történelmi objektum
        local cat, typ = data.category, data.type
        if data.name and cat and data.lat and data.lon then
          -- A Scoring.importance név nélküli objektumra 0-t ad, ezért a nevet is átadjuk
          local tags = { [cat] = typ, name = data.name }
          if data.extratags then
            tags.wikidata = data.extratags.wikidata
            tags.wikipedia = data.extratags.wikipedia
          end
          local imp = Scoring.importance(tags)
          if imp > 0 then
            -- A namedetails a pontos nyelvi neveket adja: name = helyi név, name:hu, name:en.
            -- (A 'name' mező az accept-language szerint változhat, 'local' esetén akár angol is lehet.)
            local nd = data.namedetails
            local p = { n = (nd and nd.name) or data.name, la = tonumber(data.lat), lo = tonumber(data.lon), i = imp }
            if nd and (nd.name or nd['name:hu'] or nd['name:en']) then
              p.h, p.e = nd['name:hu'], nd['name:en']
            elseif lang == 'hu' then
              p.h = data.name
            elseif lang == 'en' then
              p.e = data.name
            end
            entry.p = p
          end
        end
        return entry
      end
      lastErr = 'Nominatim: unparseable response'
      Log.warn('Nominatim: értelmezhetetlen válasz: ' .. tostring(body):sub(1, 200))
    elseif isRetryableStatus(status) then
      lastErr = 'Nominatim: server error or rate limit (' .. httpErr(status, hdrs) .. ')'
      LrTasks.sleep(5 * attempt)
    else
      lastErr = 'Nominatim ' .. httpErr(status, hdrs)
      LrTasks.sleep(2)
    end
  end
  Log.warn('Nominatim hiba (' .. url .. '): ' .. lastErr)
  return nil, lastErr
end

local function buildQuery(s, w, n, e)
  local bb = string.format('%s,%s,%s,%s', num(s), num(w), num(n), num(e))
  return string.format([=[[out:json][timeout:25];
(
nwr["tourism"~"^(attraction|museum|gallery|viewpoint|artwork|zoo|theme_park|picnic_site|alpine_hut|wilderness_hut|camp_site)$"]["name"](%s);
nwr["tourism"="information"]["information"="guidepost"]["name"](%s);
nwr["historic"]["name"](%s);
nwr["natural"~"^(peak|volcano|waterfall|cave_entrance|beach|saddle|spring|rock|cliff)$"]["name"](%s);
nwr["place"="locality"]["name"](%s);
nwr["man_made"~"^(tower|lighthouse|bridge)$"]["name"]["wikidata"](%s);
nwr["amenity"="place_of_worship"]["name"]["wikidata"](%s);
nwr["leisure"~"^(park|garden)$"]["name"]["wikidata"](%s);
);
out center tags;]=], bb, bb, bb, bb, bb, bb, bb, bb)
end

-- Azonos nevű, 150 m-en belüli duplikátumok (pl. pont + terület) eltávolítása
local function dedupe(list)
  table.sort(list, function(a, b) return (a.i or 0) > (b.i or 0) end)
  local kept = {}
  for _, p in ipairs(list) do
    local dup = false
    for _, k in ipairs(kept) do
      if k.n == p.n and Geo.distance(k.la, k.lo, p.la, p.lo) < 150 then
        dup = true
        break
      end
    end
    if not dup then kept[#kept + 1] = p end
  end
  return kept
end

-- Egy csempe nevezetességei. Siker: lista. Hiba: nil, üzenet
function Geocoder.overpassTile(s, w, n, e, ua)
  local qs = '?data=' .. urlEncode(buildQuery(s, w, n, e))
  local headers = { { field = 'User-Agent', value = ua } }
  local lastErr = 'unknown error'
	for _, endpoint in ipairs(OVERPASS) do
		throttle('overpass', 0.5)
		local resp, hdrs = LrHttp.get(endpoint .. qs, headers, 25)
		local status = hdrs and hdrs.status
		if status == 200 and resp then
		  if resp:sub(1, 3) == '\239\187\191' then resp = resp:sub(4) end
		  local trimmed = resp:match('^%s*(.*)') or resp
		  if trimmed:sub(1, 1) == '<' then
			lastErr = 'Overpass: non-JSON response (HTML/XML)'
			Log.warn(string.format('%s %s -> %s', lastErr, endpoint, extractHtmlError(trimmed)))
		  else
			local ok, data = pcall(JSON.decode, trimmed)
			if ok and type(data) == 'table' then
			  local out = {}
			  for _, el in ipairs(data.elements or {}) do
				local t = el.tags
				if t and t.name then
				  local la = el.lat or (el.center and el.center.lat)
				  local lo = el.lon or (el.center and el.center.lon)
				  local imp = Scoring.importance(t)
				  if la and lo and imp > 0 then
					local h, en = t['name:hu'], t['name:en']
					if h == t.name then h = nil end
					if en == t.name then en = nil end
					out[#out + 1] = { n = t.name, h = h, e = en, la = la, lo = lo, i = imp }
				  end
				end
			  end
			  if data.remark then Log.warn('Overpass megjegyzés: ' .. tostring(data.remark)) end
			  Log.info(string.format('Overpass csempe %s: %d elem, %d érdekes', endpoint, #(data.elements or {}), #out))
			  return dedupe(out)
			else
			  lastErr = 'Overpass: unparseable JSON response'
			  Log.warn(string.format('%s %s (%d bájt, %s): %s',
				lastErr, endpoint, #resp, tostring(ok and 'nem tábla' or data),
				trimmed:sub(1, 200):gsub('%s+', ' ')))
			end
		  end
		else
		  lastErr = 'Overpass ' .. httpErr(status, hdrs)
		  Log.warn(lastErr .. ' ' .. endpoint)
		end
	end
  Log.warn('Overpass hiba: ' .. lastErr)
  return nil, lastErr
end

-- Wikipédia Geosearch API (gyors, kulcs nélküli nevezetesség-keresés)
function Geocoder.wikiGeosearch(lat, lon, radius, lang, ua, cc)
  local wl = Geocoder.wikiLanguage(lang, cc)
  local host = wl .. '.wikipedia.org'
  local r = math.floor(math.min(math.max(radius or 400, 50), 10000))
  local url = string.format(
    'https://%s/w/api.php?action=query&list=geosearch&gscoord=%s|%s&gsradius=%d&gslimit=20&format=json',
    host, num(lat), num(lon), r
  )
  local headers = { { field = 'User-Agent', value = ua } }
  throttle('wiki', 0.2)
  local body, hdrs = LrHttp.get(url, headers, 15)
  local status = hdrs and hdrs.status
  if status == 200 and body then
    local ok, data = pcall(JSON.decode, body)
    if ok and type(data) == 'table' and data.query and type(data.query.geosearch) == 'table' then
      local out = {}
      for _, g in ipairs(data.query.geosearch) do
        if g.title and g.lat and g.lon then
          local p = {
            n = g.title,
            la = g.lat,
            lo = g.lon,
            i = 4.0, -- Szócikkes helyszín: magas alapfontosság (kb. tourism + wikipedia)
          }
          if wl == 'hu' then p.h = g.title elseif wl == 'en' then p.e = g.title end
          out[#out + 1] = p
        end
      end
      Log.info(string.format('Wikipedia (%s): %d találat (%d m)', host, #out, r))
      return out
    end
    Log.warn('Wikipedia: értelmezhetetlen válasz (' .. host .. '): ' .. tostring(body):sub(1, 200))
    return nil, 'Wikipedia: unparseable response'
  end
  local err = 'Wikipedia (' .. host .. ') ' .. httpErr(status, hdrs)
  Log.warn(err)
  return nil, err
end

-- Google Places API (New) - Nearby Search (Pro SKU: displayName, location, types)
function Geocoder.googlePlaces(lat, lon, radius, lang, apiKey, cc)
  if not apiKey or apiKey == '' then
    Log.warn('Google Places: hiányzó API-kulcs')
    return nil, 'Missing Google API key'
  end
  local url = 'https://places.googleapis.com/v1/places:searchNearby'
  local r = math.min(math.max(radius or 400, 10), 50000)
  local bodyObj = {
    includedTypes = {
      'tourist_attraction',
      'historical_landmark',
      'museum',
      'monument',
      'national_park',
      'park',
      'church',
      'observation_deck',
      'cultural_landmark',
    },
    maxResultCount = 10,
    rankPreference = 'POPULARITY',
    locationRestriction = {
      circle = {
        center = { latitude = lat, longitude = lon },
        radius = r,
      },
    },
  }
  -- 'local': az ország nyelve. Nyelvkód nélkül a Google az angol nevet részesíti előnyben.
  bodyObj.languageCode = Geocoder.googleLanguage(lang, cc)

  local payload = JSON.encode(bodyObj)
  local headers = {
    { field = 'Content-Type', value = 'application/json' },
    { field = 'X-Goog-Api-Key', value = apiKey },
    { field = 'X-Goog-FieldMask', value = 'places.displayName,places.location,places.types' },
  }

  Log.info('Google Places POST payload: ' .. payload)
  throttle('google', 0.1)
  local resp, hdrs = LrHttp.post(url, payload, headers, 'POST', 15)
  local status = hdrs and hdrs.status
  Log.info(string.format('Google Places HTTP státusz: %s | válasz (%d bájt): %s',
    tostring(status), resp and #resp or 0, tostring(resp and resp:sub(1, 600):gsub('%s+', ' ') or 'nil')))

  if status == 200 and resp then
    local left = GoogleQuota.consume()
    Log.info('Google keret: még ' .. tostring(left) .. ' kérés')
    local ok, data = pcall(JSON.decode, resp)
    if ok and type(data) == 'table' then
      local out = {}
      for _, pl in ipairs(data.places or {}) do
        local name = pl.displayName and pl.displayName.text
        local loc = pl.location
        if name and name ~= '' and loc and loc.latitude and loc.longitude then
          local p = {
            n = name,
            la = loc.latitude,
            lo = loc.longitude,
            i = 4.5,
          }
          -- A Google jelzi a név tényleges nyelvét (visszaeshetett angolra vagy helyire)
          local code = pl.displayName and pl.displayName.languageCode
          local nameLang = code and code:lower():sub(1, 2) or lang
          if nameLang == 'hu' then p.h = name elseif nameLang == 'en' then p.e = name end
          out[#out + 1] = p
        end
      end
      Log.info(string.format('Google Places: %d feldolgozott találat (%d m)', #out, r))
      return out
    end
    Log.warn('Google Places: értelmezhetetlen JSON válasz: ' .. tostring(resp):sub(1, 200))
    return nil, 'Google Places: unparseable response'
  end
  local err = 'Google Places ' .. httpErr(status, hdrs)
  if resp and resp ~= '' then err = err .. ': ' .. (resp:sub(1, 300):gsub('%s+', ' ')) end
  Log.warn(err)
  return nil, err
end

return Geocoder