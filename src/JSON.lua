-- Minimális JSON kódoló/dekódoló (Lua 5.1 kompatibilis, külső függőség nélkül)
local JSON = {}

local floor = math.floor

local function utf8char(cp)
  if cp < 0x80 then
    return string.char(cp)
  elseif cp < 0x800 then
    return string.char(0xC0 + floor(cp / 0x40), 0x80 + cp % 0x40)
  elseif cp < 0x10000 then
    return string.char(0xE0 + floor(cp / 0x1000), 0x80 + floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
  else
    return string.char(0xF0 + floor(cp / 0x40000), 0x80 + floor(cp / 0x1000) % 0x40,
      0x80 + floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
  end
end

------------------------------------------------------------------ decode

local escapes = { ['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }

local function skip(s, i)
  return s:find('[^ \t\r\n]', i) or (#s + 1)
end

local function parseString(s, i)
  local parts, pos = {}, i + 1
  while true do
    local j = s:find('["\\]', pos)
    if not j then error('JSON: lezáratlan string, pozíció ' .. i) end
    parts[#parts + 1] = s:sub(pos, j - 1)
    if s:sub(j, j) == '"' then
      return table.concat(parts), j + 1
    end
    local e = s:sub(j + 1, j + 1)
    if e == 'u' then
      local cp = tonumber(s:sub(j + 2, j + 5), 16)
      if not cp then error('JSON: hibás \\u escape, pozíció ' .. j) end
      pos = j + 6
      if cp >= 0xD800 and cp <= 0xDBFF and s:sub(pos, pos + 1) == '\\u' then
        local lo = tonumber(s:sub(pos + 2, pos + 5), 16)
        if lo and lo >= 0xDC00 and lo <= 0xDFFF then
          cp = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00)
          pos = pos + 6
        end
      end
      parts[#parts + 1] = utf8char(cp)
    else
      local r = escapes[e]
      if not r then error('JSON: ismeretlen escape, pozíció ' .. j) end
      parts[#parts + 1] = r
      pos = j + 2
    end
  end
end

local parseValue

local function parseValueImpl(s, i)
  i = skip(s, i)
  local c = s:sub(i, i)
  if c == '{' then
    local obj = {}
    i = skip(s, i + 1)
    if s:sub(i, i) == '}' then return obj, i + 1 end
    while true do
      i = skip(s, i)
      if s:sub(i, i) ~= '"' then error('JSON: kulcs várható, pozíció ' .. i) end
      local k
      k, i = parseString(s, i)
      i = skip(s, i)
      if s:sub(i, i) ~= ':' then error('JSON: ":" várható, pozíció ' .. i) end
      local v
      v, i = parseValue(s, i + 1)
      obj[k] = v
      i = skip(s, i)
      local d = s:sub(i, i)
      if d == ',' then
        i = i + 1
      elseif d == '}' then
        return obj, i + 1
      else
        error('JSON: "," vagy "}" várható, pozíció ' .. i)
      end
    end
  elseif c == '[' then
    local arr, n = {}, 0
    i = skip(s, i + 1)
    if s:sub(i, i) == ']' then return arr, i + 1 end
    while true do
      local v
      v, i = parseValue(s, i)
      n = n + 1
      arr[n] = v
      i = skip(s, i)
      local d = s:sub(i, i)
      if d == ',' then
        i = i + 1
      elseif d == ']' then
        return arr, i + 1
      else
        error('JSON: "," vagy "]" várható, pozíció ' .. i)
      end
    end
  elseif c == '"' then
    return parseString(s, i)
  elseif s:sub(i, i + 3) == 'true' then
    return true, i + 4
  elseif s:sub(i, i + 4) == 'false' then
    return false, i + 5
  elseif s:sub(i, i + 3) == 'null' then
    return nil, i + 4
  else
    local num = s:match('^-?%d+%.?%d*[eE]?[%+%-]?%d*', i)
    if not num or num == '' then error('JSON: váratlan karakter, pozíció ' .. i) end
    return tonumber(num), i + #num
  end
end
parseValue = parseValueImpl

function JSON.decode(s)
  local v, i = parseValue(s, 1)
  i = skip(s, i)
  if i <= #s then error('JSON: felesleges tartalom, pozíció ' .. i) end
  return v
end

------------------------------------------------------------------ encode

local function isArray(t)
  local n = 0
  for k in pairs(t) do
    if type(k) ~= 'number' then return false end
    n = n + 1
  end
  for i = 1, n do
    if t[i] == nil then return false end
  end
  return true
end

local function encodeString(s)
  s = s:gsub('[%c"\\]', function(c)
    if c == '"' then return '\\"' end
    if c == '\\' then return '\\\\' end
    if c == '\n' then return '\\n' end
    if c == '\r' then return '\\r' end
    if c == '\t' then return '\\t' end
    return string.format('\\u%04x', c:byte())
  end)
  return '"' .. s .. '"'
end

local function encodeNumber(x)
  if x ~= x or x == math.huge or x == -math.huge then return 'null' end
  if x == floor(x) and math.abs(x) < 1e15 then
    return string.format('%d', x)
  end
  return (string.format('%.9g', x):gsub(',', '.'))
end

local function encodeValue(v, buf)
  local t = type(v)
  if t == 'table' then
    if isArray(v) then
      buf[#buf + 1] = '['
      for i = 1, #v do
        if i > 1 then buf[#buf + 1] = ',' end
        encodeValue(v[i], buf)
      end
      buf[#buf + 1] = ']'
    else
      buf[#buf + 1] = '{'
      local first = true
      for k, val in pairs(v) do
        if not first then buf[#buf + 1] = ',' end
        first = false
        buf[#buf + 1] = encodeString(tostring(k))
        buf[#buf + 1] = ':'
        encodeValue(val, buf)
      end
      buf[#buf + 1] = '}'
    end
  elseif t == 'string' then
    buf[#buf + 1] = encodeString(v)
  elseif t == 'number' then
    buf[#buf + 1] = encodeNumber(v)
  elseif t == 'boolean' then
    buf[#buf + 1] = v and 'true' or 'false'
  else
    buf[#buf + 1] = 'null'
  end
end

function JSON.encode(v)
  local buf = {}
  encodeValue(v, buf)
  return table.concat(buf)
end

return JSON
