-- Several servers and players at once: progress is never lost, friends are where they should be. lune run tests/friends.luau SK8TE.rbxl [one of the names below]
-- tests/net.luau is the stand-in for Roblox: every machine has its own copy of the place, the store waits 6 s between two writes of one player.
local process, serde = require("@lune/process"), require("@lune/serde"); local file, which = process.args[1], process.args[2]
local bad = 0; local function check(ok, what) if not ok then bad += 1 end print((if ok then "  ok   " else "  FAIL ") .. what) end
local function net(o) o = o or {}; o.owner = 1; o.sameKey = 6; o.assets = function() return nil end; return require("./net")(file, o) end
local function play(N, c) assert(N.till(function() return c.peek.now and c.peek.now().scene ~= nil and not c.peek.now().busy end, 90), c.name .. " never got to the film"); c.act(c.H.act.play); if c.H.screen.titled then c.act(function() c.H.screen.title(false) end) end N.step(0.2) end
local function line(c, p) c.act(function() c.H.G.bus.emit("combo", { points = p, names = {}, mult = 1 }) end) end
local function letter(c, i) local l = c.peek.letters[i].letter; c.act(function() c.H.G.sim.place({ [0] = l.pos[0], l.pos[1] - 1, l.pos[2] }, 0) end) end
local function rules(N, id) local k = N.kept(id); return k and k.rules and serde.decode("json", k.rules) or {} end
local function had(N, id, points, more) N.store.saved["p" .. id] = serde.encode("json", { points = points, deck = "dozy", settings = more or { map = "park" }, rules = serde.encode("json", { v = 1, landed = { "ollie" }, letters = {}, goals = {}, best = { points = 300, names = { "Ollie" } }, slots = {} }) }) end

local TESTS = {}
TESTS["back again after a moment"] = function()
  local N = net(); local A, B = N.server("A"), N.server("B"); N.step(2)
  local function go(id, to, gap, down, what)
    had(N, id, 1950); local c = N.join(A, id, "Cat"); play(N, c); local function left() return 20 - (N.now - 100) % 20 end if left() < 6 then N.step(8) end N.step(left() - 1.5); line(c, 10); N.step(2) -- written now, so the next write has to wait
    letter(c, 2); N.step(1); line(c, 100); c.act(function() c.H.act.wear("maple") end); N.step(0.2); if down then N.store.down = true; N.after(down, function() N.store.down = false end) end c.leave(); N.step(gap)
    local d = N.join(to, id, "Cat"); play(N, d); line(d, 60); letter(d, 3); N.step(3); local shown = d.peek.kept.points; d.leave(); N.step(40); local k = N.kept(id); check(k.points == 2120 and #rules(N, id).letters == 2, string.format("%s: 2060 points and a letter, then 60 more and another: kept %d and %d letters", what, k.points, #rules(N, id).letters)); return shown
  end
  go(21, B, 1, nil, "another server after 1 s"); go(22, B, 3, nil, "another server after 3 s"); go(23, B, 8, 4, "the store down as he left"); check(go(24, A, 3, nil, "the same server after 3 s") == 2120, "and there he sees it all at once"); check(#N.errors == 0, "no errors")
end
TESTS["the store is down at first"] = function()
  local N = net(); local A = N.server("A"); N.step(2); had(N, 32, 1950, { map = "roofs", camera = "far" }); had(N, 1, 10); N.store.down = true; local c, o = N.join(A, 32, "Eve"), N.join(A, 1, "Owner"); play(N, c); play(N, o); check(o.H.act.power ~= nil and o.H.act.locker.owner == true, "the owner has the creator page all the same")
  letter(c, 1); N.step(1); line(c, 700); local won = c.peek.kept.points; c.act(function() c.H.G.bus.on("combo", function(l) won += l.points end) end); N.store.down = false; N.till(function() return c.peek.now().sure end, 90); N.step(3); check(c.peek.kept.points == 1950 + won, "what he won meanwhile is added once: " .. c.peek.kept.points); check(c.peek.letters[1].letter.got == true, "the letter he found meanwhile is still found")
  c.leave(); N.step(30); check(N.kept(32).settings.map == "roofs" and N.kept(32).settings.camera == "far", "his last map and his settings are kept"); check(rules(N, 32).best.points >= 300, "and the better best line")
end
TESTS["the store is down all the time"] = function()
  local N = net(); local A = N.server("A"); N.step(2); had(N, 33, 2000, { map = "roofs" }); N.store.down = true; local c = N.join(A, 33, "Dan"); play(N, c); line(c, 850); N.step(1); local won = c.peek.kept.points; c.leave(); N.after(30, function() N.store.down = false end); N.step(70); check(N.kept(33).points == 2000 + won and N.kept(33).settings.map == "roofs", "back 30 s after he left: " .. N.kept(33).points .. " of " .. 2000 + won)
end
TESTS["called over, and in the title"] = function()
  local N = net(); local s = N.server("A"); N.step(1); local a, b = N.join(s, 1, "Owner"), N.join(s, 2, "Bob"); play(N, a); play(N, b); N.step(2); local far, back = 0, 0; b.act(function() b.H.G.bus.on("respawn", function() back += 1 end) end)
  for _, p in { { 34.5, 0, -20.6 }, { 26.9, 3.5, -33 }, { 24.8, 1.9, -36.9 }, { 0, 0, 0 } } do a.act(function() a.H.G.sim.place({ [0] = p[1], p[2], p[3] }, 0) end); N.step(0.3); for _ = 1, 12 do a.act(a.H.act.bring); N.step(0.25); far = math.max(far, (a.at() - b.at()).Magnitude) end end check(far < 3.5, string.format("everybody called over stands beside the owner, also near walls: %.1f m away at most", far))
  check(a.bodies()[2] ~= nil, "the owner sees him"); b.act(b.H.act.home); N.step(6); check(a.bodies()[2] == nil, "and not while he is in the title"); b.act(b.H.act.play); if b.H.screen.titled then b.act(function() b.H.screen.title(false) end) end N.step(2); check(a.bodies()[2] ~= nil, "and again when he is back"); check(#N.errors == 0, "no errors")
end

if which then local ok, problem = pcall(TESTS[which]); if not ok then check(false, tostring(problem)) end process.exit(if bad > 0 then 1 else 0) end
local names, all = {}, 0; for n in TESTS do table.insert(names, n) end table.sort(names)
for _, n in names do print(n); local r = process.exec("lune", { "run", "tests/friends.luau", file, n }); print((string.gsub(r.stdout, "\n$", ""))); if not r.ok then all += 1; if r.stderr ~= "" then print(r.stderr) end end end
print(if all > 0 then all .. " FAILED" else "all good"); process.exit(if all > 0 then 1 else 0)
