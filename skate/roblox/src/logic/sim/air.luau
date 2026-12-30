--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/air.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function v3_madTo(o, a, b, s) o[0], o[1], o[2] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s)); return o end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function v3_cross(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_under(v) return math.ceil(v) - 1 end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local function v3_flat(a, n) local d = v3_dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local _k1 = {[0] = 1, 0, 0}
local _k2 = {[0] = 0, 1, 0}
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
local function J_set4(o, a, b, c, d) o[0], o[1], o[2], o[3] = a, b, c, d; return o end
local _quat_between1 = {[0] = 0, 0, 0, 0}
local function quat_between(a, b) local d = v3_dot(a, b)
if (d < -0.999999) then local n = v3_norm((if (math.abs(a[0]) < 0.9) then v3_crossTo(_quat_between1, a, _k1) else v3_crossTo(_quat_between1, a, _k2)))
return {[0] = n[0], n[1], n[2], 0}
end
local c = v3_cross(a, b)
return quat_norm(J_set4(_quat_between1, c[0], c[1], c[2], (1 + d))) end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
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
local _k3 = {[0] = 0.1, 0.75}
local function v3_lerpTo(o, a, b, t) o[0], o[1], o[2] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t)); return o end
local function quat_normTo(o, q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
o[0], o[1], o[2], o[3] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l); return o end
local _quat_betweenTo1 = {[0] = 0, 0, 0, 0}
local function quat_betweenTo(o, a, b) local d = v3_dot(a, b)
if (d < -0.999999) then local n = v3_norm((if (math.abs(a[0]) < 0.9) then v3_crossTo(_quat_betweenTo1, a, _k1) else v3_crossTo(_quat_betweenTo1, a, _k2)))
o[0], o[1], o[2], o[3] = n[0], n[1], n[2], 0; return o
end
local c = v3_cross(a, b)
return quat_normTo(o, J_set4(_quat_betweenTo1, c[0], c[1], c[2], (1 + d))) end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
local angleAbout = _t2.angleAbout
local bend = _t2.bend
local hermite = _t2.hermite
local hermiteV = _t2.hermiteV
local mode = _t2.mode
local shift = _t2.shift
local pick = _t2.pick
local ahead = _t2.ahead
local bodySign = _t2.bodySign
local deg = _t2.deg
local rad = _t2.rad
local _t3 = require(script.Parent.Parent.links)("sim/ride")
local _t4 = require(script.Parent.Parent.links)("sim/edges")
local _t5 = require(script.Parent.Parent.links)("sim/foot")
local function level(d) return v3_norm(J_set3(_s1, d[0], 0, d[2])) end
local function fallTime(vy, dy, g) local q = ((vy * vy) + ((2 * g) * dy))
return (if (q < 0) then 0 else ((vy + math.sqrt(q)) / g)) end
local function bufferTrick(m, kind, I) return {kind = kind, dir = I.dir, taps = (if J_T(I.taps) then I.taps else _t3.taps(m, kind)), special = I.special} end
local function planTo(m, F, kind, vT) local T = m.T
local g = T.g
local tf = fallTime(m.vel[1], (m.p[1] - F.p[1]), g)
if not (tf > 0.04) then return nil
end
local vy = (m.vel[1] - (g * tf))
local n = F.n
local tan = level(F.tan)
local v1
if (kind == "deck") then v1 = v3_mul(F.out, -(_clamp(-(v3_dot(m.vel, F.out)), 1.6, 2.6)))
else local b = (-(((vy * n[1]) + (vT * v3_dot(tan, n)))) / math.max(0.3, v3_dot(F.out, n)))
v1 = v3_add(v3_mulTo(_s1, tan, vT), v3_mulTo(_s2, F.out, _clamp(b, -1, 9)))
end
local v0 = {[0] = m.vel[0], 0, m.vel[2]}
local most = (if (kind == "vert") then (1.7 / tf) else 9)
local a = -(v3_dot(v0, F.out))
if (a > most) then v0[0] = (v0[0] + (F.out[0] * (a - most)))
v0[2] = (v0[2] + (F.out[2] * (a - most)))
end
return {kind = kind, t = 0, tf = tf, p0 = J_copy(m.p), vy = m.vel[1], v0 = v0, p1 = F.p, v1 = v1, n0 = J_copy(m.n), n1 = n, out = F.out, tan = tan, mat = F.mat, vT = vT, tall = _smooth(0.35, 1.3, tf), drift = (if (kind == "vert") then (T.vert.drift * _smooth(0.3, 1.2, tf)) else 0)} end
local function spine(m, e) if (not (e and e ~= 0 and e ~= "") or (m.vel[1] < 1.6)) then return nil
end
local W = m.W
local T = m.T
local p = m.p
local a = W.edgeAt(e.edge, e.u)
local o = level(a.out)
local tan = level(a.tan)
local vT = v3_dot(m.vel, tan)
local half = (T.vert.spine / 2)
local best = nil
for _, k in J_each(W.edgesNear(v3_mad(v3_madTo(_s1, p, tan, (((vT * 2) * m.vel[1]) / T.g)), o, -half), (half + 0.4))) do if ((k.edge.type ~= "coping") or (k.edge == e.edge)) then continue
end
local b = W.edgeAt(k.edge, k.u)
local o2 = level(b.out)
if (((v3_dot(o2, o) > -0.4) or (v3_dot(v3_subTo(_s1, k.p, p), o) > 0.1)) or (math.abs((k.p[1] - p[1])) > 1)) then continue
end
if (not (best and best ~= 0 and best ~= "") or (k.d < best.d)) then best = {d = k.d, lip = J_copy(b.p), o2 = o2, tan = J_copy(b.tan)}
end
end
if not (best and best ~= 0 and best ~= "") then return nil
end
local F = _t3.faceAt(m, best.lip, best.o2, (if (v3_dot(best.tan, tan) < 0) then v3_mul(best.tan, -1) else best.tan), (T.vert.depth + 0.1))
return (if (F and F ~= 0 and F ~= "") then planTo(m, F, "spine", vT) else F) end
local function back(m, e) local T = m.T
local p = m.p
local vel = m.vel
local W = m.W
local D = T.vert.depth
if not (e and e ~= 0 and e ~= "") then local o = level(m.n)
local tan = v3_cross(UP, o)
local vT = v3_dot(vel, tan)
local F = nil
for _, d in J_next, {[0] = D, 0.45, 0.2, n = 3}, -1 do local s = (vT * fallTime(vel[1], d, T.g))
if J_T((function() F = (function() local _t6 = _t3.faceAt(m, v3_mad(p, tan, s), o, tan, d); return if J_T(_t6) then _t6 else _t3.faceAt(m, p, o, tan, d) end)(); return F end)()) then break
end
end
return (if (F and F ~= 0 and F ~= "") then planTo(m, F, "vert", vT) else F)
end
local E = e.edge
local vT = v3_dot(vel, level(W.edgeAt(E, e.u).tan))
for _, d in J_next, {[0] = D, 0.42, 0.55, 0.2, n = 4}, -1 do local tf = fallTime(vel[1], d, T.g)
local u = (e.u + (vT * tf))
local F = nil
for i = 0, 1 do local q = W.edgeAt(E, u).p[1]
tf = J_either(fallTime(vel[1], ((p[1] - q) + d), T.g), (tf * 0.6))
u = (e.u + (vT * tf))
end
local past = (if J_T(E.closed) then 0 else (if (u < 0) then u else (if (u > J_len(E)) then (u - J_len(E)) else 0)))
local c = W.edgeAt(E, u)
local o = level(c.out)
if not (past and past ~= 0 and past ~= "") then F = _t3.faceAt(m, c.p, o, c.tan, d)
else local t = J_copy(c.tan)
local q = v3_mad(c.p, t, past)
local other = J.m_find(W.edgesNear(q, 1.4), function(k) return (((k.edge.type == "coping") and (k.edge ~= E)) and (math.abs((k.p[1] - q[1])) < 0.7)) end)
if (other and other ~= 0 and other ~= "") then local k = W.edgeAt(other.edge, _clamp(other.u, 0.25, math.max(0.25, (J_len(other.edge) - 0.25))))
F = _t3.faceAt(m, k.p, level(k.out), (if (v3_dot(k.tan, t) < 0) then v3_mul(k.tan, -1) else k.tan), d)
end
F = (if (F and F ~= 0 and F ~= "") then F else _t3.faceAt(m, q, o, t, d))
if not (F and F ~= 0 and F ~= "") then local v = W.edgeAt(E, _clamp(u, 0.35, (J_len(E) - 0.35)))
F = _t3.faceAt(m, v.p, level(v.out), v.tan, d)
if (F and F ~= 0 and F ~= "") then return planTo(m, F, "vert", _clamp(vT, -0.6, 0.6))
end
end
end
local plan = (if (F and F ~= 0 and F ~= "") then planTo(m, F, "vert", vT) else F)
if (plan and plan ~= 0 and plan ~= "") then return plan
end
end
return nil end
local function predict(m) local W = m.W
local T = m.T
local h = W.hit
local g = T.g
local step = 0.06
local v = J_copy(m.vel)
local p = v3_mad(m.p, m.n, 0.04)
do local t = 0
local _t7 = false
while true do
if _t7 then t = (t + step) end
_t7 = true
if not (t < 4) then break end
do local q = {[0] = (p[0] + (v[0] * step)), ((p[1] + (v[1] * step)) - (((g / 2) * step) * step)), (p[2] + (v[2] * step))}
local d = v3_sub(q, p)
local l = J_either(v3_len(d), 0.000001)
if J_T(W.cast(p[0], p[1], p[2], (d[0] / l), (d[1] / l), (d[2] / l), l)) then local k = (h.t / l)
if not ((h.ny < 0.2) and (t < 0.03)) then return {t = (t + (k * step)), p = {[0] = h.x, h.y, h.z}, n = {[0] = h.nx, h.ny, h.nz}, v = {[0] = v[0], (v[1] - ((g * k) * step)), v[2]}, mat = h.mat}
end
end
p = q
v[1] = (v[1] - (g * step)) end
end end
return nil end
local function begin(m) local S = m.S
local F = m.fly
F.glide = false
if (S.mode == "air") then S.modeT = 0
end
mode(m, "air")
S.hold = nil
S.drop = nil
S.air = {t = 0, height = 0, peak = 0, body = 0, left = (if J_T(F.plan) then F.plan.tf else (if J_T(F.land) then F.land.t else 3))}
S.ground = (if (J_T(F.plan) and (F.plan.kind == "vert")) then {n = m.n, mat = m.mat, slope = math.acos(_clamp(m.n[1], -1, 1)), vert = true, wall = false} else nil) end
local function takeoff(m, _t8) if _t8 == nil then _t8 = {} end
local _t9 = _t8.popped; if _t9 == nil then _t9 = false end
local popped = _t9
local _t10 = _t8.power; if _t10 == nil then _t10 = 0 end
local power = _t10
local _t11 = _t8.plan; if _t11 == nil then _t11 = nil end
local plan = _t11
local _t12 = _t8.windUp; if _t12 == nil then _t12 = 0 end
local windUp = _t12
local _t13 = _t8.hop; if _t13 == nil then _t13 = false end
local hop = _t13
local _t14 = _t8.foot; if _t14 == nil then _t14 = nil end
local foot = _t14
local _t15 = _t8.quiet; if _t15 == nil then _t15 = false end
local quiet = _t15
local S = m.S
local T = m.T
local F = (function() m.fly = {t = 0, y0 = m.p[1], top = m.p[1], from = J_copy(m.p), w = 0, yaw = 0, extra = 0, used = false, want = nil, plan = plan, popped = popped, glide = false, land = nil, look = 0, upHeld = true, foot = foot, side = 0}; return m.fly end)()
if (J_T(m.next) and (math.abs(windUp) > 0.25)) then F.hush = true
windUp = 0
end
if ((popped and popped ~= 0 and popped ~= "") and (math.abs(windUp) > 0.3)) then F.w = ((-windUp * T.air.spinMax) * T.air.windUp)
F.used = true
end
if not (plan and plan ~= 0 and plan ~= "") then for i = 0, 2 do m.dp[i] = (m.dp[i] - (m.n[i] * 0.006))
end
m.p = v3_mad(m.p, m.n, 0.006)
F.land = predict(m)
end
local L = F.land
local drop = (if (L and L ~= 0 and L ~= "") then (m.p[1] - L.p[1]) else 9)
if ((((((not (popped and popped ~= 0 and popped ~= "") and not (plan and plan ~= 0 and plan ~= "")) and not (quiet and quiet ~= 0 and quiet ~= "")) and (L and L ~= 0 and L ~= "")) and (L.t < 0.2)) and (v3_dot(L.n, m.n) > 0.75)) and (S.mode ~= "air")) then F.glide = true
end
if (((((((((not (popped and popped ~= 0 and popped ~= "") and not (plan and plan ~= 0 and plan ~= "")) and not (hop and hop ~= 0 and hop ~= "")) and not (quiet and quiet ~= 0 and quiet ~= "")) and (drop > 0.09)) and (drop < 0.7)) and (L and L ~= 0 and L ~= "")) and (L.t < 0.45)) and (L.n[1] > 0.9)) and (m.n[1] > 0.9)) then m.rough = (m.rough + 1)
if ((m.rough > (if J_T(m.A.softFall) then 3.4 else 2.4)) and (m.v > 1.6)) then S.vel = m.vel
m.fly = nil
return _t5.bail(m, "stairs")
end
end
if ((J_T(m.queue) and not J_T(m.queue.none)) and not J_T(m.next)) then m.next = J.assign({}, m.queue, J.all({t = (S.time + 0.3)}, {"t"}))
end
S.push = nil
S.revert = nil
S.crouch = 0
m.charge = 0
m.queue = nil
m.foot = nil
m.sliding = false
m.offT = 0
if J_T(m.slideOn) then m.slideOn = false
m.bus.emit("slide", {on = false})
end
if (popped and popped ~= 0 and popped ~= "") then S.popT = 0
m.bus.emit("pop", {power = power, pos = J_copy(S.pos), pop = S.pop})
end
if not J_T(F.glide) then begin(m)
end end
local function launch(m, power, I) if ((not (power and power ~= 0 and power ~= "") and J_T(m.queue)) and (m.n[1] > 0.85)) then local q = m.queue
m.queue = nil
return _t3.pop(m, (if J_T(q.none) then 0.3 else m.T.pop.flip), I, (if J_T(q.none) then nil else q))
end
local T = m.T
local V = T.vert
m.lipPop = nil
local wind = (if ((power and power ~= 0 and power ~= "") and not J_T(I.special)) then I.x else 0)
m.vel = v3_mul(m.dir, m.v)
if (((J_T(I.grind) or J_T(m.want)) and (m.n[1] < 0.8)) and J_T(_t4.lockNear(m, I, 0.5, true))) then return
end
local e = (if ((m.n[1] < 0.8) and (m.dir[1] > 0.15)) then J.m_find(m.W.edgesNear(m.p, 0.5), function(e) return (e.edge.type == "coping") end) else false)
if ((m.dir[1] > 0.15) and (m.n[1] < (if (e and e ~= 0 and e ~= "") then V.steep else V.steepBare))) then m.vel[1] = (m.vel[1] + (if (power and power ~= 0 and power ~= "") then _lerp(T.pop.vertLow, T.pop.vertHigh, power) else 0))
local plan = (function() local _t16 = (if (I.y > 0.5) then spine(m, e) else false); return if J_T(_t16) then _t16 else back(m, e) end)()
if (plan and plan ~= 0 and plan ~= "") then return takeoff(m, {popped = (power > 0), power = power, plan = plan, windUp = wind})
end
end
if (power and power ~= 0 and power ~= "") then m.vel[1] = (m.vel[1] + (math.sqrt(((2 * T.g) * _lerp(T.pop.low, T.pop.high, power))) * 0.8))
end
if (m.v < T.ride.dropSpeed) then m.vel = v3_mad(m.vel, m.dir, (T.ride.dropSpeed - m.v))
end
takeoff(m, {popped = (power > 0), power = power, windUp = wind}) end
local function toDeck(m) local W = m.W
local T = m.T
local p = m.p
local fly = m.fly
local P = fly.plan
local o = P.out
local h = W.hit
local away = (v3_dot(v3_subTo(_s1, p, P.p0), o) + T.vert.deck)
if ((not J_T(W.cast((p[0] - (o[0] * away)), (p[1] + 0.6), (p[2] - (o[2] * away)), 0, -1, 0, 8)) or (h.ny < 0.93)) or (math.abs((h.y - P.p0[1])) > 0.35)) then return
end
local q = planTo(m, {p = {[0] = h.x, h.y, h.z}, n = {[0] = h.nx, h.ny, h.nz}, out = o, tan = P.tan, mat = h.mat}, "deck", P.vT)
if ((q and q ~= 0 and q ~= "") and (q.tf > 0.2)) then fly.plan = q
fly.want = nil
m.S.ground = nil
end end
local function turnBody(m, r) m.q = quat_mul(quat_axisTo(_s1, m.n, r), m.q)
m.fly.yaw = (m.fly.yaw + r) end
local function spins(m, I, dt, leftT) local S = m.S
local T = m.T
local A = m.A
local F = m.fly
local P = F.plan
local K = T.air
local u = m.n
if (math.abs(I.x) < 0.25) then F.hush = false
elseif (J_T(I.special) and not (((if J_T(F.spun) then F.spun else 0) > 0.12) or (math.abs(F.w) > 3.5))) then F.hush = true
end
local x = (if (J_T(F.hush) or (math.abs(I.x) < 0.25)) then 0 else ((I.x - (math.sign(I.x) * 0.15)) / 0.85))
local vert = (if (P and P ~= 0 and P ~= "") then (P.kind == "vert") else P)
local n1 = (if (P and P ~= 0 and P ~= "") then P.n1 else (if J_T(F.land) then F.land.n else UP))
local v1 = (if (P and P ~= 0 and P ~= "") then {[0] = P.v1[0], (P.vy - (T.g * P.tf)), P.v1[2]} else (if J_T(F.land) then F.land.v else m.vel))
local way = v3_flat(v1, n1)
local f1 = quat_rot(quat_between(u, n1), ahead(m))
local c = nil
if (x ~= 0) then F.used = true
F.spun = ((if J_T(F.spun) then F.spun else 0) + dt)
F.letGo = false
elseif J_T(F.used) then F.letGo = true
end
if (v3_len(way) > 0.6) then local off = (angleAbout(f1, way, n1) - F.extra)
local guess
if (x ~= 0) then guess = ((F.w * leftT) * 0.92)
elseif J_T(F.used) then guess = ((F.w * leftT) * 0.6)
elseif ((vert and vert ~= 0 and vert ~= "") and (I.y > -0.5)) then if not J_T(F.side) then local s = v3_dot(v3_crossTo(_s1, u, ahead(m)), v3_mulTo(_s2, P.tan, P.vT))
F.side = (if (math.abs(s) > 0.25) then (math.sign(s) * S.travel) else (if (math.abs(m.turn) > 0.1) then math.sign(m.turn) else (if (S.stance == "goofy") then -1 else 1)))
end
guess = ((if (S.travel > 0) then (F.side * math.pi) else 0) - F.yaw)
else guess = (-(F.yaw) * 0.5)
end
local best = math.huge
for k = -8, 8 do local q = (off + (k * math.pi))
local d = (math.abs((q - guess)) - (if ((F.want ~= nil) and (math.abs(((F.yaw + q) - F.want)) < 0.3)) then 0.4 else 0))
if (d < best) then best = d
c = q
end
end
F.want = (F.yaw + c)
local miss = math.abs((c - guess))
if J_T((if (x ~= 0) then ((leftT > A.pullT) or (miss > A.pull)) else (if (miss > A.free) then F.used else false))) then c = nil
end
end
local most = ((if (((vert and vert ~= 0 and vert ~= "") or ((P and P ~= 0 and P ~= "") and (P.tf > 1.1))) or ((F.top - F.y0) > 1.2)) then K.spinVert else K.spinMax) * (if ((J_T(S.trick) and (S.trick.kind == "grab")) and J_T(S.trick.hold)) then K.spinTuck else 1))
local a
if ((x ~= 0) and (c == nil)) then a = _clamp((((-x * most) - F.w) * 14), -(K.spinUp), K.spinUp)
elseif (c ~= nil) then local t = math.max(0.05, leftT)
a = _clamp((((6 * c) - ((4 * F.w) * t)) / (t * t)), -60, 60)
else a = _clamp((-(F.w) * 5), -(K.spinDown), K.spinDown)
end
F.w = _clamp((F.w + (a * dt)), (-most * 1.15), (most * 1.15))
turnBody(m, (F.w * dt))
S.spin = F.w end
local function startTrick(m, q, leftT) local S = m.S
local T = m.T
local K = T.trick
local def = (function() local _t17 = (if J_T(q.def) then q.def else (if J_T(q.special) then pick(m, "special", q.dir) else q.special)); return if J_T(_t17) then _t17 else pick(m, q.kind, q.dir, q.taps) end)()
if not (def and def ~= 0 and def ~= "") then return
end
if (((math.abs(J_either(((if J_T(def.move) then def.move else {})).body, 0)) / 360) * K.bodyTurn) > (leftT - 0.1)) then q = J.assign({}, q, {special = false})
def = pick(m, q.kind, q.dir, 1)
if (not (def and def ~= 0 and def ~= "") or (((math.abs(J_either(((if J_T(def.move) then def.move else {})).body, 0)) / 360) * K.bodyTurn) > (leftT - 0.1))) then return
end
end
local v = (if J_T(def.move) then def.move else {})
local grab = (def.family == "grab")
local body = (rad((if J_T(v.body) then v.body else 0)) * bodySign(S))
local turns = math.max(math.abs((if J_T(v.roll) then v.roll else 0)), (math.abs((if J_T(v.shuv) then v.shuv else 0)) / 300), math.abs((if J_T(v.pitch) then v.pitch else 0)), 1)
local dur = K.reach
if not grab then dur = (if J_T(v.dur) then v.dur else _clamp((K.short + (0.11 * (turns - 1))), K.short, K.long))
if (math.abs((if J_T(v.body) then v.body else 0)) > 90) then dur = math.max(dur, ((math.abs(v.body) / 360) * 0.52))
end
dur = math.max((K.tight * math.max(1, (turns * 0.62))), math.min(dur, ((leftT - 0.1) * 0.92)))
end
S.trick = {def = def, t = 0, dur = dur, p = 0, caught = false, hold = grab, kind = (if grab then "grab" else (if J_T(v.late) then "late" else "flip")), by = q.kind, special = (not not J_T(q.special))}
m.bodyTo = body
m.bodyAt = 0
m.bodyP0 = 0
m.fly.extra = body
if (body ~= 0) then m.fly.used = true
end
m.startTime = S.time
m.bus.emit("trick", {def = def, kind = S.trick.kind, instead = (not not J_T(q.instead))}) end
local function tricks(m, I, dt, leftT) local S = m.S
local T = m.T
local A = m.A
local K = T.trick
local F = m.fly
local t = S.trick
if ((((J_T(I.pressed.flip) or J_T(I.pressed.grab)) or J_T(I.pressed.special)) and (math.abs(I.x) > 0.25)) and not (((if J_T(F.spun) then F.spun else 0) > 0.12) or (math.abs(F.w) > 3.5))) then F.hush = true
F.w = (F.w * 0.3)
if (math.abs(F.yaw) < 0.4) then F.used = false
end
end
if (((J_T(I.pressed.grab) and (t and t ~= 0 and t ~= "")) and (t.kind == "foot")) and ((S.time - (if J_T(m.taps.foot) then m.taps.foot.t else -9)) < K.twoTap)) then _t3.secondFoot(m, I)
return
end
for _, kind in J_next, {[0] = "flip", "grab"}, -1 do if J_T(I.pressed[kind]) then local q = bufferTrick(m, kind, I)
if ((((((t and t ~= 0 and t ~= "") and (t.by == kind)) and (q.taps == 2)) and (t.p < 0.45)) and ((S.time - m.startTime) < K.twoTap)) and not J_T(q.special)) then local def = pick(m, kind, q.dir, 2)
local at = t.p
if ((def and def ~= 0 and def ~= "") and (def.id ~= t.def.id)) then startTrick(m, J.assign({}, q, J.all({def = def, instead = true}, {"def"})), leftT)
t = S.trick
if (t.kind ~= "grab") then t.p = (at * 0.6)
t.t = (t.p * t.dur)
end
end
else m.next = J.assign({}, q, J.all({t = (S.time + K.wait)}, {"t"}))
end
end
end
if ((J_T(I.pressed.special) and not J_T(I.pressed.flip)) and not J_T(I.pressed.grab)) then local def = pick(m, "special", I.dir)
if (def and def ~= 0 and def ~= "") then if J.m_test(J.regex("grind|slide|lip|^plant", ""), def.family) then m.want = {def = def, t = 1.2}
else m.next = {kind = (if (def.family == "grab") then "grab" else "flip"), dir = I.dir, def = def, special = true, t = (S.time + K.wait)}
end
end
end
if J_T(m.next) then if (S.time > m.next.t) then m.next = nil
elseif (((F.t > 0.03) and (leftT > 0.16)) and ((not (t and t ~= 0 and t ~= "") or J_T((if (t.kind == "grab") then (not J_T(t.hold)) else t.caught))) or ((t.kind == "foot") and (t.p > 0.6)))) then local q = m.next
m.next = nil
startTrick(m, q, leftT)
t = S.trick
end
end
if not (t and t ~= 0 and t ~= "") then return
end
t.t = (t.t + dt)
if (t.kind == "grab") then local keep = (if J_T(t.special) then J_either((if J_T(I.special) then I.special else I.grab), (t.t < 0.5)) else (if J_T(I.grab) then I.grab else (t.t < 0.24)))
if (J_T(t.hold) and (not (keep and keep ~= 0 and keep ~= "") or ((leftT < 0.15) and (m.level ~= "real")))) then t.hold = false
end
if J_T(t.hold) then t.p = math.min(1, (t.p + (dt / K.reach)))
if (t.p >= 1) then t.caught = true
end
else t.p = math.max(0, (t.p - (dt / K.letGo)))
if (t.p <= 0) then S.trick = nil
end
end
elseif (t.kind == "foot") then if not J_T(F.whole) then F.whole = math.max(0.25, (leftT - 0.1))
local b = (rad(J_either(((if J_T(t.def.move) then t.def.move else {})).body, 0)) * bodySign(S))
m.bodyTo = b
m.bodyAt = 0
m.bodyP0 = t.p
F.extra = b
if (b ~= 0) then F.used = true
end
end
t.p = math.min(1, (t.p + ((dt * 0.75) / F.whole)))
if ((t.p > 0.9) and not J_T(t.caught)) then t.caught = true
t["end"] = t.t
m.bus.emit("catch", {def = t.def})
end
else local need = ((1 - t.p) * t.dur)
local have = (leftT - 0.07)
local k = (if (need > have) then _clamp((need / math.max(0.02, have)), 1, A.hurry) else 1)
t.p = math.min(1, (t.p + ((dt / t.dur) * k)))
if ((t.p >= K.caughtAt) and not J_T(t.caught)) then t.caught = true
t["end"] = t.t
m.bus.emit("catch", {def = t.def})
end
end
if J_T(m.bodyTo) then local at = (m.bodyTo * _smooth((m.bodyP0 + 0.02), 0.96, (if (t.kind == "grab") then math.min(1, (t.t / 0.6)) else t.p)))
if (math.abs(at) > math.abs(m.bodyAt)) then turnBody(m, (at - m.bodyAt))
m.bodyAt = at
F.extra = (m.bodyTo - at)
end
end
if (((J_T(S.trick) and (t.kind ~= "grab")) and (t.p >= 1)) and ((t.t - t["end"]) > K.keep)) then S.trick = nil
end
if not J_T(S.trick) then m.bodyTo = 0
F.extra = 0
end end
local function blocked(m, a) local d = v3_sub(m.p, a)
local l = v3_len(d)
return (if (l > 0.00001) then m.W.cast(a[0], a[1], a[2], (d[0] / l), (d[1] / l), (d[2] / l), (l + 0.02)) else false) end
local function touch(m, hit, I) local S = m.S
local T = m.T
local A = m.A
local F = m.fly
local n = hit.n
local v = m.vel
local vn = math.max(0, -(v3_dot(v, n)))
local vt = v3_mad(v, n, -(v3_dot(v, n)))
local speed = v3_len(vt)
local f = v3_norm(v3_flatTo(_s1, quat_rotTo(_s2, quat_between(m.n, n), ahead(m)), n))
local quiet = F.glide
local t = S.trick
local travel = S.travel
local miss = 0
if (speed > 0.25) then travel = (if (v3_dot(f, vt) >= 0) then 1 else -1)
miss = math.acos(_clamp((math.abs(v3_dot(f, vt)) / speed), 0, 1))
end
local tilt = math.acos(_clamp(v3_dot(m.n, n), -1, 1))
local flip = (if (t and t ~= 0 and t ~= "") then ((t.kind == "flip") or (t.kind == "late")) else t)
if not (quiet and quiet ~= 0 and quiet ~= "") then local cause = nil
if ((flip and flip ~= 0 and flip ~= "") and (t.p < A.caught)) then cause = "uncaught"
elseif ((((t and t ~= 0 and t ~= "") and (t.kind == "grab")) and J_T(t.hold)) and (m.level == "real")) then cause = "grab"
elseif (((miss > A.yaw) and (speed > 1.6)) and not (J_T(F.letGo) and (m.level == "easy"))) then cause = "sideways"
elseif (tilt > A.tilt) then cause = "tilt"
elseif (vn > A.impact) then cause = "slam"
end
if (cause and cause ~= 0 and cause ~= "") then S.vel = v
m.p = v3_mad(hit.p, n, 0.03)
return _t5.bail(m, cause, {n = n, mat = hit.mat})
end
end
m.fly = nil
m.n = n
m.mat = hit.mat
shift(m, J_copy(hit.p), quat_look(f, n), nil, 20)
m.dpv = {[0] = 0, 0, 0}
do local d = v3_dot(m.dp, n)
if (d < 0) then m.dp = v3_mad(m.dp, n, -d)
end end
m.dir = (if (speed > 0.05) then v3_mul(vt, (1 / speed)) else v3_mul(f, travel))
S.travel = travel
m.slip = angleAbout(v3_mul(m.dir, travel), f, n)
m.v = (speed * (if ((quiet and quiet ~= 0 and quiet ~= "") or (miss < 0.36)) then 1 else _lerp(0.92, 0.55, _smooth(0.36, 1.1, miss))))
S.ground = {n = n, mat = hit.mat, slope = math.acos(_clamp(n[1], -1, 1)), vert = false, wall = false}
m.bendRate = 0
m.loadNow = 1
m.backT = 0
S.vel = v3_mul(m.dir, m.v)
S.speed = m.v
S.spin = 0
if (quiet and quiet ~= 0 and quiet ~= "") then if (vn > 1.2) then m.load = (m.load + (vn * 0.3))
end
return
end
local late = (if (flip and flip ~= 0 and flip ~= "") then (not J_T(t.caught)) else flip)
local quality = (if ((((late and late ~= 0 and late ~= "") or (miss > 0.62)) or (vn > 8)) or (tilt > 0.8)) then "sketchy" else (if ((miss > 0.3) or (vn > 6)) then "ok" else "clean"))
if (late and late ~= 0 and late ~= "") then m.bus.emit("catch", {def = t.def})
end
S.land = {t = 0, v = vn, quality = quality}
S.air = nil
S.trick = nil
m.next = nil
m.bodyTo = 0
if (quality == "sketchy") then m.v = (m.v * 0.86)
end
mode(m, "ride")
m.load = (m.load + (vn * 0.35))
m.bus.emit("land", {quality = quality, v = vn, mat = hit.mat, pos = J_copy(hit.p), airT = F.t})
m.landGrind = (if J_T(I.grind) then (n[1] < 0.96) else I.grind)
if ((J_T(I.grind) and (n[1] > 0.9)) and (m.v > 0.8)) then _t3.startManual(m, I)
elseif (J_T(m.late) and ((S.time - m.late) < (T.pop.buffer + 0.05))) then m.late = 0
m.queue = {t = 0.05, none = true}
end
if J_T(I.ollie) then m.bufHeld = true
end end
local function meet(m, from, I, dt) local S = m.S
local T = m.T
local W = m.W
local p = m.p
local F = m.fly
local h = W.hit
local U = (if ((J_T(F.land) and (F.land.n[1] > 0.3)) and (F.land.t < 0.4)) then F.land.n else (if (m.n[1] > 0.4) then m.n else UP))
local vh = {[0] = m.vel[0], 0, m.vel[2]}
local vl = v3_len(vh)
if ((vl > 0.3) and (F.t > 0.03)) then local d = v3_mul(vh, (1 / vl))
for _, up in J_next, _k3, -1 do if ((J_T(W.cast(((p[0] + (m.n[0] * up)) - (d[0] * 0.1)), (p[1] + (m.n[1] * up)), ((p[2] + (m.n[2] * up)) - (d[2] * 0.1)), d[0], 0, d[2], (0.38 + (vl * dt)))) and (h.fy < 0.45)) and (h.ny < 0.5)) then local f = {[0] = h.fx, h.fy, h.fz}
local hp = {[0] = h.x, h.y, h.z}
local hh = {[0] = h.nx, h.ny, h.nz}
if (((((up < 0.2) and J_T(F.land)) and (F.land.t < 0.12)) and (F.land.n[1] > 0.3)) and (v3_dot(hh, F.land.n) > 0.5)) then continue
end
if (up < 0.2) then local top = (if (J_T(W.cast((hp[0] + (d[0] * 0.08)), (p[1] + 0.6), (hp[2] + (d[2] * 0.08)), 0, -1, 0, 0.7)) and (h.ny > 0.8)) then (h.y - p[1]) else 9)
if ((top < (0.03 + m.A.below)) and (-(v3_dot(f, d)) > 0.3)) then local v = {[0] = m.vel[0], math.max(m.vel[1], 0.5), m.vel[2]}
shift(m, {[0] = p[0], ((p[1] + math.max(0, top)) + 0.03), p[2]}, m.q, v, 18)
m.vel = v
F.look = 0
return
end
end
if J_T(_t4.hitWall(m, hh, hp, I)) then return
end
break
end
end
end
if ((F.t < 0.1) and (v3_dot(m.vel, U) > 0.6)) then return
end
local f = ahead(m)
local a = T.board.axle
local best = nil
for _, s in J_next, {[0] = 0, a, -a, n = 3}, -1 do if ((((s and s ~= 0 and s ~= "") and ((v3_dot(f, m.vel) * s) < 0)) and (F.t < 0.4)) and not J_T(F.popped)) then continue
end
local x = (p[0] + (f[0] * s))
local y = (p[1] + (f[1] * s))
local z = (p[2] + (f[2] * s))
if not J_T(W.cast((x + (U[0] * 0.4)), (y + (U[1] * 0.4)), (z + (U[2] * 0.4)), -(U[0]), -(U[1]), -(U[2]), 0.4)) then continue
end
local n = {[0] = h.nx, h.ny, h.nz}
if ((v3_dot(n, U) < 0.35) or (v3_dot(m.vel, n) > 0.25)) then continue
end
local hit = {h = (0.4 - h.t), n = n, s = s, mat = h.mat, p = {[0] = (h.x - (f[0] * s)), (h.y - (f[1] * s)), (h.z - (f[2] * s))}}
if (s == 0) then best = hit
break
end
if ((hit.h > 0.05) and (not (best and best ~= 0 and best ~= "") or (hit.h > best.h))) then best = hit
end
end
if not (best and best ~= 0 and best ~= "") then if (J_T(F.glide) or not J_T(blocked(m, from))) then return
end
local n = {[0] = h.nx, h.ny, h.nz}
if (n[1] < 0.3) then if (F.t > 0.05) then _t4.hitWall(m, n, {[0] = h.x, h.y, h.z}, I)
end
return
end
best = {n = n, mat = h.mat, p = {[0] = h.x, h.y, h.z}, s = 0, h = 0}
end
if J_T(best.s) then local q = v3_mad(best.p, f, best.s)
best.p = (if J_T(W.cast((q[0] + (U[0] * 0.4)), (q[1] + (U[1] * 0.4)), (q[2] + (U[2] * 0.4)), -(U[0]), -(U[1]), -(U[2]), 0.5)) then {[0] = h.x, h.y, h.z} else q)
end
if (not J_T(F.glide) and (F.t > 0.1)) then local e = J.m_find(W.edgesNear(best.p, 0.16), function(e) return (e.edge.type == "rail") end)
if (e and e ~= 0 and e ~= "") then if (J_T(m.A.auto) and J_T(_t4.lockNear(m, I, 0.5, false, true))) then return
end
if not J_T(m.A.auto) then S.vel = m.vel
return _t5.bail(m, "rail")
end
end
end
touch(m, best, I) end
local function air(m, I, dt) local S = m.S
local T = m.T
local F = m.fly
local g = T.g
F.t = (F.t + dt)
local from = m.p
local P = F.plan
if (P and P ~= 0 and P ~= "") then if ((P.kind == "vert") and (I.y < 0.3)) then F.upHeld = false
end
if ((((P.kind == "vert") and not J_T(F.upHeld)) and (I.y > T.vert.flick)) and (P.t < (P.tf * 0.6))) then F.upHeld = true
toDeck(m)
P = F.plan
end
local rest = math.max(0, ((P.t + dt) - P.tf))
P.t = math.min(P.tf, (P.t + dt))
m.rest = rest
local s = (P.t / P.tf)
local q = hermite(P.p0, P.v0, P.p1, P.v1, s, P.tf)
local v = hermiteV(P.p0, P.v0, P.p1, P.v1, s, P.tf)
local r = math.sin((math.pi * s))
local w = ((P.drift * r) * r)
local wv = (((P.drift * math.pi) / P.tf) * math.sin(((2 * math.pi) * s)))
q[0] = (q[0] + (P.out[0] * w))
q[2] = (q[2] + (P.out[2] * w))
v[0] = (v[0] + (P.out[0] * wv))
v[2] = (v[2] + (P.out[2] * wv))
q[1] = ((P.p0[1] + (P.vy * P.t)) - (((g / 2) * P.t) * P.t))
v[1] = (P.vy - (g * P.t))
m.p = q
m.vel = v
else m.p = {[0] = (from[0] + (m.vel[0] * dt)), ((from[1] + (m.vel[1] * dt)) - (((g / 2) * dt) * dt)), (from[2] + (m.vel[2] * dt))}
m.vel = {[0] = m.vel[0], (m.vel[1] - (g * dt)), m.vel[2]}
if ((function() F.look = F.look - 1; return F.look end)() <= 0) then F.land = predict(m)
F.look = T.air.lookEvery
elseif J_T(F.land) then F.land.t = (F.land.t - dt)
end
end
local leftT = (if (P and P ~= 0 and P ~= "") then (P.tf - P.t) else (if J_T(F.land) then math.max(0, F.land.t) else 2))
local old = m.n
local n
if (P and P ~= 0 and P ~= "") then local s = (P.t / P.tf)
n = bend(P.n0, P.n1, _smooth(0, 1, s))
if (P.kind == "vert") then n = v3_norm(v3_lerpTo(_s1, n, UP, ((T.vert.upright * P.tall) * (math.sin((math.pi * s)) ^ 2))))
end
else local L = F.land
local to = (if ((L and L ~= 0 and L ~= "") and (L.n[1] > 0.3)) then L.n else UP)
local goal = (if ((F.t < 0.5) and (leftT > 0.5)) then UP else to)
n = bend(old, goal, _clamp((dt * (if (leftT > 0.5) then 3 else (1.8 / math.max(0.05, leftT)))), 0, 0.25))
end
m.q = quat_mul(quat_betweenTo(_s1, old, n), m.q)
m.n = n
if not J_T(F.glide) then spins(m, I, dt, leftT)
end
m.q = quat_norm(m.q)
S.vel = m.vel
S.speed = v3_len(m.vel)
S.lean = _damp(S.lean, 0, 5, dt)
m.turn = _damp(m.turn, 0, 5, dt)
S.brake = _damp(S.brake, 0, 10, dt)
m.load = _damp(m.load, 0, 16, dt)
S.load = m.load
m.loadNow = 0
m.bendRate = 0
m.slip = 0
S.slip = _damp(S.slip, 0, 8, dt)
S.slide = _damp(S.slide, 0, 14, dt)
S.pump = _damp(S.pump, 0, 8, dt)
F.top = math.max(F.top, m.p[1])
local function late(why) local m = m
local S = S
F.popped = true
m.vel[1] = (math.max(m.vel[1], 0) + math.sqrt((((2 * g) * T.pop.low) * 1.2)))
S.popT = 0
F.look = 0
m.charge = 0
S.crouch = 0
m.bus.emit("pop", {power = 0.4, pos = J_copy(S.pos), pop = S.pop}) end
if not J_T(F.glide) then J.assign(S.air, J.all({t = F.t, height = (m.p[1] - F.y0), peak = (F.top - F.y0), body = (deg(F.yaw) * bodySign(S)), left = leftT}, {"t"}))
if ((P and P ~= 0 and P ~= "") and (P.kind == "vert")) then S.ground = {n = n, mat = P.mat, slope = math.acos(_clamp(n[1], -1, 1)), vert = true, wall = false}
end
S.tuck = _damp(S.tuck, (if (J_T(S.trick) and J_T(S.trick.hold)) then 1 else 0), 8, dt)
tricks(m, I, dt, leftT)
if J_T(I.pressed.ollie) then m.offT = S.time
end
if ((J_T(I.released.ollie) and ((S.time - (if J_T(m.offT) then m.offT else -9)) < 0.6)) and (leftT < T.pop.buffer)) then m.late = S.time
end
if (((not J_T(F.popped) and (F.t < T.pop.coyote)) and J_T(I.released.ollie)) and not (P and P ~= 0 and P ~= "")) then late()
end
elseif (J_T(I.released.ollie) or J_T(I.pressed.flip)) then begin(m)
late()
if J_T(I.pressed.flip) then m.next = J.assign({}, bufferTrick(m, "flip", I), J.all({t = (S.time + 0.3)}, {"t"}))
end
end
if ((((J_T(I.grind) or J_T(m.want)) and (m.noLock <= 0)) and (F.t > 0.04)) and J_T(_t4.lockNear(m, I))) then return
end
if (P and P ~= 0 and P ~= "") then if (((P.t > 0.1) and (leftT > 0.12)) and J_T(blocked(m, from))) then F.plan = nil
F.look = 0
return
end
if (P.t >= P.tf) then m.p = J_copy(P.p1)
touch(m, {n = P.n1, mat = P.mat, p = P.p1}, I)
if (not J_T(m.fly) and (S.mode ~= "bail")) then m.p = v3_mad(m.p, m.dir, (m.v * m.rest))
end
end
return
end
meet(m, from, I, dt) end
local out = require(script.Parent.Parent.links)("sim/air")
out.launch = launch
out.takeoff = takeoff
out.back = back
out.predict = predict
out.air = air
out.bufferTrick = bufferTrick
out.touch = touch
return out
