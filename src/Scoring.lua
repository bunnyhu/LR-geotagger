-- Nevezetesség pontozás és megjelenített név kiválasztása
local Scoring = {}

local function rad(d) return d * math.pi / 180 end

function Scoring.distanceMeters(lat1, lon1, lat2, lon2)
  local R = 6371000
  local dLat = rad(lat2 - lat1)
  local dLon = rad(lon2 - lon1)
  local a = math.sin(dLat / 2) ^ 2
    + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dLon / 2) ^ 2
  return 2 * R * math.atan2(math.sqrt(a), math.sqrt(1 - a))
end

function Scoring.bearingDeg(lat1, lon1, lat2, lon2)
  local f1, f2 = rad(lat1), rad(lat2)
  local dl = rad(lon2 - lon1)
  local y = math.sin(dl) * math.cos(f2)
  local x = math.cos(f1) * math.sin(f2) - math.sin(f1) * math.cos(f2) * math.cos(dl)
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360
end

function Scoring.angleDiff(a, b)
  local d = math.abs(a - b) % 360
  return d > 180 and (360 - d) or d
end

-- OSM tagek alapján fontossági pontszám (0 = nem érdekes)
function Scoring.importance(t)
  if not t or not t.name or t.name == '' then return 0 end
  local imp = 0
  local tourism = t.tourism
  local historic = t.historic
  local amenity = t.amenity
  local natural = t.natural
  local leisure = t.leisure
  local man_made = t.man_made

  if tourism == 'attraction' or tourism == 'viewpoint' or tourism == 'museum'
    or tourism == 'artwork' or tourism == 'theme_park' or tourism == 'zoo'
    or tourism == 'gallery' or tourism == 'aquarium' then
    imp = math.max(imp, 3.0)
  elseif tourism == 'information' and (t.information == 'board' or t.information == 'guidepost') then
    imp = math.max(imp, 0.5)
  end

  if historic == 'castle' or historic == 'monument' or historic == 'memorial'
    or historic == 'ruins' or historic == 'archaeological_site' or historic == 'fort'
    or historic == 'city_gate' or historic == 'tower' or historic == 'church' then
    imp = math.max(imp, 2.8)
  elseif historic then
    imp = math.max(imp, 1.8)
  end

  if man_made == 'bridge' or man_made == 'tower' or man_made == 'lighthouse'
    or man_made == 'windmill' or man_made == 'obelisk' or man_made == 'observatory' then
    imp = math.max(imp, 2.5)
  end

  if natural == 'peak' or natural == 'waterfall' or natural == 'cave_entrance'
    or natural == 'spring' or natural == 'cliff' or natural == 'arch'
    or natural == 'volcano' or natural == 'geyser' then
    imp = math.max(imp, 2.5)
  end

  if amenity == 'place_of_worship' or amenity == 'theatre' or amenity == 'fountain'
    or amenity == 'townhall' or amenity == 'library' then
    imp = math.max(imp, 2.0)
  end

  if leisure == 'park' or leisure == 'nature_reserve' or leisure == 'garden'
    or leisure == 'stadium' then
    imp = math.max(imp, 1.8)
  end

  if imp > 0 then
    if t.wikidata or t.wikipedia then
      imp = imp + 1.5
    end
  end

  return imp
end

-- Legjobb nevezetesség kiválasztása távolság, irány és fontosság alapján
function Scoring.pick(photo, candidates, opts)
  opts = opts or {}
  local hasDir = photo.dir ~= nil
  local maxDist = hasDir and (opts.radiusDir or 400) or (opts.radiusNoDir or 150)
  local minScore = opts.minScore or 0.5

  -- Látószög közelítése 35 mm ekvivalens gyújtótávolságból (alap: 50°)
  local fov = 50
  if photo.f35 and photo.f35 > 0 then
    fov = 2 * math.atan(18 / photo.f35) * 180 / math.pi
  end
  local halfCone = math.max(20, math.min(60, fov * 0.65))

  local best, bestScore = nil, -1
  for _, p in ipairs(candidates or {}) do
    if p and p.la and p.lo and (p.n or p.h or p.e) then
      local d = Scoring.distanceMeters(photo.lat, photo.lon, p.la, p.lo)
      if d <= maxDist then
        local imp = p.i or 1.0
        local distFactor = 1 / (1 + (d / 120) ^ 2)
        local dirFactor = 1.0
        if hasDir and d > 30 then
          local brg = Scoring.bearingDeg(photo.lat, photo.lon, p.la, p.lo)
          local diff = Scoring.angleDiff(photo.dir, brg)
          if diff > halfCone then
            local over = (diff - halfCone) / 45
            dirFactor = math.exp(-over * over)
          else
            dirFactor = 1.0 + 0.35 * (1 - diff / halfCone)
          end
        end
        local score = imp * distFactor * dirFactor
        if score > bestScore then
          bestScore = score
          best = p
        end
      end
    end
  end

  if best and bestScore >= minScore then
    return best, bestScore
  end
  return nil, bestScore
end

-- Megjelenített név kiválasztása.
-- 'hu': Magyarországon magyar, majd helyi; külföldön magyar (ha van), különben angol, végül helyi
function Scoring.displayName(p, lang, cc)
  if not p then return nil end
  local isHU = cc and cc:lower() == 'hu'
  if lang == 'hu' and isHU then
    return (p.h and p.h ~= '' and p.h) or (p.n and p.n ~= '' and p.n) or p.e
  elseif lang == 'hu' then
    return (p.h and p.h ~= '' and p.h) or (p.e and p.e ~= '' and p.e) or p.n
  elseif lang == 'en' then
    return (p.e and p.e ~= '' and p.e) or (p.n and p.n ~= '' and p.n) or p.h
  else
    -- 'local'
    return (p.n and p.n ~= '' and p.n) or (p.e and p.e ~= '' and p.e) or p.h
  end
end

return Scoring