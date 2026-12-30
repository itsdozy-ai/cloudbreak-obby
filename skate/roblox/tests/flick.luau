-- Every flick does what it should: straight across, through the middle or round the rim, at every speed and picture rate; also pulled back before he has landed. lune run tests/flick.luau
local fs, luau, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"); local V = roblox.Vector2
local src = fs.readFile("src/client/Flick.luau"); local Flick = luau.load(src, { environment = { Vector2 = V, math = math } })()
local function at(s, r) local q = (s - 1) * math.pi / 4; return V.new(math.sin(q) * r, math.cos(q) * r) end
local tried, bad = 0, 0
for _, hz in { 30, 60, 120 } do for _, r in { 0.7, 0.85, 1 } do for _, way in { "straight", "middle", "rim" } do
  for _, ms in { 40, 70, 100, 130, 170, 220 } do 
    for from = 4, 6 do for _, to in { 1, 8, 2, 7, 3 } do local want, got = Flick.LIST[from][to], "nothing"; local me = Flick.new({ hold = function() end, drop = function() got = "drop" end, ollie = function() got = "Ollie" end, nose = function() end, air = function() return false end, flip = function(d, t) got = "?"; for a, l in Flick.LIST do for b, q in l do if q[2] == d and q[3] == t then got = q[1] end end end end })
      local dt = 1 / hz; local function go(a, b, t) local k = math.max(1, math.round(t * hz)); for i = 1, k do me.step(a:Lerp(b, i / k), true, dt) end end
      local p, q = at(from, r), at(to, r); go(V.zero, p, 0.05); go(p, p, 0.2); if way == "straight" then go(p, q, ms / 1000) elseif way == "middle" then go(p, V.zero, ms / 2000); go(V.zero, q, ms / 2000) else local d = (to - from + 12) % 8 - 4; for i = 1, math.round(ms / 1000 * hz) do local k = i / math.round(ms / 1000 * hz); me.step(at(from + d * k, r), true, dt) end end
      go(q, q, 0.1); me.step(V.zero, false, dt); me.step(V.zero, false, dt); tried += 1; if got ~= want[1] then bad += 1; if bad < 9 then print("  FAIL", hz, r, way, ms .. " ms", want[1] .. " came out as " .. got) end end end end
  end end end end
-- Pulled back while still in the air, flicked after landing; or flicked up there; or only a short flick down.
for _, early in { 0, 0.05, 0.15, 0.3, 0.5 } do local got, said, up = {}, "", true; local me = Flick.new({ hold = function() said ..= "hold " end, drop = function() said ..= "drop " end, ollie = function() table.insert(got, "ollie") end, nose = function() end, air = function() return up end, flip = function(d, t) table.insert(got, d .. "/" .. t) end })
  local function rest(v, t) for _ = 1, math.max(1, math.round(t * 60)) do me.step(v, true, 1 / 60) end end
  rest(at(1, 1), 0.2); if early > 0 then rest(at(5, 1), early) end up = false; rest(at(5, 1), 0.2); rest(at(8, 1), 0.1); tried += 1; if table.concat(got, " ") ~= "1/1 7/1" then bad += 1; print("  FAIL pulled back", early, "s before landing:", table.concat(got, " "), said) end
  got, up = {}, true; me.step(V.zero, false, 1 / 60); me.step(V.zero, false, 1 / 60); rest(at(5, 1), 0.05); rest(V.zero, 0.1); tried += 1; if got[1] ~= "5/1" or #got > 1 then bad += 1; print("  FAIL a short flick down in the air:", table.concat(got, " ")) end end
print(tried .. " flicks, " .. bad .. " wrong"); print(if bad > 0 then bad .. " FAILED" else "all good"); require("@lune/process").exit(if bad > 0 then 1 else 0)
