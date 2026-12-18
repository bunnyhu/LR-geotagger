-- Földrajzi segédfüggvények (tiszta Lua, Lightroom nélkül is tesztelhető)
local Geo = {}

local rad, deg = math.rad, math.deg
local sin, cos, atan2, sqrt, floor, max = math.sin, math.cos, math.atan2 or function(y, x) return math.atan(y, x) end, math.sqrt, math.floor, math.max

local R = 6371000
Geo.METERS_PER_DEG = 111320

-- Nagykör-távolság méterben (haversine)
function Geo.distance(lat1, lon1, lat2, lon2)
  local dLat = rad(lat2 - lat1)
  local dLon = rad(lon2 - lon1)
  local a = sin(dLat / 2) ^ 2 + cos(rad(lat1)) * cos(rad(lat2)) * sin(dLon / 2) ^ 2
  return 2 * R * math.asin(math.min(1, sqrt(a)))
end

-- Kezdő irányszög (0..360, északtól óramutató szerint) az 1. pontból a 2. felé
function Geo.bearing(lat1, lon1, lat2, lon2)
  local p1, p2 = rad(lat1), rad(lat2)
  local dl = rad(lon2 - lon1)
  local y = sin(dl) * cos(p2)
  local x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl)
  return (deg(atan2(y, x)) + 360) % 360
end

-- Két irányszög különbsége 0..180 fok között
function Geo.angleDiff(a, b)
  local d = math.abs(a - b) % 360
  if d > 180 then d = 360 - d end
  return d
end

-- Az adott sugarat lefedő, size fokos négyzetrács-cellák
function Geo.tilesCovering(lat, lon, radius, size)
  local dLat = radius / Geo.METERS_PER_DEG
  local dLon = radius / (Geo.METERS_PER_DEG * max(cos(rad(lat)), 0.05))
  local i0, i1 = floor((lat - dLat) / size), floor((lat + dLat) / size)
  local j0, j1 = floor((lon - dLon) / size), floor((lon + dLon) / size)
  local tiles = {}
  for i = i0, i1 do
    for j = j0, j1 do
      tiles[#tiles + 1] = {
        key = string.format('%d:%d', i, j),
        s = i * size, w = j * size, n = (i + 1) * size, e = (j + 1) * size,
      }
    end
  end
  return tiles
end

return Geo
