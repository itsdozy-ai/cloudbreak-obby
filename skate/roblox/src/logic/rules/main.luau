--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/rules/index.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local clamp = _t1.clamp
local _t2 = require(script.Parent.Parent.core.bus)
local createBus = _t2.createBus
local _t3 = require(script.Parent.Parent.rules.tricks)
local TRICKS = _t3.TRICKS
local _t4 = require(script.Parent.Parent.rules.slots)
local createSlots = _t4.createSlots
local CONTEXTS = _t4.CONTEXTS
local DIRS = _t4.DIRS
local _t5 = require(script.Parent.Parent.rules.naming)
local createNaming = _t5.createNaming
local stanceOf = _t5.stanceOf
local turns = _t5.turns
local _t6 = require(script.Parent.Parent.rules.score)
local itemPoints = _t6.itemPoints
local createMemory = _t6.createMemory
local multiplier = _t6.multiplier
local _t7 = require(script.Parent.Parent.rules.challenges)
local CHALLENGES = _t7.CHALLENGES
local LEVELS = _t7.LEVELS
local _t8 = require(script.Parent.Parent.rules.skaters)
local HAWK = _t8.HAWK
local SKATERS = _t8.SKATERS
local NOTE = _t8.NOTE
local floor, createRules, KEY, GRACE, GRACE_MORE, BUTTON, isGrab
floor = function(solid, x, y, z, other) if not (solid and solid ~= 0 and solid ~= "") then return other
end
local P = solid.pos
local I = solid.index
local best = -1000000000
for i = 0, J.under(J.len(I)), 3 do local a = (I[i] * 3)
local b = (I[(i + 1)] * 3)
local c = (I[(i + 2)] * 3)
local x0 = (P[a] - x)
local z0 = (P[(a + 2)] - z)
local x1 = (P[b] - x)
local z1 = (P[(b + 2)] - z)
local x2 = (P[c] - x)
local z2 = (P[(c + 2)] - z)
local u = ((x1 * z2) - (x2 * z1))
local v = ((x2 * z0) - (x0 * z2))
local w = ((x0 * z1) - (x1 * z0))
if not ((((u >= 0) and (v >= 0)) and (w >= 0)) or (((u <= 0) and (v <= 0)) and (w <= 0))) then continue
end
local s = ((u + v) + w)
if (math.abs(s) < 1e-9) then continue
end
local h = ((((P[(a + 1)] * u) + (P[(b + 1)] * v)) + (P[(c + 1)] * w)) / s)
if ((h <= y) and (h > best)) then best = h
end
end
return (if (best > -100000000) then best else other) end
createRules = function(_t9) if _t9 == nil then _t9 = {} end
local _t10 = _t9.bus; if _t10 == nil then _t10 = createBus() end
local bus = _t10
local _t11 = _t9.park; if _t11 == nil then _t11 = nil end
local park = _t11
local _t12 = _t9.store; if _t12 == nil then _t12 = nil end
local store = _t12
local fact, factOf, add, refresh, safe, bank, clear, lose, setSpecial, start, watch, close, alleyOop, overStairs, begin, finish, revert, look, lettersFrom, byId, N, memory, hud, landed, goals, S, air, open, line, fresh, grace, alive, foot, last, wall, high, turn, full, dirty, liveKey
local travel, landT, endT, reverted, synced, posBefore, rolled, stairs, spots, place, bestLine, say, bodySign, on, mark, G
fact = function(f) for i = 0, J.under(J.len(CHALLENGES)) do local g = goals[i]
if J.T(g.done) then continue
end
local r = false
local _t13, _t13e = pcall(function() r = J.m_test(CHALLENGES[i], f, G) end)
if not _t13 then local e = _t13e J.log("[rules]", g.id, e) end
if not (r and r ~= 0 and r ~= "") then continue
end
g.progress = math.min(g.goal, (g.progress + (if (r == true) then 1 else r)))
dirty = true
if (g.progress >= (g.goal - 0.000001)) then g.done = true
say(("Goal done: " .. J.str(g.name)), 3)
bus.emit("challenge", {id = g.id, name = g.name})
end
end end
factOf = function(it) local ids = N.counts(it)
local a = (if J.T(it.air) then it.air else nil)
local f = {type = it.kind, name = it.name, ids = ids, def = (if J.T(it.def) then it.def else nil), t = (if J.T(it.t) then it.t else 0), ["in"] = (if J.T(it["in"]) then it["in"] else nil), out = (if J.T(it.out) then it.out else nil), edge = (if J.T(it.edge) then it.edge else nil), side = (if J.T(it.sideName) then it.sideName else ""), signature = (not not (J.T(it.def) and J.T(it.def.signature)))}
if (a and a ~= 0 and a ~= "") then J.assign(f, J.all({popped = (a.popped ~= false), vert = a.vert, spin = turns(a.body), height = a.peak, drop = a.drop, dist = a.dist, stairs = (if J.T(a.stairs) then a.stairs else 0), stance = a.stance, foot = a.foot, tricks = J.m_map(J.m_filter(a.tricks, function(t) return (not J.T(isGrab(t.def))) end), function(t) return t.def end), grabs = J.m_map(J.m_filter(a.tricks, function(t) return isGrab(t.def) end), function(t) return t.def end), quality = a.quality, held = function(id) return J.m_reduce(a.tricks, function(s, t) return (if (t.def.id == id) then (s + (if J.T(t.hold) then t.hold else 0)) else s) end, 0) end, signature = J.m_some(a.tricks, function(t) return (if J.T(t.def.signature) then t.def.signature else t.fromSpecial) end)}, {"vert", "spin", "height", "drop", "dist", "stairs", "stance", "foot", "tricks", "grabs", "quality"}))
end
return f end
add = function(it) it.name = N.name(it)
it.factor = memory.worth(it.name)
J.m_push(line, it)
J.m_push(fresh, it)
alive = true
grace = GRACE
refresh()
return it end
refresh = function() J.cut(hud.combo, 0)
local sum = 0
for _, it in J.each(line) do it.points = (math.floor(((itemPoints(it) * it.factor) / 10) + 0.5) * 10)
sum = (sum + it.points)
J.m_push(hud.combo, {name = it.name, points = it.points})
end
hud.base = sum
hud.mult = multiplier(J.m_map(line, function(i) return i.name end)) end
safe = function() if not J.T(J.len(fresh)) then return
end
local items = fresh
fresh = {}
for _, it in J.each(items) do J.m_add(memory, it.name)
local f = factOf(it)
for _, id in J.each(f.ids) do if not J.m_has(landed, id) then J.m_add(landed, id)
dirty = true
bus.emit("newTrick", {def = byId[id]})
fact({type = "new", def = byId[id], ids = {}})
end
end
fact(f)
local signature = f.signature
if (it.points > 60) then setSpecial((if (signature and signature ~= 0 and signature ~= "") then 0.3 else ((hud.special + (clamp((it.points / 9000), 0.01, 0.1) * it.factor)) + (if (it.factor == 1) then 0.045 else 0))))
end
end end
bank = function() safe()
if J.T(J.len(line)) then local names = J.m_map(line, function(i) return i.name end)
local mult = multiplier(names)
local points = math.floor((hud.base * mult) + 0.5)
if (points > 0) then hud.score = (hud.score + points)
if (points > bestLine.points) then bestLine = {points = points, names = names}
hud.best = points
dirty = true
if ((J.len(names) > 1) or (points > 1000)) then say("Best line!", 2.5)
end
end
bus.emit("combo", {names = names, points = points, mult = mult})
fact({type = "combo", names = names, points = points, mult = mult, items = line, kinds = J.m_map(line, function(i) return i.kind end), ids = {}})
end
end
clear() end
clear = function() line = {}
fresh = {}
alive = false
grace = 0
last = nil
J.cut(hud.combo, 0)
hud.base = 0
hud.mult = 1
hud.live = ""
liveKey = "" end
lose = function() local had = (((J.len(line) > 0) or (air ~= nil)) or (open ~= nil))
local real = ((J.len(line) > 1) or (hud.base > 300))
air = nil
open = nil
foot = nil
clear()
if (had and had ~= 0 and had ~= "") then bus.emit("comboLost", {})
if (real and real ~= 0 and real ~= "") then say("Line lost", 1.5)
end
end end
setSpecial = function(v) hud.special = clamp(v)
if ((hud.special >= 1) and not (full and full ~= 0 and full ~= "")) then full = true
say("Special ready!", 2.5)
bus.emit("special", {on = true})
elseif ((hud.special < 0.98) and (full and full ~= 0 and full ~= "")) then full = false
bus.emit("special", {on = false})
end end
start = function(popped, pop) if ((((alive and alive ~= 0 and alive ~= "") and not (open and open ~= 0 and open ~= "")) and (last and last ~= 0 and last ~= "")) and (grace > 0)) then last = nil
end
air = {travel = S.travel, stance = stanceOf(S.travel, (if (pop == nil) then S.pop else pop)), vert = (((not not J.T(S.ground)) and (not J.T(S.ground.wall))) and (S.ground.slope > 0.85)), body = 0, tricks = {}, foot = nil, popped = popped, from = J.join(J.list(S.pos)), peak = 0, t = 0, drop = 0, dist = 0, stairs = 0, alley = false, vel = J.join(J.list(S.vel)), quality = "ok", after = nil}
if (foot and foot ~= 0 and foot ~= "") then air.foot = foot
foot = nil
end end
watch = function() if (not (air and air ~= 0 and air ~= "") or not J.T(S.air)) then return
end
air.body = (S.air.body * bodySign(air))
air.t = S.air.t
air.peak = math.max(air.peak, J.either((if J.T(S.air.peak) then S.air.peak else S.air.height), 0))
if (J.T(S.ground) and J.T(S.ground.vert)) then air.vert = true
end end
close = function(pos) local a = air
air = nil
if not (a and a ~= 0 and a ~= "") then return nil
end
a.drop = (a.from[1] - pos[1])
a.dist = J.hypot((pos[0] - a.from[0]), (pos[2] - a.from[2]))
local near = turns(a.body)
local odd = (math.fmod(math.abs((near / 180)), 2) == 1)
if (((math.abs((a.body - near)) > 40) and (S.mode == "ride")) and (odd ~= ((S.travel == a.travel) == (not not J.T(a.vert))))) then a.body = (near + (math.sign((a.body - near)) * 180))
end
if J.T(a.vert) then a.alley = alleyOop(a, pos)
else a.stairs = overStairs(a.from, pos)
end
return N.settle(a) end
alleyOop = function(a, pos) local up, left, goofy
local n = turns(a.body)
if ((math.abs(n) ~= 180) and (math.abs(n) ~= 360)) then return false
end
local w = (if J.T(S.ground) then S.ground.n else S.ground)
if not (w and w ~= 0 and w ~= "") then return false
end
local h = J.hypot(w[0], w[2])
if (h < 0.3) then return false
end
up = {[0] = (-(w[0]) / h), (-(w[2]) / h)}
local d = {[0] = (pos[0] - a.from[0]), (pos[2] - a.from[2])}
left = ((d[0] * up[1]) - (d[1] * up[0]))
if (math.abs(left) < 0.9) then return false
end
goofy = (S.stance == "goofy")
local turnsLeft = (((n < 0) ~= goofy) ~= (a.stance == "switch"))
return (turnsLeft ~= (left > 0)) end
overStairs = function(a, b) local best = 0
for _, s in J.each(stairs) do if ((a[1] - b[1]) < (s.count * 0.07)) then continue
end
local inside = 0
local k = 24
local dx = (s.b[0] - s.a[0])
local dz = (s.b[1] - s.a[1])
local l = J.either(((dx * dx) + (dz * dz)), 1)
for i = 0, k do local x = ((a[0] + (((b[0] - a[0]) * i) / k)) - s.a[0])
local z = ((a[2] + (((b[2] - a[2]) * i) / k)) - s.a[1])
local u = (((x * dx) + (z * dz)) / l)
if (((u > 0) and (u < 1)) and ((math.abs(((x * dz) - (z * dx))) / math.sqrt(l)) < s.half)) then inside = inside + 1
end
end
if (inside >= 3) then best = math.max(best, s.count)
end
end
return best end
begin = function(kind, def, more) local a
if not (def and def ~= 0 and def ~= "") then return
end
local o = (if (open and open ~= 0 and open ~= "") then open else (if (endT < 0.25) then last else nil))
if (((((o and o ~= 0 and o ~= "") and ((kind == "stance") or (kind == "manual"))) and (o.kind == kind)) and (o.t < 0.32)) and not (air and air ~= 0 and air ~= "")) then open = nil
for _, l in J.each({[0] = line, fresh, n = 2}) do local i = J.m_indexOf(l, o)
if (i >= 0) then J.m_splice(l, i, 1)
end
end
if J.T(o["in"]) then more = J.assign({}, more, J.all({["in"] = o["in"], stance = o.stance}, {"in", "stance"}))
end
elseif (open and open ~= 0 and open ~= "") then finish()
end
a = nil
if (air and air ~= 0 and air ~= "") then watch()
a = close(S.pos)
end
local st = (if (a and a ~= 0 and a ~= "") then a.stance else stanceOf(S.travel, S.pop))
open = J.assign({}, {kind = kind, def = def, ["in"] = a, out = nil, stance = st, t = 0}, more)
J.m_push(line, open)
J.m_push(fresh, open)
alive = true
last = nil
open.name = N.name(open)
open.factor = memory.worth(open.name)
refresh() end
finish = function(t) if not (open and open ~= 0 and open ~= "") then return
end
local it = open
open = nil
if (t ~= nil) then it.t = t
end
it.name = N.name(it)
it.factor = memory.worth(it.name)
last = it
grace = GRACE
endT = 0
refresh() end
revert = function() if (reverted and reverted ~= 0 and reverted ~= "") then return
end
reverted = true
mark("revert")
if (alive and alive ~= 0 and alive ~= "") then add({kind = "plain", name = "Revert", points = 100})
grace = GRACE_MORE
end end
look = function(dt) local ride
if (((S.mode == "air") and J.T(S.air)) and not (air and air ~= 0 and air ~= "")) then start(false)
end
watch()
if (((air and air ~= 0 and air ~= "") and J.T(S.trick)) and J.T(S.trick.hold)) then local t = J.m_find(air.tricks, function(x) return (x.def == S.trick.def) end)
if (t and t ~= 0 and t ~= "") then t.hold = (t.hold + dt)
end
end
if (open and open ~= 0 and open ~= "") then local mode = ({grind = "grind", manual = "manual", stance = "stance"})[open.kind]
if ((((open.kind == "grind") and J.T(S.grind)) and J.T(S.grind.def)) and (S.grind.def ~= open.def)) then open.def = S.grind.def
open.name = N.name(open)
end
if (if (mode and mode ~= 0 and mode ~= "") then (S.mode == mode) else ((S.mode == "lip") or (S.mode == "plant"))) then open.t = (open.t + dt)
elseif (S.mode ~= "bail") then finish()
end
end
if (S.mode == "wall") then if not (wall and wall ~= 0 and wall ~= "") then wall = {kind = "plain", name = "Wallride", points = 250, t = 0}
if (air and air ~= 0 and air ~= "") then air.wall = true
local a = close(S.pos)
if J.T(J.len(a.tricks)) then add({kind = "air", air = a})
end
end
add(wall)
end
wall.t = (wall.t + dt)
grace = GRACE
elseif (wall and wall ~= 0 and wall ~= "") then mark("wallride")
if ((S.mode == "air") and not (air and air ~= 0 and air ~= "")) then start(true)
end
wall = nil
last = nil
end
ride = ((S.mode == "ride") or (S.mode == "manual"))
if ((ride and ride ~= 0 and ride ~= "") and J.T(S.pos)) then if (posBefore and posBefore ~= 0 and posBefore ~= "") then local d = J.hypot((S.pos[0] - posBefore[0]), (S.pos[2] - posBefore[2]))
if (d < 1) then rolled = (rolled + d)
end
if (rolled > 5) then fact({type = "roll", d = rolled, ids = {}})
rolled = 0
end
end
local slope = (if J.T(S.ground) then S.ground.slope else 0)
if (slope < 0.2) then if (((high and high ~= 0 and high ~= "") and J.T(high.steep)) and ((high.y - S.pos[1]) > 0.7)) then mark("drop-in")
fact({type = "drop", h = (high.y - S.pos[1]), ids = {}})
end
high = {y = S.pos[1], steep = false}
elseif (high and high ~= 0 and high ~= "") then if (slope > 0.6) then high.steep = true
end
if (S.pos[1] > (high.y + 0.15)) then high = nil
end
end
if (((math.abs((if J.T(S.lean) then S.lean else 0)) > 0.55) and (math.sign(S.lean) ~= turn)) and (S.speed > 1.5)) then turn = math.sign(S.lean)
fact({type = "turn", ids = {}})
end
if not (synced and synced ~= 0 and synced ~= "") then synced = true
travel = S.travel
end
if (((S.travel ~= travel) and (landT < 0.9)) and (S.speed > 1)) then revert()
end
elseif ((S.mode == "lip") or (S.mode == "plant")) then if not (high and high ~= 0 and high ~= "") then high = {y = S.pos[1], steep = true}
else high.y = S.pos[1]
high.steep = true
end
elseif ((S.mode ~= "air") or ((air and air ~= 0 and air ~= "") and (air.t > 0.35))) then high = nil
end
travel = S.travel
posBefore = (if (posBefore and posBefore ~= 0 and posBefore ~= "") then posBefore else {[0] = 0, 0, 0})
posBefore[0] = S.pos[0]
posBefore[1] = S.pos[1]
posBefore[2] = S.pos[2]
for _, l in J.each(hud.letters) do if (not J.T(l.got) and (J.hypot((S.pos[0] - l.pos[0]), (((S.pos[1] + 0.8) - l.pos[1]) * 0.7), (S.pos[2] - l.pos[2])) < 1.3)) then l.got = true
J.m_push(spots, (J.str(place) .. J.str(l.letter)))
dirty = true
say((("Letter " .. J.str(l.letter)) .. "!"), 2)
bus.emit("letter", {letter = l.letter})
fact({type = "letter", letter = l.letter, ids = {}})
end
end end
lettersFrom = function(p) local named = J.m_map(J.m_filter((if J.T(p.spawns) then p.spawns else {}), function(s) return J.m_test(J.regex("letter", "i"), s.name) end), function(s) return s.pos end)
if (J.len(named) >= 5) then return J.m_slice(named, 0, 5)
end
local all = J.m_filter((if J.T(p.spawns) then p.spawns else {}), function(s) return (s.yaw ~= nil) end)
local easy = J.m_filter(all, function(s) return ((s.pos[1] < 4) and (not J.m_test(J.regex("mega|pipe|bowl|pool", "i"), s.name))) end)
local L = (if (J.len(easy) >= 5) then easy else all)
local out = (if J.T(J.len(L)) then {[0] = J.either(J.m_find(L, function(s) return J.m_test(J.regex("beginner", "i"), s.name) end), L[0])} else {})
local far = function(s) return math.min(J.unpack(J.join(J.list(J.m_map(out, function(o) return J.hypot((o.pos[0] - s.pos[0]), (o.pos[2] - s.pos[2])) end))))) end
while ((J.len(out) < 5) and (J.len(out) < J.len(L))) do J.m_push(out, J.m_reduce(J.m_filter(L, function(s) return (not J.m_includes(out, s)) end), function(a, b) return (if (far(b) > far(a)) then b else a) end))
end
return J.m_map(out, function(s) local x = (s.pos[0] + (math.sin(s.yaw) * 4))
local z = (s.pos[2] + (math.cos(s.yaw) * 4))
return {[0] = x, (floor(p.solid, x, (s.pos[1] + 1.5), z, s.pos[1]) + 1.2), z} end) end
byId = J.fromEntries(J.m_map(TRICKS, function(t) return {[0] = t.id, t} end))
local slots = createSlots(byId)
N = createNaming(TRICKS)
memory = createMemory()
hud = {combo = {}, base = 0, mult = 1, score = 0, best = 0, special = 0, message = "", live = "", letters = {}}
landed = J.Set()
local did = {hand = false}
goals = J.m_map(CHALLENGES, function(c) return {id = c.id, level = c.level, group = LEVELS[c.level], name = c.name, text = c.text, who = (if J.T(c.who) then c.who else nil), about = (if J.T(c.about) then c.about else nil), goal = c.goal, progress = 0, done = false} end)
S = nil
local now = 0
air = nil
open = nil
line = {}
fresh = {}
grace = 0
alive = false
foot = nil
last = nil
wall = nil
high = nil
turn = 0
full = false
local msgT = 0
dirty = false
local saveT = 0
liveKey = ""
local slideT = -9
travel = 1
landT = 9
endT = 9
reverted = true
synced = true
posBefore = nil
rolled = 0
stairs = {}
spots = {}
place = ""
bestLine = {points = 0, names = {}}
say = function(text, t) if t == nil then t = 2 end
hud.message = text
msgT = t end
local fromSpecial = function(def) return (if J.T(def.signature) then def.signature else (J.m_includes(def.ctx, "special") and (not J.m_includes(def.ctx, "flip")))) end
bodySign = function(a) return (if (a.stance == "nollie") then -1 else 1) end
local quiet = function(a) return (((not J.T(J.len(a.tricks))) and (not J.T(a.foot))) and (math.abs(turns(a.body)) < 180)) end
on = function(name, fn) return bus.on(name, function(e) if (S and S ~= 0 and S ~= "") then fn(e)
end end) end
on("pop", function(e) if (air and air ~= 0 and air ~= "") then watch()
end
local from = (if (open and open ~= 0 and open ~= "") then open else (if (endT < 0.12) then last else nil))
local after = (if ((from and from ~= 0 and from ~= "") and J.m_includes({[0] = "grind", "manual", "lip"}, from.kind)) then from else nil)
if (open and open ~= 0 and open ~= "") then finish()
end
start(true, e.pop)
air.after = after end)
on("footplant", function(e) if (air and air ~= 0 and air ~= "") then air.foot = e.def
else foot = e.def
end end)
on("trick", function(e) if ((not J.T(e.def) or (e.kind == "foot")) or (e.def.family == "footplant")) then return
end
if not (air and air ~= 0 and air ~= "") then if (S.mode == "stance") then return
end
start(true)
end
if J.T(e.instead) then J.m_pop(air.tricks)
end
local prev = air.tricks[(J.len(air.tricks) - 1)]
if ((J.T(isGrab(e.def)) and (prev and prev ~= 0 and prev ~= "")) and (prev.def == e.def)) then return
end
local kind = (if J.T(isGrab(e.def)) then "grab" else (if ((e.kind == "late") or ((e.kind ~= "grab") and J.m_some(air.tricks, function(t) return (not J.T(isGrab(t.def))) end))) then "late" else "flip"))
J.m_push(air.tricks, {def = e.def, kind = kind, hold = 0, fromSpecial = fromSpecial(e.def)}) end)
on("land", function(e) if not (air and air ~= 0 and air ~= "") then landT = 0
return
end
watch()
local a = close((if J.T(e.pos) then e.pos else S.pos))
a.quality = (if J.T(e.quality) then e.quality else "ok")
landT = 0
reverted = false
synced = false
if (((J.T(quiet(a)) and (a.popped == false)) and not J.T(a.after)) and (if J.T(a.vert) then (a.peak < 0.25) else (a.drop < 0.7))) then grace = math.max(grace, (if (alive and alive ~= 0 and alive ~= "") then 0.3 else 0))
return
end
local g = a.after
if ((g and g ~= 0 and g ~= "") and J.m_includes(line, g)) then if not J.T(quiet(a)) then g.out = a
end
g.name = N.name(g)
g.factor = memory.worth(g.name)
grace = GRACE
last = g
refresh()
else local plain = (if ((J.T(quiet(a)) and not J.T(a.vert)) and (a.stairs < 3)) then (a.drop < 1) else false)
if (((((alive and alive ~= 0 and alive ~= "") and J.T(J.len(line))) and not J.T(a.linked)) and (line[(J.len(line) - 1)].kind == "air")) and not J.T(a.vert)) then bank()
end
last = add({kind = "air", air = a, plain = plain})
end
if ((e.quality == "clean") and J.T(J.len(a.tricks))) then say("Clean!", 0.9)
end
if J.T(a.stairs) then say((J.str(a.stairs) .. " stairs!"), 1.6)
elseif ((not J.T(a.vert) and (a.dist > 5)) and (a.drop > 0.5)) then say(("Gap! " .. J.str(J.m_toFixed(a.dist, 1)) .. " m"), 1.6)
end end)
on("grindStart", function(e) return begin("grind", e.def, {edge = J.either((if J.T(e.edge) then e.edge else (if J.T(S.grind) then S.grind.edge else S.grind)), nil), side = (if J.T(S.grind) then S.grind.side else 0), goofy = (S.stance == "goofy")}) end)
on("grindEnd", function(e) if ((open and open ~= 0 and open ~= "") and (open.kind == "grind")) then finish(e.t)
if (not (air and air ~= 0 and air ~= "") and (S.mode == "air")) then start(false)
air.after = last
end
end end)
on("manualStart", function(e) local def = J.either((if J.T(e.def) then e.def else (if J.T(S.hold) then S.hold.def else S.hold)), byId.manual)
if (((not (air and air ~= 0 and air ~= "") and (last and last ~= 0 and last ~= "")) and (last.kind == "air")) and (landT < 0.2)) then air = last.air
J.m_splice(line, J.m_indexOf(line, last), 1)
local i = J.m_indexOf(fresh, last)
if (i >= 0) then J.m_splice(fresh, i, 1)
end
local a = air
air = nil
begin("manual", def, {})
open["in"] = a
open.stance = a.stance
open.name = N.name(open)
refresh()
return
end
begin("manual", def, {}) end)
on("manualEnd", function(e) if ((open and open ~= 0 and open ~= "") and (open.kind == "manual")) then finish(e.t)
end end)
on("lipStart", function(e) return begin("lip", e.def, (if (air and air ~= 0 and air ~= "") then {} else {stance = stanceOf(travel, S.pop)})) end)
on("lipEnd", function(e) if ((open and open ~= 0 and open ~= "") and (open.kind == "lip")) then finish(e.t)
end end)
on("stance", function(e) if J.T(e.def) then begin("stance", e.def, {})
end end)
on("bail", function() lose()
setSpecial((hud.special - 0.4))
foot = nil
wall = nil end)
on("respawn", function() air = nil
open = nil
clear() end)
on("boardHand", function() did.hand = true
if ((air and air ~= 0 and air ~= "") or (open and open ~= 0 and open ~= "")) then lose()
else bank()
end end)
on("boardDown", function() return fact({type = "boardDown", ids = {}}) end)
on("push", function() if (((alive and alive ~= 0 and alive ~= "") and not (open and open ~= 0 and open ~= "")) and not (air and air ~= 0 and air ~= "")) then bank()
end
fact({type = "push", ids = {}}) end)
on("slide", function(e) if ((((e.on ~= false) and ((now - slideT) > 1.5)) and (S.brake > 0.15)) and (landT > 0.25)) then slideT = now
if (((alive and alive ~= 0 and alive ~= "") and not (air and air ~= 0 and air ~= "")) and not (open and open ~= 0 and open ~= "")) then add({kind = "plain", name = "Powerslide", points = 60})
grace = GRACE_MORE
end
mark("powerslide")
fact({type = "slide", ids = {}})
end end)
on("revert", function() if (((landT < 0.9) and not (air and air ~= 0 and air ~= "")) and not (open and open ~= 0 and open ~= "")) then revert()
end end)
mark = function(id) if (J.T(byId[id]) and not J.m_has(landed, id)) then J.m_add(landed, id)
dirty = true
bus.emit("newTrick", {def = byId[id]})
end end
G = J.getters({tricks = TRICKS, byId = byId, skaters = SKATERS, hawk = HAWK, note = NOTE, hud = hud, did = did, contexts = CONTEXTS, dirs = DIRS, levels = LEVELS, challenges = goals, naming = N, landed = function(id) return J.m_has(landed, id) end, pick = function(q) if (((q.context == "special") and not (full and full ~= 0 and full ~= "")) and not J.T(q.free)) then return nil
end
return slots.pick(J.assign({}, {S = S}, q)) end, setSlot = function(context, dir, bank, id) local ok = J.m_set(slots, context, dir, bank, id)
if (ok and ok ~= 0 and ok ~= "") then dirty = true
G.save()
end
return ok end, resetSlots = function(context) slots.reset(context)
dirty = true
G.save() end, fits = function(context, id) return slots.fits(context, id) end, where = function(id) return slots.where(id) end, howTo = function(id) local goofy
local t = byId[id]
if not (t and t ~= 0 and t ~= "") then return ""
end
local own = (if J.T(t.variant) then byId[t.variant.of] else t)
local w = slots.where(own.id)[0]
local pre = J.either(({nollie = "Nollie (stance key): ", fakie = "Roll backward: ", switch = "Backward and stance key: "})[J.either((if J.T(t.variant) then t.variant.stance else t.variant), t.stance)], "")
goofy = ((not not (S and S ~= 0 and S ~= "")) and (S.stance == "goofy"))
local sides = function(text) return J.m_replace(text, J.regex("\\{(\\w+)\\}", "g"), function(_, d) return (J.str(d) .. " (stick " .. J.str((if ((d == "backside") ~= goofy) then "right" else "left")) .. ")") end) end
local m = own.move
local spin = function(b) return (J.str((if (b > 0) then "{backside}" else "{frontside}")) .. " " .. J.str((if (math.abs(b) == 180) then "half a circle" else (if (math.abs(b) == 360) then "a full circle" else (J.str(math.abs(b)) .. " degrees"))))) end
if J.T(t.auto) then return sides(t.auto)
end
if (((not (w and w ~= 0 and w ~= "") and J.T(m.body)) and J.m_includes({[0] = "basic", "flip"}, own.family)) and not J.T(m.phases)) then local b = J.m_find(N, m.roll, (m.shuv - m.body), 0, m.pitch)
local how = (if (b and b ~= 0 and b ~= "") then J.m_replace(G.howTo(b.id), J.regex("\\.$", ""), "") else (if (J.T(m.roll) or (m.shuv ~= m.body)) then "" else "Ollie"))
if ((how and how ~= 0 and how ~= "") and not J.m_startsWith(how, "Put")) then return sides((J.str(pre) .. J.str((if (pre and pre ~= 0 and pre ~= "") then (J.m_toLowerCase(J.m_charAt(how, 0)) .. J.str(J.m_slice(how, 1))) else how)) .. ", and spin " .. J.str(spin((if (t.stance == "nollie") then -(m.body) else m.body))) .. "."))
end
end
if not (w and w ~= 0 and w ~= "") then return (if J.T(J.len(own.ctx)) then ("Put it on a " .. J.str(own.ctx[0]) .. " slot first.") else "")
end
return (J.str(pre) .. J.str(BUTTON[w.context]) .. J.str((if J.T(w.dir) then (", stick " .. J.str((if (w.context == "grind") then J.either(({[2] = "up and towards the rail", [3] = "towards the rail", [4] = "down and towards the rail", [6] = "down and away from the rail", [7] = "away from the rail", [8] = "up and away from the rail"})[w.dir], DIRS[w.dir]) else DIRS[w.dir]))) else ", stick free")) .. J.str((if (w.context == "special") then "" else (if J.T(w.bank) then ", two quick taps" else ""))) .. ".") end, setPark = function(p) if not (p and p ~= 0 and p ~= "") then return
end
place = (if J.T(p.id) then p.id else "")
stairs = (if J.T(p.stairs) then J.m_slice(p.stairs) else {})
for _, e in J.each((if J.T(p.edges) then p.edges else {})) do local m = J.m_exec(J.regex("(\\d+)[ -]?stair", "i"), (if J.T(e.name) then e.name else ""))
local P = e.pts
if ((not (m and m ~= 0 and m ~= "") or not (P and P ~= 0 and P ~= "")) or (J.len(P) < 2)) then continue
end
local slant = {}
do local i = 0
local _t14 = false
while true do
if _t14 then i = i + 1 end
_t14 = true
if not ((i + 1) < J.len(P)) then break end
do if (math.abs((P[i][1] - P[(i + 1)][1])) > 0.1) then J.m_push(slant, P[i], P[(i + 1)])
end end
end end
if J.T(J.len(slant)) then J.m_push(stairs, {count = J.num(m[1]), a = {[0] = slant[0][0], slant[0][2]}, b = {[0] = J.m_at(slant, -1)[0], J.m_at(slant, -1)[2]}, half = 2.8})
end
end
G.setLetters((if J.T(p.letters) then p.letters else lettersFrom(p))) end, setLetters = function(list) hud.letters = J.m_filter(J.m_map(J.m_split("SKATE", ""), function(letter, i) return {letter = letter, pos = list[i], got = J.m_includes(spots, (J.str(place) .. J.str(letter)))} end), function(l) return l.pos end) end, update = function(s, dt) S = s
now = (now + dt)
landT = (landT + dt)
endT = (endT + dt)
look(dt)
if ((((alive and alive ~= 0 and alive ~= "") and not (air and air ~= 0 and air ~= "")) and not (open and open ~= 0 and open ~= "")) and (S.mode ~= "wall")) then grace = (grace - dt)
if (landT > 0.12) then safe()
end
if (grace <= 0) then bank()
end
end
if (open and open ~= 0 and open ~= "") then refresh()
elseif not (alive and alive ~= 0 and alive ~= "") then hud.live = ""
end
if ((air and air ~= 0 and air ~= "") and (not J.T(quiet(air)) or J.T(air.foot))) then local k = (((J.len(air.tricks) * 100000) + turns(air.body)) + (if J.T(air.vert) then 7 else 0))
if (k ~= liveKey) then liveKey = k
hud.live = N.air(air)
end
elseif not (air and air ~= 0 and air ~= "") then hud.live = (if (open and open ~= 0 and open ~= "") then open.name else "")
liveKey = ""
end
if ((msgT > 0) and ((function() msgT = (msgT - dt); return msgT end)() <= 0)) then hud.message = ""
end
if J.T(G.always) then if not (full and full ~= 0 and full ~= "") then setSpecial(1)
end
hud.special = 1
elseif (not (alive and alive ~= 0 and alive ~= "") and not (full and full ~= 0 and full ~= "")) then hud.special = math.max(0, (hud.special - (dt * 0.004)))
end
if ((dirty and dirty ~= 0 and dirty ~= "") and ((function() saveT = (saveT + dt); return saveT end)() > 2)) then G.save()
end end, fillSpecial = function() setSpecial(1) end, save = function() dirty = false
saveT = 0
local data = {v = 1, slots = slots.changes(), landed = J.join(J.list(landed)), best = bestLine, goals = J.fromEntries(J.m_map(J.m_filter(goals, function(g) return g.progress end), function(g) return {[0] = g.id, ((if J.T(g.done) then -1 else g.progress))} end)), letters = spots}
local _t15, _t15e = pcall(function() local _ = ((if (store and store ~= 0 and store ~= "") then store else globalThis.localStorage)).setItem(KEY, J.stringify(data))
return true end)
if not _t15 then return false end
if _t15 and _t15e ~= nil then return _t15e end end, load = function() local d = nil
local _t16, _t16e = pcall(function() d = J.parse(((if (store and store ~= 0 and store ~= "") then store else globalThis.localStorage)).getItem(KEY)) end)
if not _t16 then  end
if (not (d and d ~= 0 and d ~= "") or (J.typeof(d) ~= "object")) then return false
end
for _, s in J.each((if J.T(J.isArray(d.slots)) then d.slots else {})) do if J.T(J.isArray(s)) then J.m_set(slots, J.unpack(J.join(J.list(s))))
end
end
for _, id in J.each((if J.T(J.isArray(d.landed)) then d.landed else {})) do if J.T(byId[id]) then J.m_add(landed, id)
end
end
if ((J.T(d.best) and (d.best.points > 0)) and J.T(J.isArray(d.best.names))) then bestLine = {points = J.num(d.best.points), names = J.m_map(d.best.names, J.str)}
hud.best = bestLine.points
end
for _, g in J.each(goals) do local p = (if J.T(d.goals) then d.goals[g.id] else d.goals)
if (p == -1) then g.done = true
g.progress = g.goal
elseif ((if (p and p ~= 0 and p ~= "") then p else 0) > 0) then g.progress = math.min(p, g.goal)
end
end
spots = (if J.T(J.isArray(d.letters)) then d.letters else {})
for _, l in J.each(hud.letters) do l.got = J.m_includes(spots, (J.str(place) .. J.str(l.letter)))
end
return true end, resetProgress = function() J.m_clear(landed)
bestLine = {points = 0, names = {}}
hud.score = 0; hud.best = hud.score
for _, g in J.each(goals) do g.done = false
g.progress = 0
end
spots = {}
for _, l in J.each(hud.letters) do l.got = false
end
J.m_clear(memory)
setSpecial(0)
G.save() end}, {slots = function() return slots.all end, best = function() return bestLine end, landedCount = function() return J.size(landed) end, next = function() return J.either(J.m_find(goals, function(g) return (not J.T(g.done)) end), nil) end})
G.load()
G.setPark(park)
return G end
KEY = "skate.rules.1"
GRACE = 0.75
GRACE_MORE = 0.9
BUTTON = {flip = "Flip", grab = "Grab", grind = "Grind", manual = "Grind on flat ground", lip = "Grind at the edge of a ramp", foot = "Grab on the ground", stance = "Grab while nearly standing still", special = "Special"}
isGrab = function(d) return (d.family == "grab") end
return {createRules = createRules}
