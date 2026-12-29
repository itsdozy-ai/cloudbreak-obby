--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll-solver.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local rot, unrot, addTurn, createSolver, T, PLANES, MAX_V, MAX_W
rot = function(Q, i, vx, vy, vz) local k = (i * 4)
local x = Q[k]
local y = Q[(k + 1)]
local z = Q[(k + 2)]
local w = Q[(k + 3)]
local a = (2 * ((y * vz) - (z * vy)))
local b = (2 * ((z * vx) - (x * vz)))
local c = (2 * ((x * vy) - (y * vx)))
T[0] = (((vx + (w * a)) + (y * c)) - (z * b))
T[1] = (((vy + (w * b)) + (z * a)) - (x * c))
T[2] = (((vz + (w * c)) + (x * b)) - (y * a)) end
unrot = function(Q, i, vx, vy, vz) local k = (i * 4)
local x = -(Q[k])
local y = -(Q[(k + 1)])
local z = -(Q[(k + 2)])
local w = Q[(k + 3)]
local a = (2 * ((y * vz) - (z * vy)))
local b = (2 * ((z * vx) - (x * vz)))
local c = (2 * ((x * vy) - (y * vx)))
T[0] = (((vx + (w * a)) + (y * c)) - (z * b))
T[1] = (((vy + (w * b)) + (z * a)) - (x * c))
T[2] = (((vz + (w * c)) + (x * b)) - (y * a)) end
addTurn = function(Q, i, x, y, z) local k = (i * 4)
local qx = Q[k]
local qy = Q[(k + 1)]
local qz = Q[(k + 2)]
local qw = Q[(k + 3)]
x = (x * 0.5)
y = (y * 0.5)
z = (z * 0.5)
local nx = (((qx + (x * qw)) + (y * qz)) - (z * qy))
local ny = (((qy - (x * qz)) + (y * qw)) + (z * qx))
local nz = (((qz + (x * qy)) - (y * qx)) + (z * qw))
local nw = (((qw - (x * qx)) - (y * qy)) - (z * qz))
local l = (1 / math.sqrt(((((nx * nx) + (ny * ny)) + (nz * nz)) + (nw * nw))))
Q[k] = (nx * l)
Q[(k + 1)] = (ny * l)
Q[(k + 2)] = (nz * l)
Q[(k + 3)] = (nw * l) end
createSolver = function(_t1) local world = _t1.world
local bodies = _t1.bodies
local balls = _t1.balls
local _t2 = _t1.joints; if _t2 == nil then _t2 = {} end
local joints = _t2
local _t3 = _t1.pairs; if _t3 == nil then _t3 = {} end
local pairs_ = _t3
local _t4 = _t1.bounce; if _t4 == nil then _t4 = 0 end
local bounce = _t4
local inertia, give, shove, twistApart, solveJoint, measure, solveLimit, solvePair, findSurfaces, touch, rub, solveTouches, solveBounce, n, m, X, Q, V, W, X0, Q0, iM, iA, iB, AX, REACH, bBody, bAt, bR, bGrip, bAxle, bWheel, C0, askAt, askR, pn, pd, pc, pm, farAt
local farR, near, press, touchT, hitV, hitOn, resN, resD, resOn, hits, ask, S, jP, jC, jOut, jc, ju, jw, jt, jr, jLim, jBox, jExtra, pa, pb, pSeg, pR, pBound, bend, far3, ghost, OUT_V
inertia = function(i, x, y, z) rot(Q, i, AX[(i * 3)], AX[((i * 3) + 1)], AX[((i * 3) + 2)])
local a = T[0]
local b = T[1]
local c = T[2]
local d = (iA[i] * (((a * x) + (b * y)) + (c * z)))
local k = iB[i]
T[0] = ((x * k) + (a * d))
T[1] = ((y * k) + (b * d))
T[2] = ((z * k) + (c * d)) end
give = function(i, rx, ry, rz, dx, dy, dz) local x = ((ry * dz) - (rz * dy))
local y = ((rz * dx) - (rx * dz))
local z = ((rx * dy) - (ry * dx))
inertia(i, x, y, z)
return (((iM[i] + (x * T[0])) + (y * T[1])) + (z * T[2])) end
shove = function(i, rx, ry, rz, px, py, pz) local k = (i * 3)
local im = iM[i]
X[k] = (X[k] + (px * im))
X[(k + 1)] = (X[(k + 1)] + (py * im))
X[(k + 2)] = (X[(k + 2)] + (pz * im))
inertia(i, ((ry * pz) - (rz * py)), ((rz * px) - (rx * pz)), ((rx * py) - (ry * px)))
addTurn(Q, i, T[0], T[1], T[2]) end
twistApart = function(a, b, ex, ey, ez) local l = math.sqrt((((ex * ex) + (ey * ey)) + (ez * ez)))
if (l < 1e-9) then return
end
local x = (ex / l)
local y = (ey / l)
local z = (ez / l)
inertia(a, x, y, z)
local ax = T[0]
local ay = T[1]
local az = T[2]
inertia(b, x, y, z)
local bx = T[0]
local by = T[1]
local bz = T[2]
local k = (l / ((((ax + bx) * x) + ((ay + by) * y)) + ((az + bz) * z)))
addTurn(Q, a, (-ax * k), (-ay * k), (-az * k))
addTurn(Q, b, (bx * k), (by * k), (bz * k)) end
solveJoint = function(j) local a = jP[j]
local b = jC[j]
local j3 = (j * 3)
rot(Q, a, S.anchors[j3], S.anchors[(j3 + 1)], S.anchors[(j3 + 2)])
local ax = T[0]
local ay = T[1]
local az = T[2]
rot(Q, b, jOut[j3], jOut[(j3 + 1)], jOut[(j3 + 2)])
local bx = T[0]
local by = T[1]
local bz = T[2]
local ex = (((X[(a * 3)] + ax) - X[(b * 3)]) - bx)
local ey = (((X[((a * 3) + 1)] + ay) - X[((b * 3) + 1)]) - by)
local ez = (((X[((a * 3) + 2)] + az) - X[((b * 3) + 2)]) - bz)
local l = math.sqrt((((ex * ex) + (ey * ey)) + (ez * ez)))
if (l < 1e-9) then return
end
local x = (ex / l)
local y = (ey / l)
local z = (ez / l)
local k = (l / (give(a, ax, ay, az, x, y, z) + give(b, bx, by, bz, x, y, z)))
shove(a, ax, ay, az, (-x * k), (-y * k), (-z * k))
shove(b, bx, by, bz, (x * k), (y * k), (z * k)) end
measure = function(j) local a = jP[j]
local b = jC[j]
local j3 = (j * 3)
local cx = jc[j3]
local cy = jc[(j3 + 1)]
local cz = jc[(j3 + 2)]
rot(Q, b, jt[j3], jt[(j3 + 1)], jt[(j3 + 2)])
unrot(Q, a, T[0], T[1], T[2])
local dx = T[0]
local dy = T[1]
local dz = T[2]
local x = ((cy * dz) - (cz * dy))
local y = ((cz * dx) - (cx * dz))
local z = ((cx * dy) - (cy * dx))
local s = math.sqrt((((x * x) + (y * y)) + (z * z)))
local ang = math.atan2(s, (((cx * dx) + (cy * dy)) + (cz * dz)))
local k = (if (s > 1e-7) then (ang / s) else 1)
x = (x * k)
y = (y * k)
z = (z * k)
bend[0] = (((x * ju[j3]) + (y * ju[(j3 + 1)])) + (z * ju[(j3 + 2)]))
bend[1] = (((x * jw[j3]) + (y * jw[(j3 + 1)])) + (z * jw[(j3 + 2)]))
local ia = (a * 4)
local ib = (b * 4)
local i4 = (j * 4)
local px = -(Q[ia])
local py = -(Q[(ia + 1)])
local pz = -(Q[(ia + 2)])
local pw = Q[(ia + 3)]
local qx = Q[ib]
local qy = Q[(ib + 1)]
local qz = Q[(ib + 2)]
local qw = Q[(ib + 3)]
local mx = ((((pw * qx) + (px * qw)) + (py * qz)) - (pz * qy))
local my = ((((pw * qy) - (px * qz)) + (py * qw)) + (pz * qx))
local mz = ((((pw * qz) + (px * qy)) - (py * qx)) + (pz * qw))
local mw = ((((pw * qw) - (px * qx)) - (py * qy)) - (pz * qz))
local rx = -(jr[i4])
local ry = -(jr[(i4 + 1)])
local rz = -(jr[(i4 + 2)])
local rw = jr[(i4 + 3)]
local sx = ((((mw * rx) + (mx * rw)) + (my * rz)) - (mz * ry))
local sy = ((((mw * ry) - (mx * rz)) + (my * rw)) + (mz * rx))
local sz = ((((mw * rz) + (mx * ry)) - (my * rx)) + (mz * rw))
local sw = ((((mw * rw) - (mx * rx)) - (my * ry)) - (mz * rz))
local t = (2 * math.atan2((((sx * cx) + (sy * cy)) + (sz * cz)), sw))
if (t > math.pi) then t = (t - (2 * math.pi))
elseif (t < -(math.pi)) then t = (t + (2 * math.pi))
end
bend[2] = t end
solveLimit = function(j) local a, b
measure(j)
local j6 = (j * 6)
local wd = S.widen
local p = bend[0]
local q = bend[1]
local t = bend[2]
local u0 = (jLim[j6] - (jExtra[j6] * wd))
local u1 = (jLim[(j6 + 1)] + (jExtra[(j6 + 1)] * wd))
local w0 = (jLim[(j6 + 2)] - (jExtra[(j6 + 2)] * wd))
local w1 = (jLim[(j6 + 3)] + (jExtra[(j6 + 3)] * wd))
local t0 = (jLim[(j6 + 4)] - (jExtra[(j6 + 4)] * wd))
local t1 = (jLim[(j6 + 5)] + (jExtra[(j6 + 5)] * wd))
local p2 = p
local q2 = q
if J.T(jBox[j]) then p2 = (if (p < u0) then u0 else (if (p > u1) then u1 else p))
q2 = (if (q < w0) then w0 else (if (q > w1) then w1 else q))
else local a = (p / (if (p > 0) then u1 else -u0))
local b = (q / (if (q > 0) then w1 else -w0))
local r = ((((a * a) * a) * a) + (((b * b) * b) * b))
if (r > 1) then local k = (1 / math.sqrt(math.sqrt(r)))
p2 = (p * k)
q2 = (q * k)
end
end
a = jP[j]
b = jC[j]
local j3 = (j * 3)
if ((p2 ~= p) or (q2 ~= q)) then local vx = ((ju[j3] * p2) + (jw[j3] * q2))
local vy = ((ju[(j3 + 1)] * p2) + (jw[(j3 + 1)] * q2))
local vz = ((ju[(j3 + 2)] * p2) + (jw[(j3 + 2)] * q2))
local an = math.sqrt((((vx * vx) + (vy * vy)) + (vz * vz)))
local s = (if (an > 1e-7) then (math.sin(an) / an) else 1)
local c = math.cos(an)
local cx = jc[j3]
local cy = jc[(j3 + 1)]
local cz = jc[(j3 + 2)]
rot(Q, a, ((cx * c) + (((vy * cz) - (vz * cy)) * s)), ((cy * c) + (((vz * cx) - (vx * cz)) * s)), ((cz * c) + (((vx * cy) - (vy * cx)) * s)))
local gx = T[0]
local gy = T[1]
local gz = T[2]
rot(Q, b, jt[j3], jt[(j3 + 1)], jt[(j3 + 2)])
local dx = T[0]
local dy = T[1]
local dz = T[2]
local ex = ((dy * gz) - (dz * gy))
local ey = ((dz * gx) - (dx * gz))
local ez = ((dx * gy) - (dy * gx))
local sn = math.sqrt((((ex * ex) + (ey * ey)) + (ez * ez)))
local k = (if (sn > 1e-7) then (math.atan2(sn, (((dx * gx) + (dy * gy)) + (dz * gz))) / sn) else 0)
twistApart(a, b, (ex * k), (ey * k), (ez * k))
end
local t2 = (if (t < t0) then t0 else (if (t > t1) then t1 else t))
if (t2 ~= t) then rot(Q, b, jt[j3], jt[(j3 + 1)], jt[(j3 + 2)])
local k = (t2 - t)
twistApart(a, b, (T[0] * k), (T[1] * k), (T[2] * k))
end end
solvePair = function(i) local a = pa[i]
local b = pb[i]
local a3 = (a * 3)
local b3 = (b * 3)
local s = (i * 12)
local ox = (X[a3] - X[b3])
local oy = (X[(a3 + 1)] - X[(b3 + 1)])
local oz = (X[(a3 + 2)] - X[(b3 + 2)])
if ((((ox * ox) + (oy * oy)) + (oz * oz)) > (pBound[i] * pBound[i])) then return
end
rot(Q, a, pSeg[s], pSeg[(s + 1)], pSeg[(s + 2)])
local p0x = T[0]
local p0y = T[1]
local p0z = T[2]
rot(Q, a, pSeg[(s + 3)], pSeg[(s + 4)], pSeg[(s + 5)])
local ux = (T[0] - p0x)
local uy = (T[1] - p0y)
local uz = (T[2] - p0z)
rot(Q, b, pSeg[(s + 6)], pSeg[(s + 7)], pSeg[(s + 8)])
local q0x = T[0]
local q0y = T[1]
local q0z = T[2]
rot(Q, b, pSeg[(s + 9)], pSeg[(s + 10)], pSeg[(s + 11)])
local vx = (T[0] - q0x)
local vy = (T[1] - q0y)
local vz = (T[2] - q0z)
local wx = ((ox + p0x) - q0x)
local wy = ((oy + p0y) - q0y)
local wz = ((oz + p0z) - q0z)
local A = (((ux * ux) + (uy * uy)) + (uz * uz))
local B = (((ux * vx) + (uy * vy)) + (uz * vz))
local C = (((vx * vx) + (vy * vy)) + (vz * vz))
local D = (((ux * wx) + (uy * wy)) + (uz * wz))
local E = (((vx * wx) + (vy * wy)) + (vz * wz))
local den = ((A * C) - (B * B))
local f = (if (den > 1e-9) then (((B * E) - (C * D)) / den) else 0.5)
f = (if (f < 0) then 0 else (if (f > 1) then 1 else f))
local g = (if (C > 1e-9) then (((B * f) + E) / C) else 0)
g = (if (g < 0) then 0 else (if (g > 1) then 1 else g))
f = (if (A > 1e-9) then (((B * g) - D) / A) else 0)
f = (if (f < 0) then 0 else (if (f > 1) then 1 else f))
local dx = ((wx + (ux * f)) - (vx * g))
local dy = ((wy + (uy * f)) - (vy * g))
local dz = ((wz + (uz * f)) - (vz * g))
local d = math.sqrt((((dx * dx) + (dy * dy)) + (dz * dz)))
local deep = (pR[i] - d)
if ((deep <= 0) or (d < 0.000001)) then return
end
dx = (dx / d)
dy = (dy / d)
dz = (dz / d)
local rax = (p0x + (ux * f))
local ray = (p0y + (uy * f))
local raz = (p0z + (uz * f))
local rbx = (q0x + (vx * g))
local rby = (q0y + (vy * g))
local rbz = (q0z + (vz * g))
local k = (math.min(deep, 0.004) / (give(a, rax, ray, raz, dx, dy, dz) + give(b, rbx, rby, rbz, dx, dy, dz)))
shove(a, rax, ray, raz, (dx * k), (dy * k), (dz * k))
shove(b, rbx, rby, rbz, (-dx * k), (-dy * k), (-dz * k)) end
findSurfaces = function(h) for i = 0, J.under(n) do local k = (i * 3)
local sp = (math.sqrt((((V[k] * V[k]) + (V[(k + 1)] * V[(k + 1)])) + (V[(k + 2)] * V[(k + 2)]))) + (REACH[i] * math.sqrt((((W[k] * W[k]) + (W[(k + 1)] * W[(k + 1)])) + (W[(k + 2)] * W[(k + 2)])))))
local need = (((sp * h) * 1.3) + 0.01)
if J.T(far3((X[k] - farAt[k]), (X[(k + 1)] - farAt[(k + 1)]), (X[(k + 2)] - farAt[(k + 2)]), (farR[i] - need))) then farAt[k] = X[k]; ask[0] = farAt[k]
farAt[(k + 1)] = X[(k + 1)]; ask[1] = farAt[(k + 1)]
farAt[(k + 2)] = X[(k + 2)]; ask[2] = farAt[(k + 2)]
farR[i] = ((need * 4) + 0.08)
near[i] = (if (world.sphere(ask, (REACH[i] + farR[i]), hits) > 0) then 1 else 0)
end
end
for s = 0, J.under(m) do local i = bBody[s]
local k = (i * 3)
local s3 = (s * 3)
rot(Q, i, bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)])
local rx = T[0]
local ry = T[1]
local rz = T[2]
local cx = (function() C0[s3] = (X[k] + rx); return C0[s3] end)()
local cy = (function() C0[(s3 + 1)] = (X[(k + 1)] + ry); return C0[(s3 + 1)] end)()
local cz = (function() C0[(s3 + 2)] = (X[(k + 2)] + rz); return C0[(s3 + 2)] end)()
press[s] = 0
if not J.T(near[i]) then pc[s] = 0
askR[s] = -1
continue
end
local vx = ((V[k] + (W[(k + 1)] * rz)) - (W[(k + 2)] * ry))
local vy = ((V[(k + 1)] + (W[(k + 2)] * rx)) - (W[k] * rz))
local vz = ((V[(k + 2)] + (W[k] * ry)) - (W[(k + 1)] * rx))
local need = (((math.sqrt((((vx * vx) + (vy * vy)) + (vz * vz))) * h) * 1.3) + 0.006)
if not J.T(far3((cx - askAt[s3]), (cy - askAt[(s3 + 1)]), (cz - askAt[(s3 + 2)]), (askR[s] - need))) then continue
end
askAt[s3] = cx; ask[0] = askAt[s3]
askAt[(s3 + 1)] = cy; ask[1] = askAt[(s3 + 1)]
askAt[(s3 + 2)] = cz; ask[2] = askAt[(s3 + 2)]
askR[s] = ((need * 2.2) + 0.012)
local R = (bR[s] + askR[s])
local c = world.sphere(ask, R, hits)
local got = 0
local least = (R + (bR[s] * 0.6))
for e = 0, J.under(c) do if ((hits[e].depth > R) and (hits[e].depth < least)) then least = hits[e].depth
end
end
for e = 0, J.under(c) do local o
if ((hits[e].depth > R) and (hits[e].depth > least)) then continue
end
local N = hits[e].n
local D = ((((N[0] * cx) + (N[1] * cy)) + (N[2] * cz)) - (R - hits[e].depth))
local same = -1
for g = 0, J.under(got) do local o = (((s * PLANES) + g) * 3)
if ((((pn[o] * N[0]) + (pn[(o + 1)] * N[1])) + (pn[(o + 2)] * N[2])) > 0.995) then same = g
break
end
end
if (same >= 0) then local o = ((s * PLANES) + same)
if (D > pd[o]) then pd[o] = D
pn[(o * 3)] = N[0]
pn[((o * 3) + 1)] = N[1]
pn[((o * 3) + 2)] = N[2]
pm[o] = hits[e].mat
end
continue
end
if (got == PLANES) then continue
end
o = ((s * PLANES) + (function() local _t5 = got; got = _t5 + 1; return _t5 end)())
pn[(o * 3)] = N[0]
pn[((o * 3) + 1)] = N[1]
pn[((o * 3) + 2)] = N[2]
pd[o] = D
pm[o] = hits[e].mat
end
pc[s] = got
end end
touch = function(s, i, o, nx, ny, nz, D, mat, h) local s3 = (s * 3)
local k = (i * 3)
local r = bR[s]
rot(Q, i, bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)])
local lx = T[0]
local ly = T[1]
local lz = T[2]
local sep = (((((nx * (X[k] + lx)) + (ny * (X[(k + 1)] + ly))) + (nz * (X[(k + 2)] + lz))) - D) - r)
if (sep >= 0) then return
end
local sep0 = (((((nx * C0[s3]) + (ny * C0[(s3 + 1)])) + (nz * C0[(s3 + 2)])) - D) - r)
local want = (if (sep0 >= 0) then 0 else math.min(0, (sep0 + (OUT_V * h))))
local deep = (want - sep)
if (deep <= 0) then return
end
local rx = (lx - (nx * r))
local ry = (ly - (ny * r))
local rz = (lz - (nz * r))
unrot(Q, i, rx, ry, rz)
rot(Q0, i, T[0], T[1], T[2])
local sx = (((X[k] + rx) - X0[k]) - T[0])
local sy = (((X[(k + 1)] + ry) - X0[(k + 1)]) - T[1])
local sz = (((X[(k + 2)] + rz) - X0[(k + 2)]) - T[2])
local into = (-((((sx * nx) + (sy * ny)) + (sz * nz))) / h)
if (o >= 0) then hitOn[o] = 1
if (into > hitV[o]) then hitV[o] = into
end
end
if (into > S.hard) then S.hard = into
end
if (((S.time - touchT[s]) > 0.12) and (into > S.hit.v)) then local H = S.hit
H.v = into
H.ball = s
H.mat = mat
H.p[0] = (X[k] + rx)
H.p[1] = (X[(k + 1)] + ry)
H.p[2] = (X[(k + 2)] + rz)
end
touchT[s] = S.time
local ln = (deep / give(i, rx, ry, rz, nx, ny, nz))
shove(i, rx, ry, rz, (nx * ln), (ny * ln), (nz * ln))
press[s] = (press[s] + (ln / h))
S.touching = S.touching + 1
rot(Q, i, bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)])
local r2x = (T[0] - (nx * r))
local r2y = (T[1] - (ny * r))
local r2z = (T[2] - (nz * r))
unrot(Q, i, r2x, r2y, r2z)
rot(Q0, i, T[0], T[1], T[2])
sx = (((X[k] + r2x) - X0[k]) - T[0])
sy = (((X[(k + 1)] + r2y) - X0[(k + 1)]) - T[1])
sz = (((X[(k + 2)] + r2z) - X0[(k + 2)]) - T[2])
local d = (((sx * nx) + (sy * ny)) + (sz * nz))
sx = (sx - (nx * d))
sy = (sy - (ny * d))
sz = (sz - (nz * d))
if J.T(bWheel[s]) then rot(Q, i, bAxle[s3], bAxle[(s3 + 1)], bAxle[(s3 + 2)])
local ax = T[0]
local ay = T[1]
local az = T[2]
local up = (((ax * nx) + (ay * ny)) + (az * nz))
if (math.abs(up) < 0.75) then local fx = ((ay * nz) - (az * ny))
local fy = ((az * nx) - (ax * nz))
local fz = ((ax * ny) - (ay * nx))
local f = (1 / J.hypot(fx, fy, fz))
fx = (fx * f)
fy = (fy * f)
fz = (fz * f)
local roll = (((sx * fx) + (sy * fy)) + (sz * fz))
sx = (sx - (fx * roll))
sy = (sy - (fy * roll))
sz = (sz - (fz * roll))
rub(i, r2x, r2y, r2z, (fx * roll), (fy * roll), (fz * roll), (S.rolling * ln))
end
end
local v = (math.sqrt((((sx * sx) + (sy * sy)) + (sz * sz))) / h)
if (v > S.scrape) then S.scrape = v
end
rub(i, r2x, r2y, r2z, sx, sy, sz, (bGrip[s] * ln)) end
rub = function(i, rx, ry, rz, sx, sy, sz, most) local l = math.sqrt((((sx * sx) + (sy * sy)) + (sz * sz)))
if (l < 1e-9) then return
end
local x = (sx / l)
local y = (sy / l)
local z = (sz / l)
local k = math.min((l / give(i, rx, ry, rz, x, y, z)), most)
shove(i, rx, ry, rz, (-x * k), (-y * k), (-z * k)) end
solveTouches = function(h, down) for q = 0, J.under(m) do local s = (if (down and down ~= 0 and down ~= "") then ((m - 1) - q) else q)
local i = bBody[s]
if J.T(resOn[s]) then touch(s, i, -1, resN[(s * 3)], resN[((s * 3) + 1)], resN[((s * 3) + 2)], resD[s], nil, h)
end
if not J.T(ghost[i]) then for e = (pc[s] - 1), 0, -1 do local o = ((s * PLANES) + e)
touch(s, i, o, pn[(o * 3)], pn[((o * 3) + 1)], pn[((o * 3) + 2)], pd[o], pm[o], h)
end
end
end end
solveBounce = function() for s = 0, J.under(m) do for e = 0, J.under(pc[s]) do local o = ((s * PLANES) + e)
if (not J.T(hitOn[o]) or (hitV[o] < 0.7)) then continue
end
local i = bBody[s]
local k = (i * 3)
local nx = pn[(o * 3)]
local ny = pn[((o * 3) + 1)]
local nz = pn[((o * 3) + 2)]
local r = bR[s]
rot(Q, i, bAt[(s * 3)], bAt[((s * 3) + 1)], bAt[((s * 3) + 2)])
local rx = (T[0] - (nx * r))
local ry = (T[1] - (ny * r))
local rz = (T[2] - (nz * r))
local v = (((((V[k] + (W[(k + 1)] * rz)) - (W[(k + 2)] * ry)) * nx) + (((V[(k + 1)] + (W[(k + 2)] * rx)) - (W[k] * rz)) * ny)) + (((V[(k + 2)] + (W[k] * ry)) - (W[(k + 1)] * rx)) * nz))
local add = ((hitV[o] * bounce) - v)
if (add <= 0) then continue
end
local p = (add / give(i, rx, ry, rz, nx, ny, nz))
V[k] = (V[k] + ((nx * p) * iM[i]))
V[(k + 1)] = (V[(k + 1)] + ((ny * p) * iM[i]))
V[(k + 2)] = (V[(k + 2)] + ((nz * p) * iM[i]))
inertia(i, (((ry * nz) - (rz * ny)) * p), (((rz * nx) - (rx * nz)) * p), (((rx * ny) - (ry * nx)) * p))
W[k] = (W[k] + T[0])
W[(k + 1)] = (W[(k + 1)] + T[1])
W[(k + 2)] = (W[(k + 2)] + T[2])
end
end end
n = J.len(bodies)
m = J.len(balls)
local nj = J.len(joints)
local np = J.len(pairs_)
local F = function(k) return J.zeros(k) end
X = F((n * 3))
Q = F((n * 4))
V = F((n * 3))
W = F((n * 3))
X0 = F((n * 3))
Q0 = F((n * 4))
iM = F(n)
iA = F(n)
iB = F(n)
AX = F((n * 3))
REACH = F(n)
J.m_forEach(bodies, function(b, i) iM[i] = (1 / b.mass)
iB[i] = (1 / b.across)
iA[i] = ((1 / b.along) - (1 / b.across))
J.m_set(AX, b.axis, (i * 3))
REACH[i] = b.reach
Q[((i * 4) + 3)] = 1 end)
bBody = J.zeros(m)
bAt = F((m * 3))
bR = F(m)
bGrip = F(m)
bAxle = F((m * 3))
bWheel = J.zeros(m)
J.m_forEach(balls, function(b, i) bBody[i] = b.body
J.m_set(bAt, b.at, (i * 3))
bR[i] = b.r
bGrip[i] = b.grip
if J.T(b.axle) then bWheel[i] = 1
J.m_set(bAxle, b.axle, (i * 3))
end end)
C0 = F((m * 3))
askAt = F((m * 3))
askR = J.m_fill(F(m), -1)
pn = F(((m * PLANES) * 3))
pd = F((m * PLANES))
pc = J.zeros(m)
pm = J.m_fill(J.zeros((m * PLANES), true), nil)
farAt = F((n * 3))
farR = J.m_fill(F(n), -1)
near = J.zeros(n)
press = F(m)
touchT = J.m_fill(F(m), -9)
hitV = F((m * PLANES))
hitOn = J.zeros((m * PLANES))
resN = F((m * 3))
resD = F(m)
resOn = J.zeros(m)
hits = {}
ask = {[0] = 0, 0, 0}
local dir = {[0] = 0, 0, 0}
S = {X = X, Q = Q, V = V, W = W, n = n, m = m, balls = balls, time = 0, grip = bGrip, press = press, hit = {v = 0, ball = -1, p = {[0] = 0, 0, 0}, mat = nil}, hard = 0, scrape = 0, touching = 0, joints = joints, pairs = pairs_, anchors = F((nj * 3)), widen = 0}
jP = J.zeros(nj)
jC = J.zeros(nj)
jOut = F((nj * 3))
jc = F((nj * 3))
ju = F((nj * 3))
jw = F((nj * 3))
jt = F((nj * 3))
jr = F((nj * 4))
jLim = F((nj * 6))
jBox = J.zeros(nj)
jExtra = F((nj * 6))
J.m_forEach(joints, function(j, i) jP[i] = j.parent
jC[i] = j.child
J.m_set(S.anchors, j.anchor, (i * 3))
J.m_set(jOut, j.out, (i * 3))
J.m_set(jc, j.centre, (i * 3))
J.m_set(ju, j.u, (i * 3))
J.m_set(jw, j.w, (i * 3))
J.m_set(jt, j.axis, (i * 3))
J.m_set(jr, j.ref, (i * 4))
J.m_set(jLim, j.lim, (i * 6))
jBox[i] = (if J.T(j.box) then 1 else 0) end)
pa = J.zeros(np)
pb = J.zeros(np)
pSeg = F((np * 12))
pR = F(np)
pBound = F(np)
J.m_forEach(pairs_, function(p, i) pa[i] = p.a.body
pb[i] = p.b.body
J.m_set(pSeg, J.join(J.list(p.a.from), J.list(p.a.to), J.list(p.b.from), J.list(p.b.to)), (i * 12))
pR[i] = (p.a.r + p.b.r)
local far = function(c) return math.max(J.hypot(J.unpack(J.join(J.list(c.from)))), J.hypot(J.unpack(J.join(J.list(c.to))))) end
pBound[i] = ((far(p.a) + far(p.b)) + pR[i]) end)
bend = F(3)
S.openLimits = function() for j = 0, J.under(nj) do measure(j)
local e = (j * 6)
for k = 0, 2 do jExtra[(e + (k * 2))] = (math.max(0, (jLim[(e + (k * 2))] - bend[k])) * 1.02)
jExtra[((e + (k * 2)) + 1)] = (math.max(0, (bend[k] - jLim[((e + (k * 2)) + 1)])) * 1.02)
end
if not J.T(jBox[j]) then local a = (bend[0] / (if (bend[0] > 0) then (jLim[(e + 1)] + jExtra[(e + 1)]) else (-(jLim[e]) + jExtra[e])))
local b = (bend[1] / (if (bend[1] > 0) then (jLim[(e + 3)] + jExtra[(e + 3)]) else (-(jLim[(e + 2)]) + jExtra[(e + 2)])))
local r = math.pow(((((a * a) * a) * a) + (((b * b) * b) * b)), 0.25)
if (r > 1) then for k = 0, 3 do jExtra[(e + k)] = (jExtra[(e + k)] + (((math.abs(jLim[(e + k)]) * (r - 1)) * 1.05) + (jExtra[(e + k)] * (r - 1))))
end
end
end
end
S.widen = 1 end
S.bend = function(j) measure(j)
return bend end
far3 = function(x, y, z, r) return ((r < 0) or ((((x * x) + (y * y)) + (z * z)) > (r * r))) end
S.checkSide = function(s, fx, fy, fz) local s3 = (s * 3)
local i = bBody[s]
rot(Q, i, bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)])
local cx = (X[(i * 3)] + T[0])
local cy = (X[((i * 3) + 1)] + T[1])
local cz = (X[((i * 3) + 2)] + T[2])
dir[0] = (cx - fx)
dir[1] = (cy - fy)
dir[2] = (cz - fz)
local l = J.hypot(dir[0], dir[1], dir[2])
resOn[s] = 0
if (l < 0.02) then return
end
dir[0] = (dir[0] / l)
dir[1] = (dir[1] / l)
dir[2] = (dir[2] / l)
ask[0] = fx
ask[1] = fy
ask[2] = fz
local g = world.ray(ask, dir, l)
if not (g and g ~= 0 and g ~= "") then return
end
local N = (if J.T(g.face) then g.face else g.n)
if ((((N[0] * dir[0]) + (N[1] * dir[1])) + (N[2] * dir[2])) > -0.02) then return
end
resOn[s] = 1
resN[s3] = N[0]
resN[(s3 + 1)] = N[1]
resN[(s3 + 2)] = N[2]
resD[s] = (((N[0] * g.p[0]) + (N[1] * g.p[1])) + (N[2] * g.p[2])) end
ghost = J.zeros(n)
S.freeStuck = function() for j = 0, J.under(nj) do local g = S.gap(j)
local b = jC[j]
if (g > 0.045) then ghost[b] = 1
elseif ((g < 0.012) and not J.T(ghost[jP[j]])) then ghost[b] = 0
end
end end
OUT_V = 1.5
S.rolling = 0.02
S.muscle = function(a, b, wx, wy, wz, most, thick, h) local a3 = (a * 3)
local b3 = (b * 3)
local x = ((wx - W[b3]) + W[a3])
local y = ((wy - W[(b3 + 1)]) + W[(a3 + 1)])
local z = ((wz - W[(b3 + 2)]) + W[(a3 + 2)])
local l = math.sqrt((((x * x) + (y * y)) + (z * z)))
if (l < 0.000001) then return
end
x = (x / l)
y = (y / l)
z = (z / l)
inertia(a, x, y, z)
local ax = T[0]
local ay = T[1]
local az = T[2]
inertia(b, x, y, z)
local bx = T[0]
local by = T[1]
local bz = T[2]
local k = math.min((l / ((((ax + bx) * x) + ((ay + by) * y)) + ((az + bz) * z))), ((most + (thick * l)) * h))
W[a3] = (W[a3] - (ax * k))
W[(a3 + 1)] = (W[(a3 + 1)] - (ay * k))
W[(a3 + 2)] = (W[(a3 + 2)] - (az * k))
W[b3] = (W[b3] + (bx * k))
W[(b3 + 1)] = (W[(b3 + 1)] + (by * k))
W[(b3 + 2)] = (W[(b3 + 2)] + (bz * k)) end
S.steady = function(i, wx, wy, wz, most, h) local k = (i * 3)
local x = (wx - W[k])
local y = (wy - W[(k + 1)])
local z = (wz - W[(k + 2)])
local l = math.sqrt((((x * x) + (y * y)) + (z * z)))
if (l < 0.000001) then return
end
x = (x / l)
y = (y / l)
z = (z / l)
inertia(i, x, y, z)
local p = math.min((l / (((T[0] * x) + (T[1] * y)) + (T[2] * z))), (most * h))
W[k] = (W[k] + (T[0] * p))
W[(k + 1)] = (W[(k + 1)] + (T[1] * p))
W[(k + 2)] = (W[(k + 2)] + (T[2] * p)) end
S.speedAt = function(i, r, d) local k = (i * 3)
return (((((V[k] + (W[(k + 1)] * r[2])) - (W[(k + 2)] * r[1])) * d[0]) + (((V[(k + 1)] + (W[(k + 2)] * r[0])) - (W[k] * r[2])) * d[1])) + (((V[(k + 2)] + (W[k] * r[1])) - (W[(k + 1)] * r[0])) * d[2])) end
S.giveAt = function(i, r, d) return give(i, r[0], r[1], r[2], d[0], d[1], d[2]) end
S.knock = function(i, r, d, p) local k = (i * 3)
local im = (iM[i] * p)
V[k] = (V[k] + (d[0] * im))
V[(k + 1)] = (V[(k + 1)] + (d[1] * im))
V[(k + 2)] = (V[(k + 2)] + (d[2] * im))
inertia(i, (((r[1] * d[2]) - (r[2] * d[1])) * p), (((r[2] * d[0]) - (r[0] * d[2])) * p), (((r[0] * d[1]) - (r[1] * d[0])) * p))
W[k] = (W[k] + T[0])
W[(k + 1)] = (W[(k + 1)] + T[1])
W[(k + 2)] = (W[(k + 2)] + T[2]) end
S.axis = function(i, v, out) rot(Q, i, v[0], v[1], v[2])
out[0] = T[0]
out[1] = T[1]
out[2] = T[2]
return out end
S.back = function(i, v, out) unrot(Q, i, v[0], v[1], v[2])
out[0] = T[0]
out[1] = T[1]
out[2] = T[2]
return out end
S.clearHit = function() S.hit.v = 0
S.hit.ball = -1 end
S.reset = function() J.m_fill(ghost, 0)
J.m_fill(askR, -1)
J.m_fill(farR, -1)
J.m_fill(near, 0)
J.m_fill(pc, 0)
J.m_fill(resOn, 0)
J.m_fill(touchT, -9)
J.m_fill(press, 0)
S.time = 0
S.touching = 0
S.scrape = 0
S.hard = 0
S.clearHit() end
S.lastTouch = touchT
S.slice = function(h, drag, spinDrag) S.time = (S.time + h)
findSurfaces(h)
J.m_set(X0, X)
J.m_set(Q0, Q)
S.touching = 0
S.scrape = 0
if (bounce and bounce ~= 0 and bounce ~= "") then J.m_fill(hitOn, 0)
J.m_fill(hitV, 0)
end
local kv = (1 - (drag * h))
local kw = (1 - (spinDrag * h))
for i = 0, J.under(n) do local k = (i * 3)
V[k] = (V[k] * kv)
V[(k + 1)] = ((V[(k + 1)] * kv) - (9.81 * h))
V[(k + 2)] = (V[(k + 2)] * kv)
W[k] = (W[k] * kw)
W[(k + 1)] = (W[(k + 1)] * kw)
W[(k + 2)] = (W[(k + 2)] * kw)
local l = math.sqrt((((V[k] * V[k]) + (V[(k + 1)] * V[(k + 1)])) + (V[(k + 2)] * V[(k + 2)])))
if (l > MAX_V) then l = (MAX_V / l)
V[k] = (V[k] * l)
V[(k + 1)] = (V[(k + 1)] * l)
V[(k + 2)] = (V[(k + 2)] * l)
end
l = math.sqrt((((W[k] * W[k]) + (W[(k + 1)] * W[(k + 1)])) + (W[(k + 2)] * W[(k + 2)])))
if (l > MAX_W) then l = (MAX_W / l)
W[k] = (W[k] * l)
W[(k + 1)] = (W[(k + 1)] * l)
W[(k + 2)] = (W[(k + 2)] * l)
end
X[k] = (X[k] + (V[k] * h))
X[(k + 1)] = (X[(k + 1)] + (V[(k + 1)] * h))
X[(k + 2)] = (X[(k + 2)] + (V[(k + 2)] * h))
addTurn(Q, i, (W[k] * h), (W[(k + 1)] * h), (W[(k + 2)] * h))
end
for j = 0, J.under(nj) do solveJoint(j)
solveLimit(j)
end
for i = 0, J.under(np) do solvePair(i)
end
solveTouches(h, false)
if (nj and nj ~= 0 and nj ~= "") then for k = (if (S.hard > 5) then 3 else 1), J.over(0), -1 do for j = (nj - 1), 0, -1 do solveJoint(j)
end
if (k > 1) then for j = 0, J.under(nj) do solveJoint(j)
end
end
solveTouches(h, true)
end
end
S.hard = (S.hard * 0.9)
local f = (1 / h)
for i = 0, J.under(n) do local k = (i * 3)
local q = (i * 4)
V[k] = ((X[k] - X0[k]) * f)
V[(k + 1)] = ((X[(k + 1)] - X0[(k + 1)]) * f)
V[(k + 2)] = ((X[(k + 2)] - X0[(k + 2)]) * f)
local ax = Q[q]
local ay = Q[(q + 1)]
local az = Q[(q + 2)]
local aw = Q[(q + 3)]
local bx = -(Q0[q])
local by = -(Q0[(q + 1)])
local bz = -(Q0[(q + 2)])
local bw = Q0[(q + 3)]
local x = ((((aw * bx) + (ax * bw)) + (ay * bz)) - (az * by))
local y = ((((aw * by) - (ax * bz)) + (ay * bw)) + (az * bx))
local z = ((((aw * bz) + (ax * by)) - (ay * bx)) + (az * bw))
local w = ((((aw * bw) - (ax * bx)) - (ay * by)) - (az * bz))
local g = (if (w < 0) then (-2 * f) else (2 * f))
W[k] = (x * g)
W[(k + 1)] = (y * g)
W[(k + 2)] = (z * g)
end
if (bounce and bounce ~= 0 and bounce ~= "") then solveBounce()
end end
S.gap = function(j) local a = jP[j]
local b = jC[j]
local j3 = (j * 3)
rot(Q, a, S.anchors[j3], S.anchors[(j3 + 1)], S.anchors[(j3 + 2)])
local x = (X[(a * 3)] + T[0])
local y = (X[((a * 3) + 1)] + T[1])
local z = (X[((a * 3) + 2)] + T[2])
rot(Q, b, jOut[j3], jOut[(j3 + 1)], jOut[(j3 + 2)])
return J.hypot(((x - X[(b * 3)]) - T[0]), ((y - X[((b * 3) + 1)]) - T[1]), ((z - X[((b * 3) + 2)]) - T[2])) end
return S end
T = J.zeros(8)
PLANES = 4
MAX_V = 45
MAX_W = 45
return {createSolver = createSolver}
