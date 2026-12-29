--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/index.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.sim.mover)
local createMover = _t1.createMover
local publish = _t1.publish
local clamp = _t1.clamp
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
local createSim, NAMES, NONE
createSim = function(_t10) local world = _t10.world
local _t11 = _t10.spawns; if _t11 == nil then _t11 = {} end
local spawns = _t11
local bus = _t10.bus
local rules = _t10.rules
local bounds = _t10.bounds
local _t12 = _t10.joint; if _t12 == nil then _t12 = 3 end
local joint = _t12
local _t13 = _t10.low; if _t13 == nil then _t13 = (world.bounds[1] - 4) end
local low = _t13
local step, advance, m, S, J_, sim
step = function(I, camYaw, dt) if camYaw == nil then camYaw = 0 end
if dt == nil then dt = (1 / 120) end
J_.x = clamp(J.either(J.num(I.x), 0), -1, 1)
J_.y = clamp(J.either(J.num(I.y), 0), -1, 1)
J_.dir = (if J.T(I.dir) then I.dir else 0)
J_.taps = (if J.T(I.taps) then I.taps else 0)
local p = (if J.T(I.pressed) then I.pressed else NONE)
local r = (if J.T(I.released) then I.released else NONE)
for _, n in J.each(NAMES) do J_[n] = (not not J.T(I[n]))
J_.pressed[n] = (not not J.T(p[n]))
J_.released[n] = (not not J.T(r[n]))
end
m.cam = camYaw
S.time = (S.time + dt)
S.modeT = (S.modeT + dt)
S.boardT = (S.boardT + dt)
S.popT = (S.popT + dt)
S.land.t = (S.land.t + dt)
m.noLock = (m.noLock - dt)
if (J.T(m.want) and ((function() m.want.t = (m.want.t - dt); return m.want.t end)() < 0)) then m.want = nil
end
if (((rules and rules ~= 0 and rules ~= "") and J.T(rules.hud)) and (rules.hud.special ~= nil)) then S.special = J.either(J.num(rules.hud.special), 0)
end
if J.T(J_.pressed.grind) then local k = m.taps.grind
local n = (if ((k and k ~= 0 and k ~= "") and ((S.time - k.t) < TUNE.trick.twoTap)) then (math.fmod(k.n, 2) + 1) else 1)
m.taps.grind = {t = S.time, n = n}
end
if (J.T(J_.pressed.stanceKey) and (S.mode ~= "bail")) then S.pop = -(S.pop)
m.bus.emit("switchPop", {pop = S.pop})
end
if J.T(J_.pressed.respawn) then respawn(m)
return S
end
if (J.T(m.boss) and (J.T(m.boss.fly) or J.T(m.floats))) then if J.T(m.boss.fly) then flying(m, J_, dt)
publish(m, dt)
S.plan = nil
return S
end
land(m)
end
if J.T(J_.pressed.board) then boardButton(m, J_)
end
local _t14 = S.mode
if _t14 == "bail" then bailStep(m, J_, dt)
elseif _t14 == "getup" then getupStep(m, J_, dt)
elseif _t14 == "walk" then walk(m, J_, dt)
elseif _t14 == "grind" then grind(m, J_, dt)
elseif _t14 == "lip" or _t14 == "plant" then lip(m, J_, dt)
elseif _t14 == "wall" then wall(m, J_, dt)
else if J.T(m.fly) then air(m, J_, dt)
else ride(m, J_, dt)
end
end
publish(m, dt)
S.plan = (if (J.T(m.fly) and J.T(m.fly.plan)) then m.fly.plan else nil)
local a = S.pos
local b = bounds
if not ((((math.abs(a[0]) + math.abs(a[1])) + math.abs(a[2])) + math.abs(S.rot[3])) < 1000000) then J.log("[sim] lost the skater in", S.mode)
m.safe = {}
respawn(m)
elseif ((a[1] < low) or ((b and b ~= 0 and b ~= "") and ((((a[0] < (b[0] - 1)) or (a[2] < (b[1] - 1))) or (a[0] > (b[2] + 1))) or (a[2] > (b[3] + 1))))) then respawn(m)
end
return S end
advance = function(I, camYaw, frame) local t = clamp(frame, 0, 0.1)
local n = math.max(1, math.floor((t * 120) + 0.5))
if (t <= 0) then return S
end
step(I, camYaw, (t / n))
local rest = J.assign({}, I, J.all({pressed = NONE, released = NONE}, {"pressed", "released"}))
for i = 1, J.under(n) do step(rest, camYaw, (t / n))
end
return S end
m = createMover({world = world, bus = bus, rules = rules, spawns = spawns, bounds = bounds, joint = joint})
S = m.S
J_ = {x = 0, y = 0, dir = 0, pressed = {}, released = {}}
sim = {state = S, step = step, advance = advance, m = m, respawn = function(i) return respawn(m, i) end, place = function(pos, yaw) if yaw == nil then yaw = 0 end
return put(m, {pos = J.join(J.list(pos)), yaw = yaw}) end, setPark = function(p) spawns = p.spawns; m.spawns = spawns
bounds = p.bounds; m.bounds = bounds
low = (if p.low ~= nil then p.low else (world.bounds[1] - 4))
m.floor = (low + 4)
m.safe = {}
respawn(m, 0) end, set = function(_t15) if _t15 == nil then _t15 = {} end
local stance = _t15.stance
local assists = _t15.assists
if (stance and stance ~= 0 and stance ~= "") then S.stance = stance
end
if ((assists and assists ~= 0 and assists ~= "") and J.T(TUNE.assist[assists])) then m.level = assists
m.A = (if J.T(m.boss) then helped(m.boss, assists) else TUNE.assist[assists])
end end, power = function(p) local on = J.assign({}, NO_POWERS, (if J.T(m.boss) then m.boss else {}), p)
local any = J.m_some(J.vals(on), J.T)
m.boss = (if ((any and any ~= 0 and any ~= "") or J.T(m.floats)) then on else nil)
m.T = tuned(on)
m.A = helped(on, m.level)
m.floor = (low + 4) end, bail = function(cause) return bail(m, (if (cause and cause ~= 0 and cause ~= "") then cause else "asked")) end, track = function(pos) if (S.mode ~= "bail") then return
end
m.tracked = S.time
m.p = {[0] = pos[0], pos[1], pos[2]}
publish(m, 0, true) end, getup = function(lying) return getup(m, lying) end}
if (J.T(J.len(spawns)) or J.T(world.triangles)) then respawn(m, 0)
end
return sim end
NAMES = {[0] = "ollie", "flip", "grab", "grind", "board", "stanceKey", "special", "camera", "pause", "respawn"}
NONE = {}
return {createWorld = _t8.createWorld, createCamera = _t9.createCamera, TUNE = TUNE, createSim = createSim}
