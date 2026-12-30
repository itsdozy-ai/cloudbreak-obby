--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/flipover.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local _k1 = {[0] = 0, 1, 0}
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local _k2 = {[0] = 0, 0, 1}
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function quat_axis(a, r) local s = math.sin((r / 2))
return {[0] = (a[0] * s), (a[1] * s), (a[2] * s), (math.cos((r / 2)))} end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.anim.deck)
local _t3 = require(script.Parent.Parent.anim.figure)
local over = _t3.over
local function tipOver(P, K, mv, p) local S = K.S
local M = K.M
local k = _clamp(p)
if ((not J_T(mv.invert) or (k <= 0)) or (k >= 1)) then M.tip = nil
return
end
if not J_T(M.tip) then local n = quat_rot(S.rot, _k1)
local h = {[0] = n[0], 0, n[2]}
local l = v3_len(h)
local z = quat_rot(S.rot, _k2)
M.tip = {out = (if (l > 0.35) then v3_mul(h, (1 / l)) else v3_norm(J_set3(_s1, z[0], 0, z[2]))), flip = quat_rot(S.rot, J_set3(_s1, K.mx, 0, 0))}
end
local now = quat_rot(S.rot, _k1)
local q
if (mv.flipAxis == "backward") then q = quat_axis(M.tip.flip, ((((-2 * math.pi) * _smooth(0, 1, k)) * K.mx) * K.mz))
else local o = M.tip.out
local line = v3_norm(v3_crossTo(_s1, _k1, o))
local up = math.atan2(now[1], v3_dot(now, o))
local bell = (_smooth(0.02, 0.46, k) * (1 - _smooth(0.54, 0.98, k)))
q = quat_axis(line, ((up + (58 * 0.017453292519943295)) * bell))
end
q = quat_mul(quat_invTo(_s1, S.rot), quat_mulTo(_s2, q, S.rot))
if (K.mx < 0) then q = {[0] = q[0], -(q[1]), -(q[2]), q[3]}
end
if (K.mz < 0) then q = {[0] = -(q[0]), -(q[1]), q[2], q[3]}
end
local at = {[0] = 0, 0.55, 0}
K.post(function(C) return over(C, q, at) end) end
return {tipOver = tipOver}
