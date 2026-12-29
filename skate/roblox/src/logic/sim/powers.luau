--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/powers.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
local clamp = _t2.clamp
local damp = _t2.damp
local wrapAngle = _t2.wrapAngle
local dirOf = _t2.dirOf
local yawOf = _t2.yawOf
local mode = _t2.mode
local board = _t2.board
local ahead = _t2.ahead
require(script.Parent.Parent.sim.foot)
require(script.Parent.Parent.sim.edges)
require(script.Parent.Parent.sim.ride)
local _t3 = require(script.Parent.Parent.sim.air)
local takeoff = _t3.takeoff
require(script.Parent.Parent.sim.edges)
require(script.Parent.Parent.sim.air)
require(script.Parent.Parent.sim.ride)
local _t4 = require(script.Parent.Parent.sim.foot)
local clear = _t4.clear
local _t5 = require(script.Parent.Parent.sim.tune)
local TUNE = _t5.TUNE
local tuned, flying, land
tuned = function(p) if ((not J.T(p.high) and not J.T(p.moon)) and not J.T(p.fast)) then return TUNE
end
local k = ((if J.T(p.high) then 3 else 1) * (if J.T(p.moon) then 2 else 1))
local q = TUNE.pop
return J.assign({}, TUNE, J.all({g = (if J.T(p.moon) then (TUNE.g * 0.32) else TUNE.g), pop = J.assign({}, q, {low = (q.low * k), high = (q.high * k), vertLow = (q.vertLow * (if J.T(p.high) then 2.4 else 1)), vertHigh = (q.vertHigh * (if J.T(p.high) then 2.4 else 1))}), ride = (if J.T(p.fast) then J.assign({}, TUNE.ride, {cruise = 11, pushGain = {[0] = 4.8, 0.3, 3.4}}) else TUNE.ride)}, {"g", "ride"})) end
flying = function(m, I, dt) local S = m.S
if (((S.mode ~= "ride") or J.T(m.fly)) or (S.board ~= "feet")) then m.yaw = yawOf(ahead(m))
clear(m)
S.walk = nil
S.climb = nil
mode(m, "ride")
board(m, "feet")
m.air = false
m.wv = {[0] = m.vel[0], 0, m.vel[2]}
m.vy = 0
m.lean = 0
end
if not J.T(m.floats) then m.floats = true
m.yaw = yawOf(ahead(m))
m.wv = {[0] = S.vel[0], 0, S.vel[2]}
m.vy = 0
m.lean = 0
end
local big = math.min(1, J.hypot(I.x, I.y))
local go = (if (big > 0.12) then (m.cam - math.atan2(I.x, I.y)) else nil)
local d = (if (go == nil) then {[0] = 0, 0, 0} else dirOf(go))
local top = ((if J.T(I.special) then 32 else 13) * big)
for _, i in J.each({[0] = 0, 2}) do m.wv[i] = damp(m.wv[i], (d[i] * top), 3.2, dt)
end
m.vy = damp(m.vy, (((if J.T(I.ollie) then 1 else 0) - (if J.T(I.grind) then 1 else 0)) * (if J.T(I.special) then 16 else 7.5)), 5, dt)
local turn = (if (go == nil) then 0 else wrapAngle((go - m.yaw)))
m.yaw = (m.yaw + clamp(((turn * 5) * dt), (-5 * dt), (5 * dt)))
m.lean = damp(m.lean, clamp(turn, -0.45, 0.45), 6, dt)
local b = (if J.T(m.bounds) then m.bounds else {[0] = -10000, -10000, 10000, 10000})
m.p = {[0] = clamp((m.p[0] + (m.wv[0] * dt)), b[0], b[2]), clamp((m.p[1] + (m.vy * dt)), (m.floor + 0.3), (m.floor + 90)), (clamp((m.p[2] + (m.wv[2] * dt)), b[1], b[3]))}
m.vel = {[0] = m.wv[0], m.vy, m.wv[2]}
m.n = J.join(J.list(UP))
m.dir = dirOf(m.yaw)
m.v = v3.dot(m.wv, m.dir)
m.q = quat.y(m.yaw)
m.load = 1
m.loadNow = 1
m.jumped = true
J.assign(S, J.all({vel = J.join(J.list(m.vel)), speed = J.hypot(m.wv[0], m.wv[2]), travel = 1, lean = m.lean, crouch = damp(S.crouch, (0.25 + (0.3 * math.min(1, big))), 5, dt), ground = {n = J.join(J.list(UP)), mat = "air", slope = 0, vert = false, wall = false}}, {"lean", "crouch"})) end
land = function(m) m.floats = false
m.S.ground = nil
m.vel = {[0] = m.wv[0], m.vy, m.wv[2]}
takeoff(m, {quiet = true}) end
local NO_POWERS = {never = false, fly = false, high = false, moon = false, fast = false}
local helped = function(p, level) return (if J.T(p.never) then J.assign({}, TUNE.assist.easy, {yaw = 9, tilt = 9, impact = 1000000, caught = 0, hurry = 4, crash = 1000000, grow = 0.12, noise = 0.1, dropMax = 1000000, softFall = true}) else TUNE.assist[level]) end
return {NO_POWERS = NO_POWERS, tuned = tuned, helped = helped, flying = flying, land = land}
