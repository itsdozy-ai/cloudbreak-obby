--!native
--!optimize 2
-- Reads the numbers that tools/bake-data.mjs packed into text. All of it takes breaks (pause), so that the picture never stands still while a map is read.
local PAIRS: buffer? = nil -- for every two letters, read as one 16 bit number: the 12 bits they stand for
local function pairs_(): buffer
  local known = PAIRS; if known then return known end
  local s, t = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=", buffer.create(32768 * 2) -- letters are below 128, so 15 bits are enough
  for i = 1, 65 do for j = 1, 65 do buffer.writeu16(t, (string.byte(s, i) + string.byte(s, j) * 256) * 2, (i - 1) % 64 * 64 + (j - 1) % 64) end end
  PAIRS = t; return t
end
local STEP = 4096 -- so many numbers between two looks at the clock
--- The bytes behind the texts. Every text but the last holds whole groups of four letters.
local function decode(parts: { string }, size: number, pause: (() -> ())?): buffer
  local out, at, two = buffer.create(size + 4), 0, pairs_() -- 4 more: each group writes one byte too many, which the next one writes over
  for _, t in parts do
    local from = buffer.fromstring(t); local n = #t // 4
    for i = 0, n - 1, STEP do
      for j = i, math.min(i + STEP, n) - 1 do
        local v = buffer.readu16(two, buffer.readu16(from, j * 4) * 2) * 4096 + buffer.readu16(two, buffer.readu16(from, j * 4 + 2) * 2)
        buffer.writeu32(out, at, bit32.byteswap(v * 256)); at += 3
      end
      if at > size then at = size end if pause then pause() end
    end
  end
  return out
end
local U = { decode = decode }
type Pause = (() -> ())?
local function f32(b: buffer, n: number, pause: Pause)
  local t = table.create(n, 0); for i = 0, n - 1, STEP do for j = i, math.min(i + STEP, n) - 1 do t[j] = buffer.readf32(b, j * 4) end if pause then pause() end end t[n] = nil; return t
end
local function u32(b: buffer, n: number, pause: Pause)
  local t = table.create(n, 0); for i = 0, n - 1, STEP do for j = i, math.min(i + STEP, n) - 1 do t[j] = buffer.readu32(b, j * 4) end if pause then pause() end end t[n] = nil; return t
end
local function u16(b: buffer, n: number, pause: Pause)
  local t = table.create(n, 0); for i = 0, n - 1, STEP do for j = i, math.min(i + STEP, n) - 1 do t[j] = buffer.readu16(b, j * 2) end if pause then pause() end end t[n] = nil; return t
end
local function u8(b: buffer, n: number, pause: Pause)
  local t = table.create(n, 0); for i = 0, n - 1, STEP do for j = i, math.min(i + STEP, n) - 1 do t[j] = buffer.readu8(b, j) end if pause then pause() end end t[n] = nil; return t
end
local function unit(b: buffer, n: number, pause: Pause) -- parts of one
  local t = table.create(n, 0); for i = 0, n - 1, STEP do for j = i, math.min(i + STEP, n) - 1 do t[j] = buffer.readi16(b, j * 2) * (1 / 32767) end if pause then pause() end end t[n] = nil; return t
end
--- part: gives the text of one named piece.
function U.solid(info, part, pause)
  local function get(at, key, name, read, n) local l = {}; for i = 1, at[key].parts do l[i] = part(name .. i) end if pause then pause() end return read(decode(l, at[key].bytes, pause), n, pause) end
  local tree = info.tree
  return {
    pos = get(info, "pos", "Pos", f32, info.points * 3), nor = get(info, "nor", "Nor", unit, info.points * 3),
    index = get(info, "index", "Index", u16, info.triangles * 3), mat = get(info, "mat", "Mat", u8, info.triangles), mats = info.mats, pause = pause,
    tree = { order = get(tree, "order", "Order", u32, tree.used), box = get(tree, "box", "Box", f32, tree.nodes * 6), first = get(tree, "first", "First", u32, tree.nodes), many = get(tree, "many", "Many", u8, tree.nodes) },
  }
end
return U
