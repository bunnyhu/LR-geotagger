-- Napló: saját fájlba ír (appData/GeoTagger/geotagger.log), így mindig megtalálható.
-- INFO csak bekapcsolt naplózásnál kerül a fájlba; a WARN és ERROR MINDIG, hogy egy hibát ne
-- kelljen kézzel jelezni.
local LrPathUtils = import 'LrPathUtils'
local LrFileUtils = import 'LrFileUtils'
local LrTasks = import 'LrTasks'

local Log = { enabled = false, counts = { warn = 0, error = 0 } }

local MAX_SIZE = 1024 * 1024
local checked = false

function Log.path()
  local dir = LrPathUtils.child(LrPathUtils.getStandardFilePath('appData'), 'GeoTagger')
  LrFileUtils.createAllDirectories(dir)
  return LrPathUtils.child(dir, 'geotagger.log')
end

-- Tartalék: ha a saját naplófájl nem írható, az SDK saját naplójába megy (Dokumentumok/LrClassicLogs)
local function fallback(level, msg)
  pcall(function()
    local LrLogger = import 'LrLogger'
    local l = LrLogger('GeoTagger')
    l:enable('logfile')
    l:error('[' .. level .. '] ' .. tostring(msg))
  end)
end

local function write(level, msg)
  local ok, err = pcall(function()
    local p = Log.path()
    if not checked then
      checked = true
      local attrs = LrFileUtils.fileAttributes(p)
      if attrs and attrs.fileSize and attrs.fileSize > MAX_SIZE then LrFileUtils.delete(p) end
    end
    local f, ferr = io.open(p, 'ab')
    if not f then error('a naplófájl nem nyitható meg: ' .. tostring(ferr), 0) end
    f:write(os.date('%Y-%m-%d %H:%M:%S'), ' [', level, '] ', tostring(msg), '\n')
    f:close()
  end)
  if not ok then fallback(level, tostring(msg) .. ' (napló hiba: ' .. tostring(err) .. ')') end
end

function Log.setEnabled(on) Log.enabled = on and true or false end

function Log.info(msg)
  if Log.enabled then write('INFO', msg) end
end

function Log.warn(msg)
  Log.counts.warn = Log.counts.warn + 1
  write('WARN', msg)
end

function Log.error(msg)
  Log.counts.error = Log.counts.error + 1
  write('ERROR', msg)
end

-- Futásonkénti számláló: az összegzés ebből tudja, volt-e naplózandó probléma
function Log.resetCounts()
  Log.counts.warn, Log.counts.error = 0, 0
end

function Log.issueCount()
  return Log.counts.warn + Log.counts.error
end

-- Védett futtatás: a váratlan hibát naplózza, majd (a hívó döntése szerint) tovább lehet dobni.
-- LrTasks.pcall kell, mert a sima pcall nem engedi a yield-et (hálózati hívások, sleep).
function Log.guard(label, fn)
  if not LrTasks.pcall then
    fn()
    return true
  end
  local ok, err = LrTasks.pcall(fn)
  if not ok then Log.error(tostring(label) .. ': váratlan hiba: ' .. tostring(err)) end
  return ok, err
end

return Log
