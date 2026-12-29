--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/mover.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local damp = _t1.damp
local wrapAngle = _t1.wrapAngle
local TAU = _t1.TAU
local PI = _t1.PI
local _t2 = require(script.Parent.Parent.sim.tune)
local TUNE = _t2.TUNE
local turnAbout, angleAbout, bend, newState, createMover, mode, board, shift, publish, pick, balance, startBalance, UP, shownTurn, SPARE
turnAbout = function(v, n, r) local c = math.cos(r)
local s = math.sin(r)
local k = ((((n[0] * v[0]) + (n[1] * v[1])) + (n[2] * v[2])) * (1 - c))
return {[0] = (((v[0] * c) + (((n[1] * v[2]) - (n[2] * v[1])) * s)) + (n[0] * k)), (((v[1] * c) + (((n[2] * v[0]) - (n[0] * v[2])) * s)) + (n[1] * k)), (((v[2] * c) + (((n[0] * v[1]) - (n[1] * v[0])) * s)) + (n[2] * k))} end
angleAbout = function(a, b, n) local x = v3.flat(a, n)
local y = v3.flat(b, n)
local c = v3.cross(x, y)
return math.atan2(v3.dot(c, n), v3.dot(x, y)) end
bend = function(a, b, t, via) if via == nil then via = UP end
local d = v3.dot(a, b)
if (d > 0.9995) then return v3.norm(v3.lerp(a, b, t))
end
if (d < -0.97) then local m = v3.norm(v3.flat(via, a))
return (if (t < 0.5) then bend(a, m, (t * 2)) else bend(m, b, ((t * 2) - 1)))
end
local o = math.acos(clamp(d, -1, 1))
local s = math.sin(o)
local p = (math.sin(((1 - t) * o)) / s)
local q = (math.sin((t * o)) / s)
return v3.norm({[0] = ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q))}) end
newState = function() return {time = 0, mode = "ride", modeT = 0, pos = {[0] = 0, 0, 0}, rot = {[0] = 0, 0, 0, 1}, vel = {[0] = 0, 0, 0}, spin = 0, speed = 0, stance = "regular", travel = 1, pop = -1, ground = nil, crouch = 0, lean = 0, brake = 0, tuck = 0, push = nil, load = 1, land = {t = 9, v = 0, quality = "clean"}, popT = 9, air = nil, trick = nil, grind = nil, balance = 0, balanceV = 0, hold = nil, walk = nil, board = "feet", boardT = 9, blink = false, bail = nil, special = 0, slip = 0, slide = 0, pump = 0, lip = nil, drop = nil, revert = nil, wall = nil, climb = nil, footT = 0, plan = nil} end
createMover = function(_t3) local world = _t3.world
local bus = _t3.bus
local rules = _t3.rules
local _t4 = _t3.spawns; if _t4 == nil then _t4 = {} end
local spawns = _t4
local bounds = _t3.bounds
local _t5 = _t3.joint; if _t5 == nil then _t5 = 3 end
local joint = _t5
local S = newState()
local m = {W = world, bus = (if (bus and bus ~= 0 and bus ~= "") then bus else {emit = function()  end}), rules = rules, spawns = spawns, bounds = bounds, S = S, T = TUNE, A = TUNE.assist.easy, level = "easy", joint = joint, boss = nil, floor = 0, floats = false, p = {[0] = 0, 0, 0}, vel = {[0] = 0, 0, 0}, q = {[0] = 0, 0, 0, 1}, n = {[0] = 0, 1, 0}, dir = {[0] = 0, 0, 1}, v = 0, slip = 0, slipTo = 0, turn = 0, dp = {[0] = 0, 0, 0}, dpv = {[0] = 0, 0, 0}, dr = {[0] = 0, 0, 0}, drv = {[0] = 0, 0, 0}, soft = 15, load = 1, bendRate = 0, charge = 0, lipPop = nil, want = nil, safe = {}, seed = 7, taps = {}, clock = 0, rough = 0, noLock = 0, cam = 0, loadNow = 1, legT = -9, curveT = -9, pushing = 0, mat = "concrete", sway = 0}
m.rnd = function() m.seed = math.fmod(J.imul(m.seed, 48271), 2147483647)
return (J.band(m.seed, 2147483647) / 2147483647) end
return m end
mode = function(m, name) local S = m.S
if (S.mode == name) then return
end
S.mode = name
S.modeT = 0 end
board = function(m, where) local S = m.S
if (S.board == where) then return
end
S.board = where
S.boardT = 0 end
shift = function(m, p, q, vel, soft) if soft == nil then soft = 15 end
local now = shownTurn(m)
for i = 0, 2 do m.dp[i] = (m.dp[i] + (m.p[i] - p[i]))
if (vel and vel ~= 0 and vel ~= "") then m.dpv[i] = (m.dpv[i] + (m.vel[i] - vel[i]))
end
end
m.dr = quat.toVec(quat.mul(now, quat.inv(q)))
m.drv = {[0] = 0, 0, 0}
m.p = p
m.q = q
m.soft = soft end
publish = function(m, dt, hard) local S = m.S
local w = m.soft
if (hard and hard ~= 0 and hard ~= "") then m.dp = {[0] = 0, 0, 0}
m.dpv = {[0] = 0, 0, 0}
m.dr = {[0] = 0, 0, 0}
m.drv = {[0] = 0, 0, 0}
end
local e = math.exp((-w * dt))
for _, _t6 in J.each({[0] = {[0] = m.dp, m.dpv}, {[0] = m.dr, m.drv}}) do local x, v = _t6[0], _t6[1]
for i = 0, 2 do local j = (v[i] + (w * x[i]))
x[i] = ((x[i] + (j * dt)) * e)
v[i] = ((v[i] - ((w * j) * dt)) * e)
end
end
S.pos = {[0] = (m.p[0] + m.dp[0]), (m.p[1] + m.dp[1]), (m.p[2] + m.dp[2])}
S.rot = quat.norm(shownTurn(m)) end
pick = function(m, context, dir, taps, more) if taps == nil then taps = 1 end
if more == nil then more = {} end
local def = nil
if (J.T(m.rules) and J.T(m.rules.pick)) then local _t7, _t7e = pcall(function() def = m.rules.pick(J.assign({}, {context = context, dir = dir, taps = taps, S = m.S}, more)) end)
if not _t7 then local e = _t7e if not J.T(m.told) then m.told = true
J.log("[sim] pick", e)
end end
return (if (def and def ~= 0 and def ~= "") then def else nil)
end
return (if J.T(SPARE[context]) then J.assign({}, SPARE[context]) else nil) end
balance = function(m, stick, dt, t, hard) if hard == nil then hard = 1 end
local S = m.S
local B = m.T.balance
local A = m.A
local g = math.min(1, (t / B.still))
S.balanceV = (S.balanceV + ((((((((B.grow * A.grow) * g) * S.balance) * (1 + (B.growT * t))) + (B.stick * stick)) + (((((B.noise * 6) * A.noise) * g) * hard) * m.sway)) - (B.calm * S.balanceV)) * dt))
m.sway = damp((if J.T(m.sway) then m.sway else 0), (((m.rnd() * 2) - 1) * 3), 3, dt)
S.balance = (S.balance + (S.balanceV * dt))
if (math.abs(S.balance) < 1) then return false
end
S.balance = clamp(S.balance, -1, 1)
return true end
startBalance = function(m, lean) if lean == nil then lean = 0 end
local S = m.S
m.sway = 0
S.balance = J.either(clamp(lean, -0.3, 0.3), ((if (m.rnd() < 0.5) then -1 else 1) * m.T.balance.start))
S.balanceV = 0 end
UP = {[0] = 0, 1, 0}
local deg = function(r) return ((r * 180) / PI) end
local rad = function(d) return ((d * PI) / 180) end
local yawOf = function(d) return math.atan2(d[0], d[2]) end
local dirOf = function(y) return {[0] = math.sin(y), 0, (math.cos(y))} end
local hermite = function(a, va, b, vb, s, T) local s2 = (s * s)
local s3 = (s2 * s)
local h0 = (((2 * s3) - (3 * s2)) + 1)
local h1 = (((s3 - (2 * s2)) + s) * T)
local h2 = ((3 * s2) - (2 * s3))
local h3 = ((s3 - s2) * T)
return J.m_map({[0] = 0, 1, 2}, function(i) return ((((a[i] * h0) + (va[i] * h1)) + (b[i] * h2)) + (vb[i] * h3)) end) end
local hermiteV = function(a, va, b, vb, s, T) local s2 = (s * s)
local h0 = (((6 * s2) - (6 * s)) / T)
local h1 = (((3 * s2) - (4 * s)) + 1)
local h3 = ((3 * s2) - (2 * s))
return J.m_map({[0] = 0, 1, 2}, function(i) return ((((a[i] - b[i]) * h0) + (va[i] * h1)) + (vb[i] * h3)) end) end
shownTurn = function(m) return (if (((math.abs(m.dr[0]) + math.abs(m.dr[1])) + math.abs(m.dr[2])) > 0.000001) then quat.mul(quat.fromVec(m.dr), m.q) else m.q) end
local ahead = function(m) return quat.rot(m.q, {[0] = 0, 0, 1}) end
local left = function(m) return quat.rot(m.q, {[0] = 1, 0, 0}) end
local bodySign = function(S) return (-((if (S.stance == "goofy") then -1 else 1)) * (if (S.pop > 0) then -1 else 1)) end
SPARE = {flip = {id = "kickflip", name = "Kickflip", family = "flip", move = {roll = 1, shuv = 0, body = 0, pitch = 0, late = false, foot = "front"}}, grab = {id = "indy", name = "Indy", family = "grab", move = {hand = "back", edge = "toe", where = 0, through = "none", body = 0}}, grind = {id = "50-50", name = "50-50", family = "grind", move = {contact = "both-trucks", angle = 0, pitch = 0, tilt = 0}}, manual = {id = "manual", name = "Manual", family = "manual", move = {holds = true}}, lip = {id = "rock", name = "Rock to Fakie", family = "lip", move = {holds = true}}, foot = {id = "boneless", name = "Boneless", family = "footplant", move = {holds = false}}, stance = {id = "casper", name = "Casper", family = "freestyle", move = {holds = true}}}
local near = function(a, b) return wrapAngle((a - b)) end
return {UP = UP, deg = deg, rad = rad, yawOf = yawOf, dirOf = dirOf, turnAbout = turnAbout, angleAbout = angleAbout, bend = bend, hermite = hermite, hermiteV = hermiteV, newState = newState, createMover = createMover, mode = mode, board = board, shift = shift, shownTurn = shownTurn, publish = publish, ahead = ahead, left = left, bodySign = bodySign, pick = pick, balance = balance, startBalance = startBalance, near = near, clamp = clamp, damp = damp, wrapAngle = wrapAngle, TAU = TAU, PI = PI}
