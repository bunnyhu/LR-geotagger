-- A kamera irányának (GPSImgDirection) olvasása: először a Lightroom SDK-ból, ha az nem adja,
-- akkor ExifTool-lal (opcionális külső program).
local LrTasks = import 'LrTasks'
local LrFileUtils = import 'LrFileUtils'
local LrPathUtils = import 'LrPathUtils'

local JSON = require 'JSON'
local Log = require 'Log'

local Direction = {}

Direction.sdkKeys = { 'gpsImgDirection', 'gpsDirection', 'imgDirection', 'gpsImageDirection' }

-- A fotó metaadat-olvasása várakozhat (yield), ezért LrTasks.pcall kell, a sima pcall nem engedi
local function tpcall(f)
  if LrTasks.pcall then return LrTasks.pcall(f) end
  return pcall(f)
end

local function toNumber(v)
  if type(v) == 'number' then return v end
  if v == nil or v == '' then return nil end
  return tonumber((tostring(v):gsub('[^%d%.%-]', '')))
end

local function readFileSafe(path)
  if not path or LrFileUtils.exists(path) ~= 'file' then
    Log.warn('Fájl nem található olvasáshoz: ' .. tostring(path))
    return ''
  end
  local ok, content = pcall(function()
    local f, ferr = io.open(path, 'rb')
    if not f then
      Log.warn('Fájl nem nyitható meg olvasásra: ' .. tostring(path) .. ' (' .. tostring(ferr) .. ')')
      return ''
    end
    local data = f:read('*a') or ''
    f:close()
    return data
  end)
  if not ok then
    Log.warn('Fájl olvasási hiba: ' .. tostring(path) .. ' (' .. tostring(content) .. ')')
    return ''
  end
  return content or ''
end

-- Irány az SDK-ból. Visszatér: fok, kulcs  (vagy nil)
function Direction.fromSdk(photo)
  for _, key in ipairs(Direction.sdkKeys) do
    local ok, v = tpcall(function() return photo:getRawMetadata(key) end)
    local n = ok and toNumber(v) or nil
    if n then return n, key end
    ok, v = tpcall(function() return photo:getFormattedMetadata(key) end)
    n = ok and toNumber(v) or nil
    if n then return n, key end
  end
  return nil
end

-- 35 mm-es egyenértékű gyújtótávolság az SDK-ból (nil, ha nem érhető el)
function Direction.focal35(photo)
  local ok, v = tpcall(function() return photo:getRawMetadata('focalLength35mm') end)
  local n = ok and toNumber(v) or nil
  if n then return n end
  ok, v = tpcall(function() return photo:getFormattedMetadata('focalLength35mm') end)
  return ok and toNumber(v) or nil
end

------------------------------------------------------------------ ExifTool

local function quote(p) return '"' .. p .. '"' end

local function run(cmd)
  if WIN_ENV then
    -- A '< nul' megakadályozza, hogy az ExifTool (-k) vagy bármely konzolprogram ENTER-re várjon
    cmd = '"' .. cmd .. ' < nul"'
  end
  return LrTasks.execute(cmd)
end

local function normPath(p)
  p = p:gsub('\\', '/')
  if WIN_ENV then p = p:lower() end
  return p
end

local cachedExe, cachedFor
Direction.probeLog = {}

local function probe(msg)
  Direction.probeLog[#Direction.probeLog + 1] = msg
  Log.info('ExifTool-keresés: ' .. msg)
end

-- Csak a sikeres találatot tároljuk el, a sikertelent soha (a beállítás közben változhat)
function Direction.findExiftool(configured)
  configured = configured or ''
  if cachedExe and cachedFor == configured then return cachedExe end
  Direction.probeLog = {}
  local candidates = {}
  if configured ~= '' then
    configured = configured:gsub('^%s+', ''):gsub('%s+$', ''):gsub('^"(.*)"$', '%1')
    candidates[#candidates + 1] = configured
  end
  if WIN_ENV then
    for _, c in ipairs { 'C:\\exiftool\\exiftool.exe', 'C:\\Windows\\exiftool.exe',
      'C:\\Program Files\\ExifTool\\exiftool.exe', 'exiftool' } do candidates[#candidates + 1] = c end
  else
    for _, c in ipairs { '/opt/homebrew/bin/exiftool', '/usr/local/bin/exiftool', '/usr/bin/exiftool',
      'exiftool' } do candidates[#candidates + 1] = c end
  end
  local tmp = LrPathUtils.child(LrPathUtils.getStandardFilePath('temp'), 'geotagger_ver.txt')
  for _, c in ipairs(candidates) do
    local exists = LrFileUtils.exists(c)
    if c == 'exiftool' or exists == 'file' then
      local code = run(quote(c) .. ' -ver > ' .. quote(tmp) .. ' 2>&1')
      local output = readFileSafe(tmp):gsub('%s+', ' ')
      probe(string.format('%s -> kilépési kód %s, kimenet: %s', c, tostring(code), output:sub(1, 120)))
      if code == 0 then
        LrFileUtils.delete(tmp)
        cachedExe, cachedFor = c, configured
        return c
      end
    else
      probe(string.format('%s -> nem létező fájl (%s)', c, tostring(exists)))
    end
  end
  LrFileUtils.delete(tmp)
  return nil
end

function Direction.resetExiftoolCache()
  cachedExe, cachedFor = nil, nil
end

-- Egyetlen ExifTool-hívás az összes fájlra.
-- Visszatér: { [normalizált útvonal] = {dir=, ref=, f35=} }
function Direction.batchExif(paths, exe)
  local result = {}
  if #paths == 0 then return result end
  local tmp = LrPathUtils.getStandardFilePath('temp')
  local argf = LrPathUtils.child(tmp, 'geotagger_args.txt')
  local out = LrPathUtils.child(tmp, 'geotagger_out.json')
  local err = LrPathUtils.child(tmp, 'geotagger_err.txt')

  local f, ferr = io.open(argf, 'wb')
  if not f then
    Log.warn('ExifTool: az argumentumfájl nem írható: ' .. tostring(argf) .. ' (' .. tostring(ferr) .. ')')
    return result
  end
  f:write(table.concat(paths, '\n'), '\n')
  f:close()

  local cmd = quote(exe) .. ' -j -n -charset filename=utf8 -GPSImgDirection -GPSImgDirectionRef' ..
      ' -FocalLengthIn35mmFormat -@ ' .. quote(argf) .. ' > ' .. quote(out) .. ' 2> ' .. quote(err)
  local code = run(cmd)
  Log.info('ExifTool kilépési kód: ' .. tostring(code))

  local s = readFileSafe(out)
  -- A hibakimenet (stderr) tartalma mindig a naplóba kerül, ha az ExifTool hibát jelzett
  local errText = readFileSafe(err):gsub('%s+', ' ')
  if (code ~= 0 and code ~= 1) or #errText > 0 then
    Log.warn(string.format('ExifTool kilépési kód %s, hibakimenet: %s', tostring(code), errText:sub(1, 500)))
  end
  if s and #s > 0 then
    local ok, data = pcall(JSON.decode, s)
    if ok and type(data) == 'table' then
      for _, item in ipairs(data) do
        if item.SourceFile then
          result[normPath(item.SourceFile)] = {
            dir = toNumber(item.GPSImgDirection),
            ref = item.GPSImgDirectionRef,
            f35 = toNumber(item.FocalLengthIn35mmFormat),
          }
        end
      end
    else
      Log.warn('ExifTool: értelmezhetetlen kimenet')
    end
  end
  LrFileUtils.delete(argf)
  LrFileUtils.delete(out)
  LrFileUtils.delete(err)
  return result
end

Direction.normPath = normPath

return Direction
