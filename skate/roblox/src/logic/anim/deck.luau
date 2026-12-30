--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/deck.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local _k1 = {[0] = (-0.79), (-0.61), 0}
local function quat_inv(q) return {[0] = -(q[0]), -(q[1]), -(q[2]), q[3]} end
local function quat_basisTo(o, x, y, z) local t = ((x[0] + y[1]) + z[2])
if (t > 0) then local s = (math.sqrt((t + 1)) * 2)
o[0], o[1], o[2], o[3] = ((y[2] - z[1]) / s), ((z[0] - x[2]) / s), ((x[1] - y[0]) / s), (s / 4); return o
end
if ((x[0] > y[1]) and (x[0] > z[2])) then local s = (math.sqrt((((1 + x[0]) - y[1]) - z[2])) * 2)
o[0], o[1], o[2], o[3] = (s / 4), ((y[0] + x[1]) / s), ((z[0] + x[2]) / s), ((y[2] - z[1]) / s); return o
end
if (y[1] > z[2]) then local s = (math.sqrt((((1 + y[1]) - x[0]) - z[2])) * 2)
o[0], o[1], o[2], o[3] = ((y[0] + x[1]) / s), (s / 4), ((z[1] + y[2]) / s), ((z[0] - x[2]) / s); return o
end
local s = (math.sqrt((((1 + z[2]) - x[0]) - y[1])) * 2)
o[0], o[1], o[2], o[3] = ((z[0] + x[2]) / s), ((z[1] + y[2]) / s), (s / 4), ((x[1] - y[0]) / s); return o end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function quat_basis(x, y, z) local t = ((x[0] + y[1]) + z[2])
if (t > 0) then local s = (math.sqrt((t + 1)) * 2)
return {[0] = ((y[2] - z[1]) / s), ((z[0] - x[2]) / s), ((x[1] - y[0]) / s), (s / 4)}
end
if ((x[0] > y[1]) and (x[0] > z[2])) then local s = (math.sqrt((((1 + x[0]) - y[1]) - z[2])) * 2)
return {[0] = (s / 4), ((y[0] + x[1]) / s), ((z[0] + x[2]) / s), ((y[2] - z[1]) / s)}
end
if (y[1] > z[2]) then local s = (math.sqrt((((1 + y[1]) - x[0]) - z[2])) * 2)
return {[0] = ((y[0] + x[1]) / s), (s / 4), ((z[1] + y[2]) / s), ((z[0] - x[2]) / s)}
end
local s = (math.sqrt((((1 + z[2]) - x[0]) - y[1])) * 2)
return {[0] = ((z[0] + x[2]) / s), ((z[1] + y[2]) / s), (s / 4), ((x[1] - y[0]) / s)} end
local _quat_look1 = {[0] = 0, 0, 0, 0}
local function quat_look(fwd, up) local y = v3_norm(up)
local x = v3_norm(v3_crossTo(_quat_look1, y, fwd))
return quat_basis(x, y, v3_crossTo(_quat_look1, x, y)) end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_zTo(o, r) o[0], o[1], o[2], o[3] = 0, 0, math.sin((r / 2)), math.cos((r / 2)); return o end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local _k2 = {[0] = 0, 0.09, (-0.115)}
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local REST = _t2.REST
local B = _t2.B
local RAD = (3.141592653589793 / 180)
local DECK = {top = 0.105, under = 0.093, half = 0.105, kick = 0.255, tip = 0.405, slope = math.tan((20 * RAD)), truck = 0.18, wheel = 0.027, axle = 0.027, hanger = 0.045}
local function deckTop(z) return (DECK.top + (math.max(0, (math.abs(z) - DECK.kick)) * DECK.slope)) end
local function deckUnder(z) return (DECK.under + (math.max(0, (math.abs(z) - DECK.kick)) * DECK.slope)) end
local MID = 0.055
local BALL = 0.115
local function HIGH(z, side) return (if (side > 0) then deckTop(z) else -(deckUnder(z))) end
local FINGERS = v3_norm(v3_subTo(_s1, REST[B.fingersL], REST[B.handL]))
local PALM = v3_norm(v3_flatTo(_s1, _k1, FINGERS))
local restL = quat_inv(quat_basisTo(_s1, FINGERS, PALM, v3_crossTo(_s2, FINGERS, PALM)))
local function mx(v) return {[0] = -(v[0]), v[1], v[2]} end
local restR = quat_inv(quat_basisTo(_s1, mx(FINGERS), mx(PALM), v3_crossTo(_s2, mx(FINGERS), mx(PALM))))
local function footOnDeck(p, q, x, z, yaw, lift, heel, roll, side) if lift == nil then lift = 0 end
if heel == nil then heel = 0 end
if roll == nil then roll = 0 end
if side == nil then side = 1 end
local s = math.sin((yaw * RAD))
local c = math.cos((yaw * RAD))
local a = 0.09
local b = 0.04
local f1 = HIGH((z + (c * a)), side)
local f0 = HIGH((z - (c * a)), side)
local l1 = HIGH((z - (s * b)), side)
local l0 = HIGH((z + (s * b)), side)
local m = HIGH(z, side)
local sf = ((f1 - f0) / (2 * a))
local sl = ((l1 - l0) / (2 * b))
local y = math.max(m, ((f1 + f0) / 2), ((l1 + l0) / 2))
local up = v3_norm(J_set3(_s1, -(((sf * s) + (sl * c))), 1, -(((sf * c) - (sl * s)))))
local foot = quat_look(J_set3(_s1, s, 0, c), up)
if (side < 0) then foot = quat_look(J_set3(_s1, s, (sf * -1), c), J_set3(_s2, up[0], -(up[1]), up[2]))
end
if (roll and roll ~= 0 and roll ~= "") then foot = quat_mul(foot, quat_zTo(_s1, (roll * RAD)))
end
local flat = v3_add(J_set3(_s1, x, (y * side), z), quat_rotTo(_s2, foot, J_set3(_s3, 0, lift, (BALL - MID))))
if (heel and heel ~= 0 and heel ~= "") then foot = quat_mul(foot, quat_xTo(_s1, (heel * RAD)))
end
local an = v3_add(flat, quat_rotTo(_s1, foot, _k2))
p[0] = an[0]
p[1] = an[1]
p[2] = an[2]
q[0] = foot[0]
q[1] = foot[1]
q[2] = foot[2]
q[3] = foot[3] end
local function handTurn(f, n, left) f = v3_norm(f)
n = v3_norm(v3_flatTo(_s1, n, f))
return quat_mul(quat_basisTo(_s1, f, n, v3_crossTo(_s2, f, n)), (if (left and left ~= 0 and left ~= "") then restL else restR)) end
local function handOnEdge(h, edge, at, left, _t3) if _t3 == nil then _t3 = {} end
local _t4 = _t3.open; if _t4 == nil then _t4 = 0.35 end
local open = _t4
local _t5 = _t3.inside; if _t5 == nil then _t5 = false end
local inside = _t5
local out
local y
local e
if ((edge == "nose") or (edge == "tail")) then local s = (if (edge == "nose") then 1 else -1)
out = {[0] = 0, 0, s}
y = deckTop(DECK.tip)
e = {[0] = at, y, (s * DECK.tip)}
else local s = (if (edge == "heel") then 1 else -1)
out = {[0] = s, 0, 0}
y = deckTop(at)
e = {[0] = (s * DECK.half), y, at}
end
local o = (if (inside and inside ~= 0 and inside ~= "") then -0.055 else (0.035 + (0.05 * open)))
local f = (if (inside and inside ~= 0 and inside ~= "") then 0.75 else -((0.12 + open)))
local n = (if (inside and inside ~= 0 and inside ~= "") then -0.4 else -1)
h.p = {[0] = (e[0] + (out[0] * o)), (e[1] + (if (inside and inside ~= 0 and inside ~= "") then 0.045 else (0.075 - (0.05 * open)))), (e[2] + (out[2] * o))}
h.q = handTurn({[0] = (out[0] * f), (if (inside and inside ~= 0 and inside ~= "") then -0.6 else (-1 + (0.6 * open))), (out[2] * f)}, {[0] = (out[0] * n), (if (inside and inside ~= 0 and inside ~= "") then -1 else (-0.5 * open)), (out[2] * n)}, left) end
return {RAD = RAD, DECK = DECK, deckTop = deckTop, deckUnder = deckUnder, footOnDeck = footOnDeck, handTurn = handTurn, handOnEdge = handOnEdge}
