--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_dist(a, b) return J_hypot3((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function quat_z(r) return {[0] = 0, 0, math.sin((r / 2)), (math.cos((r / 2)))} end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_yTo(o, r) o[0], o[1], o[2], o[3] = 0, math.sin((r / 2)), 0, math.cos((r / 2)); return o end
local function quat_zTo(o, r) o[0], o[1], o[2], o[3] = 0, 0, math.sin((r / 2)), math.cos((r / 2)); return o end
local function quat_x(r) return {[0] = math.sin((r / 2)), 0, 0, (math.cos((r / 2)))} end
local function quat_id() return {[0] = 0, 0, 0, 1} end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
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
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function J_under(v) return math.ceil(v) - 1 end
local function quat_inv(q) return {[0] = -(q[0]), -(q[1]), -(q[2]), q[3]} end
local function quat_normTo(o, q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
o[0], o[1], o[2], o[3] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l); return o end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function v3_flat(a, n) local d = v3_dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end
local _k1 = {[0] = 0, 1, 0}
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local _k2 = {[0] = 0, 0, 1}
local function v3_normTo(o, a) local l = J_hypot3(a[0], a[1], a[2])
if (l > 1e-9) then o[0], o[1], o[2] = (a[0] / l), (a[1] / l), (a[2] / l); return o else o[0], o[1], o[2] = 0, 0, 0; return o end end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function quat_toVecTo(o, q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then o[0], o[1], o[2] = 0, 0, 0; return o
end
local a = ((2 * math.atan2(s, q[3])) / s)
o[0], o[1], o[2] = (q[0] * a), (q[1] * a), (q[2] * a); return o end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function v3_cross(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local B = _t2.B
local COUNT = _t2.COUNT
local PARENT = _t2.PARENT
local OFFSET = _t2.OFFSET
local REST = _t2.REST
local _t3 = require(script.Parent.Parent.sim["ragdoll-body"])
local PARTS = _t3.PARTS
local P = _t3.P
local KIND = _t3.KIND
local MID = _t3.MID
local MASS = _t3.MASS
local bodies = _t3.bodies
local balls = _t3.balls
local joints = _t3.joints
local pairs_ = _t3.pairs
local J_ = _t3.J
local _t4 = require(script.Parent.Parent.sim["ragdoll-solver"])
local createSolver = _t4.createSolver
local _t5 = require(script.Parent.Parent.sim["ragdoll-mind"])
local createMind = _t5.createMind
local CAUSES = _t5.CAUSES
local _t6 = require(script.Parent.Parent.sim["ragdoll-board"])
local SLICES = 4
local BONE = J.m_map(PARTS, function(n) return B[n] end)
local PART = J.m_map(REST, function(_, b) return J.m_indexOf(BONE, b) end)
local HEAVY = J.m_reduce(MASS, function(a, b) return (a + b) end, 0)
local SHARE = J.m_map(PARTS, function(_, i) return (MASS[i] / HEAVY) end)
local LONGEST = 7
local NOTFEET = J.m_map(J.m_filter(J.m_map(balls, function(b, i) return {[0] = i, KIND[b.body]} end), function(_t8) local k = _t8[1]
return ((k ~= "foot") and (k ~= "hand")) end), function(_t7) local i = _t7[0]
return i end)
local TIPS = J.m_map(PARTS, function(_, p) local best = 0
local far = -1
local j = J.m_find(joints, function(j) return (j.child == p) end)
J.m_forEach(balls, function(b, i) if (b.body ~= p) then return
end
local d = (if (j and j ~= 0 and j ~= "") then v3_dist(b.at, j.out) else 0)
if (d > far) then far = d
best = i
end end)
return best end)
local LOOSE = {}
for _, _t9 in J_next, {[0] = {[0] = "L", 1}, {[0] = "R", -1}}, -1 do local s, k = _t9[0], _t9[1]
LOOSE[B[("fingers" .. J.str(s))]] = quat_z((-0.6 * k))
LOOSE[B[("thumb" .. J.str(s))]] = quat_mul(quat_yTo(_s1, (-0.15 * k)), quat_zTo(_s2, (-0.25 * k)))
LOOSE[B[("toe" .. J.str(s))]] = quat_x(0.05)
end
local function createRagdoll(_t10) local world = _t10.world
local _t11 = _t10.bus; if _t11 == nil then _t11 = nil end
local bus = _t11
local S = createSolver({world = world, bodies = bodies, balls = balls, joints = joints, pairs = pairs_})
local grips = J.from(S.grip)
local M = createMind({S = S, world = world})
local off0 = J.m_map(REST, function() return {[0] = 0, 0, 0} end)
local rel = J.m_map(REST, function() return quat_id() end)
local rel0 = J.m_map(REST, function() return quat_id() end)
local last = J.m_map(REST, function() return quat_id() end)
local mid = {[0] = 0, 0, 0}
local vel = {[0] = 0, 0, 0}
local quiet = {t = 0, x = J.zeros((J_len(PARTS) * 3))}
local fade = 0
local on = false
local turn = 0
local hitAt = -9
local hitV = 0
local heard = J.m_fill(J.zeros(J_len(PARTS)), -9)
local function qOf(i) return {[0] = S.Q[(i * 4)], S.Q[((i * 4) + 1)], S.Q[((i * 4) + 2)], S.Q[((i * 4) + 3)]} end
local function xOf(i) return {[0] = S.X[(i * 3)], S.X[((i * 3) + 1)], S.X[((i * 3) + 2)]} end
local function offset(b) return v3_mad(OFFSET[b], off0[b], fade) end
local R
R = J.getters({settled = false, root = {[0] = 0, 0, 0}, vel = vel, t = 0, solver = S, mind = M}, {scrape = function() return (if J_T(R.settled) then 0 else (_clamp((S.scrape / 6)) * _clamp((S.touching / 6)))) end, stage = function() return M.stage end})
local function middle() local SHARE = SHARE
local X = S.X
local V = S.V
local x = 0
local y = 0
local z = 0
local u = 0
local v = 0
local w = 0
for i = 0, J_len(PARTS) - 1 do local k = (i * 3)
local m = SHARE[i]
x = (x + (X[k] * m))
y = (y + (X[(k + 1)] * m))
z = (z + (X[(k + 2)] * m))
u = (u + (V[k] * m))
v = (v + (V[(k + 1)] * m))
w = (w + (V[(k + 2)] * m))
end
mid[0] = x
mid[1] = y
mid[2] = z
vel[0] = u
vel[1] = v
vel[2] = w end
local function collar(dt) local S = S
local rel = rel
for _, _t12 in J_next, {[0] = {[0] = "L", 1}, {[0] = "R", -1}}, -1 do local s, k = _t12[0], _t12[1]
local c = B[("clav" .. J.str(s))]
local d = {[0] = 0, 0, 0}
S.axis(P[("arm" .. J.str(s))], joints[J_[("arm" .. J.str(s))]].axis, d)
S.back(P.chest, d, d)
local lift = (0.42 * _smooth(-0.35, 1, d[1]))
local ahead = (0.22 * d[2])
local to = quat_mul(quat_yTo(_s1, (-ahead * k)), quat_zTo(_s2, (lift * k)))
rel[c] = quat_slerp(rel[c], to, (1 - math.exp((-((if (dt == 1) then 0 else 7)) * dt))))
end end
local grown
local function anchors() local BONE = BONE
local PART = PART
local rel = rel
local S = S
local same = (if (grown and grown ~= 0 and grown ~= "") then (fade == 0) else grown)
grown = (fade == 0)
for j = 0, J_len(joints) - 1 do local n = joints[j]
local b = BONE[n.child]
local a = PARENT[b]
if ((same and same ~= 0 and same ~= "") and (PART[a] >= 0)) then continue
end
local p
if (PART[a] >= 0) then p = v3_sub(v3_addTo(_s1, REST[a], offset(b)), MID[n.parent])
else p = v3_sub(v3_addTo(_s1, v3_add(REST[PARENT[a]], offset(a)), quat_rotTo(_s2, rel[a], offset(b))), MID[n.parent])
end
J.m_set(S.anchors, p, (j * 3))
end end
local function side(i) local S = S
local j = J.m_findIndex(joints, function(n) return (n.child == i) end)
local n = joints[j]
local p = S.axis(n.parent, {[0] = S.anchors[(j * 3)], S.anchors[((j * 3) + 1)], S.anchors[((j * 3) + 2)]}, {[0] = 0, 0, 0})
S.checkSide(TIPS[i], (S.X[(n.parent * 3)] + p[0]), (S.X[((n.parent * 3) + 1)] + p[1]), (S.X[((n.parent * 3) + 2)] + p[2])) end
R.start = function(pose, v, spin, o) if v == nil then v = {[0] = 0, 0, 0} end
if spin == nil then spin = 0 end
if o == nil then o = {} end
local S = S
local BONE = BONE
local last = last
local off0 = off0
local PART = PART
local rel0 = rel0
local rel = rel
local mid = mid
local R = R
local why = J.assign({}, (if J_T(CAUSES[o.cause]) then CAUSES[o.cause] else CAUSES.slam))
for _, k in J_next, {[0] = "tone", "trip", "legs", "knees"}, -1 do if (o[k] ~= nil) then why[k] = o[k]
end
end
if J_T(o.knee) then why.knees = true
end
S.reset()
J.m_set(S.grip, grips)
for i = 0, J_len(PARTS) - 1 do local b = BONE[i]
local q = quat_norm(pose.q[b])
local x = v3_add(pose.p[b], quat_rotTo(_s1, q, v3_subTo(_s2, MID[i], REST[b])))
J.m_set(S.Q, q, (i * 4))
J.m_set(S.X, x, (i * 3))
end
fade = 1
for b = 0, J_under(COUNT) do local a = PARENT[b]
last[b] = quat_norm(pose.q[b])
if (a < 0) then continue
end
local iq = quat_inv(quat_normTo(_s1, pose.q[a]))
off0[b] = v3_sub(quat_rotTo(_s1, iq, v3_subTo(_s2, pose.p[b], pose.p[a])), OFFSET[b])
local far = v3_len(off0[b])
if (far > 0.15) then off0[b] = v3_mul(off0[b], (0.15 / far))
end
if (PART[b] < 0) then rel[b] = quat_mul(iq, last[b]); rel0[b] = rel[b]
end
end
local up = (if J_T(o.up) then o.up else {[0] = 0, 1, 0})
local w = (if (J.typeof(spin) == "number") then v3_mul(up, spin) else spin)
middle()
local dt = (if J_T(o.dt) then o.dt else (1 / 60))
local was = (if (J_T(o.prev) and (o.prev ~= pose)) then J.m_map(PARTS, function(_, i) local b = BONE[i]
local q = quat_norm(o.prev.q[b])
return {q = q, x = v3_add(o.prev.p[b], quat_rotTo(_s1, q, v3_subTo(_s2, MID[i], REST[b])))} end) else nil)
local all = {[0] = 0, 0, 0}
if (was and was ~= 0 and was ~= "") then J.m_forEach(was, function(e, i) all = v3_mad(all, v3_subTo(_s1, xOf(i), e.x), ((MASS[i] / HEAVY) / dt)) end)
end
local flat = v3_flat(v, _k1)
local fl = v3_len(flat)
local way = (if (fl > 0.5) then v3_mul(flat, (1 / fl)) else v3_norm(v3_flatTo(_s1, quat_rotTo(_s2, pose.q[0], _k2), _k1)))
local tip = v3_mul(v3_normTo(_s1, v3_crossTo(_s2, _k1, way)), (why.trip * _clamp((0.75 + (fl / 14)), 0.75, 1.2)))
for i = 0, J_len(PARTS) - 1 do local r = v3_sub(xOf(i), mid)
local own
local sw
if (was and was ~= 0 and was ~= "") then own = v3_sub(v3_mulTo(_s1, v3_subTo(_s2, xOf(i), was[i].x), (1 / dt)), all)
sw = v3_mul(quat_toVecTo(_s1, quat_mulTo(_s2, qOf(i), quat_invTo(_s3, was[i].q))), (1 / dt))
local l = v3_len(own)
if (l > 7) then own = v3_mul(own, (7 / l))
end
local m = v3_len(sw)
if (m > 18) then sw = v3_mul(sw, (18 / m))
end
else own = v3_cross(w, r)
sw = w
end
local sp = v3_add(v3_addTo(_s1, v, own), v3_crossTo(_s2, tip, r))
sw = v3_add(sw, tip)
local low = (if J.m_startsWith(PARTS[i], "foot") then 1 else (if J.m_startsWith(PARTS[i], "shin") then 0.7 else (if J.m_startsWith(PARTS[i], "thigh") then 0.3 else 0)))
if (low ~= 0) then sp = v3_mad(sp, way, (why.legs * low))
end
J.m_set(S.V, sp, (i * 3))
J.m_set(S.W, sw, (i * 3))
end
S.openLimits()
collar(1)
anchors()
for i = 1, J_len(PARTS) - 1 do side(i)
end
if J_T(why.knees) then J.m_forEach(balls, function(b, i) local n = PARTS[b.body]
if J.m_test(J.regex("^(thigh|shin|foot)", ""), n) then S.grip[i] = 0.14
end end)
end
R.settled = false
R.t = 0
on = true
quiet.t = 0
J.m_set(quiet.x, S.X)
hitAt = -9
hitV = 0
J.m_fill(heard, -9)
turn = 0
middle()
M.start(why, v3_len(v))
R.root = J_copy(pose.p[0])
R.cause = (if J_T(o.cause) then o.cause else "slam") end
grown = false
local function report() local H = S.hit
if ((not (bus and bus ~= 0 and bus ~= "") or (H.ball < 0)) or (H.v < 1.1)) then return
end
local part = balls[H.ball].body
local t = R.t
if (((t - heard[part]) < 0.25) or (((t - hitAt) < 0.09) and (H.v < (hitV * 1.4)))) then return
end
heard[part] = t
hitAt = t
hitV = H.v
bus.emit("bodyHit", {v = H.v, pos = J_copy(H.p), part = KIND[part], bone = PARTS[part], mat = H.mat}) end
R.step = function(dt) local R = R
local S = S
local NOTFEET = NOTFEET
local M = M
local quiet = quiet
if (not (on and on ~= 0 and on ~= "") or J_T(R.settled)) then return
end
R.t = (R.t + dt)
fade = math.max(0, (1 - (R.t / 0.35)))
fade = ((fade * fade) * (3 - (2 * fade)))
S.widen = fade
collar(dt)
anchors()
middle()
local speed = v3_len(vel)
local bodyT = 9
local anyT = 9
local headT = 9
for s = 0, J_len(balls) - 1 do local t = (S.time - S.lastTouch[s])
if (t < anyT) then anyT = t
end
end
for _, s in J_each(NOTFEET) do local t = (S.time - S.lastTouch[s])
if (t < bodyT) then bodyT = t
end
if (((t < headT) and (balls[s].body >= P.chest)) and (balls[s].body <= P.head)) then headT = t
end
end
M.think({mid = mid, vel = vel, speed = speed, bodyT = bodyT, anyT = anyT, headT = headT}, dt)
turn = (math.fmod(turn, (J_len(PARTS) - 1)) + 1)
side(turn)
S.freeStuck()
local calm = (if (S.touching > 2) then (_smooth(1, 0.15, speed) * (if J_T(M.knees) then 0.4 else _smooth(0.1, 0.6, M.relax))) else 0)
local h = (dt / SLICES)
S.clearHit()
for k = 0, J_under(SLICES) do M.pull(h)
J.m_slice(S, h, (0.03 + (calm * 2.2)), (0.25 + (calm * 5)))
end
report()
quiet.t = (quiet.t + dt)
if (quiet.t > 0.3) then local far = 0
for i = 0, J_under((J_len(PARTS) * 3)) do far = math.max(far, math.abs((S.X[i] - quiet.x[i])))
end
J.m_set(quiet.x, S.X)
quiet.t = 0
if (((far < 0.02) or J_T(M.done)) and (S.touching > 2)) then R.settled = true
end
end
if ((R.t > LONGEST) or (mid[1] < -60)) then R.settled = true
end
if J_T(R.settled) then J.m_fill(S.V, 0)
J.m_fill(S.W, 0)
S.scrape = 0
end end
R.pose = function(out) local PART = PART
local LOOSE = LOOSE
local rel = rel
local rel0 = rel0
local last = last
for b = 0, J_under(COUNT) do local a = PARENT[b]
local i = PART[b]
local q
if (i >= 0) then q = qOf(i)
else if J_T(LOOSE[b]) then rel[b] = quat_slerp(LOOSE[b], rel0[b], fade)
end
q = quat_mul(out.q[a], rel[b])
end
local l = last[b]
if (((((q[0] * l[0]) + (q[1] * l[1])) + (q[2] * l[2])) + (q[3] * l[3])) < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
last[b] = q
out.q[b] = q
if (a < 0) then out.p[b] = v3_add(xOf(P.hips), quat_rotTo(_s1, q, v3_subTo(_s2, REST[b], MID[P.hips])))
else out.p[b] = v3_add(out.p[a], quat_rotTo(_s1, out.q[a], offset(b)))
end
end
R.root = out.p[0]
return out end
J.define(R, "lying", {get = function() local f = S.axis(P.chest, {[0] = 0, 0, 1}, {[0] = 0, 0, 0})
local g = S.axis(P.hips, {[0] = 0, 0, 1}, {[0] = 0, 0, 0})
local face = (f[1] + g[1])
local headward = v3_sub(xOf(P.chest), xOf(P.hips))
local h = xOf(P.hips)
local hit = world.ray({[0] = h[0], (h[1] + 0.1), h[2]}, {[0] = 0, -1, 0}, 6)
local faceUp = ((face > 0) and (not J_T(M.knees)))
local d = (if faceUp then v3_mul(headward, -1) else headward)
local up = v3_normTo(_s1, headward)[1]
local yaw = math.atan2(d[0], d[2])
if ((J_hypot2(d[0], d[2]) < 0.12) or J_T(M.knees)) then yaw = math.atan2(g[0], g[2])
end
return {pos = (if (hit and hit ~= 0 and hit ~= "") then hit.p else {[0] = h[0], (h[1] - 0.1), h[2]}), n = (if (hit and hit ~= 0 and hit ~= "") then hit.n else {[0] = 0, 1, 0}), yaw = yaw, faceUp = faceUp, how = (if J_T(M.knees) then "knees" else (if (up > 0.75) then "sitting" else (if (math.abs(face) < 0.7) then "side" else (if faceUp then "back" else "belly"))))} end})
return R end
return {createLooseBoard = _t6.createLooseBoard, createRagdoll = createRagdoll}
