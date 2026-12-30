--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/play/index.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_under(v) return math.ceil(v) - 1 end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_lerpTo(o, a, b, t) o[0], o[1], o[2] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t)); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
local function J_set4(o, a, b, c, d) o[0], o[1], o[2], o[3] = a, b, c, d; return o end
local _quat_slerp1 = {[0] = 0, 0, 0, 0}
local function quat_slerp(a, b, t) local d = ((((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) + (a[3] * b[3]))
local s = 1
if (d < 0) then d = -d
s = -1
end
local p = (1 - t)
local q = (t * s)
if (d < 0.9995) then local o = math.acos(d)
local n = math.sin(o)
p = (math.sin(((1 - t) * o)) / n)
q = ((math.sin((t * o)) / n) * s)
end
return quat_norm(J_set4(_quat_slerp1, ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q)), ((a[3] * p) + (b[3] * q)))) end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.sim.main)
local createWorld = _t1.createWorld
local createSim = _t1.createSim
local createCamera = _t1.createCamera
local _t2 = require(script.Parent.Parent.sim.ragdoll)
local createRagdoll = _t2.createRagdoll
local createLooseBoard = _t2.createLooseBoard
local _t3 = require(script.Parent.Parent.anim.main)
local createAnimator = _t3.createAnimator
local _t4 = require(script.Parent.Parent.rules.main)
local createRules = _t4.createRules
local _t5 = require(script.Parent.Parent.core.bus)
local createBus = _t5.createBus
local _t6 = require(script.Parent.Parent.core.rig)
local newPose = _t6.newPose
local COUNT = _t6.COUNT
local _t7 = require(script.Parent.Parent.core.math)
local function copy(a, b) local ap = a.p
local bp = b.p
local aq = a.q
local bq = b.q
for i = 0, J_under(COUNT) do local p = ap[i]
local o = bp[i]
local q = aq[i]
local r = bq[i]
o[0] = p[0]
o[1] = p[1]
o[2] = p[2]
r[0] = q[0]
r[1] = q[1]
r[2] = q[2]
r[3] = q[3]
end
local p = a.board.p
local o = b.board.p
local q = a.board.q
local r = b.board.q
o[0] = p[0]
o[1] = p[1]
o[2] = p[2]
r[0] = q[0]
r[1] = q[1]
r[2] = q[2]
r[3] = q[3] end
local IDLE = {x = 0, y = 0, cx = 0, cy = 0, dir = 0, pressed = {}, released = {}}
local function createPlay(_t8) local park = _t8.park
local _t9 = _t8.store; if _t9 == nil then _t9 = nil end
local store = _t9
local bus = createBus()
local world = createWorld(park.solid, park.edges)
local rules = createRules({bus = bus, park = park, store = store})
local sim = createSim({world = world, spawns = park.spawns, bus = bus, rules = rules, bounds = park.bounds, low = park.low})
local S = sim.state
local cam = createCamera({world = world})
local anim = createAnimator()
local R = createRagdoll({world = world, bus = bus})
local LB = createLooseBoard({world = world, bus = bus})
local pose = newPose()
local seen = newPose()
local before = newPose()
local blinked = false
local falling = false
local early = false
local rest = 0
local wheel = 0
local shut = 0
local lastDt = (1 / 60)
local turned = 0
bus.on("bail", function() local b = (if J_T(S.bail) then S.bail else {vel = S.vel, spin = {[0] = 0, 0, 0}})
falling = true
early = false
rest = 0
R.start(seen, b.vel, b.spin, {prev = before, dt = lastDt, up = b.n, cause = b.cause, knee = b.knee})
LB.from(seen, before, lastDt, b.vel) end)
bus.on("bodyHit", function(h) if (h.v > 2.5) then shut = 0.35
end end)
bus.on("getup", function() if (falling and falling ~= 0 and falling ~= "") then falling = false
anim.from(seen)
end end)
bus.on("respawn", function() falling = false
anim.elsewhere()
if (R.settled == false) then R.settled = true
end
cam.reset(S) end)
bus.on("combo", function(c) if (c.points > 8000) then anim.celebrate()
end end)
local G = {bus = bus, world = world, rules = rules, sim = sim, S = S, cam = cam, anim = anim, R = R, LB = LB, pose = pose, view = nil, wheel = 0, eyes = 0}
G.setPark = function(p) J.assign(world, createWorld(p.solid, p.edges))
sim.setPark(p)
rules.setPark(p)
cam.reset(S) end
G.frame = function(dt, I, scoring) if I == nil then I = IDLE end
if scoring == nil then scoring = true end
local S = S
local sim = sim
local R = R
local LB = LB
local pose = pose
local G = G
local P = I.pressed
if (((S.mode == "bail") and (falling and falling ~= 0 and falling ~= "")) and J_T(P.board)) then early = true
end
if ((((S.mode == "bail") and (falling and falling ~= 0 and falling ~= "")) and (S.modeT > 0.35)) and ((early and early ~= 0 and early ~= "") or J_T(P.ollie))) then sim.getup(R.lying)
sim.m.hurry = early
end
sim.advance(I, cam.yaw, dt)
local n = math.max(1, math.floor((dt * 120) + 0.5))
local h = (dt / n)
if ((S.mode == "bail") and (falling and falling ~= 0 and falling ~= "")) then for i = 0, J_under(n) do LB.step(h, R)
R.step(h)
end
R.pose(pose)
pose.board.p = J_copy(LB.p)
pose.board.q = J_copy(LB.q)
sim.track(R.root)
if J_T(R.settled) then rest = (rest + dt)
if (rest > 0.25) then sim.getup(R.lying)
end
end
else copy(anim.update(S, dt), pose)
if (S.board == "loose") then for i = 0, J_under(n) do LB.step(h)
end
pose.board.p = J_copy(LB.p)
pose.board.q = J_copy(LB.q)
elseif ((S.board == "fly") and J_T(S.blink)) then if (S.boardT < 0.07) then pose.board.p = J_copy(LB.p)
pose.board.q = J_copy(LB.q)
blinked = false
elseif not (blinked and blinked ~= 0 and blinked ~= "") then blinked = true
bus.emit("blink", {from = J_copy(LB.p), to = J_copy(pose.board.p)})
end
elseif (S.board == "fly") then local k = _smooth(0, 0.45, S.boardT)
pose.board.p = v3_add(v3_lerpTo(_s1, LB.p, pose.board.p, k), J_set3(_s2, 0, (0.35 * math.sin((math.pi * k))), 0))
pose.board.q = quat_slerp(LB.q, pose.board.q, k)
end
end
local speed = (if (S.board == "loose") then LB.roll else (if ((((S.mode == "ride") and not J_T(S.slide)) or (S.mode == "manual")) or (S.mode == "wall")) then (S.speed * (if J_T(S.travel) then S.travel else 1)) else nil))
wheel = (if (speed == nil) then _damp(wheel, 0, 0.8, dt) else speed)
turned = math.fmod((turned + (wheel * dt)), 1000)
S.loose = (if ((S.board == "loose") or (S.mode == "bail")) then {roll = LB.roll, scrape = LB.scrape, body = (if (S.mode == "bail") then R.scrape else 0)} else nil)
shut = math.max(0, (shut - dt))
copy(seen, before)
copy(pose, seen)
lastDt = dt
if (scoring and scoring ~= 0 and scoring ~= "") then rules.update(S, dt)
end
G.wheel = turned
G.eyes = (if ((falling and falling ~= 0 and falling ~= "") and ((shut > 0) or (R.stage == "loose"))) then 1 else 0)
G.falling = falling
G.view = cam.update(S, I, dt, pose)
return G end
return G end
return {createPlay = createPlay}
