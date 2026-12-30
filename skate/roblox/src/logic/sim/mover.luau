--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/mover.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local _quat_fromVecTo1 = {[0] = 0, 0, 0, 0}
local function quat_fromVecTo(o, v) local a = v3_len(v)
if (a < 1e-9) then o[0], o[1], o[2], o[3] = 0, 0, 0, 1; return o else return quat_axisTo(o, J_set3(_quat_fromVecTo1, (v[0] / a), (v[1] / a), (v[2] / a)), a) end end
local function J_under(v) return math.ceil(v) - 1 end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local _k1 = {[0] = 0, 0, 1}
local _k2 = {[0] = 1, 0, 0}
local function _wrapAngle(a) a = math.fmod((a + 3.141592653589793), 6.283185307179586)
return (if (a < 0) then (a + 3.141592653589793) else (a - 3.141592653589793)) end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function v3_flat(a, n) local d = v3_dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end
local function v3_cross(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function v3_lerpTo(o, a, b, t) o[0], o[1], o[2] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t)); return o end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function quat_toVec(q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then return {[0] = 0, 0, 0}
end
local a = ((2 * math.atan2(s, q[3])) / s)
return {[0] = (q[0] * a), (q[1] * a), (q[2] * a)} end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local clamp = _t1.clamp
local damp = _t1.damp
local wrapAngle = _t1.wrapAngle
local TAU = _t1.TAU
local PI = _t1.PI
local _t2 = require(script.Parent.Parent.sim.tune)
local TUNE = _t2.TUNE
local UP = {[0] = 0, 1, 0}
local function deg(r) return ((r * 180) / 3.141592653589793) end
local function rad(d) return ((d * 3.141592653589793) / 180) end
local function yawOf(d) return math.atan2(d[0], d[2]) end
local function dirOf(y) return {[0] = math.sin(y), 0, (math.cos(y))} end
local function hermite(a, va, b, vb, s, T) local s2 = (s * s)
local s3 = (s2 * s)
local h0 = (((2 * s3) - (3 * s2)) + 1)
local h1 = (((s3 - (2 * s2)) + s) * T)
local h2 = ((3 * s2) - (2 * s3))
local h3 = ((s3 - s2) * T)
return {[0] = ((((a[0] * h0) + (va[0] * h1)) + (b[0] * h2)) + (vb[0] * h3)), ((((a[1] * h0) + (va[1] * h1)) + (b[1] * h2)) + (vb[1] * h3)), ((((a[2] * h0) + (va[2] * h1)) + (b[2] * h2)) + (vb[2] * h3))} end
local function hermiteV(a, va, b, vb, s, T) local s2 = (s * s)
local h0 = (((6 * s2) - (6 * s)) / T)
local h1 = (((3 * s2) - (4 * s)) + 1)
local h3 = ((3 * s2) - (2 * s))
return {[0] = ((((a[0] - b[0]) * h0) + (va[0] * h1)) + (vb[0] * h3)), ((((a[1] - b[1]) * h0) + (va[1] * h1)) + (vb[1] * h3)), ((((a[2] - b[2]) * h0) + (va[2] * h1)) + (vb[2] * h3))} end
local function shownTurn(m) return (if (((math.abs(m.dr[0]) + math.abs(m.dr[1])) + math.abs(m.dr[2])) > 0.000001) then quat_mul(quat_fromVecTo(_s1, m.dr), m.q) else m.q) end
local function settle(x, v, w, e, dt) for i = 0, 2 do local j = (v[i] + (w * x[i]))
x[i] = ((x[i] + (j * dt)) * e)
v[i] = ((v[i] - ((w * j) * dt)) * e)
end end
local function ahead(m) return quat_rot(m.q, _k1) end
local function left(m) return quat_rot(m.q, _k2) end
local function bodySign(S) return (-((if (S.stance == "goofy") then -1 else 1)) * (if (S.pop > 0) then -1 else 1)) end
local SPARE = {flip = {id = "kickflip", name = "Kickflip", family = "flip", move = {roll = 1, shuv = 0, body = 0, pitch = 0, late = false, foot = "front"}}, grab = {id = "indy", name = "Indy", family = "grab", move = {hand = "back", edge = "toe", where = 0, through = "none", body = 0}}, grind = {id = "50-50", name = "50-50", family = "grind", move = {contact = "both-trucks", angle = 0, pitch = 0, tilt = 0}}, manual = {id = "manual", name = "Manual", family = "manual", move = {holds = true}}, lip = {id = "rock", name = "Rock to Fakie", family = "lip", move = {holds = true}}, foot = {id = "boneless", name = "Boneless", family = "footplant", move = {holds = false}}, stance = {id = "casper", name = "Casper", family = "freestyle", move = {holds = true}}}
local function near(a, b) return _wrapAngle((a - b)) end
local function turnAbout(v, n, r) local c = math.cos(r)
local s = math.sin(r)
local k = ((((n[0] * v[0]) + (n[1] * v[1])) + (n[2] * v[2])) * (1 - c))
return {[0] = (((v[0] * c) + (((n[1] * v[2]) - (n[2] * v[1])) * s)) + (n[0] * k)), (((v[1] * c) + (((n[2] * v[0]) - (n[0] * v[2])) * s)) + (n[1] * k)), (((v[2] * c) + (((n[0] * v[1]) - (n[1] * v[0])) * s)) + (n[2] * k))} end
local function angleAbout(a, b, n) local x = v3_flat(a, n)
local y = v3_flat(b, n)
local c = v3_cross(x, y)
return math.atan2(v3_dot(c, n), v3_dot(x, y)) end
local function bend(a, b, t, via) if via == nil then via = UP end
local d = v3_dot(a, b)
if (d > 0.9995) then return v3_norm(v3_lerpTo(_s1, a, b, t))
end
if (d < -0.97) then local m = v3_norm(v3_flatTo(_s1, via, a))
return (if (t < 0.5) then bend(a, m, (t * 2)) else bend(m, b, ((t * 2) - 1)))
end
local o = math.acos(_clamp(d, -1, 1))
local s = math.sin(o)
local p = (math.sin(((1 - t) * o)) / s)
local q = (math.sin((t * o)) / s)
return v3_norm(J_set3(_s1, ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q)))) end
local function newState() return {time = 0, mode = "ride", modeT = 0, pos = {[0] = 0, 0, 0}, rot = {[0] = 0, 0, 0, 1}, vel = {[0] = 0, 0, 0}, spin = 0, speed = 0, stance = "regular", travel = 1, pop = -1, ground = nil, crouch = 0, lean = 0, brake = 0, tuck = 0, push = nil, load = 1, land = {t = 9, v = 0, quality = "clean"}, popT = 9, air = nil, trick = nil, grind = nil, balance = 0, balanceV = 0, hold = nil, walk = nil, board = "feet", boardT = 9, blink = false, bail = nil, special = 0, slip = 0, slide = 0, pump = 0, lip = nil, drop = nil, revert = nil, wall = nil, climb = nil, footT = 0, plan = nil} end
local function createMover(_t3) local world = _t3.world
local bus = _t3.bus
local rules = _t3.rules
local _t4 = _t3.spawns; if _t4 == nil then _t4 = {} end
local spawns = _t4
local bounds = _t3.bounds
local _t5 = _t3.joint; if _t5 == nil then _t5 = 3 end
local joint = _t5
local S = newState()
local m = {W = world, bus = (if (bus and bus ~= 0 and bus ~= "") then bus else {emit = function()  end}), rules = rules, spawns = spawns, bounds = bounds, S = S, T = TUNE, A = TUNE.assist.easy, level = "easy", joint = joint, boss = nil, floor = 0, floats = false, p = {[0] = 0, 0, 0}, vel = {[0] = 0, 0, 0}, q = {[0] = 0, 0, 0, 1}, n = {[0] = 0, 1, 0}, dir = {[0] = 0, 0, 1}, v = 0, slip = 0, slipTo = 0, turn = 0, dp = {[0] = 0, 0, 0}, dpv = {[0] = 0, 0, 0}, dr = {[0] = 0, 0, 0}, drv = {[0] = 0, 0, 0}, soft = 15, load = 1, bendRate = 0, charge = 0, lipPop = nil, want = nil, safe = {}, wedge = {p = {[0] = 0, 0, 0}, t = 0, n = 0, d = {[0] = 0, 0, 0, 0, 0, 0, 0, 0}}, seed = 7, taps = {}, clock = 0, rough = 0, noLock = 0, cam = 0, loadNow = 1, legT = -9, curveT = -9, pushing = 0, mat = "concrete", sway = 0}
m.rnd = function() m.seed = math.fmod(J.imul(m.seed, 48271), 2147483647)
return (J.band(m.seed, 2147483647) / 2147483647) end
return m end
local function mode(m, name) local S = m.S
if (S.mode == name) then return
end
S.mode = name
S.modeT = 0 end
local function board(m, where) local S = m.S
if (S.board == where) then return
end
S.board = where
S.boardT = 0 end
local function shift(m, p, q, vel, soft) if soft == nil then soft = 15 end
local now = shownTurn(m)
for i = 0, 2 do m.dp[i] = (m.dp[i] + (m.p[i] - p[i]))
if (vel and vel ~= 0 and vel ~= "") then m.dpv[i] = (m.dpv[i] + (m.vel[i] - vel[i]))
end
end
m.dr = quat_toVec(quat_mulTo(_s1, now, quat_invTo(_s2, q)))
m.drv = {[0] = 0, 0, 0}
m.p = p
m.q = q
m.soft = soft end
local function publish(m, dt, hard) local S = m.S
local w = m.soft
if (hard and hard ~= 0 and hard ~= "") then m.dp = {[0] = 0, 0, 0}
m.dpv = {[0] = 0, 0, 0}
m.dr = {[0] = 0, 0, 0}
m.drv = {[0] = 0, 0, 0}
end
local e = math.exp((-w * dt))
settle(m.dp, m.dpv, w, e, dt)
settle(m.dr, m.drv, w, e, dt)
S.pos = {[0] = (m.p[0] + m.dp[0]), (m.p[1] + m.dp[1]), (m.p[2] + m.dp[2])}
S.rot = quat_norm(shownTurn(m)) end
local function pick(m, context, dir, taps, more) if taps == nil then taps = 1 end
if more == nil then more = {} end
local def = nil
if (J_T(m.rules) and J_T(m.rules.pick)) then local _t6, _t6e = pcall(function() def = m.rules.pick(J.assign({}, {context = context, dir = dir, taps = taps, S = m.S}, more)) end)
if not _t6 then local e = _t6e if not J_T(m.told) then m.told = true
J.log("[sim] pick", e)
end end
return (if (def and def ~= 0 and def ~= "") then def else nil)
end
return (if J_T(SPARE[context]) then J.assign({}, SPARE[context]) else nil) end
local function balance(m, stick, dt, t, hard) if hard == nil then hard = 1 end
local S = m.S
local B = m.T.balance
local A = m.A
local g = math.min(1, (t / B.still))
S.balanceV = (S.balanceV + ((((((((B.grow * A.grow) * g) * S.balance) * (1 + (B.growT * t))) + (B.stick * stick)) + (((((B.noise * 6) * A.noise) * g) * hard) * m.sway)) - (B.calm * S.balanceV)) * dt))
m.sway = _damp((if J_T(m.sway) then m.sway else 0), (((m.rnd() * 2) - 1) * 3), 3, dt)
S.balance = (S.balance + (S.balanceV * dt))
if (math.abs(S.balance) < 1) then return false
end
S.balance = _clamp(S.balance, -1, 1)
return true end
local function startBalance(m, lean) if lean == nil then lean = 0 end
local S = m.S
m.sway = 0
S.balance = J_either(_clamp(lean, -0.3, 0.3), ((if (m.rnd() < 0.5) then -1 else 1) * m.T.balance.start))
S.balanceV = 0 end
return {UP = UP, deg = deg, rad = rad, yawOf = yawOf, dirOf = dirOf, turnAbout = turnAbout, angleAbout = angleAbout, bend = bend, hermite = hermite, hermiteV = hermiteV, newState = newState, createMover = createMover, mode = mode, board = board, shift = shift, shownTurn = shownTurn, publish = publish, ahead = ahead, left = left, bodySign = bodySign, pick = pick, balance = balance, startBalance = startBalance, near = near, clamp = clamp, damp = damp, wrapAngle = wrapAngle, TAU = TAU, PI = PI}
