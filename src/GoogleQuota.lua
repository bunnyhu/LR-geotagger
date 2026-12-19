-- Google Places kérésszám-nyilvántartás: a havi (ingyenes) keretből eddig elhasznált kérések számlálója.
-- A beállított havi keretből a hátralévő mennyiség számolható. Az elhasznált szám a beállításokban kézzel is
-- átírható (a Google Cloud konzolon látott állás szerint). A hónap váltásakor a számláló nullázódik.
-- Csak a ténylegesen elküldött (HTTP 200-as választ adó) kérések számítanak, a cache-ből kiszolgált találatok nem.
local Config = require 'Config'
local Log = require 'Log'

local GoogleQuota = {}

-- A Google havi keret éjfél (Pacific idő) = kb. magyar idő szerint 9:00 szerint vált; közelítés: UTC-8
local function periodKey()
  return os.date('!%Y-%m', os.time() - 8 * 3600)
end
GoogleQuota.periodKey = periodKey

local function num(v, default)
  v = tonumber(v)
  if v == nil then return default end
  return math.floor(v)
end

-- Frissíti az állapotot (hónapváltás, átállás a régi "hátralévő" számlálóról); visszaadja a beállításokat
function GoogleQuota.refresh()
  local cfg = Config.get()
  local key = periodKey()
  if cfg.googleRemaining ~= nil then
    -- Átállás: az 1.3.0 még a hátralévő mennyiséget tárolta
    if cfg.googlePeriod == key then
      cfg.googleUsed = math.max(num(cfg.googleQuota, 5000) - num(cfg.googleRemaining, 0), 0)
    end
    cfg.googleRemaining = nil
  end
  if cfg.googlePeriod ~= key then
    if cfg.googlePeriod ~= nil and cfg.googlePeriod ~= '' then
      Log.info(string.format('Google keret: új időszak (%s -> %s), a számláló nullázva',
        tostring(cfg.googlePeriod), key))
    end
    cfg.googlePeriod = key
    cfg.googleUsed = 0
  end
  return cfg
end

function GoogleQuota.used()
  return num(GoogleQuota.refresh().googleUsed, 0)
end

function GoogleQuota.remaining()
  local cfg = GoogleQuota.refresh()
  return math.max(num(cfg.googleQuota, 5000) - num(cfg.googleUsed, 0), 0)
end

-- Igaz, ha még hívható a Google: a hátralévő mennyiség a tartalék fölött van
function GoogleQuota.canCall()
  return GoogleQuota.remaining() > num(Config.get().googleReserve, 10)
end

-- Egy elküldött kérés rögzítése; visszaadja a hátralévő mennyiséget
function GoogleQuota.consume()
  local cfg = GoogleQuota.refresh()
  cfg.googleUsed = num(cfg.googleUsed, 0) + 1
  return GoogleQuota.remaining()
end

-- Igaz, ha a hátralévő kérések száma a figyelmeztetési küszöb alatt van
function GoogleQuota.isLow()
  return GoogleQuota.remaining() <= num(Config.get().googleWarnAt, 250)
end

return GoogleQuota
