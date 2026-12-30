--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/powers.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local _k1 = {[0] = 0, 2}
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function _wrapAngle(a) a = math.fmod((a + 3.141592653589793), 6.283185307179586)
return (if (a < 0) then (a + 3.141592653589793) else (a - 3.141592653589793)) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function quat_y(r) return {[0] = 0, math.sin((r / 2)), 0, (math.cos((r / 2)))} end
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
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
local NO_POWERS = {never = false, fly = false, high = false, moon = false, fast = false}
local function helped(p, level) return (if J_T(p.never) then J.assign({}, TUNE.assist.easy, {yaw = 9, tilt = 9, impact = 1000000, caught = 0, hurry = 4, crash = 1000000, grow = 0.12, noise = 0.1, dropMax = 1000000, softFall = true}) else TUNE.assist[level]) end
local function tuned(p) if ((not J_T(p.high) and not J_T(p.moon)) and not J_T(p.fast)) then return TUNE
end
local k = ((if J_T(p.high) then 3 else 1) * (if J_T(p.moon) then 2 else 1))
local q = TUNE.pop
return J.assign({}, TUNE, J.all({g = (if J_T(p.moon) then (TUNE.g * 0.32) else TUNE.g), pop = J.assign({}, q, {low = (q.low * k), high = (q.high * k), vertLow = (q.vertLow * (if J_T(p.high) then 2.4 else 1)), vertHigh = (q.vertHigh * (if J_T(p.high) then 2.4 else 1))}), ride = (if J_T(p.fast) then J.assign({}, TUNE.ride, {cruise = 11, pushGain = {[0] = 4.8, 0.3, 3.4}}) else TUNE.ride)}, {"g", "ride"})) end
local function flying(m, I, dt) local S = m.S
if (((S.mode ~= "ride") or J_T(m.fly)) or (S.board ~= "feet")) then m.yaw = yawOf(ahead(m))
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
if not J_T(m.floats) then m.floats = true
m.yaw = yawOf(ahead(m))
m.wv = {[0] = S.vel[0], 0, S.vel[2]}
m.vy = 0
m.lean = 0
end
local big = math.min(1, J_hypot2(I.x, I.y))
local go = (if (big > 0.12) then (m.cam - math.atan2(I.x, I.y)) else nil)
local d = (if (go == nil) then {[0] = 0, 0, 0} else dirOf(go))
local top = ((if J_T(I.special) then 32 else 13) * big)
for _, i in J_next, _k1, -1 do m.wv[i] = _damp(m.wv[i], (d[i] * top), 3.2, dt)
end
m.vy = _damp(m.vy, (((if J_T(I.ollie) then 1 else 0) - (if J_T(I.grind) then 1 else 0)) * (if J_T(I.special) then 16 else 7.5)), 5, dt)
local turn = (if (go == nil) then 0 else _wrapAngle((go - m.yaw)))
m.yaw = (m.yaw + _clamp(((turn * 5) * dt), (-5 * dt), (5 * dt)))
m.lean = _damp(m.lean, _clamp(turn, -0.45, 0.45), 6, dt)
local b = (if J_T(m.bounds) then m.bounds else {[0] = -10000, -10000, 10000, 10000})
m.p = {[0] = _clamp((m.p[0] + (m.wv[0] * dt)), b[0], b[2]), _clamp((m.p[1] + (m.vy * dt)), (m.floor + 0.3), (m.floor + 90)), (_clamp((m.p[2] + (m.wv[2] * dt)), b[1], b[3]))}
m.vel = {[0] = m.wv[0], m.vy, m.wv[2]}
m.n = J_copy(UP)
m.dir = dirOf(m.yaw)
m.v = v3_dot(m.wv, m.dir)
m.q = quat_y(m.yaw)
m.load = 1
m.loadNow = 1
m.jumped = true
J.assign(S, J.all({vel = J_copy(m.vel), speed = J_hypot2(m.wv[0], m.wv[2]), travel = 1, lean = m.lean, crouch = _damp(S.crouch, (0.25 + (0.3 * math.min(1, big))), 5, dt), ground = {n = J_copy(UP), mat = "air", slope = 0, vert = false, wall = false}}, {"lean", "crouch"})) end
local function land(m) m.floats = false
m.S.ground = nil
m.vel = {[0] = m.wv[0], m.vy, m.wv[2]}
takeoff(m, {quiet = true}) end
return {NO_POWERS = NO_POWERS, tuned = tuned, helped = helped, flying = flying, land = land}
