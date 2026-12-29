--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local smooth = _t1.smooth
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
local createRagdoll, SLICES, BONE, PART, HEAVY, LONGEST, NOTFEET, TIPS, LOOSE
createRagdoll = function(_t7) local world = _t7.world
local _t8 = _t7.bus; if _t8 == nil then _t8 = nil end
local bus = _t8
local middle, collar, anchors, side, report, S, rel, mid, vel, on, hitAt, hitV, heard, offset, R
middle = function() J.m_fill(mid, 0)
J.m_fill(vel, 0)
for i = 0, J.under(J.len(PARTS)) do for k = 0, 2 do local m = (MASS[i] / HEAVY)
mid[k] = (mid[k] + (S.X[((i * 3) + k)] * m))
vel[k] = (vel[k] + (S.V[((i * 3) + k)] * m))
end
end end
collar = function(dt) for _, _t9 in J.each({[0] = {[0] = "L", 1}, {[0] = "R", -1}}) do local s, k = _t9[0], _t9[1]
local c = B[("clav" .. J.str(s))]
local d = {[0] = 0, 0, 0}
S.axis(P[("arm" .. J.str(s))], joints[J_[("arm" .. J.str(s))]].axis, d)
S.back(P.chest, d, d)
local lift = (0.42 * smooth(-0.35, 1, d[1]))
local ahead = (0.22 * d[2])
local to = quat.mul(quat.y((-ahead * k)), quat.z((lift * k)))
rel[c] = quat.slerp(rel[c], to, (1 - math.exp((-((if (dt == 1) then 0 else 7)) * dt))))
end end
anchors = function() for j = 0, J.under(J.len(joints)) do local n = joints[j]
local b = BONE[n.child]
local a = PARENT[b]
local p
if (PART[a] >= 0) then p = v3.sub(J.m_add(v3, REST[a], offset(b)), MID[n.parent])
else p = v3.sub(J.m_add(v3, J.m_add(v3, REST[PARENT[a]], offset(a)), quat.rot(rel[a], offset(b))), MID[n.parent])
end
J.m_set(S.anchors, p, (j * 3))
end end
side = function(i) local j = J.m_findIndex(joints, function(n) return (n.child == i) end)
local n = joints[j]
local p = S.axis(n.parent, {[0] = S.anchors[(j * 3)], S.anchors[((j * 3) + 1)], S.anchors[((j * 3) + 2)]}, {[0] = 0, 0, 0})
S.checkSide(TIPS[i], (S.X[(n.parent * 3)] + p[0]), (S.X[((n.parent * 3) + 1)] + p[1]), (S.X[((n.parent * 3) + 2)] + p[2])) end
report = function() local H = S.hit
if ((not (bus and bus ~= 0 and bus ~= "") or (H.ball < 0)) or (H.v < 1.1)) then return
end
local part = balls[H.ball].body
local t = R.t
if (((t - heard[part]) < 0.25) or (((t - hitAt) < 0.09) and (H.v < (hitV * 1.4)))) then return
end
heard[part] = t
hitAt = t
hitV = H.v
bus.emit("bodyHit", {v = H.v, pos = J.join(J.list(H.p)), part = KIND[part], bone = PARTS[part], mat = H.mat}) end
S = createSolver({world = world, bodies = bodies, balls = balls, joints = joints, pairs = pairs_})
local grips = J.from(S.grip)
local M = createMind({S = S, world = world})
local off0 = J.m_map(REST, function() return {[0] = 0, 0, 0} end)
rel = J.m_map(REST, function() return quat.id() end)
local rel0 = J.m_map(REST, function() return quat.id() end)
local last = J.m_map(REST, function() return quat.id() end)
mid = {[0] = 0, 0, 0}
vel = {[0] = 0, 0, 0}
local quiet = {t = 0, x = J.zeros((J.len(PARTS) * 3))}
local fade = 0
on = false
local turn = 0
hitAt = -9
hitV = 0
heard = J.m_fill(J.zeros(J.len(PARTS)), -9)
local qOf = function(i) return {[0] = S.Q[(i * 4)], S.Q[((i * 4) + 1)], S.Q[((i * 4) + 2)], S.Q[((i * 4) + 3)]} end
local xOf = function(i) return {[0] = S.X[(i * 3)], S.X[((i * 3) + 1)], S.X[((i * 3) + 2)]} end
offset = function(b) return v3.mad(OFFSET[b], off0[b], fade) end
R = J.getters({settled = false, root = {[0] = 0, 0, 0}, vel = vel, t = 0, solver = S, mind = M}, {scrape = function() return (if J.T(R.settled) then 0 else (clamp((S.scrape / 6)) * clamp((S.touching / 6)))) end, stage = function() return M.stage end})
R.start = function(pose, v, spin, o) if v == nil then v = {[0] = 0, 0, 0} end
if spin == nil then spin = 0 end
if o == nil then o = {} end
local why = J.assign({}, (if J.T(CAUSES[o.cause]) then CAUSES[o.cause] else CAUSES.slam))
for _, k in J.each({[0] = "tone", "trip", "legs", "knees"}) do if (o[k] ~= nil) then why[k] = o[k]
end
end
if J.T(o.knee) then why.knees = true
end
S.reset()
J.m_set(S.grip, grips)
for i = 0, J.under(J.len(PARTS)) do local b = BONE[i]
local q = quat.norm(pose.q[b])
local x = J.m_add(v3, pose.p[b], quat.rot(q, v3.sub(MID[i], REST[b])))
J.m_set(S.Q, q, (i * 4))
J.m_set(S.X, x, (i * 3))
end
fade = 1
for b = 0, J.under(COUNT) do local a = PARENT[b]
last[b] = quat.norm(pose.q[b])
if (a < 0) then continue
end
local iq = quat.inv(quat.norm(pose.q[a]))
off0[b] = v3.sub(quat.rot(iq, v3.sub(pose.p[b], pose.p[a])), OFFSET[b])
local far = v3.len(off0[b])
if (far > 0.15) then off0[b] = v3.mul(off0[b], (0.15 / far))
end
if (PART[b] < 0) then rel[b] = quat.mul(iq, last[b]); rel0[b] = rel[b]
end
end
local up = (if J.T(o.up) then o.up else {[0] = 0, 1, 0})
local w = (if (J.typeof(spin) == "number") then v3.mul(up, spin) else spin)
middle()
local dt = (if J.T(o.dt) then o.dt else (1 / 60))
local was = (if (J.T(o.prev) and (o.prev ~= pose)) then J.m_map(PARTS, function(_, i) local b = BONE[i]
local q = quat.norm(o.prev.q[b])
return {q = q, x = J.m_add(v3, o.prev.p[b], quat.rot(q, v3.sub(MID[i], REST[b])))} end) else nil)
local all = {[0] = 0, 0, 0}
if (was and was ~= 0 and was ~= "") then J.m_forEach(was, function(e, i) all = v3.mad(all, v3.sub(xOf(i), e.x), ((MASS[i] / HEAVY) / dt)) end)
end
local flat = J.m_flat(v3, v, {[0] = 0, 1, 0})
local fl = v3.len(flat)
local way = (if (fl > 0.5) then v3.mul(flat, (1 / fl)) else v3.norm(J.m_flat(v3, quat.rot(pose.q[0], {[0] = 0, 0, 1}), {[0] = 0, 1, 0})))
local tip = v3.mul(v3.norm(v3.cross({[0] = 0, 1, 0}, way)), (why.trip * clamp((0.75 + (fl / 14)), 0.75, 1.2)))
for i = 0, J.under(J.len(PARTS)) do local r = v3.sub(xOf(i), mid)
local own
local sw
if (was and was ~= 0 and was ~= "") then own = v3.sub(v3.mul(v3.sub(xOf(i), was[i].x), (1 / dt)), all)
sw = v3.mul(quat.toVec(quat.mul(qOf(i), quat.inv(was[i].q))), (1 / dt))
local l = v3.len(own)
if (l > 7) then own = v3.mul(own, (7 / l))
end
local m = v3.len(sw)
if (m > 18) then sw = v3.mul(sw, (18 / m))
end
else own = v3.cross(w, r)
sw = w
end
local sp = J.m_add(v3, J.m_add(v3, v, own), v3.cross(tip, r))
sw = J.m_add(v3, sw, tip)
local low = (if J.m_startsWith(PARTS[i], "foot") then 1 else (if J.m_startsWith(PARTS[i], "shin") then 0.7 else (if J.m_startsWith(PARTS[i], "thigh") then 0.3 else 0)))
if (low and low ~= 0 and low ~= "") then sp = v3.mad(sp, way, (why.legs * low))
end
J.m_set(S.V, sp, (i * 3))
J.m_set(S.W, sw, (i * 3))
end
S.openLimits()
collar(1)
anchors()
for i = 1, J.under(J.len(PARTS)) do side(i)
end
if J.T(why.knees) then J.m_forEach(balls, function(b, i) local n = PARTS[b.body]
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
M.start(why, v3.len(v))
R.root = J.m_slice(pose.p[0])
R.cause = (if J.T(o.cause) then o.cause else "slam") end
R.step = function(dt) if (not (on and on ~= 0 and on ~= "") or J.T(R.settled)) then return
end
R.t = (R.t + dt)
fade = math.max(0, (1 - (R.t / 0.35)))
fade = ((fade * fade) * (3 - (2 * fade)))
S.widen = fade
collar(dt)
anchors()
middle()
local speed = v3.len(vel)
local bodyT = 9
local anyT = 9
local headT = 9
for s = 0, J.under(J.len(balls)) do local t = (S.time - S.lastTouch[s])
if (t < anyT) then anyT = t
end
end
for _, s in J.each(NOTFEET) do local t = (S.time - S.lastTouch[s])
if (t < bodyT) then bodyT = t
end
if (((t < headT) and (balls[s].body >= P.chest)) and (balls[s].body <= P.head)) then headT = t
end
end
M.think({mid = mid, vel = vel, speed = speed, bodyT = bodyT, anyT = anyT, headT = headT}, dt)
turn = (math.fmod(turn, (J.len(PARTS) - 1)) + 1)
side(turn)
S.freeStuck()
local calm = (if (S.touching > 2) then (smooth(1, 0.15, speed) * (if J.T(M.knees) then 0.4 else smooth(0.1, 0.6, M.relax))) else 0)
local h = (dt / SLICES)
S.clearHit()
for k = 0, J.under(SLICES) do M.pull(h)
J.m_slice(S, h, (0.03 + (calm * 2.2)), (0.25 + (calm * 5)))
end
report()
quiet.t = (quiet.t + dt)
if (quiet.t > 0.3) then local far = 0
for i = 0, J.under((J.len(PARTS) * 3)) do far = math.max(far, math.abs((S.X[i] - quiet.x[i])))
end
J.m_set(quiet.x, S.X)
quiet.t = 0
if (((far < 0.02) or J.T(M.done)) and (S.touching > 2)) then R.settled = true
end
end
if ((R.t > LONGEST) or (mid[1] < -60)) then R.settled = true
end
if J.T(R.settled) then J.m_fill(S.V, 0)
J.m_fill(S.W, 0)
S.scrape = 0
end end
R.pose = function(out) for b = 0, J.under(COUNT) do local a = PARENT[b]
local i = PART[b]
local q
if (i >= 0) then q = qOf(i)
else if J.T(LOOSE[b]) then rel[b] = quat.slerp(LOOSE[b], rel0[b], fade)
end
q = quat.mul(out.q[a], rel[b])
end
local l = last[b]
if (((((q[0] * l[0]) + (q[1] * l[1])) + (q[2] * l[2])) + (q[3] * l[3])) < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
last[b] = q
out.q[b] = q
if (a < 0) then out.p[b] = J.m_add(v3, xOf(P.hips), quat.rot(q, v3.sub(REST[b], MID[P.hips])))
else out.p[b] = J.m_add(v3, out.p[a], quat.rot(out.q[a], offset(b)))
end
end
R.root = out.p[0]
return out end
J.define(R, "lying", {get = function() local f = S.axis(P.chest, {[0] = 0, 0, 1}, {[0] = 0, 0, 0})
local g = S.axis(P.hips, {[0] = 0, 0, 1}, {[0] = 0, 0, 0})
local face = (f[1] + g[1])
local headward = v3.sub(xOf(P.chest), xOf(P.hips))
local h = xOf(P.hips)
local hit = world.ray({[0] = h[0], (h[1] + 0.1), h[2]}, {[0] = 0, -1, 0}, 6)
local faceUp = ((face > 0) and (not J.T(M.knees)))
local d = (if (faceUp and faceUp ~= 0 and faceUp ~= "") then v3.mul(headward, -1) else headward)
local up = v3.norm(headward)[1]
local yaw = math.atan2(d[0], d[2])
if ((J.hypot(d[0], d[2]) < 0.12) or J.T(M.knees)) then yaw = math.atan2(g[0], g[2])
end
return {pos = (if (hit and hit ~= 0 and hit ~= "") then hit.p else {[0] = h[0], (h[1] - 0.1), h[2]}), n = (if (hit and hit ~= 0 and hit ~= "") then hit.n else {[0] = 0, 1, 0}), yaw = yaw, faceUp = faceUp, how = (if J.T(M.knees) then "knees" else (if (up > 0.75) then "sitting" else (if (math.abs(face) < 0.7) then "side" else (if (faceUp and faceUp ~= 0 and faceUp ~= "") then "back" else "belly"))))} end})
return R end
SLICES = 4
BONE = J.m_map(PARTS, function(n) return B[n] end)
PART = J.m_map(REST, function(_, b) return J.m_indexOf(BONE, b) end)
HEAVY = J.m_reduce(MASS, function(a, b) return (a + b) end, 0)
LONGEST = 7
NOTFEET = J.m_map(J.m_filter(J.m_map(balls, function(b, i) return {[0] = i, KIND[b.body]} end), function(_t11) local k = _t11[1]
return ((k ~= "foot") and (k ~= "hand")) end), function(_t10) local i = _t10[0]
return i end)
TIPS = J.m_map(PARTS, function(_, p) local j
local best = 0
local far = -1
j = J.m_find(joints, function(j) return (j.child == p) end)
J.m_forEach(balls, function(b, i) if (b.body ~= p) then return
end
local d = (if (j and j ~= 0 and j ~= "") then v3.dist(b.at, j.out) else 0)
if (d > far) then far = d
best = i
end end)
return best end)
LOOSE = {}
for _, _t12 in J.each({[0] = {[0] = "L", 1}, {[0] = "R", -1}}) do local s, k = _t12[0], _t12[1]
LOOSE[B[("fingers" .. J.str(s))]] = quat.z((-0.6 * k))
LOOSE[B[("thumb" .. J.str(s))]] = quat.mul(quat.y((-0.15 * k)), quat.z((-0.25 * k)))
LOOSE[B[("toe" .. J.str(s))]] = quat.x(0.05)
end
return {createLooseBoard = _t6.createLooseBoard, createRagdoll = createRagdoll}
