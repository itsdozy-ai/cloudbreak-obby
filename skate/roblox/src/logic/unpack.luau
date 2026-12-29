--!native
--!optimize 2
-- Reads the numbers that tools/bake-data.mjs packed into text.
local VALUE = table.create(256, 0)
do local s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"; for i = 1, 64 do VALUE[string.byte(s, i) + 1] = i - 1 end end
local function decode(parts: { string }, size: number): buffer
  local out, at, hold, bits = buffer.create(size), 0, 0, 0
  for _, t in parts do
    for i = 1, #t do
      local c = string.byte(t, i); if c == 61 then break end
      hold = hold * 64 + VALUE[c + 1]; bits += 6
      if bits == 24 then if at + 3 <= size then buffer.writeu8(out, at, hold // 65536); buffer.writeu8(out, at + 1, hold // 256 % 256); buffer.writeu8(out, at + 2, hold % 256) end at += 3; hold = 0; bits = 0 end
    end
  end
  if bits == 18 then hold *= 64; buffer.writeu8(out, at, hold // 65536); buffer.writeu8(out, at + 1, hold // 256 % 256) elseif bits == 12 then hold *= 4096; buffer.writeu8(out, at, hold // 65536) end
  return out
end
local U = { decode = decode }
--- part: gives the text of one named piece.
function U.solid(info, part)
  local function get(name, key) local l = {}; for i = 1, info[key].parts do l[i] = part(name .. i) end return decode(l, info[key].bytes) end
  local pos, nor, index, mat = get("Pos", "pos"), get("Nor", "nor"), get("Index", "index"), get("Mat", "mat")
  local function list(b, n, read, step, k) local t = table.create(n, 0); t[n] = nil; for i = 0, n - 1 do t[i] = read(b, i * step) * k end return t end
  return { pos = list(pos, info.points * 3, buffer.readf32, 4, 1), nor = list(nor, info.points * 3, buffer.readi16, 2, 1 / 32767), index = list(index, info.triangles * 3, buffer.readu16, 2, 1), mat = list(mat, info.triangles, buffer.readu8, 1, 1), mats = info.mats }
end
return U
