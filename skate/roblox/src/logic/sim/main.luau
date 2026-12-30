--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/index.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_under(v) return math.ceil(v) - 1 end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local _k1 = {[0] = 0.3, 1, 1.6}
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local _t1 = require(script.Parent.Parent.sim.mover)
local createMover = _t1.createMover
local publish = _t1.publish
require(script.Parent.Parent.sim.foot)
require(script.Parent.Parent.sim.edges)
require(script.Parent.Parent.sim.air)
local _t2 = require(script.Parent.Parent.sim.ride)
local ride = _t2.ride
require(script.Parent.Parent.sim.foot)
require(script.Parent.Parent.sim.edges)
require(script.Parent.Parent.sim.ride)
local _t3 = require(script.Parent.Parent.sim.air)
local air = _t3.air
require(script.Parent.Parent.sim.foot)
require(script.Parent.Parent.sim.air)
require(script.Parent.Parent.sim.ride)
local _t4 = require(script.Parent.Parent.sim.edges)
local grind = _t4.grind
local lip = _t4.lip
local wall = _t4.wall
require(script.Parent.Parent.sim.edges)
require(script.Parent.Parent.sim.air)
require(script.Parent.Parent.sim.ride)
local _t5 = require(script.Parent.Parent.sim.foot)
local bail = _t5.bail
local bailStep = _t5.bailStep
local getup = _t5.getup
local getupStep = _t5.getupStep
local walk = _t5.walk
local boardButton = _t5.boardButton
local respawn = _t5.respawn
local put = _t5.put
local _t6 = require(script.Parent.Parent.sim.tune)
local TUNE = _t6.TUNE
local _t7 = require(script.Parent.Parent.sim.powers)
local NO_POWERS = _t7.NO_POWERS
local tuned = _t7.tuned
local helped = _t7.helped
local flying = _t7.flying
local land = _t7.land
local _t8 = require(script.Parent.Parent.sim.world)
local _t9 = require(script.Parent.Parent.sim.camera)
local NAMES = {[0] = "ollie", "flip", "grab", "grind", "board", "stanceKey", "special", "camera", "pause", "respawn"}
local NONE = {}
local function wedged(m, J_, dt) local S = m.S
local w = m.wedge
local a = S.pos
local x = (a[0] - w.p[0])
local y = (a[1] - w.p[1])
local z = (a[2] - w.p[2])
local foot = (S.mode == "walk")
if ((((x * x) + (y * y)) + (z * z)) > 0.36) then w.p[0] = a[0]
w.p[1] = a[1]
w.p[2] = a[2]
w.t = 0
w.n = 0
for i = 0, 7 do w.d[i] = 0
end
return false
end
if J_T((if foot then (if J_T(S.climb) then S.climb else (J_hypot2(J_.x, J_.y) < 0.35)) else J_either(J_either(((S.mode ~= "ride") or m.fly), J_.ollie), (J_hypot2(J_.x, J_.y) < 0.35)))) then return false
end
local i = math.fmod(math.floor((math.fmod((math.fmod(((m.cam - math.atan2(J_.x, J_.y)) / (2 * math.pi)), 1) + 1), 1) * 8)), 8)
if not J_T(w.d[i]) then w.d[i] = 1
w.n = w.n + 1
end
if ((foot or (J_.y > 0.3)) or (w.n > 2)) then w.t = (w.t + dt)
end
if not ((w.t > 5) and ((not foot and (J_.y > 0.3)) or (w.n > 3))) then return false
end
w.t = 0
m.safe = J.m_filter(m.safe, function(q) return (J_hypot3((q.p[0] - a[0]), (q.p[1] - a[1]), (q.p[2] - a[2])) > 2.5) end)
return true end
local function createSim(_t10) local world = _t10.world
local _t11 = _t10.spawns; if _t11 == nil then _t11 = {} end
local spawns = _t11
local bus = _t10.bus
local rules = _t10.rules
local bounds = _t10.bounds
local _t12 = _t10.joint; if _t12 == nil then _t12 = 3 end
local joint = _t12
local _t13 = _t10.low; if _t13 == nil then _t13 = (world.bounds[1] - 4) end
local low = _t13
local m = createMover({world = world, bus = bus, rules = rules, spawns = spawns, bounds = bounds, joint = joint})
local S = m.S
local J_ = {x = 0, y = 0, dir = 0, pressed = {}, released = {}}
local function step(I, camYaw, dt, p, r) if camYaw == nil then camYaw = 0 end
if dt == nil then dt = (1 / 120) end
if p == nil then p = (if J_T(I.pressed) then I.pressed else NONE) end
if r == nil then r = (if J_T(I.released) then I.released else NONE) end
local J_ = J_
local NAMES = NAMES
local m = m
local S = S
local rules = rules
J_.x = _clamp(J_either(J.num(I.x), 0), -1, 1)
J_.y = _clamp(J_either(J.num(I.y), 0), -1, 1)
J_.dir = (if J_T(I.dir) then I.dir else 0)
J_.taps = (if J_T(I.taps) then I.taps else 0)
for _, n in J_each(NAMES) do J_[n] = (not not J_T(I[n]))
J_.pressed[n] = (not not J_T(p[n]))
J_.released[n] = (not not J_T(r[n]))
end
m.cam = camYaw
S.time = (S.time + dt)
S.modeT = (S.modeT + dt)
S.boardT = (S.boardT + dt)
S.popT = (S.popT + dt)
S.land.t = (S.land.t + dt)
m.noLock = (m.noLock - dt)
if (J_T(m.want) and ((function() m.want.t = (m.want.t - dt); return m.want.t end)() < 0)) then m.want = nil
end
if (((rules and rules ~= 0 and rules ~= "") and J_T(rules.hud)) and (rules.hud.special ~= nil)) then S.special = J_either(J.num(rules.hud.special), 0)
end
if J_T(J_.pressed.grind) then local k = m.taps.grind
local n = (if ((k and k ~= 0 and k ~= "") and ((S.time - k.t) < TUNE.trick.twoTap)) then (math.fmod(k.n, 2) + 1) else 1)
m.taps.grind = {t = S.time, n = n}
end
if (J_T(J_.pressed.stanceKey) and (S.mode ~= "bail")) then S.pop = -(S.pop)
m.bus.emit("switchPop", {pop = S.pop})
end
if J_T(J_.pressed.respawn) then respawn(m)
return S
end
if (J_T(m.boss) and (J_T(m.boss.fly) or J_T(m.floats))) then if J_T(m.boss.fly) then flying(m, J_, dt)
publish(m, dt)
S.plan = nil
return S
end
land(m)
end
if J_T(J_.pressed.board) then boardButton(m, J_)
end
local _t14 = S.mode
if _t14 == "bail" then bailStep(m, J_, dt)
elseif _t14 == "getup" then getupStep(m, J_, dt)
elseif _t14 == "walk" then walk(m, J_, dt)
elseif _t14 == "grind" then grind(m, J_, dt)
elseif _t14 == "lip" or _t14 == "plant" then lip(m, J_, dt)
elseif _t14 == "wall" then wall(m, J_, dt)
else if J_T(m.fly) then air(m, J_, dt)
else ride(m, J_, dt)
end
end
publish(m, dt)
if J_T(wedged(m, J_, dt)) then respawn(m)
end
S.plan = (if (J_T(m.fly) and J_T(m.fly.plan)) then m.fly.plan else nil)
local a = S.pos
local b = bounds
if not ((((math.abs(a[0]) + math.abs(a[1])) + math.abs(a[2])) + math.abs(S.rot[3])) < 1000000) then J.log("[sim] lost the skater in", S.mode)
m.safe = {}
respawn(m)
elseif ((a[1] < low) or ((b and b ~= 0 and b ~= "") and ((((a[0] < (b[0] - 1)) or (a[2] < (b[1] - 1))) or (a[0] > (b[2] + 1))) or (a[2] > (b[3] + 1))))) then respawn(m)
end
return S end
local function advance(I, camYaw, frame) local NONE = NONE
local t = _clamp(frame, 0, 0.1)
local n = math.max(1, math.floor((t * 120) + 0.5))
if (t <= 0) then return S
end
step(I, camYaw, (t / n))
for i = 1, J_under(n) do step(I, camYaw, (t / n), NONE, NONE)
end
return S end
local sim = {state = S, step = step, advance = advance, m = m, respawn = function(i) return respawn(m, i) end, place = function(pos, yaw) if yaw == nil then yaw = 0 end
return put(m, {pos = J_copy(pos), yaw = yaw}) end, beside = function(pos, dx, dz) local world = world
local l = J_either(J_hypot2(dx, dz), 1)
local d = {[0] = (dx / l), 0, (dz / l)}
for _, h in J_next, _k1, -1 do if J_T(world.ray({[0] = pos[0], (pos[1] + h), pos[2]}, d, (l + 0.6))) then return false
end
end
local function lie(x, z) local hit = world.ray({[0] = x, (pos[1] + 0.6), z}, {[0] = 0, -1, 0}, 1)
return ((not not (hit and hit ~= 0 and hit ~= "")) and (math.abs((hit.t - 0.6)) < 0.25)) end
for _, k in J_next, {[0] = {[0] = 0, 0}, {[0] = 0.4, 0}, {[0] = -0.4, 0}, {[0] = 0, 0.4}, {[0] = 0, -0.4}}, -1 do if not J_T(lie(((pos[0] + dx) + k[0]), ((pos[2] + dz) + k[1]))) then return false
end
end
return true end, setPark = function(p) local m = m
spawns = p.spawns; m.spawns = spawns
bounds = p.bounds; m.bounds = bounds
low = (if p.low ~= nil then p.low else (world.bounds[1] - 4))
m.floor = (low + 4)
m.safe = {}
respawn(m, 0) end, set = function(_t15) if _t15 == nil then _t15 = {} end
local stance = _t15.stance
local assists = _t15.assists
local m = m
if (stance and stance ~= 0 and stance ~= "") then S.stance = stance
end
if ((assists and assists ~= 0 and assists ~= "") and J_T(TUNE.assist[assists])) then m.level = assists
m.A = (if J_T(m.boss) then helped(m.boss, assists) else TUNE.assist[assists])
end end, power = function(p) local m = m
local on = J.assign({}, NO_POWERS, (if J_T(m.boss) then m.boss else {}), p)
local any = J.m_some(J.vals(on), J.T)
m.boss = (if (any or J_T(m.floats)) then on else nil)
m.T = tuned(on)
m.A = helped(on, m.level)
m.floor = (low + 4) end, bail = function(cause) return bail(m, (if (cause and cause ~= 0 and cause ~= "") then cause else "asked")) end, track = function(pos) if (S.mode ~= "bail") then return
end
m.tracked = S.time
m.p = {[0] = pos[0], pos[1], pos[2]}
publish(m, 0, true) end, getup = function(lying) return getup(m, lying) end}
if (J_T(J_len(spawns)) or J_T(world.triangles)) then respawn(m, 0)
end
return sim end
return {createWorld = _t8.createWorld, createCamera = _t9.createCamera, TUNE = TUNE, createSim = createSim}
