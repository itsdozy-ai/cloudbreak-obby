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
function U.solid(info, part, pause)
  local function get(at, key, name) local l = {}; for i = 1, at[key].parts do l[i] = part(name .. i) end if pause then pause() end return decode(l, at[key].bytes) end
  local function list(b, n, read, step, k) local t = table.create(n, 0); t[n] = nil; for i = 0, n - 1 do t[i] = read(b, i * step) * k end if pause then pause() end return t end
  local f32, tree = buffer.readf32, info.tree
  return {
    pos = list(get(info, "pos", "Pos"), info.points * 3, f32, 4, 1), nor = list(get(info, "nor", "Nor"), info.points * 3, buffer.readi16, 2, 1 / 32767),
    index = list(get(info, "index", "Index"), info.triangles * 3, buffer.readu16, 2, 1), mat = list(get(info, "mat", "Mat"), info.triangles, buffer.readu8, 1, 1), mats = info.mats, pause = pause,
    tree = { order = list(get(tree, "order", "Order"), tree.used, buffer.readu32, 4, 1), box = list(get(tree, "box", "Box"), tree.nodes * 6, f32, 4, 1), first = list(get(tree, "first", "First"), tree.nodes, buffer.readu32, 4, 1), many = list(get(tree, "many", "Many"), tree.nodes, buffer.readu8, 1, 1) },
  }
end
return U
