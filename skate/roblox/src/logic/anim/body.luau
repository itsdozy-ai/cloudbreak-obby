--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/body.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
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
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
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
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function v3_lerpTo(o, a, b, t) o[0], o[1], o[2] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t)); return o end
local _k1 = {[0] = 0, 0.08, 0}
local _k2 = {[0] = 0, 0.12, 0}
local _k3 = {[0] = 0, 0.26, 0}
local _k4 = {[0] = 0, 0.1, 0}
local _k5 = {[0] = 0, 0.12, 0.01}
local function J_under(v) return math.ceil(v) - 1 end
local function quat_x(r) return {[0] = math.sin((r / 2)), 0, 0, (math.cos((r / 2)))} end
local function v3_cross(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end
local function quat_axis(a, r) local s = math.sin((r / 2))
return {[0] = (a[0] * s), (a[1] * s), (a[2] * s), (math.cos((r / 2)))} end
local function quat_normTo(o, q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
o[0], o[1], o[2], o[3] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l); return o end
local _quat_slerpTo1 = {[0] = 0, 0, 0, 0}
local function quat_slerpTo(o, a, b, t) local d = ((((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) + (a[3] * b[3]))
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
return quat_normTo(o, J_set4(_quat_slerpTo1, ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q)), ((a[3] * p) + (b[3] * q)))) end
local _k6 = {[0] = 0, 0, 0, 1}
local function quat_toVec(q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then return {[0] = 0, 0, 0}
end
local a = ((2 * math.atan2(s, q[3])) / s)
return {[0] = (q[0] * a), (q[1] * a), (q[2] * a)} end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local _quat_fromVecTo1 = {[0] = 0, 0, 0, 0}
local function quat_fromVecTo(o, v) local a = v3_len(v)
if (a < 1e-9) then o[0], o[1], o[2], o[3] = 0, 0, 0, 1; return o else return quat_axisTo(o, J_set3(_quat_fromVecTo1, (v[0] / a), (v[1] / a), (v[2] / a)), a) end end
local function v3_normTo(o, a) local l = J_hypot3(a[0], a[1], a[2])
if (l > 1e-9) then o[0], o[1], o[2] = (a[0] / l), (a[1] / l), (a[2] / l); return o else o[0], o[1], o[2] = 0, 0, 0; return o end end
local _k7 = {[0] = 1, 0, 0}
local _k8 = {[0] = 0, 1, 0}
local _quat_betweenTo1 = {[0] = 0, 0, 0, 0}
local function quat_betweenTo(o, a, b) local d = v3_dot(a, b)
if (d < -0.999999) then local n = v3_norm((if (math.abs(a[0]) < 0.9) then v3_crossTo(_quat_betweenTo1, a, _k7) else v3_crossTo(_quat_betweenTo1, a, _k8)))
o[0], o[1], o[2], o[3] = n[0], n[1], n[2], 0; return o
end
local c = v3_cross(a, b)
return quat_normTo(o, J_set4(_quat_betweenTo1, c[0], c[1], c[2], (1 + d))) end
local _k9 = {[0] = 0, (-0.09), 0.115}
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local _k10 = {[0] = 0, 0.09, (-0.115)}
local function quat_zTo(o, r) o[0], o[1], o[2], o[3] = 0, 0, math.sin((r / 2)), math.cos((r / 2)); return o end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _s4 = {[0] = 0, 0, 0, 0}
local _s5 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local B = _t2.B
local OFFSET = _t2.OFFSET
local LENGTH = _t2.LENGTH
local SOLE = _t2.SOLE
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local deckTop = _t3.deckTop
local X = {[0] = 1, 0, 0}
local Y = {[0] = 0, 1, 0}
local Z = {[0] = 0, 0, 1}
local DOWN = {[0] = 0, -1, 0}
local function side(i) return (if (i and i ~= 0 and i ~= "") then -1 else 1) end
local function N(l, i) return B[(J.str(l) .. (if (i and i ~= 0 and i ~= "") then "R" else "L"))] end
local LEG = J.m_map({[0] = 0, 1}, function(i) return {top = N("thigh", i), mid = N("shin", i), ["end"] = N("foot", i), tip = N("toe", i)} end)
local ARM = J.m_map({[0] = 0, 1}, function(i) return {clav = N("clav", i), top = N("arm", i), mid = N("fore", i), ["end"] = N("hand", i), tip = N("fingers", i), thumb = N("thumb", i)} end)
local up = LENGTH[B.shinL]
local low = LENGTH[B.footL]
local LEGMAX = (up + low)
local LEGMIN = 0.24
local arm = LENGTH[B.foreL]
local fore = LENGTH[B.handL]
local ARMMAX = (arm + fore)
local function restFrame(d, bend) local h = v3_norm(v3_crossTo(_s1, d, bend))
return quat_inv(quat_basisTo(_s1, h, d, v3_crossTo(_s2, h, d))) end
for _, L in J_each(LEG) do L.rt = restFrame(v3_norm(OFFSET[L.mid]), Z)
L.rm = restFrame(v3_norm(OFFSET[L["end"]]), Z)
end
for _, A in J_each(ARM) do A.rt = restFrame(v3_norm(OFFSET[A.mid]), Z)
A.rm = restFrame(v3_norm(OFFSET[A["end"]]), Z)
A.axis = v3_norm(OFFSET[A["end"]])
end
local function aim(d, h, rest) return quat_mul(quat_basisTo(_s1, h, d, v3_crossTo(_s2, h, d)), rest) end
local function soft(l, max) local s = (max * 0.93)
return (if (l <= s) then l else (s + (((max * 0.997) - s) * (1 - math.exp((-((l - s)) / ((max * 0.997) - s))))))) end
local SWING = 60
local HEAVE = 260
local T = {mid = nil, ["end"] = nil, h = nil, d1 = nil, d2 = nil, bend = 0}
local function nearTurn(a, was) return (a - ((math.floor(((a - was) / (2 * math.pi)) + 0.5) * 2) * math.pi)) end
local function ease(x) return (if (x <= 0) then 0 else (if (x >= 1) then 1 else ((x * x) * (3 - (2 * x))))) end
local SOLES = {[0] = {[0] = 0, -0.09, (SOLE.heel + 0.01)}, {[0] = 0.035, -0.09, 0.1}, {[0] = -0.035, -0.09, 0.1}, {[0] = 0, -0.09, (SOLE.toe - 0.03)}}
local function twoBone(out, a, t, l1, l2, bend, sgn, way, frame, dt) local d = v3_sub(t, a)
local l = J_either(v3_len(d), 0.000001)
d = v3_mul(d, (1 / l))
local L = _clamp(soft(l, (l1 + l2)), (if (l1 > 0.35) then LEGMIN else 0.155), (l1 + l2))
local b = v3_sub(bend, v3_mulTo(_s1, d, v3_dot(bend, d)))
b = v3_norm(b)
if J_T(way.b) then local o = quat_rot(frame, way.b)
local w = v3_norm(v3_subTo(_s1, o, v3_mulTo(_s2, d, v3_dot(o, d))))
if (v3_dot(w, w) > 0.5) then local v = (if J_T(way.v) then way.v else 0)
local a = math.atan2(v3_dot(v3_crossTo(_s1, w, b), d), v3_dot(w, b))
if ((math.abs(a) > 2) and ((a * v) < 0)) then a = (a + (if (a < 0) then (2 * math.pi) else (-2 * math.pi)))
end
local g = math.min(SWING, math.sqrt((HEAVE / math.max(0.0001, math.abs(a)))))
local e = math.exp((-g * dt))
local u = (v - (g * a))
local turn = _clamp((a + (((u * dt) - a) * e)), (-11 * dt), (11 * dt))
b = quat_rot(quat_axisTo(_s1, d, turn), w)
if J_T(way.keep) then way.v = (turn / dt)
end
end
end
if J_T(way.keep) then way.b = quat_rot(quat_invTo(_s1, frame), b)
end
local c = _clamp(((((l1 * l1) + (L * L)) - (l2 * l2)) / ((2 * l1) * L)), -1, 1)
local s = math.sqrt((1 - (c * c)))
out.mid = v3_add(a, v3_addTo(_s1, v3_mulTo(_s2, d, (l1 * c)), v3_mulTo(_s3, b, (l1 * s))))
out["end"] = v3_mad(a, d, L)
out.h = v3_norm(v3_crossTo(_s1, d, v3_mulTo(_s2, b, sgn)))
out.d1 = v3_mul(v3_subTo(_s1, out.mid, a), (1 / l1))
out.d2 = v3_mul(v3_subTo(_s1, out["end"], out.mid), (1 / l2))
out.bend = math.acos(_clamp(v3_dot(out.d1, out.d2), -1, 1)) end
local function place(l, board) local w = ease(l.w)
if (w <= 0) then return {p = J_copy(l.free.p), q = J_copy(l.free.q)}
end
local p = v3_add(board.p, quat_rotTo(_s1, board.q, l.held.p))
local q = quat_mul(board.q, l.held.q)
return (if (w >= 1) then {p = p, q = q} else {p = v3_lerp(l.free.p, p, w), q = quat_slerp(l.free.q, q, w)}) end
local function clearDeck(f, board, inv, way, k, dt) local SOLES = SOLES
local push = 0
local over = true
local n = quat_rot(board.q, Y)
if (n[1] > 0.35) then for _, s in J_each(SOLES) do local c = quat_rot(inv, v3_subTo(_s1, v3_addTo(_s2, f.p, quat_rotTo(_s3, f.q, s)), board.p))
local d = (deckTop(c[2]) - c[1])
if (d > 0.02) then over = false
end
if (((d <= 0) or (math.abs(c[0]) > (DECK.half + 0.01))) or (math.abs(c[2]) > DECK.tip)) then continue
end
if (J_T(way.over) and (d < 0.16)) then push = math.max(push, d)
elseif (d < 0.1) then push = math.max(push, (d * (1 - _smooth(0.06, 0.1, d))))
end
end
else over = false
end
way.over = (if (over and over ~= 0 and over ~= "") then over else (if J_T(way.over) then (push > 0) else way.over))
local o = v3_mul((if J_T(way.out) then way.out else {[0] = 0, 0, 0}), math.exp((-14 * dt)))
local less = (push - v3_dot(o, n))
way.out = (if ((less > 0) and (push > 0)) then v3_mad(o, n, less) else o)
f.p = v3_add(f.p, v3_lerpTo(_s1, v3_mulTo(_s2, n, push), way.out, k)) end
local function keepOff(h, C, k) local low = v3_add(C.hips.p, quat_rotTo(_s1, C.hips.q, _k1))
local high = v3_add(low, v3_addTo(_s1, quat_rotTo(_s2, C.hips.q, _k2), quat_rotTo(_s3, C.chest, _k3)))
local face = v3_add(high, v3_addTo(_s1, quat_rotTo(_s2, C.chest, _k4), quat_rotTo(_s3, C.head, _k5)))
local function out(at, r) local d = v3_sub(h.p, at)
local l = J_either(v3_len(d), 0.000001)
if (l < r) then h.p = v3_add(h.p, v3_mulTo(_s1, d, (((r - l) / l) * k)))
end end
local d = v3_sub(high, low)
local t = _clamp((v3_dot(v3_subTo(_s1, h.p, low), d) / v3_dot(d, d)))
out(v3_mad(low, d, t), 0.175)
out(face, 0.165) end
local function solve(C, pose, dt) if dt == nil then dt = (1 / 60) end
local ARMMAX = ARMMAX
local LEG = LEG
local up = up
local low = low
local Z = Z
local X = X
local DOWN = DOWN
local T = T
local ARM = ARM
local arm = arm
local fore = fore
local P = pose.p
local Q = pose.q
local board = C.board
local inv = quat_inv(board.q)
local lean = (if J_T(C.air) then 1 else _clamp((3 * math.max((C.hand[0].plant * ease(C.hand[1].grip)), (C.hand[1].plant * ease(C.hand[0].grip))))))
local slack = (if (C.loose == nil) then lean else (C.loose + _clamp((lean - C.loose), (-10 * dt), (10 * dt))))
C.loose = slack
local feet = J.m_map(C.foot, function(f) return place(f, board) end)
local hands = J.m_map(C.hand, function(h) return place(h, board) end)
local level = quat_rotTo(_s1, board.q, Y)[1]
J.m_forEach(C.hand, function(h, i) local k = ((1 - ease(h.grip)) * (1 - (if J_T(h.plant) then h.plant else 0)))
if (k > 0) then keepOff(hands[i], C, k)
end end)
local hp = J_copy(C.hips.p)
local hq = C.hips.q
local cq = C.chest
local function reachLegs(n) local LEG = LEG
local feet = feet
local C = C
local LEGMAX = LEGMAX
for k = 0, J_under(n) do for i = 0, 1 do local s = v3_add(hp, quat_rotTo(_s1, hq, OFFSET[LEG[i].top]))
local d = v3_sub(feet[i].p, s)
local l = J_either(v3_len(d), 0.000001)
local hold = (if J_T(C.foot[i].plant) then 1 else (0.55 + (0.45 * ease(C.foot[i].grip))))
if (l > (LEGMAX * 0.985)) then hp = v3_mad(hp, d, (((l - (LEGMAX * 0.985)) / l) * hold))
elseif (l < LEGMIN) then hp = v3_mad(hp, d, (((l - LEGMIN) / l) * hold))
end
end
end end
reachLegs(4)
local function shoulder(i) local sq = quat_slerp(hq, cq, 0.5)
return v3_add(v3_addTo(_s1, hp, quat_rotTo(_s2, hq, OFFSET[B.spine])), v3_addTo(_s2, quat_rotTo(_s3, sq, OFFSET[B.chest]), quat_rotTo(_s4, cq, v3_addTo(_s5, OFFSET[ARM[i].clav], OFFSET[ARM[i].top])))) end
local function shift(m) board.p = v3_add(board.p, m)
J.m_forEach(C.hand, function(h, n) if (h.grip > 0) then hands[n].p = v3_add(hands[n].p, v3_mulTo(_s1, m, ease(h.grip)))
end end)
J.m_forEach(C.foot, function(f, n) feet[n].p = v3_add(feet[n].p, v3_mulTo(_s1, m, ease(f.grip))) end) end
local function fetch(i, most, k) local d = v3_sub(hands[i].p, shoulder(i))
local l = v3_len(d)
local over = ((l - most) * k)
if (over > 0) then shift(v3_mul(d, (-over / l)))
end end
for i = 0, 1 do if ((C.hand[i].grip > 0) and (C.hand[(1 - i)].plant > 0)) then fetch(i, (ARMMAX * 0.96), (ease(C.hand[i].grip) * C.hand[(1 - i)].plant))
end
end
local fold = 0
for i = 0, 1 do local d = quat_rot(quat_invTo(_s1, hq), v3_subTo(_s2, feet[i].p, v3_addTo(_s3, hp, quat_rotTo(_s4, hq, OFFSET[LEG[i].top]))))
local l = math.max(LEGMIN, v3_len(d))
local knee = math.acos(_clamp(((((up * up) + (l * l)) - (low * low)) / ((2 * up) * l)), -1, 1))
local a = (math.atan2(d[2], -(d[1])) + knee)
fold = math.max(fold, (if (a < 2.95) then (a - 2.15) else (3.75 - a)))
end
if (fold > 0) then local q = quat_x(-(math.min(0.75, (fold * 0.8))))
hq = quat_mul(hq, q)
reachLegs(2)
end
local function spineAt() local sq = quat_slerp(hq, cq, 0.5)
local sp = v3_add(hp, quat_rotTo(_s1, hq, OFFSET[B.spine]))
local cp = v3_add(sp, quat_rotTo(_s1, sq, OFFSET[B.chest]))
return {sq = sq, sp = sp, cp = cp} end
local S = spineAt()
local hp0 = hp
local hq0 = hq
local cq0 = cq
local function bendTo(one, two) local ARM = ARM
local hands = hands
local ARMMAX = ARMMAX
hp = hp0
hq = hq0
cq = cq0
S = spineAt()
for k = 0, 7 do local moved = false
for i = 0, 1 do if not J_T((if (i and i ~= 0 and i ~= "") then two else one)) then continue
end
local A = ARM[i]
local j = v3_add(S.cp, quat_rotTo(_s1, cq, v3_addTo(_s2, OFFSET[A.clav], OFFSET[A.top])))
local d = v3_sub(hands[i].p, j)
local l = v3_len(d)
local over = (l - (ARMMAX * 0.99))
if (over <= 0) then continue
end
if (over > 0.001) then moved = true
end
local dir = v3_mul(d, (1 / l))
local lever = v3_sub(j, hp)
local ax = v3_cross(lever, dir)
local al = v3_len(ax)
if (al > 0.0001) then local a = math.min(0.35, (((0.75 * over) * al) / ((al * al) + 0.02)))
local turn = quat_axis(v3_mulTo(_s1, ax, (1 / al)), a)
cq = quat_mul(turn, cq)
hq = quat_mul(quat_slerpTo(_s1, _k6, turn, 0.45), hq)
end
hp = v3_mad(hp, dir, (over * 0.35))
end
if not (moved and moved ~= 0 and moved ~= "") then break
end
reachLegs(2)
S = spineAt()
end end
local asks = J.m_map({[0] = 0, 1}, function(i) return math.max((ease(C.hand[i].grip) * (1 - J_either(C.hand[(1 - i)].plant, 0))), (if J_T(C.hand[i].plant) then C.hand[i].plant else 0)) end)
local most = math.max(asks[0], asks[1])
local least = math.min(asks[0], asks[1])
if (most > 0) then local i = (if (asks[0] >= asks[1]) then 0 else 1)
local share = (least / most)
if (share < 1) then bendTo((i == 0), (i == 1))
end
local hp1 = hp
local hq1 = hq
local cq1 = cq
if (share > 0) then bendTo(true, true)
if (share < 1) then hp = v3_lerp(hp1, hp, share)
hq = quat_slerp(hq1, hq, share)
cq = quat_slerp(cq1, cq, share)
end
end
if (most < 1) then hp = v3_lerp(hp0, hp, most)
hq = quat_slerp(hq0, hq, most)
cq = quat_slerp(cq0, cq, most)
end
if ((most < 1) or ((share > 0) and (share < 1))) then reachLegs(2)
end
if (slack > 0) then for n = 0, 1 do if (C.hand[n].grip > 0) then fetch(n, (ARMMAX * 0.99), (ease(C.hand[n].grip) * slack))
end
end
for n = 0, 3 do local k = math.fmod(n, 2)
local d = v3_sub(feet[k].p, v3_addTo(_s1, hp, quat_rotTo(_s2, hq, OFFSET[LEG[k].top])))
local l = J_either(v3_len(d), 0.000001)
if (l < LEGMIN) then shift(v3_mul(d, ((((LEGMIN - l) / l) * slack) * ease(C.foot[k].grip))))
end
end
end
S = spineAt()
end
P[B.hips] = hp
Q[B.hips] = hq
P[B.spine] = S.sp
Q[B.spine] = S.sq
P[B.chest] = S.cp
Q[B.chest] = cq
P[B.neck] = v3_add(S.cp, quat_rotTo(_s1, cq, OFFSET[B.neck]))
local rel = quat_toVec(quat_mulTo(_s1, quat_invTo(_s2, cq), C.head))
local rl = v3_len(rel)
if (rl > 1.35) then rel = v3_mul(rel, (1.35 / rl))
end
Q[B.neck] = quat_mul(cq, quat_fromVecTo(_s1, v3_mulTo(_s2, rel, 0.42)))
Q[B.head] = quat_mul(cq, quat_fromVecTo(_s1, rel))
P[B.head] = v3_add(P[B.neck], quat_rotTo(_s1, Q[B.neck], OFFSET[B.head]))
J.m_forEach(C.foot, function(f, i) if (f.w < 1) then clearDeck(feet[i], board, inv, f.way, (1 - ease(f.w)), dt)
else f.way.over = true
f.way.out = nil
end end)
local off = {[0] = 0, 0, 0}
local own = 0
for i = 0, 1 do local L = LEG[i]
local f = C.foot[i]
local ft = feet[i]
local s = side(i)
local a = v3_add(hp, quat_rotTo(_s1, hq, OFFSET[L.top]))
local hf = quat_rot(hq, Z)
local hl = quat_rot(hq, X)
local fq = ft.q
local fp = ft.p
local toe = f.toe
for k = 0, 1 do local ff = quat_rot(fq, Z)
local o = (f.knee * 0.017453292519943295)
local d = quat_rot(quat_invTo(_s1, hq), v3_normTo(_s2, v3_subTo(_s3, fp, a)))
local kf = (if (d[1] > 0.98) then hf else quat_rot(hq, quat_rotTo(_s1, quat_betweenTo(_s2, DOWN, d), Z)))
local bend = J.m_map({[0] = 0, 1, 2}, function(n) return ((((hf[n] * 0.55) + (kf[n] * 0.2)) + (ff[n] * 0.65)) + ((hl[n] * s) * math.tan(o))) end)
f.way.keep = (k == 1)
twoBone(T, a, fp, up, low, bend, 1, f.way, hq, dt)
if (k and k ~= 0 and k ~= "") then break
end
local shin = T.d2
local dors = math.asin(_clamp(v3_dot(v3_mulTo(_s1, shin, -1), ff), -1, 1))
local over = (dors - 0.6)
if (over < 0.01) then continue
end
local lift = math.min(0.7, (over * 0.8))
local ball = v3_add(fp, quat_rotTo(_s1, fq, _k9))
local nq = quat_mul(fq, quat_xTo(_s1, lift))
fp = v3_add(ball, quat_rotTo(_s1, nq, _k10))
fq = nq
toe = (toe + (lift / 0.017453292519943295))
end
P[L.top] = a
P[L.mid] = T.mid
P[L["end"]] = T["end"]
if (f.grip > 0) then local w = ease(f.grip)
own = (own + w)
for n = 0, 2 do off[n] = (off[n] + ((T["end"][n] - fp[n]) * w))
end
end
Q[L.top] = aim(T.d1, T.h, L.rt)
Q[L.mid] = aim(T.d2, T.h, L.rm)
Q[L["end"]] = fq
P[L.tip] = v3_add(T["end"], quat_rotTo(_s1, fq, OFFSET[L.tip]))
Q[L.tip] = quat_mul(fq, quat_xTo(_s1, (-(_clamp(toe, -25, 60)) * 0.017453292519943295)))
end
if ((slack > 0) and (own and own ~= 0 and own ~= "")) then local m = v3_mul(off, (slack / math.max(1, own)))
board.p = v3_add(board.p, m)
J.m_forEach(C.hand, function(h, i) if (h.grip > 0) then hands[i].p = v3_add(hands[i].p, v3_mulTo(_s1, m, ease(h.grip)))
end end)
end
for i = 0, 1 do local A = ARM[i]
local h = C.hand[i]
local t = hands[i]
local s = side(i)
local c0 = v3_add(S.cp, quat_rotTo(_s1, cq, OFFSET[A.clav]))
local out0 = v3_norm(OFFSET[A.top])
local want = quat_rot(quat_invTo(_s1, cq), v3_normTo(_s2, v3_subTo(_s3, t.p, c0)))
local sw = quat_toVec(quat_betweenTo(_s1, out0, v3_normTo(_s2, v3_lerpTo(_s3, out0, want, 0.5))))
local sl = v3_len(sw)
sw = v3_mul(sw, (if (sl > 0.000001) then (math.min(0.42, (sl * 0.55)) / sl) else 0))
sw[0] = 0
if (want[1] < 0) then sw[2] = (sw[2] * 0.35)
end
local kq = quat_mul(cq, quat_fromVecTo(_s1, sw))
P[A.clav] = c0
Q[A.clav] = kq
local a = v3_add(c0, quat_rotTo(_s1, kq, OFFSET[A.top]))
local d = quat_rot(quat_invTo(_s1, cq), v3_normTo(_s2, v3_subTo(_s3, t.p, a)))
local back = math.max(0, -(d[2]))
local high = math.max(0, d[1])
local over = math.max(0, (-(d[0]) * s))
local e = h.elbow
local pole = {[0] = (s * ((((0.45 + (0.9 * back)) + (0.8 * high)) + (0.5 * over)) + (0.9 * e))), ((((-0.55 + (0.35 * back)) + (0.35 * high)) + (0.6 * e)) + (0.2 * over)), ((-0.75 + (1.05 * back)) + (0.35 * high))}
twoBone(T, a, t.p, arm, fore, quat_rot(cq, pole), -1, h.way, cq, dt)
P[A.top] = a
P[A.mid] = T.mid
P[A["end"]] = T["end"]
Q[A.top] = aim(T.d1, T.h, A.rt)
local fq = aim(T.d2, T.h, A.rm)
local loose = quat_mul(fq, quat_mulTo(_s1, quat_axisTo(_s2, A.axis, ((-s * h.twist) * 0.017453292519943295)), quat_zTo(_s3, ((-s * h.flex) * 0.017453292519943295))))
local w = math.max(ease(h.grip), h.turn)
local hdq = (if (w <= 0) then loose else (if (w >= 1) then t.q else quat_slerp(loose, t.q, w)))
local r = quat_mul(quat_invTo(_s1, fq), hdq)
if (r[3] < 0) then r = {[0] = -(r[0]), -(r[1]), -(r[2]), -(r[3])}
end
local tw = nearTurn((2 * math.atan2((((r[0] * A.axis[0]) + (r[1] * A.axis[1])) + (r[2] * A.axis[2])), r[3])), (if J_T(h.way.tw) then h.way.tw else 0))
local roll = _clamp(tw, -1.9, 1.9)
local most = (14 * dt)
if (h.way.roll ~= nil) then roll = (h.way.roll + _clamp((roll - h.way.roll), -most, most))
end
h.way.roll = roll
h.way.tw = _clamp(tw, -3.6, 3.6)
Q[A.mid] = quat_mul(fq, quat_axisTo(_s1, A.axis, (roll * 0.5)))
local bend = quat_toVec(quat_mulTo(_s1, quat_axisTo(_s2, A.axis, -tw), r))
local bl = v3_len(bend)
if (bl > 1.25) then bend = v3_mul(bend, (1.25 / bl))
end
if J_T(h.way.bend) then local d = v3_sub(bend, h.way.bend)
local l = v3_len(d)
if (l > most) then bend = v3_add(h.way.bend, v3_mulTo(_s1, d, (most / l)))
end
end
h.way.bend = bend
hdq = quat_mul(fq, quat_mulTo(_s1, quat_axisTo(_s2, A.axis, roll), quat_fromVecTo(_s3, bend)))
Q[A["end"]] = hdq
P[A.tip] = v3_add(T["end"], quat_rotTo(_s1, hdq, OFFSET[A.tip]))
Q[A.tip] = quat_mul(hdq, quat_zTo(_s1, ((-s * h.curl) * 0.017453292519943295)))
P[A.thumb] = v3_add(T["end"], quat_rotTo(_s1, hdq, OFFSET[A.thumb]))
Q[A.thumb] = quat_mul(hdq, quat_axisTo(_s1, A.axis, ((s * math.min(35, (h.curl * 0.5))) * 0.017453292519943295)))
end
pose.board.p = J_copy(board.p)
pose.board.q = J_copy(board.q)
return pose end
return {solve = solve}
