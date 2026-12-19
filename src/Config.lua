-- Beállítások (LrPrefs) és alapértékek
local LrPrefs = import 'LrPrefs'

local Config = {}

Config.defaults = {
  uiLanguage = 'en',        -- felület nyelve: 'en' | 'hu'
  language = 'en',          -- helynevek (ország/megye/város) nyelve: 'hu' | 'en' | 'local'
  poiLanguage = 'en',       -- nevezetességek nevének nyelve: 'hu' | 'en' | 'local' (hiányzó érték: a helynevek nyelve)
  cacheRadius = 150,        -- méter: ezen belül a korábbi lekérdezés eredményét használja
  usePoi = false,            -- nevezetesség keresése (Overpass)
  useDirection = true,      -- kamera irányának használata (ha van)
  poiRadius = 400,          -- méter: nevezetesség-keresés sugara, ha van irány
  poiRadiusNoDir = 150,     -- méter: ugyanez irány nélkül
  minScore = 0.35,          -- ennél gyengébb találatot nem fogad el
  overwrite = false,        -- a már kitöltött mezőket felülírja-e
  addKeyword = true,        -- a nevezetesség nevét kulcsszóként is hozzáadja
  writeCountryCode = true,  -- ISO országkód (alpha-2) beírása
  contactEmail = '',        -- a Nominatim/Overpass User-Agent-be kerül (illemszabály)
  exiftoolPath = '',        -- üresen hagyva automatikusan keresi
  debugLog = false,         -- részletes (INFO) napló; a hibák mindig a naplóba kerülnek
  useWiki = true,           -- nevezetesség keresése (Wikipédia Geosearch)
  -- Kézi kitöltés (GPS nélküli képekhez); az utoljára használt értékek megmaradnak
  manualUsePoi = false, manualPoi = '',
  manualUseState = false, manualState = '',
  manualUseCity = false, manualCity = '',
  manualUseCountry = false, manualCountry = '',
  manualUseCountryCode = false, manualCountryCode = '',
  manualOverwrite = false,  -- a már kitöltött mezőket felülírja-e
  manualAddKeyword = true,  -- a látványosság nevét kulcsszóként is felveszi
  useGoogle = false,        -- nevezetesség keresése (Google Places API)
  googleQuota = 5000,       -- havi ingyenes keret (kérés)
  googleUsed = 0,           -- eddig elhasznált kérések ebben a hónapban (a Google konzol állása szerint átírható)
  googleReserve = 10,       -- ennyi hátralévő kérésnél a Google keresés leáll
  googleWarnAt = 250,       -- ennyi hátralévő kérés alatt figyelmeztetés az összegzésben
  googlePeriod = '',        -- melyik hónaphoz tartozik a számláló (ÉÉÉÉ-HH)
  googleApiKey = '',        -- Google Maps Platform Places API (New) kulcs
}

function Config.get()
  local prefs = LrPrefs.prefsForPlugin()
  -- Áttérés: a korábban mentett beállításoknál a nevezetességek nyelve a helynevekével egyezik meg
  if prefs.poiLanguage == nil and prefs.language ~= nil then
    prefs.poiLanguage = prefs.language
  end
  for k, v in pairs(Config.defaults) do
    if prefs[k] == nil then prefs[k] = v end
  end
  return prefs
end

return Config
