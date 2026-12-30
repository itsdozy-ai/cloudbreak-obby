--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll-solver.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function J_under(v) return math.ceil(v) - 1 end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local PLANES = 4
local MAX_V = 45
local MAX_W = 45
local function spun(x, y, z, w, vx, vy, vz) local a = (2 * ((y * vz) - (z * vy)))
local b = (2 * ((z * vx) - (x * vz)))
local c = (2 * ((x * vy) - (y * vx)))
return (((vx + (w * a)) + (y * c)) - (z * b)), (((vy + (w * b)) + (z * a)) - (x * c)), (((vz + (w * c)) + (x * b)) - (y * a)) end
local function rot(Q, i, vx, vy, vz) local k = (i * 4)
return spun(Q[k], Q[(k + 1)], Q[(k + 2)], Q[(k + 3)], vx, vy, vz) end
local function unrot(Q, i, vx, vy, vz) local k = (i * 4)
return spun(-(Q[k]), -(Q[(k + 1)]), -(Q[(k + 2)]), Q[(k + 3)], vx, vy, vz) end
local function addTurn(Q, i, qx, qy, qz, qw, x, y, z) x = (x * 0.5)
y = (y * 0.5)
z = (z * 0.5)
local nx = (((qx + (x * qw)) + (y * qz)) - (z * qy))
local ny = (((qy - (x * qz)) + (y * qw)) + (z * qx))
local nz = (((qz + (x * qy)) - (y * qx)) + (z * qw))
local nw = (((qw - (x * qx)) - (y * qy)) - (z * qz))
local l = (1 / math.sqrt(((((nx * nx) + (ny * ny)) + (nz * nz)) + (nw * nw))))
local k = (i * 4)
Q[k] = (nx * l)
Q[(k + 1)] = (ny * l)
Q[(k + 2)] = (nz * l)
Q[(k + 3)] = (nw * l) end
local function createSolver(_t1) local world = _t1.world
local bodies = _t1.bodies
local balls = _t1.balls
local _t2 = _t1.joints; if _t2 == nil then _t2 = {} end
local joints = _t2
local _t3 = _t1.pairs; if _t3 == nil then _t3 = {} end
local pairs_ = _t3
local _t4 = _t1.bounce; if _t4 == nil then _t4 = 0 end
local bounce = _t4
local n = J_len(bodies)
local m = J_len(balls)
local nj = J_len(joints)
local np = J_len(pairs_)
local function F(k) return J.zeros(k) end
local X = F((n * 3))
local Q = F((n * 4))
local V = F((n * 3))
local W = F((n * 3))
local X0 = F((n * 3))
local Q0 = F((n * 4))
local iM = F(n)
local iA = F(n)
local iB = F(n)
local AX = F((n * 3))
local REACH = F(n)
J.m_forEach(bodies, function(b, i) iM[i] = (1 / b.mass)
iB[i] = (1 / b.across)
iA[i] = ((1 / b.along) - (1 / b.across))
J.m_set(AX, b.axis, (i * 3))
REACH[i] = b.reach
Q[((i * 4) + 3)] = 1 end)
local bBody = J.zeros(m)
local bAt = F((m * 3))
local bR = F(m)
local bGrip = F(m)
local bAxle = F((m * 3))
local bWheel = J.zeros(m)
J.m_forEach(balls, function(b, i) bBody[i] = b.body
J.m_set(bAt, b.at, (i * 3))
bR[i] = b.r
bGrip[i] = b.grip
if J_T(b.axle) then bWheel[i] = 1
J.m_set(bAxle, b.axle, (i * 3))
end end)
local moved = F(n)
local askMoved = F(m)
local askAt = F((m * 3))
local askR = J.m_fill(F(m), -1)
local pn = F(((m * PLANES) * 3))
local pd = F((m * PLANES))
local pc = J.zeros(m)
local pm = J.m_fill(J.zeros((m * PLANES), true), nil)
local farAt = F((n * 3))
local farR = J.m_fill(F(n), -1)
local near = J.zeros(n)
local corner = J.m_map(bodies, function() return world.corner() end)
local press = F(m)
local touchT = J.m_fill(F(m), -9)
local hitV = F((m * PLANES))
local hitOn = J.zeros((m * PLANES))
local resN = F((m * 3))
local resD = F(m)
local resOn = J.zeros(m)
local hits = {}
local ask = {[0] = 0, 0, 0}
local dir = {[0] = 0, 0, 0}
local anchors = F((nj * 3))
local S = {X = X, Q = Q, V = V, W = W, n = n, m = m, balls = balls, time = 0, grip = bGrip, press = press, hit = {v = 0, ball = -1, p = {[0] = 0, 0, 0}, mat = nil}, hard = 0, scrape = 0, touching = 0, joints = joints, pairs = pairs_, anchors = anchors, widen = 0}
local jP = J.zeros(nj)
local jC = J.zeros(nj)
local jOut = F((nj * 3))
local jc = F((nj * 3))
local ju = F((nj * 3))
local jw = F((nj * 3))
local jt = F((nj * 3))
local jr = F((nj * 4))
local jLim = F((nj * 6))
local jBox = J.zeros(nj)
local jExtra = F((nj * 6))
J.m_forEach(joints, function(j, i) jP[i] = j.parent
jC[i] = j.child
J.m_set(anchors, j.anchor, (i * 3))
J.m_set(jOut, j.out, (i * 3))
J.m_set(jc, j.centre, (i * 3))
J.m_set(ju, j.u, (i * 3))
J.m_set(jw, j.w, (i * 3))
J.m_set(jt, j.axis, (i * 3))
J.m_set(jr, j.ref, (i * 4))
J.m_set(jLim, j.lim, (i * 6))
jBox[i] = (if J_T(j.box) then 1 else 0) end)
local pa = J.zeros(np)
local pb = J.zeros(np)
local pSeg = F((np * 12))
local pR = F(np)
local pBound = F(np)
J.m_forEach(pairs_, function(p, i) pa[i] = p.a.body
pb[i] = p.b.body
J.m_set(pSeg, J.join(J.list(p.a.from), J.list(p.a.to), J.list(p.b.from), J.list(p.b.to)), (i * 12))
pR[i] = (p.a.r + p.b.r)
local function far(c) return math.max(J.hypot(J.unpack(J_copy(c.from))), J.hypot(J.unpack(J_copy(c.to)))) end
pBound[i] = (((far(p.a) + far(p.b)) + pR[i]) ^ 2) end)
local function axisOf(i) local k = (i * 3)
return rot(Q, i, AX[k], AX[(k + 1)], AX[(k + 2)]) end
local bend
S.openLimits = function() local nj = nj
local S = S
local jExtra = jExtra
local jLim = jLim
local bend = bend
local jBox = jBox
for j = 0, J_under(nj) do S.bend(j)
local e = (j * 6)
for k = 0, 2 do jExtra[(e + (k * 2))] = (math.max(0, (jLim[(e + (k * 2))] - bend[k])) * 1.02)
jExtra[((e + (k * 2)) + 1)] = (math.max(0, (bend[k] - jLim[((e + (k * 2)) + 1)])) * 1.02)
end
if not J_T(jBox[j]) then local a = (bend[0] / (if (bend[0] > 0) then (jLim[(e + 1)] + jExtra[(e + 1)]) else (-(jLim[e]) + jExtra[e])))
local b = (bend[1] / (if (bend[1] > 0) then (jLim[(e + 3)] + jExtra[(e + 3)]) else (-(jLim[(e + 2)]) + jExtra[(e + 2)])))
local r = math.pow(((((a * a) * a) * a) + (((b * b) * b) * b)), 0.25)
if (r > 1) then for k = 0, 3 do jExtra[(e + k)] = (jExtra[(e + k)] + (((math.abs(jLim[(e + k)]) * (r - 1)) * 1.05) + (jExtra[(e + k)] * (r - 1))))
end
end
end
end
S.widen = 1 end
bend = {[0] = 0, 0, 0}
local function measure(j) local Q = Q
local jr = jr
local a = jP[j]
local b = jC[j]
local j3 = (j * 3)
local cx = jc[j3]
local cy = jc[(j3 + 1)]
local cz = jc[(j3 + 2)]
local ox, oy, oz
do local vx_i1, vy_i1, vz_i1 = jt[j3], jt[(j3 + 1)], jt[(j3 + 2)]
local k_i1 = (b * 4)
do local x_i2, y_i2, z_i2, w_i2 = Q[k_i1], Q[(k_i1 + 1)], Q[(k_i1 + 2)], Q[(k_i1 + 3)]
local a_i2 = (2 * ((y_i2 * vz_i1) - (z_i2 * vy_i1)))
local b_i2 = (2 * ((z_i2 * vx_i1) - (x_i2 * vz_i1)))
local c_i2 = (2 * ((x_i2 * vy_i1) - (y_i2 * vx_i1)))
ox, oy, oz = (((vx_i1 + (w_i2 * a_i2)) + (y_i2 * c_i2)) - (z_i2 * b_i2)), (((vy_i1 + (w_i2 * b_i2)) + (z_i2 * a_i2)) - (x_i2 * c_i2)), (((vz_i1 + (w_i2 * c_i2)) + (x_i2 * b_i2)) - (y_i2 * a_i2)) end end
local dx, dy, dz
do local k_i3 = (a * 4)
do local x_i4, y_i4, z_i4, w_i4 = -(Q[k_i3]), -(Q[(k_i3 + 1)]), -(Q[(k_i3 + 2)]), Q[(k_i3 + 3)]
local a_i4 = (2 * ((y_i4 * oz) - (z_i4 * oy)))
local b_i4 = (2 * ((z_i4 * ox) - (x_i4 * oz)))
local c_i4 = (2 * ((x_i4 * oy) - (y_i4 * ox)))
dx, dy, dz = (((ox + (w_i4 * a_i4)) + (y_i4 * c_i4)) - (z_i4 * b_i4)), (((oy + (w_i4 * b_i4)) + (z_i4 * a_i4)) - (x_i4 * c_i4)), (((oz + (w_i4 * c_i4)) + (x_i4 * b_i4)) - (y_i4 * a_i4)) end end
local x = ((cy * dz) - (cz * dy))
local y = ((cz * dx) - (cx * dz))
local z = ((cx * dy) - (cy * dx))
local s = math.sqrt((((x * x) + (y * y)) + (z * z)))
local ang = math.atan2(s, (((cx * dx) + (cy * dy)) + (cz * dz)))
local k = (if (s > 1e-7) then (ang / s) else 1)
x = (x * k)
y = (y * k)
z = (z * k)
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
return (((x * ju[j3]) + (y * ju[(j3 + 1)])) + (z * ju[(j3 + 2)])), (((x * jw[j3]) + (y * jw[(j3 + 1)])) + (z * jw[(j3 + 2)])), t, ox, oy, oz end
S.bend = function(j) local Q = Q
local jr = jr
local bend = bend
local u, w, t
do local a_i5 = jP[j]
local b_i5 = jC[j]
local j3_i5 = (j * 3)
local cx_i5 = jc[j3_i5]
local cy_i5 = jc[(j3_i5 + 1)]
local cz_i5 = jc[(j3_i5 + 2)]
local ox_i5, oy_i5, oz_i5
do local vx_i6, vy_i6, vz_i6 = jt[j3_i5], jt[(j3_i5 + 1)], jt[(j3_i5 + 2)]
local k_i6 = (b_i5 * 4)
do local x_i7, y_i7, z_i7, w_i7 = Q[k_i6], Q[(k_i6 + 1)], Q[(k_i6 + 2)], Q[(k_i6 + 3)]
local a_i7 = (2 * ((y_i7 * vz_i6) - (z_i7 * vy_i6)))
local b_i7 = (2 * ((z_i7 * vx_i6) - (x_i7 * vz_i6)))
local c_i7 = (2 * ((x_i7 * vy_i6) - (y_i7 * vx_i6)))
ox_i5, oy_i5, oz_i5 = (((vx_i6 + (w_i7 * a_i7)) + (y_i7 * c_i7)) - (z_i7 * b_i7)), (((vy_i6 + (w_i7 * b_i7)) + (z_i7 * a_i7)) - (x_i7 * c_i7)), (((vz_i6 + (w_i7 * c_i7)) + (x_i7 * b_i7)) - (y_i7 * a_i7)) end end
local dx_i5, dy_i5, dz_i5
do local k_i8 = (a_i5 * 4)
do local x_i9, y_i9, z_i9, w_i9 = -(Q[k_i8]), -(Q[(k_i8 + 1)]), -(Q[(k_i8 + 2)]), Q[(k_i8 + 3)]
local a_i9 = (2 * ((y_i9 * oz_i5) - (z_i9 * oy_i5)))
local b_i9 = (2 * ((z_i9 * ox_i5) - (x_i9 * oz_i5)))
local c_i9 = (2 * ((x_i9 * oy_i5) - (y_i9 * ox_i5)))
dx_i5, dy_i5, dz_i5 = (((ox_i5 + (w_i9 * a_i9)) + (y_i9 * c_i9)) - (z_i9 * b_i9)), (((oy_i5 + (w_i9 * b_i9)) + (z_i9 * a_i9)) - (x_i9 * c_i9)), (((oz_i5 + (w_i9 * c_i9)) + (x_i9 * b_i9)) - (y_i9 * a_i9)) end end
local x_i5 = ((cy_i5 * dz_i5) - (cz_i5 * dy_i5))
local y_i5 = ((cz_i5 * dx_i5) - (cx_i5 * dz_i5))
local z_i5 = ((cx_i5 * dy_i5) - (cy_i5 * dx_i5))
local s_i5 = math.sqrt((((x_i5 * x_i5) + (y_i5 * y_i5)) + (z_i5 * z_i5)))
local ang_i5 = math.atan2(s_i5, (((cx_i5 * dx_i5) + (cy_i5 * dy_i5)) + (cz_i5 * dz_i5)))
local k_i5 = (if (s_i5 > 1e-7) then (ang_i5 / s_i5) else 1)
x_i5 = (x_i5 * k_i5)
y_i5 = (y_i5 * k_i5)
z_i5 = (z_i5 * k_i5)
local ia_i5 = (a_i5 * 4)
local ib_i5 = (b_i5 * 4)
local i4_i5 = (j * 4)
local px_i5 = -(Q[ia_i5])
local py_i5 = -(Q[(ia_i5 + 1)])
local pz_i5 = -(Q[(ia_i5 + 2)])
local pw_i5 = Q[(ia_i5 + 3)]
local qx_i5 = Q[ib_i5]
local qy_i5 = Q[(ib_i5 + 1)]
local qz_i5 = Q[(ib_i5 + 2)]
local qw_i5 = Q[(ib_i5 + 3)]
local mx_i5 = ((((pw_i5 * qx_i5) + (px_i5 * qw_i5)) + (py_i5 * qz_i5)) - (pz_i5 * qy_i5))
local my_i5 = ((((pw_i5 * qy_i5) - (px_i5 * qz_i5)) + (py_i5 * qw_i5)) + (pz_i5 * qx_i5))
local mz_i5 = ((((pw_i5 * qz_i5) + (px_i5 * qy_i5)) - (py_i5 * qx_i5)) + (pz_i5 * qw_i5))
local mw_i5 = ((((pw_i5 * qw_i5) - (px_i5 * qx_i5)) - (py_i5 * qy_i5)) - (pz_i5 * qz_i5))
local rx_i5 = -(jr[i4_i5])
local ry_i5 = -(jr[(i4_i5 + 1)])
local rz_i5 = -(jr[(i4_i5 + 2)])
local rw_i5 = jr[(i4_i5 + 3)]
local sx_i5 = ((((mw_i5 * rx_i5) + (mx_i5 * rw_i5)) + (my_i5 * rz_i5)) - (mz_i5 * ry_i5))
local sy_i5 = ((((mw_i5 * ry_i5) - (mx_i5 * rz_i5)) + (my_i5 * rw_i5)) + (mz_i5 * rx_i5))
local sz_i5 = ((((mw_i5 * rz_i5) + (mx_i5 * ry_i5)) - (my_i5 * rx_i5)) + (mz_i5 * rw_i5))
local sw_i5 = ((((mw_i5 * rw_i5) - (mx_i5 * rx_i5)) - (my_i5 * ry_i5)) - (mz_i5 * rz_i5))
local t_i5 = (2 * math.atan2((((sx_i5 * cx_i5) + (sy_i5 * cy_i5)) + (sz_i5 * cz_i5)), sw_i5))
if (t_i5 > math.pi) then t_i5 = (t_i5 - (2 * math.pi))
elseif (t_i5 < -(math.pi)) then t_i5 = (t_i5 + (2 * math.pi))
end
u, w, t = (((x_i5 * ju[j3_i5]) + (y_i5 * ju[(j3_i5 + 1)])) + (z_i5 * ju[(j3_i5 + 2)])), (((x_i5 * jw[j3_i5]) + (y_i5 * jw[(j3_i5 + 1)])) + (z_i5 * jw[(j3_i5 + 2)])), t_i5, ox_i5, oy_i5, oz_i5 end
bend[0] = u
bend[1] = w
bend[2] = t
return bend end
local most = F(n)
S.checkSide = function(s, fx, fy, fz) local dir = dir
local ask = ask
local s3 = (s * 3)
local i = bBody[s]
local rx, ry, rz
do local vx_i10, vy_i10, vz_i10 = bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)]
local k_i10 = (i * 4)
do local x_i11, y_i11, z_i11, w_i11 = Q[k_i10], Q[(k_i10 + 1)], Q[(k_i10 + 2)], Q[(k_i10 + 3)]
local a_i11 = (2 * ((y_i11 * vz_i10) - (z_i11 * vy_i10)))
local b_i11 = (2 * ((z_i11 * vx_i10) - (x_i11 * vz_i10)))
local c_i11 = (2 * ((x_i11 * vy_i10) - (y_i11 * vx_i10)))
rx, ry, rz = (((vx_i10 + (w_i11 * a_i11)) + (y_i11 * c_i11)) - (z_i11 * b_i11)), (((vy_i10 + (w_i11 * b_i11)) + (z_i11 * a_i11)) - (x_i11 * c_i11)), (((vz_i10 + (w_i11 * c_i11)) + (x_i11 * b_i11)) - (y_i11 * a_i11)) end end
local cx = (X[(i * 3)] + rx)
local cy = (X[((i * 3) + 1)] + ry)
local cz = (X[((i * 3) + 2)] + rz)
dir[0] = (cx - fx)
dir[1] = (cy - fy)
dir[2] = (cz - fz)
local l = J_hypot3(dir[0], dir[1], dir[2])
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
local N = (if J_T(g.face) then g.face else g.n)
if ((((N[0] * dir[0]) + (N[1] * dir[1])) + (N[2] * dir[2])) > -0.02) then return
end
resOn[s] = 1
resN[s3] = N[0]
resN[(s3 + 1)] = N[1]
resN[(s3 + 2)] = N[2]
resD[s] = (((N[0] * g.p[0]) + (N[1] * g.p[1])) + (N[2] * g.p[2])) end
local ghost = J.zeros(n)
S.freeStuck = function() local nj = nj
local S = S
local jC = jC
local ghost = ghost
local jP = jP
for j = 0, J_under(nj) do local g = S.gap(j)
local b = jC[j]
if (g > 0.045) then ghost[b] = 1
elseif ((g < 0.012) and not J_T(ghost[jP[j]])) then ghost[b] = 0
end
end end
local OUT_V = 1.5
S.rolling = 0.02
local busy = {}
local many = 0
local function inertia(i, a, b, c, x, y, z) local d = (iA[i] * (((a * x) + (b * y)) + (c * z)))
local k = iB[i]
return ((x * k) + (a * d)), ((y * k) + (b * d)), ((z * k) + (c * d)) end
S.muscle = function(a, b, wx, wy, wz, most, thick, h) local W = W
local AX = AX
local a3 = (a * 3)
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
local ua, va, wa
do local k_i12 = (a * 3)
do local vx_i13, vy_i13, vz_i13 = AX[k_i12], AX[(k_i12 + 1)], AX[(k_i12 + 2)]
local k_i13 = (a * 4)
do local x_i14, y_i14, z_i14, w_i14 = Q[k_i13], Q[(k_i13 + 1)], Q[(k_i13 + 2)], Q[(k_i13 + 3)]
local a_i14 = (2 * ((y_i14 * vz_i13) - (z_i14 * vy_i13)))
local b_i14 = (2 * ((z_i14 * vx_i13) - (x_i14 * vz_i13)))
local c_i14 = (2 * ((x_i14 * vy_i13) - (y_i14 * vx_i13)))
ua, va, wa = (((vx_i13 + (w_i14 * a_i14)) + (y_i14 * c_i14)) - (z_i14 * b_i14)), (((vy_i13 + (w_i14 * b_i14)) + (z_i14 * a_i14)) - (x_i14 * c_i14)), (((vz_i13 + (w_i14 * c_i14)) + (x_i14 * b_i14)) - (y_i14 * a_i14)) end end end
local ub, vb, wb
do local k_i15 = (b * 3)
do local vx_i16, vy_i16, vz_i16 = AX[k_i15], AX[(k_i15 + 1)], AX[(k_i15 + 2)]
local k_i16 = (b * 4)
do local x_i17, y_i17, z_i17, w_i17 = Q[k_i16], Q[(k_i16 + 1)], Q[(k_i16 + 2)], Q[(k_i16 + 3)]
local a_i17 = (2 * ((y_i17 * vz_i16) - (z_i17 * vy_i16)))
local b_i17 = (2 * ((z_i17 * vx_i16) - (x_i17 * vz_i16)))
local c_i17 = (2 * ((x_i17 * vy_i16) - (y_i17 * vx_i16)))
ub, vb, wb = (((vx_i16 + (w_i17 * a_i17)) + (y_i17 * c_i17)) - (z_i17 * b_i17)), (((vy_i16 + (w_i17 * b_i17)) + (z_i17 * a_i17)) - (x_i17 * c_i17)), (((vz_i16 + (w_i17 * c_i17)) + (x_i17 * b_i17)) - (y_i17 * a_i17)) end end end
local ax, ay, az
do local x_i18, y_i18, z_i18 = x, y, z
local d_i18 = (iA[a] * (((ua * x_i18) + (va * y_i18)) + (wa * z_i18)))
local k_i18 = iB[a]
ax, ay, az = ((x_i18 * k_i18) + (ua * d_i18)), ((y_i18 * k_i18) + (va * d_i18)), ((z_i18 * k_i18) + (wa * d_i18)) end
local bx, by, bz
do local x_i19, y_i19, z_i19 = x, y, z
local d_i19 = (iA[b] * (((ub * x_i19) + (vb * y_i19)) + (wb * z_i19)))
local k_i19 = iB[b]
bx, by, bz = ((x_i19 * k_i19) + (ub * d_i19)), ((y_i19 * k_i19) + (vb * d_i19)), ((z_i19 * k_i19) + (wb * d_i19)) end
local k = math.min((l / ((((ax + bx) * x) + ((ay + by) * y)) + ((az + bz) * z))), ((most + (thick * l)) * h))
W[a3] = (W[a3] - (ax * k))
W[(a3 + 1)] = (W[(a3 + 1)] - (ay * k))
W[(a3 + 2)] = (W[(a3 + 2)] - (az * k))
W[b3] = (W[b3] + (bx * k))
W[(b3 + 1)] = (W[(b3 + 1)] + (by * k))
W[(b3 + 2)] = (W[(b3 + 2)] + (bz * k)) end
S.steady = function(i, wx, wy, wz, most, h) local W = W
local k = (i * 3)
local x = (wx - W[k])
local y = (wy - W[(k + 1)])
local z = (wz - W[(k + 2)])
local l = math.sqrt((((x * x) + (y * y)) + (z * z)))
if (l < 0.000001) then return
end
x = (x / l)
y = (y / l)
z = (z / l)
local a, b, c
do local k_i20 = (i * 3)
do local vx_i21, vy_i21, vz_i21 = AX[k_i20], AX[(k_i20 + 1)], AX[(k_i20 + 2)]
local k_i21 = (i * 4)
do local x_i22, y_i22, z_i22, w_i22 = Q[k_i21], Q[(k_i21 + 1)], Q[(k_i21 + 2)], Q[(k_i21 + 3)]
local a_i22 = (2 * ((y_i22 * vz_i21) - (z_i22 * vy_i21)))
local b_i22 = (2 * ((z_i22 * vx_i21) - (x_i22 * vz_i21)))
local c_i22 = (2 * ((x_i22 * vy_i21) - (y_i22 * vx_i21)))
a, b, c = (((vx_i21 + (w_i22 * a_i22)) + (y_i22 * c_i22)) - (z_i22 * b_i22)), (((vy_i21 + (w_i22 * b_i22)) + (z_i22 * a_i22)) - (x_i22 * c_i22)), (((vz_i21 + (w_i22 * c_i22)) + (x_i22 * b_i22)) - (y_i22 * a_i22)) end end end
local tx, ty, tz
do local x_i23, y_i23, z_i23 = x, y, z
local d_i23 = (iA[i] * (((a * x_i23) + (b * y_i23)) + (c * z_i23)))
local k_i23 = iB[i]
tx, ty, tz = ((x_i23 * k_i23) + (a * d_i23)), ((y_i23 * k_i23) + (b * d_i23)), ((z_i23 * k_i23) + (c * d_i23)) end
local p = math.min((l / (((tx * x) + (ty * y)) + (tz * z))), (most * h))
W[k] = (W[k] + (tx * p))
W[(k + 1)] = (W[(k + 1)] + (ty * p))
W[(k + 2)] = (W[(k + 2)] + (tz * p)) end
S.speedAt = function(i, r, d) local W = W
local k = (i * 3)
return (((((V[k] + (W[(k + 1)] * r[2])) - (W[(k + 2)] * r[1])) * d[0]) + (((V[(k + 1)] + (W[(k + 2)] * r[0])) - (W[k] * r[2])) * d[1])) + (((V[(k + 2)] + (W[k] * r[1])) - (W[(k + 1)] * r[0])) * d[2])) end
local function give(i, a, b, c, rx, ry, rz, dx, dy, dz) local x = ((ry * dz) - (rz * dy))
local y = ((rz * dx) - (rx * dz))
local z = ((rx * dy) - (ry * dx))
local d = (iA[i] * (((a * x) + (b * y)) + (c * z)))
local k = iB[i]
return (((iM[i] + (x * ((x * k) + (a * d)))) + (y * ((y * k) + (b * d)))) + (z * ((z * k) + (c * d)))) end
S.giveAt = function(i, r, d) local a, b, c
do local k_i24 = (i * 3)
do local vx_i25, vy_i25, vz_i25 = AX[k_i24], AX[(k_i24 + 1)], AX[(k_i24 + 2)]
local k_i25 = (i * 4)
do local x_i26, y_i26, z_i26, w_i26 = Q[k_i25], Q[(k_i25 + 1)], Q[(k_i25 + 2)], Q[(k_i25 + 3)]
local a_i26 = (2 * ((y_i26 * vz_i25) - (z_i26 * vy_i25)))
local b_i26 = (2 * ((z_i26 * vx_i25) - (x_i26 * vz_i25)))
local c_i26 = (2 * ((x_i26 * vy_i25) - (y_i26 * vx_i25)))
a, b, c = (((vx_i25 + (w_i26 * a_i26)) + (y_i26 * c_i26)) - (z_i26 * b_i26)), (((vy_i25 + (w_i26 * b_i26)) + (z_i26 * a_i26)) - (x_i26 * c_i26)), (((vz_i25 + (w_i26 * c_i26)) + (x_i26 * b_i26)) - (y_i26 * a_i26)) end end end
local g
do local rx_i27, ry_i27, rz_i27, dx_i27, dy_i27, dz_i27 = r[0], r[1], r[2], d[0], d[1], d[2]
local x_i27 = ((ry_i27 * dz_i27) - (rz_i27 * dy_i27))
local y_i27 = ((rz_i27 * dx_i27) - (rx_i27 * dz_i27))
local z_i27 = ((rx_i27 * dy_i27) - (ry_i27 * dx_i27))
local d_i27 = (iA[i] * (((a * x_i27) + (b * y_i27)) + (c * z_i27)))
local k_i27 = iB[i]
g = (((iM[i] + (x_i27 * ((x_i27 * k_i27) + (a * d_i27)))) + (y_i27 * ((y_i27 * k_i27) + (b * d_i27)))) + (z_i27 * ((z_i27 * k_i27) + (c * d_i27)))) end
return g end
S.knock = function(i, r, d, p) local k = (i * 3)
local im = (iM[i] * p)
V[k] = (V[k] + (d[0] * im))
V[(k + 1)] = (V[(k + 1)] + (d[1] * im))
V[(k + 2)] = (V[(k + 2)] + (d[2] * im))
local a, b, c
do local k_i28 = (i * 3)
do local vx_i29, vy_i29, vz_i29 = AX[k_i28], AX[(k_i28 + 1)], AX[(k_i28 + 2)]
local k_i29 = (i * 4)
do local x_i30, y_i30, z_i30, w_i30 = Q[k_i29], Q[(k_i29 + 1)], Q[(k_i29 + 2)], Q[(k_i29 + 3)]
local a_i30 = (2 * ((y_i30 * vz_i29) - (z_i30 * vy_i29)))
local b_i30 = (2 * ((z_i30 * vx_i29) - (x_i30 * vz_i29)))
local c_i30 = (2 * ((x_i30 * vy_i29) - (y_i30 * vx_i29)))
a, b, c = (((vx_i29 + (w_i30 * a_i30)) + (y_i30 * c_i30)) - (z_i30 * b_i30)), (((vy_i29 + (w_i30 * b_i30)) + (z_i30 * a_i30)) - (x_i30 * c_i30)), (((vz_i29 + (w_i30 * c_i30)) + (x_i30 * b_i30)) - (y_i30 * a_i30)) end end end
local x, y, z
do local x_i31, y_i31, z_i31 = (((r[1] * d[2]) - (r[2] * d[1])) * p), (((r[2] * d[0]) - (r[0] * d[2])) * p), (((r[0] * d[1]) - (r[1] * d[0])) * p)
local d_i31 = (iA[i] * (((a * x_i31) + (b * y_i31)) + (c * z_i31)))
local k_i31 = iB[i]
x, y, z = ((x_i31 * k_i31) + (a * d_i31)), ((y_i31 * k_i31) + (b * d_i31)), ((z_i31 * k_i31) + (c * d_i31)) end
W[k] = (W[k] + x)
W[(k + 1)] = (W[(k + 1)] + y)
W[(k + 2)] = (W[(k + 2)] + z) end
S.axis = function(i, v, out) local x, y, z
do local vx_i32, vy_i32, vz_i32 = v[0], v[1], v[2]
local k_i32 = (i * 4)
do local x_i33, y_i33, z_i33, w_i33 = Q[k_i32], Q[(k_i32 + 1)], Q[(k_i32 + 2)], Q[(k_i32 + 3)]
local a_i33 = (2 * ((y_i33 * vz_i32) - (z_i33 * vy_i32)))
local b_i33 = (2 * ((z_i33 * vx_i32) - (x_i33 * vz_i32)))
local c_i33 = (2 * ((x_i33 * vy_i32) - (y_i33 * vx_i32)))
x, y, z = (((vx_i32 + (w_i33 * a_i33)) + (y_i33 * c_i33)) - (z_i33 * b_i33)), (((vy_i32 + (w_i33 * b_i33)) + (z_i33 * a_i33)) - (x_i33 * c_i33)), (((vz_i32 + (w_i33 * c_i33)) + (x_i33 * b_i33)) - (y_i33 * a_i33)) end end
out[0] = x
out[1] = y
out[2] = z
return out end
S.back = function(i, v, out) local x, y, z
do local vx_i34, vy_i34, vz_i34 = v[0], v[1], v[2]
local k_i34 = (i * 4)
do local x_i35, y_i35, z_i35, w_i35 = -(Q[k_i34]), -(Q[(k_i34 + 1)]), -(Q[(k_i34 + 2)]), Q[(k_i34 + 3)]
local a_i35 = (2 * ((y_i35 * vz_i34) - (z_i35 * vy_i34)))
local b_i35 = (2 * ((z_i35 * vx_i34) - (x_i35 * vz_i34)))
local c_i35 = (2 * ((x_i35 * vy_i34) - (y_i35 * vx_i34)))
x, y, z = (((vx_i34 + (w_i35 * a_i35)) + (y_i35 * c_i35)) - (z_i35 * b_i35)), (((vy_i34 + (w_i35 * b_i35)) + (z_i35 * a_i35)) - (x_i35 * c_i35)), (((vz_i34 + (w_i35 * c_i35)) + (x_i35 * b_i35)) - (y_i35 * a_i35)) end end
out[0] = x
out[1] = y
out[2] = z
return out end
S.clearHit = function() S.hit.v = 0
S.hit.ball = -1 end
S.reset = function() local S = S
J.m_fill(ghost, 0)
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
local function findSurfaces(h) local n = n
local X = X
local V = V
local W = W
local REACH = REACH
local most = most
local farAt = farAt
local farR = farR
local ask = ask
local near = near
local world = world
local corner = corner
local m = m
local bBody = bBody
local askR = askR
local press = press
local pc = pc
local moved = moved
local askMoved = askMoved
local Q = Q
local bAt = bAt
local askAt = askAt
local bR = bR
local hits = hits
local pn = pn
local pd = pd
local pm = pm
for i = 0, J_under(n) do local k = (i * 3)
local x = X[k]
local y = X[(k + 1)]
local z = X[(k + 2)]
local vx = V[k]
local vy = V[(k + 1)]
local vz = V[(k + 2)]
local wx = W[k]
local wy = W[(k + 1)]
local wz = W[(k + 2)]
local sp = (math.sqrt((((vx * vx) + (vy * vy)) + (vz * vz))) + (REACH[i] * math.sqrt((((wx * wx) + (wy * wy)) + (wz * wz)))))
local need = (((sp * h) * 1.3) + 0.01)
most[i] = need
local dx = (x - farAt[k])
local dy = (y - farAt[(k + 1)])
local dz = (z - farAt[(k + 2)])
local left = (farR[i] - need)
if ((left < 0) or ((((dx * dx) + (dy * dy)) + (dz * dz)) > (left * left))) then farAt[k] = x; ask[0] = farAt[k]
farAt[(k + 1)] = y; ask[1] = farAt[(k + 1)]
farAt[(k + 2)] = z; ask[2] = farAt[(k + 2)]
farR[i] = ((need * 4) + 0.08)
near[i] = (if J_T(world.surround(corner[i], ask, (REACH[i] + farR[i]))) then 1 else 0)
end
end
for s = 0, J_under(m) do local i = bBody[s]
local known = askR[s]
press[s] = 0
if (near[i] == 0) then if (known >= 0) then pc[s] = 0
askR[s] = -1
end
continue
end
if ((known > 0) and (((moved[i] - askMoved[s]) + most[i]) < known)) then continue
end
local k = (i * 3)
local s3 = (s * 3)
local rx, ry, rz
do local vx_i36, vy_i36, vz_i36 = bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)]
local k_i36 = (i * 4)
do local x_i37, y_i37, z_i37, w_i37 = Q[k_i36], Q[(k_i36 + 1)], Q[(k_i36 + 2)], Q[(k_i36 + 3)]
local a_i37 = (2 * ((y_i37 * vz_i36) - (z_i37 * vy_i36)))
local b_i37 = (2 * ((z_i37 * vx_i36) - (x_i37 * vz_i36)))
local c_i37 = (2 * ((x_i37 * vy_i36) - (y_i37 * vx_i36)))
rx, ry, rz = (((vx_i36 + (w_i37 * a_i37)) + (y_i37 * c_i37)) - (z_i37 * b_i37)), (((vy_i36 + (w_i37 * b_i37)) + (z_i37 * a_i37)) - (x_i37 * c_i37)), (((vz_i36 + (w_i37 * c_i37)) + (x_i37 * b_i37)) - (y_i37 * a_i37)) end end
local cx = (X[k] + rx)
local cy = (X[(k + 1)] + ry)
local cz = (X[(k + 2)] + rz)
local vx = ((V[k] + (W[(k + 1)] * rz)) - (W[(k + 2)] * ry))
local vy = ((V[(k + 1)] + (W[(k + 2)] * rx)) - (W[k] * rz))
local vz = ((V[(k + 2)] + (W[k] * ry)) - (W[(k + 1)] * rx))
local need = (((math.sqrt((((vx * vx) + (vy * vy)) + (vz * vz))) * h) * 1.3) + 0.006)
local dx = (cx - askAt[s3])
local dy = (cy - askAt[(s3 + 1)])
local dz = (cz - askAt[(s3 + 2)])
local left = (known - need)
if ((left >= 0) and ((((dx * dx) + (dy * dy)) + (dz * dz)) <= (left * left))) then continue
end
askAt[s3] = cx; ask[0] = askAt[s3]
askAt[(s3 + 1)] = cy; ask[1] = askAt[(s3 + 1)]
askAt[(s3 + 2)] = cz; ask[2] = askAt[(s3 + 2)]
askR[s] = ((need * 2.2) + 0.012)
askMoved[s] = moved[i]
local R = (bR[s] + askR[s])
local c = world.sphere(ask, R, hits, corner[i])
local got = 0
local least = (R + (bR[s] * 0.6))
for e = 0, J_under(c) do if ((hits[e].depth > R) and (hits[e].depth < least)) then least = hits[e].depth
end
end
for e = 0, J_under(c) do if ((hits[e].depth > R) and (hits[e].depth > least)) then continue
end
local N = hits[e].n
local D = ((((N[0] * cx) + (N[1] * cy)) + (N[2] * cz)) - (R - hits[e].depth))
local same = -1
for g = 0, J_under(got) do local o = (((s * PLANES) + g) * 3)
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
local o = ((s * PLANES) + (function() local _t5 = got; got = _t5 + 1; return _t5 end)())
pn[(o * 3)] = N[0]
pn[((o * 3) + 1)] = N[1]
pn[((o * 3) + 2)] = N[2]
pd[o] = D
pm[o] = hits[e].mat
end
pc[s] = got
end end
local function shove(i, qx, qy, qz, qw, a, b, c, rx, ry, rz, px, py, pz) local k = (i * 3)
local im = iM[i]
X[k] = (X[k] + (px * im))
X[(k + 1)] = (X[(k + 1)] + (py * im))
X[(k + 2)] = (X[(k + 2)] + (pz * im))
local x = ((ry * pz) - (rz * py))
local y = ((rz * px) - (rx * pz))
local z = ((rx * py) - (ry * px))
local d = (iA[i] * (((a * x) + (b * y)) + (c * z)))
local q = iB[i]
do local x_i38, y_i38, z_i38 = ((x * q) + (a * d)), ((y * q) + (b * d)), ((z * q) + (c * d))
x_i38 = (x_i38 * 0.5)
y_i38 = (y_i38 * 0.5)
z_i38 = (z_i38 * 0.5)
local nx_i38 = (((qx + (x_i38 * qw)) + (y_i38 * qz)) - (z_i38 * qy))
local ny_i38 = (((qy - (x_i38 * qz)) + (y_i38 * qw)) + (z_i38 * qx))
local nz_i38 = (((qz + (x_i38 * qy)) - (y_i38 * qx)) + (z_i38 * qw))
local nw_i38 = (((qw - (x_i38 * qx)) - (y_i38 * qy)) - (z_i38 * qz))
local l_i38 = (1 / math.sqrt(((((nx_i38 * nx_i38) + (ny_i38 * ny_i38)) + (nz_i38 * nz_i38)) + (nw_i38 * nw_i38))))
local k_i38 = (i * 4)
Q[k_i38] = (nx_i38 * l_i38)
Q[(k_i38 + 1)] = (ny_i38 * l_i38)
Q[(k_i38 + 2)] = (nz_i38 * l_i38)
Q[(k_i38 + 3)] = (nw_i38 * l_i38) end end
local function solveJoint(j) local Q = Q
local X = X
local AX = AX
local iA = iA
local iB = iB
local iM = iM
local a = jP[j]
local b = jC[j]
local j3 = (j * 3)
local a3 = (a * 3)
local b3 = (b * 3)
local a4 = (a * 4)
local b4 = (b * 4)
local px = Q[a4]
local py = Q[(a4 + 1)]
local pz = Q[(a4 + 2)]
local pw = Q[(a4 + 3)]
local qx = Q[b4]
local qy = Q[(b4 + 1)]
local qz = Q[(b4 + 2)]
local qw = Q[(b4 + 3)]
local ax, ay, az
do local vx_i39, vy_i39, vz_i39 = anchors[j3], anchors[(j3 + 1)], anchors[(j3 + 2)]
local a_i39 = (2 * ((py * vz_i39) - (pz * vy_i39)))
local b_i39 = (2 * ((pz * vx_i39) - (px * vz_i39)))
local c_i39 = (2 * ((px * vy_i39) - (py * vx_i39)))
ax, ay, az = (((vx_i39 + (pw * a_i39)) + (py * c_i39)) - (pz * b_i39)), (((vy_i39 + (pw * b_i39)) + (pz * a_i39)) - (px * c_i39)), (((vz_i39 + (pw * c_i39)) + (px * b_i39)) - (py * a_i39)) end
local bx, by, bz
do local vx_i40, vy_i40, vz_i40 = jOut[j3], jOut[(j3 + 1)], jOut[(j3 + 2)]
local a_i40 = (2 * ((qy * vz_i40) - (qz * vy_i40)))
local b_i40 = (2 * ((qz * vx_i40) - (qx * vz_i40)))
local c_i40 = (2 * ((qx * vy_i40) - (qy * vx_i40)))
bx, by, bz = (((vx_i40 + (qw * a_i40)) + (qy * c_i40)) - (qz * b_i40)), (((vy_i40 + (qw * b_i40)) + (qz * a_i40)) - (qx * c_i40)), (((vz_i40 + (qw * c_i40)) + (qx * b_i40)) - (qy * a_i40)) end
local ex = (((X[a3] + ax) - X[b3]) - bx)
local ey = (((X[(a3 + 1)] + ay) - X[(b3 + 1)]) - by)
local ez = (((X[(a3 + 2)] + az) - X[(b3 + 2)]) - bz)
local l = math.sqrt((((ex * ex) + (ey * ey)) + (ez * ez)))
if (l < 1e-9) then return
end
local ua, va, wa
do local vx_i41, vy_i41, vz_i41 = AX[a3], AX[(a3 + 1)], AX[(a3 + 2)]
local a_i41 = (2 * ((py * vz_i41) - (pz * vy_i41)))
local b_i41 = (2 * ((pz * vx_i41) - (px * vz_i41)))
local c_i41 = (2 * ((px * vy_i41) - (py * vx_i41)))
ua, va, wa = (((vx_i41 + (pw * a_i41)) + (py * c_i41)) - (pz * b_i41)), (((vy_i41 + (pw * b_i41)) + (pz * a_i41)) - (px * c_i41)), (((vz_i41 + (pw * c_i41)) + (px * b_i41)) - (py * a_i41)) end
local ub, vb, wb
do local vx_i42, vy_i42, vz_i42 = AX[b3], AX[(b3 + 1)], AX[(b3 + 2)]
local a_i42 = (2 * ((qy * vz_i42) - (qz * vy_i42)))
local b_i42 = (2 * ((qz * vx_i42) - (qx * vz_i42)))
local c_i42 = (2 * ((qx * vy_i42) - (qy * vx_i42)))
ub, vb, wb = (((vx_i42 + (qw * a_i42)) + (qy * c_i42)) - (qz * b_i42)), (((vy_i42 + (qw * b_i42)) + (qz * a_i42)) - (qx * c_i42)), (((vz_i42 + (qw * c_i42)) + (qx * b_i42)) - (qy * a_i42)) end
local x = (ex / l)
local y = (ey / l)
local z = (ez / l)
local ga
do local x_i43 = ((ay * z) - (az * y))
local y_i43 = ((az * x) - (ax * z))
local z_i43 = ((ax * y) - (ay * x))
local d_i43 = (iA[a] * (((ua * x_i43) + (va * y_i43)) + (wa * z_i43)))
local k_i43 = iB[a]
ga = (((iM[a] + (x_i43 * ((x_i43 * k_i43) + (ua * d_i43)))) + (y_i43 * ((y_i43 * k_i43) + (va * d_i43)))) + (z_i43 * ((z_i43 * k_i43) + (wa * d_i43)))) end
local gb
do local x_i44 = ((by * z) - (bz * y))
local y_i44 = ((bz * x) - (bx * z))
local z_i44 = ((bx * y) - (by * x))
local d_i44 = (iA[b] * (((ub * x_i44) + (vb * y_i44)) + (wb * z_i44)))
local k_i44 = iB[b]
gb = (((iM[b] + (x_i44 * ((x_i44 * k_i44) + (ub * d_i44)))) + (y_i44 * ((y_i44 * k_i44) + (vb * d_i44)))) + (z_i44 * ((z_i44 * k_i44) + (wb * d_i44)))) end
local k = (l / (ga + gb))
do local px_i45, py_i45, pz_i45 = (-x * k), (-y * k), (-z * k)
local k_i45 = (a * 3)
local im_i45 = iM[a]
X[k_i45] = (X[k_i45] + (px_i45 * im_i45))
X[(k_i45 + 1)] = (X[(k_i45 + 1)] + (py_i45 * im_i45))
X[(k_i45 + 2)] = (X[(k_i45 + 2)] + (pz_i45 * im_i45))
local x_i45 = ((ay * pz_i45) - (az * py_i45))
local y_i45 = ((az * px_i45) - (ax * pz_i45))
local z_i45 = ((ax * py_i45) - (ay * px_i45))
local d_i45 = (iA[a] * (((ua * x_i45) + (va * y_i45)) + (wa * z_i45)))
local q_i45 = iB[a]
do local x_i46, y_i46, z_i46 = ((x_i45 * q_i45) + (ua * d_i45)), ((y_i45 * q_i45) + (va * d_i45)), ((z_i45 * q_i45) + (wa * d_i45))
x_i46 = (x_i46 * 0.5)
y_i46 = (y_i46 * 0.5)
z_i46 = (z_i46 * 0.5)
local nx_i46 = (((px + (x_i46 * pw)) + (y_i46 * pz)) - (z_i46 * py))
local ny_i46 = (((py - (x_i46 * pz)) + (y_i46 * pw)) + (z_i46 * px))
local nz_i46 = (((pz + (x_i46 * py)) - (y_i46 * px)) + (z_i46 * pw))
local nw_i46 = (((pw - (x_i46 * px)) - (y_i46 * py)) - (z_i46 * pz))
local l_i46 = (1 / math.sqrt(((((nx_i46 * nx_i46) + (ny_i46 * ny_i46)) + (nz_i46 * nz_i46)) + (nw_i46 * nw_i46))))
local k_i46 = (a * 4)
Q[k_i46] = (nx_i46 * l_i46)
Q[(k_i46 + 1)] = (ny_i46 * l_i46)
Q[(k_i46 + 2)] = (nz_i46 * l_i46)
Q[(k_i46 + 3)] = (nw_i46 * l_i46) end end
do local px_i47, py_i47, pz_i47 = (x * k), (y * k), (z * k)
local k_i47 = (b * 3)
local im_i47 = iM[b]
X[k_i47] = (X[k_i47] + (px_i47 * im_i47))
X[(k_i47 + 1)] = (X[(k_i47 + 1)] + (py_i47 * im_i47))
X[(k_i47 + 2)] = (X[(k_i47 + 2)] + (pz_i47 * im_i47))
local x_i47 = ((by * pz_i47) - (bz * py_i47))
local y_i47 = ((bz * px_i47) - (bx * pz_i47))
local z_i47 = ((bx * py_i47) - (by * px_i47))
local d_i47 = (iA[b] * (((ub * x_i47) + (vb * y_i47)) + (wb * z_i47)))
local q_i47 = iB[b]
do local x_i48, y_i48, z_i48 = ((x_i47 * q_i47) + (ub * d_i47)), ((y_i47 * q_i47) + (vb * d_i47)), ((z_i47 * q_i47) + (wb * d_i47))
x_i48 = (x_i48 * 0.5)
y_i48 = (y_i48 * 0.5)
z_i48 = (z_i48 * 0.5)
local nx_i48 = (((qx + (x_i48 * qw)) + (y_i48 * qz)) - (z_i48 * qy))
local ny_i48 = (((qy - (x_i48 * qz)) + (y_i48 * qw)) + (z_i48 * qx))
local nz_i48 = (((qz + (x_i48 * qy)) - (y_i48 * qx)) + (z_i48 * qw))
local nw_i48 = (((qw - (x_i48 * qx)) - (y_i48 * qy)) - (z_i48 * qz))
local l_i48 = (1 / math.sqrt(((((nx_i48 * nx_i48) + (ny_i48 * ny_i48)) + (nz_i48 * nz_i48)) + (nw_i48 * nw_i48))))
local k_i48 = (b * 4)
Q[k_i48] = (nx_i48 * l_i48)
Q[(k_i48 + 1)] = (ny_i48 * l_i48)
Q[(k_i48 + 2)] = (nz_i48 * l_i48)
Q[(k_i48 + 3)] = (nw_i48 * l_i48) end end end
local function twistApart(a, b, ex, ey, ez) local Q = Q
local AX = AX
local l = math.sqrt((((ex * ex) + (ey * ey)) + (ez * ez)))
if (l < 1e-9) then return
end
local x = (ex / l)
local y = (ey / l)
local z = (ez / l)
local a4 = (a * 4)
local b4 = (b * 4)
local px = Q[a4]
local py = Q[(a4 + 1)]
local pz = Q[(a4 + 2)]
local pw = Q[(a4 + 3)]
local qx = Q[b4]
local qy = Q[(b4 + 1)]
local qz = Q[(b4 + 2)]
local qw = Q[(b4 + 3)]
local ua, va, wa
do local vx_i49, vy_i49, vz_i49 = AX[(a * 3)], AX[((a * 3) + 1)], AX[((a * 3) + 2)]
local a_i49 = (2 * ((py * vz_i49) - (pz * vy_i49)))
local b_i49 = (2 * ((pz * vx_i49) - (px * vz_i49)))
local c_i49 = (2 * ((px * vy_i49) - (py * vx_i49)))
ua, va, wa = (((vx_i49 + (pw * a_i49)) + (py * c_i49)) - (pz * b_i49)), (((vy_i49 + (pw * b_i49)) + (pz * a_i49)) - (px * c_i49)), (((vz_i49 + (pw * c_i49)) + (px * b_i49)) - (py * a_i49)) end
local ub, vb, wb
do local vx_i50, vy_i50, vz_i50 = AX[(b * 3)], AX[((b * 3) + 1)], AX[((b * 3) + 2)]
local a_i50 = (2 * ((qy * vz_i50) - (qz * vy_i50)))
local b_i50 = (2 * ((qz * vx_i50) - (qx * vz_i50)))
local c_i50 = (2 * ((qx * vy_i50) - (qy * vx_i50)))
ub, vb, wb = (((vx_i50 + (qw * a_i50)) + (qy * c_i50)) - (qz * b_i50)), (((vy_i50 + (qw * b_i50)) + (qz * a_i50)) - (qx * c_i50)), (((vz_i50 + (qw * c_i50)) + (qx * b_i50)) - (qy * a_i50)) end
local ax, ay, az
do local d_i51 = (iA[a] * (((ua * x) + (va * y)) + (wa * z)))
local k_i51 = iB[a]
ax, ay, az = ((x * k_i51) + (ua * d_i51)), ((y * k_i51) + (va * d_i51)), ((z * k_i51) + (wa * d_i51)) end
local bx, by, bz
do local d_i52 = (iA[b] * (((ub * x) + (vb * y)) + (wb * z)))
local k_i52 = iB[b]
bx, by, bz = ((x * k_i52) + (ub * d_i52)), ((y * k_i52) + (vb * d_i52)), ((z * k_i52) + (wb * d_i52)) end
local k = (l / ((((ax + bx) * x) + ((ay + by) * y)) + ((az + bz) * z)))
do local x_i53, y_i53, z_i53 = (-ax * k), (-ay * k), (-az * k)
x_i53 = (x_i53 * 0.5)
y_i53 = (y_i53 * 0.5)
z_i53 = (z_i53 * 0.5)
local nx_i53 = (((px + (x_i53 * pw)) + (y_i53 * pz)) - (z_i53 * py))
local ny_i53 = (((py - (x_i53 * pz)) + (y_i53 * pw)) + (z_i53 * px))
local nz_i53 = (((pz + (x_i53 * py)) - (y_i53 * px)) + (z_i53 * pw))
local nw_i53 = (((pw - (x_i53 * px)) - (y_i53 * py)) - (z_i53 * pz))
local l_i53 = (1 / math.sqrt(((((nx_i53 * nx_i53) + (ny_i53 * ny_i53)) + (nz_i53 * nz_i53)) + (nw_i53 * nw_i53))))
local k_i53 = (a * 4)
Q[k_i53] = (nx_i53 * l_i53)
Q[(k_i53 + 1)] = (ny_i53 * l_i53)
Q[(k_i53 + 2)] = (nz_i53 * l_i53)
Q[(k_i53 + 3)] = (nw_i53 * l_i53) end
do local x_i54, y_i54, z_i54 = (bx * k), (by * k), (bz * k)
x_i54 = (x_i54 * 0.5)
y_i54 = (y_i54 * 0.5)
z_i54 = (z_i54 * 0.5)
local nx_i54 = (((qx + (x_i54 * qw)) + (y_i54 * qz)) - (z_i54 * qy))
local ny_i54 = (((qy - (x_i54 * qz)) + (y_i54 * qw)) + (z_i54 * qx))
local nz_i54 = (((qz + (x_i54 * qy)) - (y_i54 * qx)) + (z_i54 * qw))
local nw_i54 = (((qw - (x_i54 * qx)) - (y_i54 * qy)) - (z_i54 * qz))
local l_i54 = (1 / math.sqrt(((((nx_i54 * nx_i54) + (ny_i54 * ny_i54)) + (nz_i54 * nz_i54)) + (nw_i54 * nw_i54))))
local k_i54 = (b * 4)
Q[k_i54] = (nx_i54 * l_i54)
Q[(k_i54 + 1)] = (ny_i54 * l_i54)
Q[(k_i54 + 2)] = (nz_i54 * l_i54)
Q[(k_i54 + 3)] = (nw_i54 * l_i54) end end
local function solveLimit(j) local jc = jc
local Q = Q
local jt = jt
local jr = jr
local ju = ju
local jw = jw
local jLim = jLim
local jExtra = jExtra
local p, q, t, ox, oy, oz
do local a_i55 = jP[j]
local b_i55 = jC[j]
local j3_i55 = (j * 3)
local cx_i55 = jc[j3_i55]
local cy_i55 = jc[(j3_i55 + 1)]
local cz_i55 = jc[(j3_i55 + 2)]
local ox_i55, oy_i55, oz_i55
do local vx_i56, vy_i56, vz_i56 = jt[j3_i55], jt[(j3_i55 + 1)], jt[(j3_i55 + 2)]
local k_i56 = (b_i55 * 4)
do local x_i57, y_i57, z_i57, w_i57 = Q[k_i56], Q[(k_i56 + 1)], Q[(k_i56 + 2)], Q[(k_i56 + 3)]
local a_i57 = (2 * ((y_i57 * vz_i56) - (z_i57 * vy_i56)))
local b_i57 = (2 * ((z_i57 * vx_i56) - (x_i57 * vz_i56)))
local c_i57 = (2 * ((x_i57 * vy_i56) - (y_i57 * vx_i56)))
ox_i55, oy_i55, oz_i55 = (((vx_i56 + (w_i57 * a_i57)) + (y_i57 * c_i57)) - (z_i57 * b_i57)), (((vy_i56 + (w_i57 * b_i57)) + (z_i57 * a_i57)) - (x_i57 * c_i57)), (((vz_i56 + (w_i57 * c_i57)) + (x_i57 * b_i57)) - (y_i57 * a_i57)) end end
local dx_i55, dy_i55, dz_i55
do local k_i58 = (a_i55 * 4)
do local x_i59, y_i59, z_i59, w_i59 = -(Q[k_i58]), -(Q[(k_i58 + 1)]), -(Q[(k_i58 + 2)]), Q[(k_i58 + 3)]
local a_i59 = (2 * ((y_i59 * oz_i55) - (z_i59 * oy_i55)))
local b_i59 = (2 * ((z_i59 * ox_i55) - (x_i59 * oz_i55)))
local c_i59 = (2 * ((x_i59 * oy_i55) - (y_i59 * ox_i55)))
dx_i55, dy_i55, dz_i55 = (((ox_i55 + (w_i59 * a_i59)) + (y_i59 * c_i59)) - (z_i59 * b_i59)), (((oy_i55 + (w_i59 * b_i59)) + (z_i59 * a_i59)) - (x_i59 * c_i59)), (((oz_i55 + (w_i59 * c_i59)) + (x_i59 * b_i59)) - (y_i59 * a_i59)) end end
local x_i55 = ((cy_i55 * dz_i55) - (cz_i55 * dy_i55))
local y_i55 = ((cz_i55 * dx_i55) - (cx_i55 * dz_i55))
local z_i55 = ((cx_i55 * dy_i55) - (cy_i55 * dx_i55))
local s_i55 = math.sqrt((((x_i55 * x_i55) + (y_i55 * y_i55)) + (z_i55 * z_i55)))
local ang_i55 = math.atan2(s_i55, (((cx_i55 * dx_i55) + (cy_i55 * dy_i55)) + (cz_i55 * dz_i55)))
local k_i55 = (if (s_i55 > 1e-7) then (ang_i55 / s_i55) else 1)
x_i55 = (x_i55 * k_i55)
y_i55 = (y_i55 * k_i55)
z_i55 = (z_i55 * k_i55)
local ia_i55 = (a_i55 * 4)
local ib_i55 = (b_i55 * 4)
local i4_i55 = (j * 4)
local px_i55 = -(Q[ia_i55])
local py_i55 = -(Q[(ia_i55 + 1)])
local pz_i55 = -(Q[(ia_i55 + 2)])
local pw_i55 = Q[(ia_i55 + 3)]
local qx_i55 = Q[ib_i55]
local qy_i55 = Q[(ib_i55 + 1)]
local qz_i55 = Q[(ib_i55 + 2)]
local qw_i55 = Q[(ib_i55 + 3)]
local mx_i55 = ((((pw_i55 * qx_i55) + (px_i55 * qw_i55)) + (py_i55 * qz_i55)) - (pz_i55 * qy_i55))
local my_i55 = ((((pw_i55 * qy_i55) - (px_i55 * qz_i55)) + (py_i55 * qw_i55)) + (pz_i55 * qx_i55))
local mz_i55 = ((((pw_i55 * qz_i55) + (px_i55 * qy_i55)) - (py_i55 * qx_i55)) + (pz_i55 * qw_i55))
local mw_i55 = ((((pw_i55 * qw_i55) - (px_i55 * qx_i55)) - (py_i55 * qy_i55)) - (pz_i55 * qz_i55))
local rx_i55 = -(jr[i4_i55])
local ry_i55 = -(jr[(i4_i55 + 1)])
local rz_i55 = -(jr[(i4_i55 + 2)])
local rw_i55 = jr[(i4_i55 + 3)]
local sx_i55 = ((((mw_i55 * rx_i55) + (mx_i55 * rw_i55)) + (my_i55 * rz_i55)) - (mz_i55 * ry_i55))
local sy_i55 = ((((mw_i55 * ry_i55) - (mx_i55 * rz_i55)) + (my_i55 * rw_i55)) + (mz_i55 * rx_i55))
local sz_i55 = ((((mw_i55 * rz_i55) + (mx_i55 * ry_i55)) - (my_i55 * rx_i55)) + (mz_i55 * rw_i55))
local sw_i55 = ((((mw_i55 * rw_i55) - (mx_i55 * rx_i55)) - (my_i55 * ry_i55)) - (mz_i55 * rz_i55))
local t_i55 = (2 * math.atan2((((sx_i55 * cx_i55) + (sy_i55 * cy_i55)) + (sz_i55 * cz_i55)), sw_i55))
if (t_i55 > math.pi) then t_i55 = (t_i55 - (2 * math.pi))
elseif (t_i55 < -(math.pi)) then t_i55 = (t_i55 + (2 * math.pi))
end
p, q, t, ox, oy, oz = (((x_i55 * ju[j3_i55]) + (y_i55 * ju[(j3_i55 + 1)])) + (z_i55 * ju[(j3_i55 + 2)])), (((x_i55 * jw[j3_i55]) + (y_i55 * jw[(j3_i55 + 1)])) + (z_i55 * jw[(j3_i55 + 2)])), t_i55, ox_i55, oy_i55, oz_i55 end
local j6 = (j * 6)
local wd = S.widen
local u0 = (jLim[j6] - (jExtra[j6] * wd))
local u1 = (jLim[(j6 + 1)] + (jExtra[(j6 + 1)] * wd))
local w0 = (jLim[(j6 + 2)] - (jExtra[(j6 + 2)] * wd))
local w1 = (jLim[(j6 + 3)] + (jExtra[(j6 + 3)] * wd))
local t0 = (jLim[(j6 + 4)] - (jExtra[(j6 + 4)] * wd))
local t1 = (jLim[(j6 + 5)] + (jExtra[(j6 + 5)] * wd))
local p2 = p
local q2 = q
if J_T(jBox[j]) then p2 = (if (p < u0) then u0 else (if (p > u1) then u1 else p))
q2 = (if (q < w0) then w0 else (if (q > w1) then w1 else q))
else local a = (p / (if (p > 0) then u1 else -u0))
local b = (q / (if (q > 0) then w1 else -w0))
local r = ((((a * a) * a) * a) + (((b * b) * b) * b))
if (r > 1) then local k = (1 / math.sqrt(math.sqrt(r)))
p2 = (p * k)
q2 = (q * k)
end
end
local a = jP[j]
local b = jC[j]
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
local gx, gy, gz
do local vx_i60, vy_i60, vz_i60 = ((cx * c) + (((vy * cz) - (vz * cy)) * s)), ((cy * c) + (((vz * cx) - (vx * cz)) * s)), ((cz * c) + (((vx * cy) - (vy * cx)) * s))
local k_i60 = (a * 4)
do local x_i61, y_i61, z_i61, w_i61 = Q[k_i60], Q[(k_i60 + 1)], Q[(k_i60 + 2)], Q[(k_i60 + 3)]
local a_i61 = (2 * ((y_i61 * vz_i60) - (z_i61 * vy_i60)))
local b_i61 = (2 * ((z_i61 * vx_i60) - (x_i61 * vz_i60)))
local c_i61 = (2 * ((x_i61 * vy_i60) - (y_i61 * vx_i60)))
gx, gy, gz = (((vx_i60 + (w_i61 * a_i61)) + (y_i61 * c_i61)) - (z_i61 * b_i61)), (((vy_i60 + (w_i61 * b_i61)) + (z_i61 * a_i61)) - (x_i61 * c_i61)), (((vz_i60 + (w_i61 * c_i61)) + (x_i61 * b_i61)) - (y_i61 * a_i61)) end end
local ex = ((oy * gz) - (oz * gy))
local ey = ((oz * gx) - (ox * gz))
local ez = ((ox * gy) - (oy * gx))
local sn = math.sqrt((((ex * ex) + (ey * ey)) + (ez * ez)))
local k = (if (sn > 1e-7) then (math.atan2(sn, (((ox * gx) + (oy * gy)) + (oz * gz))) / sn) else 0)
twistApart(a, b, (ex * k), (ey * k), (ez * k))
end
local t2 = (if (t < t0) then t0 else (if (t > t1) then t1 else t))
if (t2 ~= t) then local dx, dy, dz
do local vx_i62, vy_i62, vz_i62 = jt[j3], jt[(j3 + 1)], jt[(j3 + 2)]
local k_i62 = (b * 4)
do local x_i63, y_i63, z_i63, w_i63 = Q[k_i62], Q[(k_i62 + 1)], Q[(k_i62 + 2)], Q[(k_i62 + 3)]
local a_i63 = (2 * ((y_i63 * vz_i62) - (z_i63 * vy_i62)))
local b_i63 = (2 * ((z_i63 * vx_i62) - (x_i63 * vz_i62)))
local c_i63 = (2 * ((x_i63 * vy_i62) - (y_i63 * vx_i62)))
dx, dy, dz = (((vx_i62 + (w_i63 * a_i63)) + (y_i63 * c_i63)) - (z_i63 * b_i63)), (((vy_i62 + (w_i63 * b_i63)) + (z_i63 * a_i63)) - (x_i63 * c_i63)), (((vz_i62 + (w_i63 * c_i63)) + (x_i63 * b_i63)) - (y_i63 * a_i63)) end end
local k = (t2 - t)
twistApart(a, b, (dx * k), (dy * k), (dz * k))
end end
local function solvePair(i) local X = X
local Q = Q
local pSeg = pSeg
local AX = AX
local iA = iA
local iB = iB
local iM = iM
local a = pa[i]
local b = pb[i]
local a3 = (a * 3)
local b3 = (b * 3)
local s = (i * 12)
local ox = (X[a3] - X[b3])
local oy = (X[(a3 + 1)] - X[(b3 + 1)])
local oz = (X[(a3 + 2)] - X[(b3 + 2)])
local p0x, p0y, p0z
do local vx_i64, vy_i64, vz_i64 = pSeg[s], pSeg[(s + 1)], pSeg[(s + 2)]
local k_i64 = (a * 4)
do local x_i65, y_i65, z_i65, w_i65 = Q[k_i64], Q[(k_i64 + 1)], Q[(k_i64 + 2)], Q[(k_i64 + 3)]
local a_i65 = (2 * ((y_i65 * vz_i64) - (z_i65 * vy_i64)))
local b_i65 = (2 * ((z_i65 * vx_i64) - (x_i65 * vz_i64)))
local c_i65 = (2 * ((x_i65 * vy_i64) - (y_i65 * vx_i64)))
p0x, p0y, p0z = (((vx_i64 + (w_i65 * a_i65)) + (y_i65 * c_i65)) - (z_i65 * b_i65)), (((vy_i64 + (w_i65 * b_i65)) + (z_i65 * a_i65)) - (x_i65 * c_i65)), (((vz_i64 + (w_i65 * c_i65)) + (x_i65 * b_i65)) - (y_i65 * a_i65)) end end
local p1x, p1y, p1z
do local vx_i66, vy_i66, vz_i66 = pSeg[(s + 3)], pSeg[(s + 4)], pSeg[(s + 5)]
local k_i66 = (a * 4)
do local x_i67, y_i67, z_i67, w_i67 = Q[k_i66], Q[(k_i66 + 1)], Q[(k_i66 + 2)], Q[(k_i66 + 3)]
local a_i67 = (2 * ((y_i67 * vz_i66) - (z_i67 * vy_i66)))
local b_i67 = (2 * ((z_i67 * vx_i66) - (x_i67 * vz_i66)))
local c_i67 = (2 * ((x_i67 * vy_i66) - (y_i67 * vx_i66)))
p1x, p1y, p1z = (((vx_i66 + (w_i67 * a_i67)) + (y_i67 * c_i67)) - (z_i67 * b_i67)), (((vy_i66 + (w_i67 * b_i67)) + (z_i67 * a_i67)) - (x_i67 * c_i67)), (((vz_i66 + (w_i67 * c_i67)) + (x_i67 * b_i67)) - (y_i67 * a_i67)) end end
local ux = (p1x - p0x)
local uy = (p1y - p0y)
local uz = (p1z - p0z)
local q0x, q0y, q0z
do local vx_i68, vy_i68, vz_i68 = pSeg[(s + 6)], pSeg[(s + 7)], pSeg[(s + 8)]
local k_i68 = (b * 4)
do local x_i69, y_i69, z_i69, w_i69 = Q[k_i68], Q[(k_i68 + 1)], Q[(k_i68 + 2)], Q[(k_i68 + 3)]
local a_i69 = (2 * ((y_i69 * vz_i68) - (z_i69 * vy_i68)))
local b_i69 = (2 * ((z_i69 * vx_i68) - (x_i69 * vz_i68)))
local c_i69 = (2 * ((x_i69 * vy_i68) - (y_i69 * vx_i68)))
q0x, q0y, q0z = (((vx_i68 + (w_i69 * a_i69)) + (y_i69 * c_i69)) - (z_i69 * b_i69)), (((vy_i68 + (w_i69 * b_i69)) + (z_i69 * a_i69)) - (x_i69 * c_i69)), (((vz_i68 + (w_i69 * c_i69)) + (x_i69 * b_i69)) - (y_i69 * a_i69)) end end
local q1x, q1y, q1z
do local vx_i70, vy_i70, vz_i70 = pSeg[(s + 9)], pSeg[(s + 10)], pSeg[(s + 11)]
local k_i70 = (b * 4)
do local x_i71, y_i71, z_i71, w_i71 = Q[k_i70], Q[(k_i70 + 1)], Q[(k_i70 + 2)], Q[(k_i70 + 3)]
local a_i71 = (2 * ((y_i71 * vz_i70) - (z_i71 * vy_i70)))
local b_i71 = (2 * ((z_i71 * vx_i70) - (x_i71 * vz_i70)))
local c_i71 = (2 * ((x_i71 * vy_i70) - (y_i71 * vx_i70)))
q1x, q1y, q1z = (((vx_i70 + (w_i71 * a_i71)) + (y_i71 * c_i71)) - (z_i71 * b_i71)), (((vy_i70 + (w_i71 * b_i71)) + (z_i71 * a_i71)) - (x_i71 * c_i71)), (((vz_i70 + (w_i71 * c_i71)) + (x_i71 * b_i71)) - (y_i71 * a_i71)) end end
local vx = (q1x - q0x)
local vy = (q1y - q0y)
local vz = (q1z - q0z)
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
local ua, va, wa
do local k_i72 = (a * 3)
do local vx_i73, vy_i73, vz_i73 = AX[k_i72], AX[(k_i72 + 1)], AX[(k_i72 + 2)]
local k_i73 = (a * 4)
do local x_i74, y_i74, z_i74, w_i74 = Q[k_i73], Q[(k_i73 + 1)], Q[(k_i73 + 2)], Q[(k_i73 + 3)]
local a_i74 = (2 * ((y_i74 * vz_i73) - (z_i74 * vy_i73)))
local b_i74 = (2 * ((z_i74 * vx_i73) - (x_i74 * vz_i73)))
local c_i74 = (2 * ((x_i74 * vy_i73) - (y_i74 * vx_i73)))
ua, va, wa = (((vx_i73 + (w_i74 * a_i74)) + (y_i74 * c_i74)) - (z_i74 * b_i74)), (((vy_i73 + (w_i74 * b_i74)) + (z_i74 * a_i74)) - (x_i74 * c_i74)), (((vz_i73 + (w_i74 * c_i74)) + (x_i74 * b_i74)) - (y_i74 * a_i74)) end end end
local ub, vb, wb
do local k_i75 = (b * 3)
do local vx_i76, vy_i76, vz_i76 = AX[k_i75], AX[(k_i75 + 1)], AX[(k_i75 + 2)]
local k_i76 = (b * 4)
do local x_i77, y_i77, z_i77, w_i77 = Q[k_i76], Q[(k_i76 + 1)], Q[(k_i76 + 2)], Q[(k_i76 + 3)]
local a_i77 = (2 * ((y_i77 * vz_i76) - (z_i77 * vy_i76)))
local b_i77 = (2 * ((z_i77 * vx_i76) - (x_i77 * vz_i76)))
local c_i77 = (2 * ((x_i77 * vy_i76) - (y_i77 * vx_i76)))
ub, vb, wb = (((vx_i76 + (w_i77 * a_i77)) + (y_i77 * c_i77)) - (z_i77 * b_i77)), (((vy_i76 + (w_i77 * b_i77)) + (z_i77 * a_i77)) - (x_i77 * c_i77)), (((vz_i76 + (w_i77 * c_i77)) + (x_i77 * b_i77)) - (y_i77 * a_i77)) end end end
local ga
do local dx_i78, dy_i78, dz_i78 = dx, dy, dz
local x_i78 = ((ray * dz_i78) - (raz * dy_i78))
local y_i78 = ((raz * dx_i78) - (rax * dz_i78))
local z_i78 = ((rax * dy_i78) - (ray * dx_i78))
local d_i78 = (iA[a] * (((ua * x_i78) + (va * y_i78)) + (wa * z_i78)))
local k_i78 = iB[a]
ga = (((iM[a] + (x_i78 * ((x_i78 * k_i78) + (ua * d_i78)))) + (y_i78 * ((y_i78 * k_i78) + (va * d_i78)))) + (z_i78 * ((z_i78 * k_i78) + (wa * d_i78)))) end
local gb
do local dx_i79, dy_i79, dz_i79 = dx, dy, dz
local x_i79 = ((rby * dz_i79) - (rbz * dy_i79))
local y_i79 = ((rbz * dx_i79) - (rbx * dz_i79))
local z_i79 = ((rbx * dy_i79) - (rby * dx_i79))
local d_i79 = (iA[b] * (((ub * x_i79) + (vb * y_i79)) + (wb * z_i79)))
local k_i79 = iB[b]
gb = (((iM[b] + (x_i79 * ((x_i79 * k_i79) + (ub * d_i79)))) + (y_i79 * ((y_i79 * k_i79) + (vb * d_i79)))) + (z_i79 * ((z_i79 * k_i79) + (wb * d_i79)))) end
local k = (math.min(deep, 0.004) / (ga + gb))
local a4 = (a * 4)
local b4 = (b * 4)
do local qx_i80, qy_i80, qz_i80, qw_i80, px_i80, py_i80, pz_i80 = Q[a4], Q[(a4 + 1)], Q[(a4 + 2)], Q[(a4 + 3)], (dx * k), (dy * k), (dz * k)
local k_i80 = (a * 3)
local im_i80 = iM[a]
X[k_i80] = (X[k_i80] + (px_i80 * im_i80))
X[(k_i80 + 1)] = (X[(k_i80 + 1)] + (py_i80 * im_i80))
X[(k_i80 + 2)] = (X[(k_i80 + 2)] + (pz_i80 * im_i80))
local x_i80 = ((ray * pz_i80) - (raz * py_i80))
local y_i80 = ((raz * px_i80) - (rax * pz_i80))
local z_i80 = ((rax * py_i80) - (ray * px_i80))
local d_i80 = (iA[a] * (((ua * x_i80) + (va * y_i80)) + (wa * z_i80)))
local q_i80 = iB[a]
do local x_i81, y_i81, z_i81 = ((x_i80 * q_i80) + (ua * d_i80)), ((y_i80 * q_i80) + (va * d_i80)), ((z_i80 * q_i80) + (wa * d_i80))
x_i81 = (x_i81 * 0.5)
y_i81 = (y_i81 * 0.5)
z_i81 = (z_i81 * 0.5)
local nx_i81 = (((qx_i80 + (x_i81 * qw_i80)) + (y_i81 * qz_i80)) - (z_i81 * qy_i80))
local ny_i81 = (((qy_i80 - (x_i81 * qz_i80)) + (y_i81 * qw_i80)) + (z_i81 * qx_i80))
local nz_i81 = (((qz_i80 + (x_i81 * qy_i80)) - (y_i81 * qx_i80)) + (z_i81 * qw_i80))
local nw_i81 = (((qw_i80 - (x_i81 * qx_i80)) - (y_i81 * qy_i80)) - (z_i81 * qz_i80))
local l_i81 = (1 / math.sqrt(((((nx_i81 * nx_i81) + (ny_i81 * ny_i81)) + (nz_i81 * nz_i81)) + (nw_i81 * nw_i81))))
local k_i81 = (a * 4)
Q[k_i81] = (nx_i81 * l_i81)
Q[(k_i81 + 1)] = (ny_i81 * l_i81)
Q[(k_i81 + 2)] = (nz_i81 * l_i81)
Q[(k_i81 + 3)] = (nw_i81 * l_i81) end end
do local qx_i82, qy_i82, qz_i82, qw_i82, px_i82, py_i82, pz_i82 = Q[b4], Q[(b4 + 1)], Q[(b4 + 2)], Q[(b4 + 3)], (-dx * k), (-dy * k), (-dz * k)
local k_i82 = (b * 3)
local im_i82 = iM[b]
X[k_i82] = (X[k_i82] + (px_i82 * im_i82))
X[(k_i82 + 1)] = (X[(k_i82 + 1)] + (py_i82 * im_i82))
X[(k_i82 + 2)] = (X[(k_i82 + 2)] + (pz_i82 * im_i82))
local x_i82 = ((rby * pz_i82) - (rbz * py_i82))
local y_i82 = ((rbz * px_i82) - (rbx * pz_i82))
local z_i82 = ((rbx * py_i82) - (rby * px_i82))
local d_i82 = (iA[b] * (((ub * x_i82) + (vb * y_i82)) + (wb * z_i82)))
local q_i82 = iB[b]
do local x_i83, y_i83, z_i83 = ((x_i82 * q_i82) + (ub * d_i82)), ((y_i82 * q_i82) + (vb * d_i82)), ((z_i82 * q_i82) + (wb * d_i82))
x_i83 = (x_i83 * 0.5)
y_i83 = (y_i83 * 0.5)
z_i83 = (z_i83 * 0.5)
local nx_i83 = (((qx_i82 + (x_i83 * qw_i82)) + (y_i83 * qz_i82)) - (z_i83 * qy_i82))
local ny_i83 = (((qy_i82 - (x_i83 * qz_i82)) + (y_i83 * qw_i82)) + (z_i83 * qx_i82))
local nz_i83 = (((qz_i82 + (x_i83 * qy_i82)) - (y_i83 * qx_i82)) + (z_i83 * qw_i82))
local nw_i83 = (((qw_i82 - (x_i83 * qx_i82)) - (y_i83 * qy_i82)) - (z_i83 * qz_i82))
local l_i83 = (1 / math.sqrt(((((nx_i83 * nx_i83) + (ny_i83 * ny_i83)) + (nz_i83 * nz_i83)) + (nw_i83 * nw_i83))))
local k_i83 = (b * 4)
Q[k_i83] = (nx_i83 * l_i83)
Q[(k_i83 + 1)] = (ny_i83 * l_i83)
Q[(k_i83 + 2)] = (nz_i83 * l_i83)
Q[(k_i83 + 3)] = (nw_i83 * l_i83) end end end
local function rub(i, rx, ry, rz, sx, sy, sz, most) local Q = Q
local l = math.sqrt((((sx * sx) + (sy * sy)) + (sz * sz)))
if (l < 1e-9) then return
end
local x = (sx / l)
local y = (sy / l)
local z = (sz / l)
local q = (i * 4)
local k3 = (i * 3)
local qx = Q[q]
local qy = Q[(q + 1)]
local qz = Q[(q + 2)]
local qw = Q[(q + 3)]
local a, b, c
do local vx_i84, vy_i84, vz_i84 = AX[k3], AX[(k3 + 1)], AX[(k3 + 2)]
local a_i84 = (2 * ((qy * vz_i84) - (qz * vy_i84)))
local b_i84 = (2 * ((qz * vx_i84) - (qx * vz_i84)))
local c_i84 = (2 * ((qx * vy_i84) - (qy * vx_i84)))
a, b, c = (((vx_i84 + (qw * a_i84)) + (qy * c_i84)) - (qz * b_i84)), (((vy_i84 + (qw * b_i84)) + (qz * a_i84)) - (qx * c_i84)), (((vz_i84 + (qw * c_i84)) + (qx * b_i84)) - (qy * a_i84)) end
local g
do local x_i85 = ((ry * z) - (rz * y))
local y_i85 = ((rz * x) - (rx * z))
local z_i85 = ((rx * y) - (ry * x))
local d_i85 = (iA[i] * (((a * x_i85) + (b * y_i85)) + (c * z_i85)))
local k_i85 = iB[i]
g = (((iM[i] + (x_i85 * ((x_i85 * k_i85) + (a * d_i85)))) + (y_i85 * ((y_i85 * k_i85) + (b * d_i85)))) + (z_i85 * ((z_i85 * k_i85) + (c * d_i85)))) end
local k = math.min((l / g), most)
do local px_i86, py_i86, pz_i86 = (-x * k), (-y * k), (-z * k)
local k_i86 = (i * 3)
local im_i86 = iM[i]
X[k_i86] = (X[k_i86] + (px_i86 * im_i86))
X[(k_i86 + 1)] = (X[(k_i86 + 1)] + (py_i86 * im_i86))
X[(k_i86 + 2)] = (X[(k_i86 + 2)] + (pz_i86 * im_i86))
local x_i86 = ((ry * pz_i86) - (rz * py_i86))
local y_i86 = ((rz * px_i86) - (rx * pz_i86))
local z_i86 = ((rx * py_i86) - (ry * px_i86))
local d_i86 = (iA[i] * (((a * x_i86) + (b * y_i86)) + (c * z_i86)))
local q_i86 = iB[i]
do local x_i87, y_i87, z_i87 = ((x_i86 * q_i86) + (a * d_i86)), ((y_i86 * q_i86) + (b * d_i86)), ((z_i86 * q_i86) + (c * d_i86))
x_i87 = (x_i87 * 0.5)
y_i87 = (y_i87 * 0.5)
z_i87 = (z_i87 * 0.5)
local nx_i87 = (((qx + (x_i87 * qw)) + (y_i87 * qz)) - (z_i87 * qy))
local ny_i87 = (((qy - (x_i87 * qz)) + (y_i87 * qw)) + (z_i87 * qx))
local nz_i87 = (((qz + (x_i87 * qy)) - (y_i87 * qx)) + (z_i87 * qw))
local nw_i87 = (((qw - (x_i87 * qx)) - (y_i87 * qy)) - (z_i87 * qz))
local l_i87 = (1 / math.sqrt(((((nx_i87 * nx_i87) + (ny_i87 * ny_i87)) + (nz_i87 * nz_i87)) + (nw_i87 * nw_i87))))
local k_i87 = (i * 4)
Q[k_i87] = (nx_i87 * l_i87)
Q[(k_i87 + 1)] = (ny_i87 * l_i87)
Q[(k_i87 + 2)] = (nz_i87 * l_i87)
Q[(k_i87 + 3)] = (nw_i87 * l_i87) end end end
local function touch(s, i, o, nx, ny, nz, D, mat, h, sep, lx, ly, lz) local Q0 = Q0
local bAt = bAt
local Q = Q
local X = X
local S = S
local s3 = (s * 3)
local k = (i * 3)
local q = (i * 4)
local r = bR[s]
local x0 = X0[k]
local y0 = X0[(k + 1)]
local z0 = X0[(k + 2)]
local ox = Q0[q]
local oy = Q0[(q + 1)]
local oz = Q0[(q + 2)]
local ow = Q0[(q + 3)]
local bx, by, bz
do local vx_i88, vy_i88, vz_i88 = bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)]
local a_i88 = (2 * ((oy * vz_i88) - (oz * vy_i88)))
local b_i88 = (2 * ((oz * vx_i88) - (ox * vz_i88)))
local c_i88 = (2 * ((ox * vy_i88) - (oy * vx_i88)))
bx, by, bz = (((vx_i88 + (ow * a_i88)) + (oy * c_i88)) - (oz * b_i88)), (((vy_i88 + (ow * b_i88)) + (oz * a_i88)) - (ox * c_i88)), (((vz_i88 + (ow * c_i88)) + (ox * b_i88)) - (oy * a_i88)) end
local sep0 = (((((nx * (x0 + bx)) + (ny * (y0 + by))) + (nz * (z0 + bz))) - D) - r)
local want = (if (sep0 >= 0) then 0 else math.min(0, (sep0 + (OUT_V * h))))
local deep = (want - sep)
if (deep <= 0) then return
end
local rx = (lx - (nx * r))
local ry = (ly - (ny * r))
local rz = (lz - (nz * r))
local qx = Q[q]
local qy = Q[(q + 1)]
local qz = Q[(q + 2)]
local qw = Q[(q + 3)]
local hx, hy, hz
do local x_i89, y_i89, z_i89 = -qx, -qy, -qz
local a_i89 = (2 * ((y_i89 * rz) - (z_i89 * ry)))
local b_i89 = (2 * ((z_i89 * rx) - (x_i89 * rz)))
local c_i89 = (2 * ((x_i89 * ry) - (y_i89 * rx)))
hx, hy, hz = (((rx + (qw * a_i89)) + (y_i89 * c_i89)) - (z_i89 * b_i89)), (((ry + (qw * b_i89)) + (z_i89 * a_i89)) - (x_i89 * c_i89)), (((rz + (qw * c_i89)) + (x_i89 * b_i89)) - (y_i89 * a_i89)) end
local wx, wy, wz
do local a_i90 = (2 * ((oy * hz) - (oz * hy)))
local b_i90 = (2 * ((oz * hx) - (ox * hz)))
local c_i90 = (2 * ((ox * hy) - (oy * hx)))
wx, wy, wz = (((hx + (ow * a_i90)) + (oy * c_i90)) - (oz * b_i90)), (((hy + (ow * b_i90)) + (oz * a_i90)) - (ox * c_i90)), (((hz + (ow * c_i90)) + (ox * b_i90)) - (oy * a_i90)) end
local sx = (((X[k] + rx) - x0) - wx)
local sy = (((X[(k + 1)] + ry) - y0) - wy)
local sz = (((X[(k + 2)] + rz) - z0) - wz)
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
local a, b, c
do local vx_i91, vy_i91, vz_i91 = AX[k], AX[(k + 1)], AX[(k + 2)]
local a_i91 = (2 * ((qy * vz_i91) - (qz * vy_i91)))
local b_i91 = (2 * ((qz * vx_i91) - (qx * vz_i91)))
local c_i91 = (2 * ((qx * vy_i91) - (qy * vx_i91)))
a, b, c = (((vx_i91 + (qw * a_i91)) + (qy * c_i91)) - (qz * b_i91)), (((vy_i91 + (qw * b_i91)) + (qz * a_i91)) - (qx * c_i91)), (((vz_i91 + (qw * c_i91)) + (qx * b_i91)) - (qy * a_i91)) end
local g
do local x_i92 = ((ry * nz) - (rz * ny))
local y_i92 = ((rz * nx) - (rx * nz))
local z_i92 = ((rx * ny) - (ry * nx))
local d_i92 = (iA[i] * (((a * x_i92) + (b * y_i92)) + (c * z_i92)))
local k_i92 = iB[i]
g = (((iM[i] + (x_i92 * ((x_i92 * k_i92) + (a * d_i92)))) + (y_i92 * ((y_i92 * k_i92) + (b * d_i92)))) + (z_i92 * ((z_i92 * k_i92) + (c * d_i92)))) end
local ln = (deep / g)
do local px_i93, py_i93, pz_i93 = (nx * ln), (ny * ln), (nz * ln)
local k_i93 = (i * 3)
local im_i93 = iM[i]
X[k_i93] = (X[k_i93] + (px_i93 * im_i93))
X[(k_i93 + 1)] = (X[(k_i93 + 1)] + (py_i93 * im_i93))
X[(k_i93 + 2)] = (X[(k_i93 + 2)] + (pz_i93 * im_i93))
local x_i93 = ((ry * pz_i93) - (rz * py_i93))
local y_i93 = ((rz * px_i93) - (rx * pz_i93))
local z_i93 = ((rx * py_i93) - (ry * px_i93))
local d_i93 = (iA[i] * (((a * x_i93) + (b * y_i93)) + (c * z_i93)))
local q_i93 = iB[i]
do local x_i94, y_i94, z_i94 = ((x_i93 * q_i93) + (a * d_i93)), ((y_i93 * q_i93) + (b * d_i93)), ((z_i93 * q_i93) + (c * d_i93))
x_i94 = (x_i94 * 0.5)
y_i94 = (y_i94 * 0.5)
z_i94 = (z_i94 * 0.5)
local nx_i94 = (((qx + (x_i94 * qw)) + (y_i94 * qz)) - (z_i94 * qy))
local ny_i94 = (((qy - (x_i94 * qz)) + (y_i94 * qw)) + (z_i94 * qx))
local nz_i94 = (((qz + (x_i94 * qy)) - (y_i94 * qx)) + (z_i94 * qw))
local nw_i94 = (((qw - (x_i94 * qx)) - (y_i94 * qy)) - (z_i94 * qz))
local l_i94 = (1 / math.sqrt(((((nx_i94 * nx_i94) + (ny_i94 * ny_i94)) + (nz_i94 * nz_i94)) + (nw_i94 * nw_i94))))
local k_i94 = (i * 4)
Q[k_i94] = (nx_i94 * l_i94)
Q[(k_i94 + 1)] = (ny_i94 * l_i94)
Q[(k_i94 + 2)] = (nz_i94 * l_i94)
Q[(k_i94 + 3)] = (nw_i94 * l_i94) end end
press[s] = (press[s] + (ln / h))
S.touching = S.touching + 1
local ux = Q[q]
local uy = Q[(q + 1)]
local uz = Q[(q + 2)]
local uw = Q[(q + 3)]
local mx, my, mz
do local vx_i95, vy_i95, vz_i95 = bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)]
local a_i95 = (2 * ((uy * vz_i95) - (uz * vy_i95)))
local b_i95 = (2 * ((uz * vx_i95) - (ux * vz_i95)))
local c_i95 = (2 * ((ux * vy_i95) - (uy * vx_i95)))
mx, my, mz = (((vx_i95 + (uw * a_i95)) + (uy * c_i95)) - (uz * b_i95)), (((vy_i95 + (uw * b_i95)) + (uz * a_i95)) - (ux * c_i95)), (((vz_i95 + (uw * c_i95)) + (ux * b_i95)) - (uy * a_i95)) end
local r2x = (mx - (nx * r))
local r2y = (my - (ny * r))
local r2z = (mz - (nz * r))
local px, py, pz
do local x_i96, y_i96, z_i96 = -ux, -uy, -uz
local a_i96 = (2 * ((y_i96 * r2z) - (z_i96 * r2y)))
local b_i96 = (2 * ((z_i96 * r2x) - (x_i96 * r2z)))
local c_i96 = (2 * ((x_i96 * r2y) - (y_i96 * r2x)))
px, py, pz = (((r2x + (uw * a_i96)) + (y_i96 * c_i96)) - (z_i96 * b_i96)), (((r2y + (uw * b_i96)) + (z_i96 * a_i96)) - (x_i96 * c_i96)), (((r2z + (uw * c_i96)) + (x_i96 * b_i96)) - (y_i96 * a_i96)) end
local vx, vy, vz
do local a_i97 = (2 * ((oy * pz) - (oz * py)))
local b_i97 = (2 * ((oz * px) - (ox * pz)))
local c_i97 = (2 * ((ox * py) - (oy * px)))
vx, vy, vz = (((px + (ow * a_i97)) + (oy * c_i97)) - (oz * b_i97)), (((py + (ow * b_i97)) + (oz * a_i97)) - (ox * c_i97)), (((pz + (ow * c_i97)) + (ox * b_i97)) - (oy * a_i97)) end
sx = (((X[k] + r2x) - x0) - vx)
sy = (((X[(k + 1)] + r2y) - y0) - vy)
sz = (((X[(k + 2)] + r2z) - z0) - vz)
local d = (((sx * nx) + (sy * ny)) + (sz * nz))
sx = (sx - (nx * d))
sy = (sy - (ny * d))
sz = (sz - (nz * d))
if J_T(bWheel[s]) then local ax, ay, az
do local vx_i98, vy_i98, vz_i98 = bAxle[s3], bAxle[(s3 + 1)], bAxle[(s3 + 2)]
local a_i98 = (2 * ((uy * vz_i98) - (uz * vy_i98)))
local b_i98 = (2 * ((uz * vx_i98) - (ux * vz_i98)))
local c_i98 = (2 * ((ux * vy_i98) - (uy * vx_i98)))
ax, ay, az = (((vx_i98 + (uw * a_i98)) + (uy * c_i98)) - (uz * b_i98)), (((vy_i98 + (uw * b_i98)) + (uz * a_i98)) - (ux * c_i98)), (((vz_i98 + (uw * c_i98)) + (ux * b_i98)) - (uy * a_i98)) end
local up = (((ax * nx) + (ay * ny)) + (az * nz))
if (math.abs(up) < 0.75) then local fx = ((ay * nz) - (az * ny))
local fy = ((az * nx) - (ax * nz))
local fz = ((ax * ny) - (ay * nx))
local f = (1 / J_hypot3(fx, fy, fz))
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
local function touchBall(s, h) local Q = Q
local bAt = bAt
local X = X
local pc = pc
local pn = pn
local pd = pd
local pm = pm
local i = bBody[s]
local k = (i * 3)
local s3 = (s * 3)
local r = bR[s]
if (resOn[s] == 1) then local lx, ly, lz
do local vx_i99, vy_i99, vz_i99 = bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)]
local k_i99 = (i * 4)
do local x_i100, y_i100, z_i100, w_i100 = Q[k_i99], Q[(k_i99 + 1)], Q[(k_i99 + 2)], Q[(k_i99 + 3)]
local a_i100 = (2 * ((y_i100 * vz_i99) - (z_i100 * vy_i99)))
local b_i100 = (2 * ((z_i100 * vx_i99) - (x_i100 * vz_i99)))
local c_i100 = (2 * ((x_i100 * vy_i99) - (y_i100 * vx_i99)))
lx, ly, lz = (((vx_i99 + (w_i100 * a_i100)) + (y_i100 * c_i100)) - (z_i100 * b_i100)), (((vy_i99 + (w_i100 * b_i100)) + (z_i100 * a_i100)) - (x_i100 * c_i100)), (((vz_i99 + (w_i100 * c_i100)) + (x_i100 * b_i100)) - (y_i100 * a_i100)) end end
local nx = resN[s3]
local ny = resN[(s3 + 1)]
local nz = resN[(s3 + 2)]
local sep = (((((nx * (X[k] + lx)) + (ny * (X[(k + 1)] + ly))) + (nz * (X[(k + 2)] + lz))) - resD[s]) - r)
if (sep < 0) then touch(s, i, -1, nx, ny, nz, resD[s], nil, h, sep, lx, ly, lz)
end
end
if (ghost[i] == 0) then for e = (pc[s] - 1), 0, -1 do local lx, ly, lz
do local vx_i101, vy_i101, vz_i101 = bAt[s3], bAt[(s3 + 1)], bAt[(s3 + 2)]
local k_i101 = (i * 4)
do local x_i102, y_i102, z_i102, w_i102 = Q[k_i101], Q[(k_i101 + 1)], Q[(k_i101 + 2)], Q[(k_i101 + 3)]
local a_i102 = (2 * ((y_i102 * vz_i101) - (z_i102 * vy_i101)))
local b_i102 = (2 * ((z_i102 * vx_i101) - (x_i102 * vz_i101)))
local c_i102 = (2 * ((x_i102 * vy_i101) - (y_i102 * vx_i101)))
lx, ly, lz = (((vx_i101 + (w_i102 * a_i102)) + (y_i102 * c_i102)) - (z_i102 * b_i102)), (((vy_i101 + (w_i102 * b_i102)) + (z_i102 * a_i102)) - (x_i102 * c_i102)), (((vz_i101 + (w_i102 * c_i102)) + (x_i102 * b_i102)) - (y_i102 * a_i102)) end end
local o = ((s * PLANES) + e)
local o3 = (o * 3)
local nx = pn[o3]
local ny = pn[(o3 + 1)]
local nz = pn[(o3 + 2)]
local sep = (((((nx * (X[k] + lx)) + (ny * (X[(k + 1)] + ly))) + (nz * (X[(k + 2)] + lz))) - pd[o]) - r)
if (sep < 0) then touch(s, i, o, nx, ny, nz, pd[o], pm[o], h, sep, lx, ly, lz)
end
end
end end
local function solveTouches(h) local m = m
local pc = pc
local resOn = resOn
local busy = busy
local bBody = bBody
local bR = bR
local Q = Q
local bAt = bAt
local resN = resN
local X = X
local resD = resD
local ghost = ghost
local pn = pn
local pd = pd
local pm = pm
many = 0
for s = 0, J_under(m) do if ((pc[s] > 0) or (resOn[s] == 1)) then busy[many] = s
many = many + 1
do local s_i103 = s
local i_i103 = bBody[s_i103]
local k_i103 = (i_i103 * 3)
local s3_i103 = (s_i103 * 3)
local r_i103 = bR[s_i103]
if (resOn[s_i103] == 1) then local lx_i103, ly_i103, lz_i103
do local vx_i104, vy_i104, vz_i104 = bAt[s3_i103], bAt[(s3_i103 + 1)], bAt[(s3_i103 + 2)]
local k_i104 = (i_i103 * 4)
do local x_i105, y_i105, z_i105, w_i105 = Q[k_i104], Q[(k_i104 + 1)], Q[(k_i104 + 2)], Q[(k_i104 + 3)]
local a_i105 = (2 * ((y_i105 * vz_i104) - (z_i105 * vy_i104)))
local b_i105 = (2 * ((z_i105 * vx_i104) - (x_i105 * vz_i104)))
local c_i105 = (2 * ((x_i105 * vy_i104) - (y_i105 * vx_i104)))
lx_i103, ly_i103, lz_i103 = (((vx_i104 + (w_i105 * a_i105)) + (y_i105 * c_i105)) - (z_i105 * b_i105)), (((vy_i104 + (w_i105 * b_i105)) + (z_i105 * a_i105)) - (x_i105 * c_i105)), (((vz_i104 + (w_i105 * c_i105)) + (x_i105 * b_i105)) - (y_i105 * a_i105)) end end
local nx_i103 = resN[s3_i103]
local ny_i103 = resN[(s3_i103 + 1)]
local nz_i103 = resN[(s3_i103 + 2)]
local sep_i103 = (((((nx_i103 * (X[k_i103] + lx_i103)) + (ny_i103 * (X[(k_i103 + 1)] + ly_i103))) + (nz_i103 * (X[(k_i103 + 2)] + lz_i103))) - resD[s_i103]) - r_i103)
if (sep_i103 < 0) then touch(s_i103, i_i103, -1, nx_i103, ny_i103, nz_i103, resD[s_i103], nil, h, sep_i103, lx_i103, ly_i103, lz_i103)
end
end
if (ghost[i_i103] == 0) then for e_i103 = (pc[s_i103] - 1), 0, -1 do local lx_i103, ly_i103, lz_i103
do local vx_i106, vy_i106, vz_i106 = bAt[s3_i103], bAt[(s3_i103 + 1)], bAt[(s3_i103 + 2)]
local k_i106 = (i_i103 * 4)
do local x_i107, y_i107, z_i107, w_i107 = Q[k_i106], Q[(k_i106 + 1)], Q[(k_i106 + 2)], Q[(k_i106 + 3)]
local a_i107 = (2 * ((y_i107 * vz_i106) - (z_i107 * vy_i106)))
local b_i107 = (2 * ((z_i107 * vx_i106) - (x_i107 * vz_i106)))
local c_i107 = (2 * ((x_i107 * vy_i106) - (y_i107 * vx_i106)))
lx_i103, ly_i103, lz_i103 = (((vx_i106 + (w_i107 * a_i107)) + (y_i107 * c_i107)) - (z_i107 * b_i107)), (((vy_i106 + (w_i107 * b_i107)) + (z_i107 * a_i107)) - (x_i107 * c_i107)), (((vz_i106 + (w_i107 * c_i107)) + (x_i107 * b_i107)) - (y_i107 * a_i107)) end end
local o_i103 = ((s_i103 * PLANES) + e_i103)
local o3_i103 = (o_i103 * 3)
local nx_i103 = pn[o3_i103]
local ny_i103 = pn[(o3_i103 + 1)]
local nz_i103 = pn[(o3_i103 + 2)]
local sep_i103 = (((((nx_i103 * (X[k_i103] + lx_i103)) + (ny_i103 * (X[(k_i103 + 1)] + ly_i103))) + (nz_i103 * (X[(k_i103 + 2)] + lz_i103))) - pd[o_i103]) - r_i103)
if (sep_i103 < 0) then touch(s_i103, i_i103, o_i103, nx_i103, ny_i103, nz_i103, pd[o_i103], pm[o_i103], h, sep_i103, lx_i103, ly_i103, lz_i103)
end
end
end end
end
end end
local function touchesBack(h) local busy = busy
local bBody = bBody
local bR = bR
local resOn = resOn
local Q = Q
local bAt = bAt
local resN = resN
local X = X
local resD = resD
local ghost = ghost
local pc = pc
local pn = pn
local pd = pd
local pm = pm
for q = (many - 1), 0, -1 do local s = busy[q]
do local i_i108 = bBody[s]
local k_i108 = (i_i108 * 3)
local s3_i108 = (s * 3)
local r_i108 = bR[s]
if (resOn[s] == 1) then local lx_i108, ly_i108, lz_i108
do local vx_i109, vy_i109, vz_i109 = bAt[s3_i108], bAt[(s3_i108 + 1)], bAt[(s3_i108 + 2)]
local k_i109 = (i_i108 * 4)
do local x_i110, y_i110, z_i110, w_i110 = Q[k_i109], Q[(k_i109 + 1)], Q[(k_i109 + 2)], Q[(k_i109 + 3)]
local a_i110 = (2 * ((y_i110 * vz_i109) - (z_i110 * vy_i109)))
local b_i110 = (2 * ((z_i110 * vx_i109) - (x_i110 * vz_i109)))
local c_i110 = (2 * ((x_i110 * vy_i109) - (y_i110 * vx_i109)))
lx_i108, ly_i108, lz_i108 = (((vx_i109 + (w_i110 * a_i110)) + (y_i110 * c_i110)) - (z_i110 * b_i110)), (((vy_i109 + (w_i110 * b_i110)) + (z_i110 * a_i110)) - (x_i110 * c_i110)), (((vz_i109 + (w_i110 * c_i110)) + (x_i110 * b_i110)) - (y_i110 * a_i110)) end end
local nx_i108 = resN[s3_i108]
local ny_i108 = resN[(s3_i108 + 1)]
local nz_i108 = resN[(s3_i108 + 2)]
local sep_i108 = (((((nx_i108 * (X[k_i108] + lx_i108)) + (ny_i108 * (X[(k_i108 + 1)] + ly_i108))) + (nz_i108 * (X[(k_i108 + 2)] + lz_i108))) - resD[s]) - r_i108)
if (sep_i108 < 0) then touch(s, i_i108, -1, nx_i108, ny_i108, nz_i108, resD[s], nil, h, sep_i108, lx_i108, ly_i108, lz_i108)
end
end
if (ghost[i_i108] == 0) then for e_i108 = (pc[s] - 1), 0, -1 do local lx_i108, ly_i108, lz_i108
do local vx_i111, vy_i111, vz_i111 = bAt[s3_i108], bAt[(s3_i108 + 1)], bAt[(s3_i108 + 2)]
local k_i111 = (i_i108 * 4)
do local x_i112, y_i112, z_i112, w_i112 = Q[k_i111], Q[(k_i111 + 1)], Q[(k_i111 + 2)], Q[(k_i111 + 3)]
local a_i112 = (2 * ((y_i112 * vz_i111) - (z_i112 * vy_i111)))
local b_i112 = (2 * ((z_i112 * vx_i111) - (x_i112 * vz_i111)))
local c_i112 = (2 * ((x_i112 * vy_i111) - (y_i112 * vx_i111)))
lx_i108, ly_i108, lz_i108 = (((vx_i111 + (w_i112 * a_i112)) + (y_i112 * c_i112)) - (z_i112 * b_i112)), (((vy_i111 + (w_i112 * b_i112)) + (z_i112 * a_i112)) - (x_i112 * c_i112)), (((vz_i111 + (w_i112 * c_i112)) + (x_i112 * b_i112)) - (y_i112 * a_i112)) end end
local o_i108 = ((s * PLANES) + e_i108)
local o3_i108 = (o_i108 * 3)
local nx_i108 = pn[o3_i108]
local ny_i108 = pn[(o3_i108 + 1)]
local nz_i108 = pn[(o3_i108 + 2)]
local sep_i108 = (((((nx_i108 * (X[k_i108] + lx_i108)) + (ny_i108 * (X[(k_i108 + 1)] + ly_i108))) + (nz_i108 * (X[(k_i108 + 2)] + lz_i108))) - pd[o_i108]) - r_i108)
if (sep_i108 < 0) then touch(s, i_i108, o_i108, nx_i108, ny_i108, nz_i108, pd[o_i108], pm[o_i108], h, sep_i108, lx_i108, ly_i108, lz_i108)
end
end
end end
end end
local function solveBounce() local m = m
local pc = pc
local hitOn = hitOn
local hitV = hitV
local bBody = bBody
local pn = pn
local bR = bR
local Q = Q
local bAt = bAt
local V = V
local W = W
local bounce = bounce
local AX = AX
local iA = iA
local iB = iB
local iM = iM
for s = 0, J_under(m) do for e = 0, J_under(pc[s]) do local o = ((s * PLANES) + e)
if (not J_T(hitOn[o]) or (hitV[o] < 0.7)) then continue
end
local i = bBody[s]
local k = (i * 3)
local nx = pn[(o * 3)]
local ny = pn[((o * 3) + 1)]
local nz = pn[((o * 3) + 2)]
local r = bR[s]
local mx, my, mz
do local vx_i113, vy_i113, vz_i113 = bAt[(s * 3)], bAt[((s * 3) + 1)], bAt[((s * 3) + 2)]
local k_i113 = (i * 4)
do local x_i114, y_i114, z_i114, w_i114 = Q[k_i113], Q[(k_i113 + 1)], Q[(k_i113 + 2)], Q[(k_i113 + 3)]
local a_i114 = (2 * ((y_i114 * vz_i113) - (z_i114 * vy_i113)))
local b_i114 = (2 * ((z_i114 * vx_i113) - (x_i114 * vz_i113)))
local c_i114 = (2 * ((x_i114 * vy_i113) - (y_i114 * vx_i113)))
mx, my, mz = (((vx_i113 + (w_i114 * a_i114)) + (y_i114 * c_i114)) - (z_i114 * b_i114)), (((vy_i113 + (w_i114 * b_i114)) + (z_i114 * a_i114)) - (x_i114 * c_i114)), (((vz_i113 + (w_i114 * c_i114)) + (x_i114 * b_i114)) - (y_i114 * a_i114)) end end
local rx = (mx - (nx * r))
local ry = (my - (ny * r))
local rz = (mz - (nz * r))
local v = (((((V[k] + (W[(k + 1)] * rz)) - (W[(k + 2)] * ry)) * nx) + (((V[(k + 1)] + (W[(k + 2)] * rx)) - (W[k] * rz)) * ny)) + (((V[(k + 2)] + (W[k] * ry)) - (W[(k + 1)] * rx)) * nz))
local add = ((hitV[o] * bounce) - v)
if (add <= 0) then continue
end
local a, b, c
do local k_i115 = (i * 3)
do local vx_i116, vy_i116, vz_i116 = AX[k_i115], AX[(k_i115 + 1)], AX[(k_i115 + 2)]
local k_i116 = (i * 4)
do local x_i117, y_i117, z_i117, w_i117 = Q[k_i116], Q[(k_i116 + 1)], Q[(k_i116 + 2)], Q[(k_i116 + 3)]
local a_i117 = (2 * ((y_i117 * vz_i116) - (z_i117 * vy_i116)))
local b_i117 = (2 * ((z_i117 * vx_i116) - (x_i117 * vz_i116)))
local c_i117 = (2 * ((x_i117 * vy_i116) - (y_i117 * vx_i116)))
a, b, c = (((vx_i116 + (w_i117 * a_i117)) + (y_i117 * c_i117)) - (z_i117 * b_i117)), (((vy_i116 + (w_i117 * b_i117)) + (z_i117 * a_i117)) - (x_i117 * c_i117)), (((vz_i116 + (w_i117 * c_i117)) + (x_i117 * b_i117)) - (y_i117 * a_i117)) end end end
local g
do local x_i118 = ((ry * nz) - (rz * ny))
local y_i118 = ((rz * nx) - (rx * nz))
local z_i118 = ((rx * ny) - (ry * nx))
local d_i118 = (iA[i] * (((a * x_i118) + (b * y_i118)) + (c * z_i118)))
local k_i118 = iB[i]
g = (((iM[i] + (x_i118 * ((x_i118 * k_i118) + (a * d_i118)))) + (y_i118 * ((y_i118 * k_i118) + (b * d_i118)))) + (z_i118 * ((z_i118 * k_i118) + (c * d_i118)))) end
local p = (add / g)
V[k] = (V[k] + ((nx * p) * iM[i]))
V[(k + 1)] = (V[(k + 1)] + ((ny * p) * iM[i]))
V[(k + 2)] = (V[(k + 2)] + ((nz * p) * iM[i]))
local wx, wy, wz
do local x_i119, y_i119, z_i119 = (((ry * nz) - (rz * ny)) * p), (((rz * nx) - (rx * nz)) * p), (((rx * ny) - (ry * nx)) * p)
local d_i119 = (iA[i] * (((a * x_i119) + (b * y_i119)) + (c * z_i119)))
local k_i119 = iB[i]
wx, wy, wz = ((x_i119 * k_i119) + (a * d_i119)), ((y_i119 * k_i119) + (b * d_i119)), ((z_i119 * k_i119) + (c * d_i119)) end
W[k] = (W[k] + wx)
W[(k + 1)] = (W[(k + 1)] + wy)
W[(k + 2)] = (W[(k + 2)] + wz)
end
end end
S.slice = function(h, drag, spinDrag) local S = S
local n = n
local X = X
local Q = Q
local X0 = X0
local Q0 = Q0
local V = V
local W = W
local nj = nj
local np = np
local pa = pa
local pb = pb
local pBound = pBound
local moved = moved
local REACH = REACH
S.time = (S.time + h)
findSurfaces(h)
S.touching = 0
S.scrape = 0
if (bounce and bounce ~= 0 and bounce ~= "") then J.m_fill(hitOn, 0)
J.m_fill(hitV, 0)
end
local kv = (1 - (drag * h))
local kw = (1 - (spinDrag * h))
for i = 0, J_under(n) do local k = (i * 3)
local q = (i * 4)
local x = X[k]
local y = X[(k + 1)]
local z = X[(k + 2)]
local qx = Q[q]
local qy = Q[(q + 1)]
local qz = Q[(q + 2)]
local qw = Q[(q + 3)]
X0[k] = x
X0[(k + 1)] = y
X0[(k + 2)] = z
Q0[q] = qx
Q0[(q + 1)] = qy
Q0[(q + 2)] = qz
Q0[(q + 3)] = qw
local vx = (V[k] * kv)
local vy = ((V[(k + 1)] * kv) - (9.81 * h))
local vz = (V[(k + 2)] * kv)
local wx = (W[k] * kw)
local wy = (W[(k + 1)] * kw)
local wz = (W[(k + 2)] * kw)
local l = math.sqrt((((vx * vx) + (vy * vy)) + (vz * vz)))
if (l > MAX_V) then l = (MAX_V / l)
vx = (vx * l)
vy = (vy * l)
vz = (vz * l)
end
l = math.sqrt((((wx * wx) + (wy * wy)) + (wz * wz)))
if (l > MAX_W) then l = (MAX_W / l)
wx = (wx * l)
wy = (wy * l)
wz = (wz * l)
end
X[k] = (x + (vx * h))
X[(k + 1)] = (y + (vy * h))
X[(k + 2)] = (z + (vz * h))
do local i_i120, x_i120, y_i120, z_i120 = i, (wx * h), (wy * h), (wz * h)
x_i120 = (x_i120 * 0.5)
y_i120 = (y_i120 * 0.5)
z_i120 = (z_i120 * 0.5)
local nx_i120 = (((qx + (x_i120 * qw)) + (y_i120 * qz)) - (z_i120 * qy))
local ny_i120 = (((qy - (x_i120 * qz)) + (y_i120 * qw)) + (z_i120 * qx))
local nz_i120 = (((qz + (x_i120 * qy)) - (y_i120 * qx)) + (z_i120 * qw))
local nw_i120 = (((qw - (x_i120 * qx)) - (y_i120 * qy)) - (z_i120 * qz))
local l_i120 = (1 / math.sqrt(((((nx_i120 * nx_i120) + (ny_i120 * ny_i120)) + (nz_i120 * nz_i120)) + (nw_i120 * nw_i120))))
local k_i120 = (i_i120 * 4)
Q[k_i120] = (nx_i120 * l_i120)
Q[(k_i120 + 1)] = (ny_i120 * l_i120)
Q[(k_i120 + 2)] = (nz_i120 * l_i120)
Q[(k_i120 + 3)] = (nw_i120 * l_i120) end
end
for j = 0, J_under(nj) do solveJoint(j)
solveLimit(j)
end
for i = 0, J_under(np) do local a = (pa[i] * 3)
local b = (pb[i] * 3)
local x = (X[a] - X[b])
local y = (X[(a + 1)] - X[(b + 1)])
local z = (X[(a + 2)] - X[(b + 2)])
if not ((((x * x) + (y * y)) + (z * z)) > pBound[i]) then solvePair(i)
end
end
solveTouches(h)
if (nj and nj ~= 0 and nj ~= "") then for k = (if (S.hard > 5) then 3 else 1), J.over(0), -1 do for j = (nj - 1), 0, -1 do solveJoint(j)
end
if (k > 1) then for j = 0, J_under(nj) do solveJoint(j)
end
end
touchesBack(h)
end
end
S.hard = (S.hard * 0.9)
local f = (1 / h)
for i = 0, J_under(n) do local k = (i * 3)
local q = (i * 4)
local vx = ((X[k] - X0[k]) * f)
local vy = ((X[(k + 1)] - X0[(k + 1)]) * f)
local vz = ((X[(k + 2)] - X0[(k + 2)]) * f)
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
local wx = (x * g)
local wy = (y * g)
local wz = (z * g)
V[k] = vx
V[(k + 1)] = vy
V[(k + 2)] = vz
W[k] = wx
W[(k + 1)] = wy
W[(k + 2)] = wz
moved[i] = (moved[i] + ((math.sqrt((((vx * vx) + (vy * vy)) + (vz * vz))) + (REACH[i] * math.sqrt((((wx * wx) + (wy * wy)) + (wz * wz))))) * h))
end
if (bounce and bounce ~= 0 and bounce ~= "") then solveBounce()
end end
S.gap = function(j) local X = X
local a = jP[j]
local b = jC[j]
local j3 = (j * 3)
local ax, ay, az
do local vx_i121, vy_i121, vz_i121 = anchors[j3], anchors[(j3 + 1)], anchors[(j3 + 2)]
local k_i121 = (a * 4)
do local x_i122, y_i122, z_i122, w_i122 = Q[k_i121], Q[(k_i121 + 1)], Q[(k_i121 + 2)], Q[(k_i121 + 3)]
local a_i122 = (2 * ((y_i122 * vz_i121) - (z_i122 * vy_i121)))
local b_i122 = (2 * ((z_i122 * vx_i121) - (x_i122 * vz_i121)))
local c_i122 = (2 * ((x_i122 * vy_i121) - (y_i122 * vx_i121)))
ax, ay, az = (((vx_i121 + (w_i122 * a_i122)) + (y_i122 * c_i122)) - (z_i122 * b_i122)), (((vy_i121 + (w_i122 * b_i122)) + (z_i122 * a_i122)) - (x_i122 * c_i122)), (((vz_i121 + (w_i122 * c_i122)) + (x_i122 * b_i122)) - (y_i122 * a_i122)) end end
local x = (X[(a * 3)] + ax)
local y = (X[((a * 3) + 1)] + ay)
local z = (X[((a * 3) + 2)] + az)
local bx, by, bz
do local vx_i123, vy_i123, vz_i123 = jOut[j3], jOut[(j3 + 1)], jOut[(j3 + 2)]
local k_i123 = (b * 4)
do local x_i124, y_i124, z_i124, w_i124 = Q[k_i123], Q[(k_i123 + 1)], Q[(k_i123 + 2)], Q[(k_i123 + 3)]
local a_i124 = (2 * ((y_i124 * vz_i123) - (z_i124 * vy_i123)))
local b_i124 = (2 * ((z_i124 * vx_i123) - (x_i124 * vz_i123)))
local c_i124 = (2 * ((x_i124 * vy_i123) - (y_i124 * vx_i123)))
bx, by, bz = (((vx_i123 + (w_i124 * a_i124)) + (y_i124 * c_i124)) - (z_i124 * b_i124)), (((vy_i123 + (w_i124 * b_i124)) + (z_i124 * a_i124)) - (x_i124 * c_i124)), (((vz_i123 + (w_i124 * c_i124)) + (x_i124 * b_i124)) - (y_i124 * a_i124)) end end
return J_hypot3(((x - X[(b * 3)]) - bx), ((y - X[((b * 3) + 1)]) - by), ((z - X[((b * 3) + 2)]) - bz)) end
return S end
return {createSolver = createSolver}
