--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/core/math.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_under(v) return math.ceil(v) - 1 end
local PI = math.pi
local TAU = (PI * 2)
local function clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function lerp(a, b, t) return (a + ((b - a) * t)) end
local function smooth(a, b, x) local t = clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function wrapAngle(a) a = math.fmod((a + PI), TAU)
return (if (a < 0) then (a + PI) else (a - PI)) end
local function rng(seed) return function() seed = J.int((seed + 1831565813))
local t = J.imul(J.bxor(seed, J.shr(seed, 15)), J.bor(1, seed))
t = J.bxor((t + J.imul(J.bxor(t, J.shr(t, 7)), J.bor(61, t))), t)
return (J.shr(J.bxor(t, J.shr(t, 14)), 0) / 4294967296) end end
local v3
v3 = {add = function(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end, sub = function(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end, mul = function(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end, mad = function(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end, dot = function(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end, cross = function(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end, len = function(a) return J_hypot3(a[0], a[1], a[2]) end, dist = function(a, b) return J_hypot3((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) end, norm = function(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end, lerp = function(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end, flat = function(a, n) local d = v3.dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end}
local quat
quat = {id = function() return {[0] = 0, 0, 0, 1} end, axis = function(a, r) local s = math.sin((r / 2))
return {[0] = (a[0] * s), (a[1] * s), (a[2] * s), (math.cos((r / 2)))} end, x = function(r) return {[0] = math.sin((r / 2)), 0, 0, (math.cos((r / 2)))} end, y = function(r) return {[0] = 0, math.sin((r / 2)), 0, (math.cos((r / 2)))} end, z = function(r) return {[0] = 0, 0, math.sin((r / 2)), (math.cos((r / 2)))} end, mul = function(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end, inv = function(q) return {[0] = -(q[0]), -(q[1]), -(q[2]), q[3]} end, norm = function(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end, rot = function(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end, slerp = function(a, b, t) local d = ((((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) + (a[3] * b[3]))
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
return quat.norm({[0] = ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q)), ((a[3] * p) + (b[3] * q))}) end, between = function(a, b) local d = v3.dot(a, b)
if (d < -0.999999) then local n = v3.norm((if (math.abs(a[0]) < 0.9) then v3.cross(a, {[0] = 1, 0, 0}) else v3.cross(a, {[0] = 0, 1, 0})))
return {[0] = n[0], n[1], n[2], 0}
end
local c = v3.cross(a, b)
return quat.norm({[0] = c[0], c[1], c[2], (1 + d)}) end, basis = function(x, y, z) local t = ((x[0] + y[1]) + z[2])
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
return {[0] = ((z[0] + x[2]) / s), ((z[1] + y[2]) / s), (s / 4), ((x[1] - y[0]) / s)} end, look = function(fwd, up) local y = v3.norm(up)
local x = v3.norm(v3.cross(y, fwd))
return quat.basis(x, y, v3.cross(x, y)) end, toVec = function(q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then return {[0] = 0, 0, 0}
end
local a = ((2 * math.atan2(s, q[3])) / s)
return {[0] = (q[0] * a), (q[1] * a), (q[2] * a)} end, fromVec = function(v) local a = v3.len(v)
return (if (a < 1e-9) then {[0] = 0, 0, 0, 1} else quat.axis({[0] = (v[0] / a), (v[1] / a), (v[2] / a)}, a)) end}
local mat4 = {id = function() return J.zeros({[0] = 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}) end, trs = function(p, q, s, out) if q == nil then q = {[0] = 0, 0, 0, 1} end
if s == nil then s = 1 end
if out == nil then out = J.zeros(16) end
local x, y, z, w = q[0], q[1], q[2], q[3]
local _t1 = (if (J.typeof(s) == "number") then {[0] = s, s, s} else s)
local a, b, c = _t1[0], _t1[1], _t1[2]
out[0] = ((1 - (2 * ((y * y) + (z * z)))) * a)
out[1] = ((2 * ((x * y) + (z * w))) * a)
out[2] = ((2 * ((x * z) - (y * w))) * a)
out[3] = 0
out[4] = ((2 * ((x * y) - (z * w))) * b)
out[5] = ((1 - (2 * ((x * x) + (z * z)))) * b)
out[6] = ((2 * ((y * z) + (x * w))) * b)
out[7] = 0
out[8] = ((2 * ((x * z) + (y * w))) * c)
out[9] = ((2 * ((y * z) - (x * w))) * c)
out[10] = ((1 - (2 * ((x * x) + (y * y)))) * c)
out[11] = 0
out[12] = p[0]
out[13] = p[1]
out[14] = p[2]
out[15] = 1
return out end, mul = function(a, b, out) if out == nil then out = J.zeros(16) end
for c = 0, 15, 4 do local x = b[c]
local y = b[(c + 1)]
local z = b[(c + 2)]
local w = b[(c + 3)]
for r = 0, 3 do out[(c + r)] = ((((a[r] * x) + (a[(4 + r)] * y)) + (a[(8 + r)] * z)) + (a[(12 + r)] * w))
end
end
return out end, point = function(m, v) return {[0] = ((((m[0] * v[0]) + (m[4] * v[1])) + (m[8] * v[2])) + m[12]), ((((m[1] * v[0]) + (m[5] * v[1])) + (m[9] * v[2])) + m[13]), ((((m[2] * v[0]) + (m[6] * v[1])) + (m[10] * v[2])) + m[14])} end, inv = function(m, o) if o == nil then o = J.zeros(16) end
local a, b, c, d, e, f, g, h, i, j, k, l, n, p, q, r = m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12], m[13], m[14], m[15]
local A = ((a * f) - (b * e))
local B = ((a * g) - (c * e))
local C = ((a * h) - (d * e))
local D = ((b * g) - (c * f))
local E = ((b * h) - (d * f))
local F = ((c * h) - (d * g))
local G = ((i * p) - (j * n))
local H = ((i * q) - (k * n))
local I = ((i * r) - (l * n))
local J_ = ((j * q) - (k * p))
local K = ((j * r) - (l * p))
local L = ((k * r) - (l * q))
local t = (1 / ((((((A * L) - (B * K)) + (C * J_)) + (D * I)) - (E * H)) + (F * G)))
J.m_set(o, {[0] = ((((f * L) - (g * K)) + (h * J_)) * t), ((((c * K) - (b * L)) - (d * J_)) * t), ((((p * F) - (q * E)) + (r * D)) * t), ((((k * E) - (j * F)) - (l * D)) * t), ((((g * I) - (e * L)) - (h * H)) * t), ((((a * L) - (c * I)) + (d * H)) * t), ((((q * C) - (n * F)) - (r * B)) * t), ((((i * F) - (k * C)) + (l * B)) * t), ((((e * K) - (f * I)) + (h * G)) * t), ((((b * I) - (a * K)) - (d * G)) * t), ((((n * E) - (p * C)) + (r * A)) * t), ((((j * C) - (i * E)) - (l * A)) * t), ((((f * H) - (e * J_)) - (g * G)) * t), ((((a * J_) - (b * H)) + (c * G)) * t), ((((p * B) - (n * D)) - (q * A)) * t), ((((i * D) - (j * B)) + (k * A)) * t)})
return o end, perspective = function(fovY, aspect, near, far) local f = (1 / math.tan((fovY / 2)))
local d = (1 / (near - far))
return J.zeros({[0] = (f / aspect), 0, 0, 0, 0, f, 0, 0, 0, 0, ((far + near) * d), -1, 0, 0, (((2 * far) * near) * d), 0}) end, ortho = function(l, r, b, t, n, f) return J.zeros({[0] = (2 / (r - l)), 0, 0, 0, 0, (2 / (t - b)), 0, 0, 0, 0, (-2 / (f - n)), 0, (-((r + l)) / (r - l)), (-((t + b)) / (t - b)), (-((f + n)) / (f - n)), 1}) end, view = function(eye, at, up) if up == nil then up = {[0] = 0, 1, 0} end
local z = v3.norm(v3.sub(eye, at))
local x = v3.norm(v3.cross(up, z))
local y = v3.cross(z, x)
return J.zeros({[0] = x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -(v3.dot(x, eye)), -(v3.dot(y, eye)), -(v3.dot(z, eye)), 1}) end}
return {PI = PI, TAU = TAU, clamp = clamp, lerp = lerp, smooth = smooth, damp = damp, wrapAngle = wrapAngle, rng = rng, v3 = v3, quat = quat, mat4 = mat4}
