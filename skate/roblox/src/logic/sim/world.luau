--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/world.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_under(v) return math.ceil(v) - 1 end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local LEAF = 4
local BINS = 12
local function measure(e) if (not J_T(e.pts) or (J_len(e.pts) < 2)) then return nil
end
local pts = e.pts
local up = e.up
local out = e.out
local function far(a, b) return (J_hypot3((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) > 0.0001) end
local keep = J.m_map(pts, function(p, i) return ((i == 0) or far(p, pts[(i - 1)])) end)
if (J_T(e.closed) and not J_T(far(pts[0], pts[(J_len(pts) - 1)]))) then keep[(J_len(pts) - 1)] = false
end
if J.m_includes(keep, false) then pts = J.m_filter(pts, function(_, i) return keep[i] end)
up = (if (up and up ~= 0 and up ~= "") then J.m_filter(up, function(_, i) return keep[i] end) else up)
out = (if (out and out ~= 0 and out ~= "") then J.m_filter(out, function(_, i) return keep[i] end) else out)
end
local n = (if J_T(e.closed) then J_len(pts) else (J_len(pts) - 1))
local cum = {[0] = 0}
local dir = {}
if (n < 1) then return nil
end
do local i = 0
local _t1 = false
while true do
if _t1 then i = i + 1 end
_t1 = true
if not (i < n) then break end
do local a = pts[i]
local b = pts[math.fmod((i + 1), J_len(pts))]
local l = J_hypot3((b[0] - a[0]), (b[1] - a[1]), (b[2] - a[2]))
J.m_push(cum, (cum[i] + l))
J.m_push(dir, {[0] = ((b[0] - a[0]) / l), ((b[1] - a[1]) / l), ((b[2] - a[2]) / l)}) end
end end
return J.assign(e, J.all({pts = pts, up = (if (up and up ~= 0 and up ~= "") then up else J.m_map(pts, function() return {[0] = 0, 1, 0} end)), out = (if (out and out ~= 0 and out ~= "") then out else J.m_map(pts, function() return {[0] = 0, 0, 0} end)), n = n, cum = cum, dir = dir, length = cum[n]}, {"pts", "up", "out", "n", "length"})) end
local function edgeAt(e, u, o) if o == nil then o = {p = {[0] = 0, 0, 0}, tan = {[0] = 0, 0, 1}, up = {[0] = 0, 1, 0}, out = {[0] = 0, 0, 0}} end
if J_T(e.closed) then u = math.fmod(u, J_len(e))
if (u < 0) then u = (u + J_len(e))
end
else u = (if (u < 0) then 0 else (if (u > J_len(e)) then J_len(e) else u))
end
local a = 0
local b = (e.n - 1)
while (a < b) do local m = J.sar(((a + b) + 1), 1)
if (e.cum[m] <= u) then a = m
else b = (m - 1)
end
end
local l = (e.cum[(a + 1)] - e.cum[a])
local t = ((u - e.cum[a]) / l)
local j = math.fmod((a + 1), J_len(e.pts))
local P = e.pts[a]
local Q = e.pts[j]
local x = e.dir[a][0]
local y = e.dir[a][1]
local z = e.dir[a][2]
local w = math.min(0.2, (l / 2))
local near = (if ((t * l) < w) then -1 else (if (((1 - t) * l) < w) then 1 else 0))
if (near ~= 0) then local k = (a + near)
if J_T(e.closed) then k = math.fmod((k + e.n), e.n)
end
if ((k >= 0) and (k < e.n)) then local s = (0.5 * (1 - ((if (near < 0) then (t * l) else ((1 - t) * l)) / w)))
local d = e.dir[k]
x = (x + ((d[0] - x) * s))
y = (y + ((d[1] - y) * s))
z = (z + ((d[2] - z) * s))
end
end
local h = J_either(J_hypot3(x, y, z), 1)
o.tan[0] = (x / h)
o.tan[1] = (y / h)
o.tan[2] = (z / h)
for i = 0, 2 do o.p[i] = (P[i] + ((Q[i] - P[i]) * t))
o.up[i] = (e.up[a][i] + ((e.up[j][i] - e.up[a][i]) * t))
o.out[i] = (e.out[a][i] + ((e.out[j][i] - e.out[a][i]) * t))
end
local ul = J_either(J_hypot3(o.up[0], o.up[1], o.up[2]), 1)
local ol = J_either(J_hypot3(o.out[0], o.out[1], o.out[2]), 1)
for i = 0, 2 do o.up[i] = (o.up[i] / ul)
o.out[i] = (o.out[i] / ol)
end
return o end
local function createWorld(solid, edges) if edges == nil then edges = {} end
local pos = solid.pos
local nor = solid.nor
local index = solid.index
local count = J.int((J_len(index) / 3))
local mats = (if J_T(solid.mats) then solid.mats else {[0] = "concrete"})
local matOf = (if J_T(solid.mat) then solid.mat else J.zeros(count))
local ready = (if J_T(solid.tree) then solid.tree else nil)
local pause = (if J_T(solid.pause) then solid.pause else nil)
local T = J.zeros((count * 9))
if (pause and pause ~= 0 and pause ~= "") then pause(0)
end
local F = J.zeros((count * 3))
local some = (if (ready and ready ~= 0 and ready ~= "") then 0 else count)
local cx = J.zeros(some)
local cy = J.zeros(some)
local cz = J.zeros(some)
local lo = J.zeros((some * 3))
local hi = J.zeros((some * 3))
local used = 0
local order = (if (ready and ready ~= 0 and ready ~= "") then ready.order else J.zeros(count))
for i = 0, J_under(count) do if ((pause and pause ~= 0 and pause ~= "") and (math.fmod(i, 1000) == 0)) then pause((i / count))
end
local f = (i * 3)
local k = (i * 9)
local a = (index[f] * 3)
local b = (index[(f + 1)] * 3)
local c = (index[(f + 2)] * 3)
local px = pos[a]
local py = pos[(a + 1)]
local pz = pos[(a + 2)]
local qx = pos[b]
local qy = pos[(b + 1)]
local qz = pos[(b + 2)]
local rx = pos[c]
local ry = pos[(c + 1)]
local rz = pos[(c + 2)]
local ux = (qx - px)
local uy = (qy - py)
local uz = (qz - pz)
local vx = (rx - px)
local vy = (ry - py)
local vz = (rz - pz)
T[k] = px
T[(k + 1)] = py
T[(k + 2)] = pz
T[(k + 3)] = ux
T[(k + 4)] = uy
T[(k + 5)] = uz
T[(k + 6)] = vx
T[(k + 7)] = vy
T[(k + 8)] = vz
local x = ((uy * vz) - (uz * vy))
local y = ((uz * vx) - (ux * vz))
local z = ((ux * vy) - (uy * vx))
local l = J_hypot3(x, y, z)
if not (l > 1e-10) then continue
end
x = (x / l)
y = (y / l)
z = (z / l)
if ((nor and nor ~= 0 and nor ~= "") and ((((x * ((nor[a] + nor[b]) + nor[c])) + (y * ((nor[(a + 1)] + nor[(b + 1)]) + nor[(c + 1)]))) + (z * ((nor[(a + 2)] + nor[(b + 2)]) + nor[(c + 2)]))) < 0)) then x = -x
y = -y
z = -z
end
F[f] = x
F[(f + 1)] = y
F[(f + 2)] = z
if not (ready and ready ~= 0 and ready ~= "") then lo[f] = math.min(px, qx, rx)
lo[(f + 1)] = math.min(py, qy, ry)
lo[(f + 2)] = math.min(pz, qz, rz)
hi[f] = math.max(px, qx, rx)
hi[(f + 1)] = math.max(py, qy, ry)
hi[(f + 2)] = math.max(pz, qz, rz)
cx[i] = ((lo[f] + hi[f]) / 2)
cy[i] = ((lo[(f + 1)] + hi[(f + 1)]) / 2)
cz[i] = ((lo[(f + 2)] + hi[(f + 2)]) / 2)
order[used] = i
end
used = used + 1
end
local maxNodes = (if (ready and ready ~= 0 and ready ~= "") then 1 else math.max(1, (used * 2)))
local box = (if (ready and ready ~= 0 and ready ~= "") then ready.box else J.zeros((maxNodes * 6)))
local first = (if (ready and ready ~= 0 and ready ~= "") then ready.first else J.zeros(maxNodes))
local many = (if (ready and ready ~= 0 and ready ~= "") then ready.many else J.zeros(maxNodes))
local nodes = 1
local mid = {[0] = cx, cy, cz}
local binLo = J.zeros((BINS * 3))
local binHi = J.zeros((BINS * 3))
local binN = J.zeros(BINS)
local rightA = J.zeros(BINS)
local function area(a, b, c) return (if (a < 0) then 0 else (((a * b) + (b * c)) + (c * a))) end
local todo = (if (ready and ready ~= 0 and ready ~= "") then {} else {[0] = {[0] = 0, 0, used}})
local function fit(n, s, e) local order = order
local lo = lo
local hi = hi
local box = box
local a = math.huge
local b = math.huge
local c = math.huge
local x = -math.huge
local y = -math.huge
local z = -math.huge
for i = s, J_under(e) do local t = (order[i] * 3)
a = math.min(a, lo[t])
b = math.min(b, lo[(t + 1)])
c = math.min(c, lo[(t + 2)])
x = math.max(x, hi[t])
y = math.max(y, hi[(t + 1)])
z = math.max(z, hi[(t + 2)])
end
local k = (n * 6)
local g = 0.0001
box[k] = (a - g)
box[(k + 1)] = (b - g)
box[(k + 2)] = (c - g)
box[(k + 3)] = (x + g)
box[(k + 4)] = (y + g)
box[(k + 5)] = (z + g) end
while J_T(J_len(todo)) do local _t2 = J.m_pop(todo)
local n, s, e = _t2[0], _t2[1], _t2[2]
fit(n, s, e)
if ((e - s) <= LEAF) then first[n] = s
many[n] = (e - s)
continue
end
local best = math.huge
local axis = -1
local cut = 0
for ax = 0, 2 do local m = mid[ax]
local a = math.huge
local b = -math.huge
for i = s, J_under(e) do local v = m[order[i]]
if (v < a) then a = v
end
if (v > b) then b = v
end
end
if ((b - a) < 0.00001) then continue
end
local k = (BINS / (b - a))
J.m_fill(binN, 0)
J.m_fill(binLo, math.huge)
J.m_fill(binHi, -math.huge)
for i = s, J_under(e) do local t = order[i]
local q = math.min((BINS - 1), J.int(((m[t] - a) * k)))
binN[q] = binN[q] + 1
for j = 0, 2 do if (lo[((t * 3) + j)] < binLo[((q * 3) + j)]) then binLo[((q * 3) + j)] = lo[((t * 3) + j)]
end
if (hi[((t * 3) + j)] > binHi[((q * 3) + j)]) then binHi[((q * 3) + j)] = hi[((t * 3) + j)]
end
end
end
local l = {[0] = math.huge, math.huge, math.huge}
local h = {[0] = -math.huge, -math.huge, -math.huge}
local c = 0
for q = (BINS - 1), J.over(0), -1 do c = (c + binN[q])
for j = 0, 2 do l[j] = math.min(l[j], binLo[((q * 3) + j)])
h[j] = math.max(h[j], binHi[((q * 3) + j)])
end
rightA[q] = (c * area((h[0] - l[0]), (h[1] - l[1]), (h[2] - l[2])))
end
J.m_fill(l, math.huge)
J.m_fill(h, -math.huge)
c = 0
for q = 0, J_under((BINS - 1)) do c = (c + binN[q])
for j = 0, 2 do l[j] = math.min(l[j], binLo[((q * 3) + j)])
h[j] = math.max(h[j], binHi[((q * 3) + j)])
end
local cost = ((c * area((h[0] - l[0]), (h[1] - l[1]), (h[2] - l[2]))) + rightA[(q + 1)])
if (((c > 0) and (c < (e - s))) and (cost < best)) then best = cost
axis = ax
cut = (a + ((q + 1) / k))
end
end
end
local i = s
local j = (e - 1)
if (axis >= 0) then local m = mid[axis]
while (i <= j) do if (m[order[i]] < cut) then i = i + 1
else local t = order[i]
order[i] = order[j]
order[j] = t
j = j - 1
end
end
end
if ((i <= s) or (i >= e)) then i = J.sar((s + e), 1)
end
local c = nodes
nodes = (nodes + 2)
first[n] = c
many[n] = 0
J.m_push(todo, {[0] = c, s, i}, {[0] = (c + 1), i, e})
end
local stack = J.zeros(128)
local hit = {t = 0, x = 0, y = 0, z = 0, nx = 0, ny = 1, nz = 0, fx = 0, fy = 1, fz = 0, tri = -1, mat = "concrete"}
local function corner() return {n = 0, boxes = {}, x0 = 1, x1 = 0, y0 = 1, y1 = 0, z0 = 1, z1 = 0} end
local spare = {}
local boxes = {}
if (pause and pause ~= 0 and pause ~= "") then pause(1)
end
local list = J.m_filter(J.m_map(edges, measure), function(e) return (if (e and e ~= 0 and e ~= "") then (J_len(e) > 0.05) else e) end)
local cells = J.Map()
local CELL = 2
for _, e in J_each(list) do do local i = 0
local _t3 = false
while true do
if _t3 then i = i + 1 end
_t3 = true
if not (i < e.n) then break end
do if ((pause and pause ~= 0 and pause ~= "") and (math.fmod(i, 32) == 0)) then pause(1)
end
local a = e.pts[i]
local b = e.pts[math.fmod((i + 1), J_len(e.pts))]
do local x = math.floor((math.min(a[0], b[0]) / CELL))
local _t4 = false
while true do
if _t4 then x = x + 1 end
_t4 = true
if not (x <= math.floor((math.max(a[0], b[0]) / CELL))) then break end
do do local z = math.floor((math.min(a[2], b[2]) / CELL))
local _t5 = false
while true do
if _t5 then z = z + 1 end
_t5 = true
if not (z <= math.floor((math.max(a[2], b[2]) / CELL))) then break end
do local k = ((x * 4096) + z)
if not J.m_has(cells, k) then J.m_set(cells, k, {})
end
J.m_push(J.m_get(cells, k), e, i) end
end end end
end end end
end end
end
if (pause and pause ~= 0 and pause ~= "") then pause(1)
end
local function smoothNormal(tri, u, v) local nor = nor
local h = hit
if not (nor and nor ~= 0 and nor ~= "") then h.nx = h.fx
h.ny = h.fy
h.nz = h.fz
return
end
local a = (index[(tri * 3)] * 3)
local b = (index[((tri * 3) + 1)] * 3)
local c = (index[((tri * 3) + 2)] * 3)
local w = ((1 - u) - v)
local x = (((nor[a] * w) + (nor[b] * u)) + (nor[c] * v))
local y = (((nor[(a + 1)] * w) + (nor[(b + 1)] * u)) + (nor[(c + 1)] * v))
local z = (((nor[(a + 2)] * w) + (nor[(b + 2)] * u)) + (nor[(c + 2)] * v))
local l = J_hypot3(x, y, z)
if ((l < 0.000001) or (((((x * h.fx) + (y * h.fy)) + (z * h.fz)) / l) < 0.6)) then h.nx = h.fx
h.ny = h.fy
h.nz = h.fz
return
end
h.nx = (x / l)
h.ny = (y / l)
h.nz = (z / l) end
local function cast(ox, oy, oz, dx, dy, dz, max) local many = many
local first = first
local order = order
local F = F
local T = T
local stack = stack
local box = box
if not (used and used ~= 0 and used ~= "") then return false
end
local ix = (1 / (if (dx and dx ~= 0 and dx ~= "") then dx else 1e-12))
local iy = (1 / (if (dy and dy ~= 0 and dy ~= "") then dy else 1e-12))
local iz = (1 / (if (dz and dz ~= 0 and dz ~= "") then dz else 1e-12))
local ax = (if (ix > 0) then 0 else 3)
local ay = (if (iy > 0) then 1 else 4)
local az = (if (iz > 0) then 2 else 5)
local bx = (3 - ax)
local by = (5 - ay)
local bz = (7 - az)
local top = 0
local n = 0
local bt = max
local bi = -1
local bu = 0
local bv = 0
do 
local _t6 = false
while true do
if _t6 then  end
_t6 = true
do if (many[n] > 0) then local from = first[n]
local till = (from + many[n])
for i = from, J_under(till) do local t = order[i]
local f = (t * 3)
if ((((dx * F[f]) + (dy * F[(f + 1)])) + (dz * F[(f + 2)])) >= -1e-7) then continue
end
local k = (t * 9)
local ux = T[(k + 3)]
local uy = T[(k + 4)]
local uz = T[(k + 5)]
local cxx = T[(k + 6)]
local cyy = T[(k + 7)]
local czz = T[(k + 8)]
local px = ((dy * czz) - (dz * cyy))
local py = ((dz * cxx) - (dx * czz))
local pz = ((dx * cyy) - (dy * cxx))
local det = (((ux * px) + (uy * py)) + (uz * pz))
if ((det < 1e-14) and (det > -1e-14)) then continue
end
local q = (1 / det)
local sx = (ox - T[k])
local sy = (oy - T[(k + 1)])
local sz = (oz - T[(k + 2)])
local u = ((((sx * px) + (sy * py)) + (sz * pz)) * q)
if ((u < -0.00001) or (u > 1.00001)) then continue
end
local qx = ((sy * uz) - (sz * uy))
local qy = ((sz * ux) - (sx * uz))
local qz = ((sx * uy) - (sy * ux))
local v = ((((dx * qx) + (dy * qy)) + (dz * qz)) * q)
if ((v < -0.00001) or ((u + v) > 1.00001)) then continue
end
local d = ((((cxx * qx) + (cyy * qy)) + (czz * qz)) * q)
if ((d >= 0) and (d < bt)) then bt = d
bi = t
bu = u
bv = v
end
end
if (top == 0) then break
end
top = top - 1
n = stack[top]
continue
end
local a = first[n]
local b = (a + 1)
local k = (a * 6)
local q = (k + 6)
local ta = math.huge
local tb = math.huge
do local s = ((box[(k + ax)] - ox) * ix)
local e = ((box[(k + bx)] - ox) * ix)
if (s < 0) then s = 0
end
if (e > bt) then e = bt
end
if (s <= e) then local y0 = ((box[(k + ay)] - oy) * iy)
local y1 = ((box[(k + by)] - oy) * iy)
if (y0 > s) then s = y0
end
if (y1 < e) then e = y1
end
if (s <= e) then local z0 = ((box[(k + az)] - oz) * iz)
local z1 = ((box[(k + bz)] - oz) * iz)
if (z0 > s) then s = z0
end
if (z1 < e) then e = z1
end
if (s <= e) then ta = s
end
end
end end
do local s = ((box[(q + ax)] - ox) * ix)
local e = ((box[(q + bx)] - ox) * ix)
if (s < 0) then s = 0
end
if (e > bt) then e = bt
end
if (s <= e) then local y0 = ((box[(q + ay)] - oy) * iy)
local y1 = ((box[(q + by)] - oy) * iy)
if (y0 > s) then s = y0
end
if (y1 < e) then e = y1
end
if (s <= e) then local z0 = ((box[(q + az)] - oz) * iz)
local z1 = ((box[(q + bz)] - oz) * iz)
if (z0 > s) then s = z0
end
if (z1 < e) then e = z1
end
if (s <= e) then tb = s
end
end
end end
if ((ta == math.huge) and (tb == math.huge)) then if (top == 0) then break
end
top = top - 1
n = stack[top]
elseif (ta <= tb) then if (tb ~= math.huge) then stack[top] = b
top = top + 1
end
n = a
else if (ta ~= math.huge) then stack[top] = a
top = top + 1
end
n = b
end end
end end
if (bi < 0) then return false
end
local f = (bi * 3)
local h = hit
h.t = bt
h.tri = bi
h.mat = (if J_T(mats[matOf[bi]]) then mats[matOf[bi]] else "concrete")
h.x = (ox + (dx * bt))
h.y = (oy + (dy * bt))
h.z = (oz + (dz * bt))
h.fx = F[f]
h.fy = F[(f + 1)]
h.fz = F[(f + 2)]
smoothNormal(bi, bu, bv)
return true end
local function ray(o, d, max) if max == nil then max = 1000 end
if not J_T(cast(o[0], o[1], o[2], d[0], d[1], d[2], max)) then return nil
end
local h = hit
return {t = h.t, p = {[0] = h.x, h.y, h.z}, n = {[0] = h.nx, h.ny, h.nz}, face = {[0] = h.fx, h.fy, h.fz}, mat = h.mat} end
local function boxesNear(x, y, z, r, out) local box = box
local many = many
local first = first
local stack = stack
local x0 = (x - r)
local x1 = (x + r)
local y0 = (y - r)
local y1 = (y + r)
local z0 = (z - r)
local z1 = (z + r)
if ((((((x1 < box[0]) or (x0 > box[3])) or (y1 < box[1])) or (y0 > box[4])) or (z1 < box[2])) or (z0 > box[5])) then return 0
end
local n = 0
local top = 0
local c = 0
do 
local _t7 = false
while true do
if _t7 then  end
_t7 = true
do if (many[n] > 0) then out[c] = n
c = c + 1
else local a = first[n]
local b = (a + 1)
local k = (a * 6)
local q = (k + 6)
local inA = (not ((((((x1 < box[k]) or (x0 > box[(k + 3)])) or (y1 < box[(k + 1)])) or (y0 > box[(k + 4)])) or (z1 < box[(k + 2)])) or (z0 > box[(k + 5)])))
if not ((((((x1 < box[q]) or (x0 > box[(q + 3)])) or (y1 < box[(q + 1)])) or (y0 > box[(q + 4)])) or (z1 < box[(q + 2)])) or (z0 > box[(q + 5)])) then if inA then stack[top] = a
top = top + 1
end
n = b
continue
end
if inA then n = a
continue
end
end
if (top == 0) then return c
end
top = top - 1
n = stack[top] end
end end end
local function closest(t, x, y, z) local T = T
local k = (t * 9)
local ax = T[k]
local ay = T[(k + 1)]
local az = T[(k + 2)]
local ux = T[(k + 3)]
local uy = T[(k + 4)]
local uz = T[(k + 5)]
local vx = T[(k + 6)]
local vy = T[(k + 7)]
local vz = T[(k + 8)]
local px = (x - ax)
local py = (y - ay)
local pz = (z - az)
local d1 = (((ux * px) + (uy * py)) + (uz * pz))
local d2 = (((vx * px) + (vy * py)) + (vz * pz))
local s = 0
local w = 0
local inside = false
if ((d1 > 0) or (d2 > 0)) then local uu = (((ux * ux) + (uy * uy)) + (uz * uz))
local uv = (((ux * vx) + (uy * vy)) + (uz * vz))
local vv = (((vx * vx) + (vy * vy)) + (vz * vz))
local d3 = (d1 - uu)
local d4 = (d2 - uv)
local d5 = (d1 - uv)
local d6 = (d2 - vv)
if ((d3 >= 0) and (d4 <= d3)) then s = 1
elseif ((d6 >= 0) and (d5 <= d6)) then w = 1
else local vc = ((d1 * d4) - (d3 * d2))
local vb = ((d5 * d2) - (d1 * d6))
local va = ((d3 * d6) - (d5 * d4))
if (((vc <= 0) and (d1 >= 0)) and (d3 <= 0)) then s = (d1 / (d1 - d3))
elseif (((vb <= 0) and (d2 >= 0)) and (d6 <= 0)) then w = (d2 / (d2 - d6))
elseif (((va <= 0) and ((d4 - d3) >= 0)) and ((d5 - d6) >= 0)) then w = ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
s = (1 - w)
else local q = (1 / ((va + vb) + vc))
s = (vb * q)
w = (vc * q)
inside = true
end
end
end
return ((ax + (ux * s)) + (vx * w)), ((ay + (uy * s)) + (vy * w)), ((az + (uz * s)) + (vz * w)), inside end
local function sphere(c, r, hits, among) if hits == nil then hits = spare end
if among == nil then among = nil end
local box = box
local first = first
local many = many
local order = order
local T = T
local F = F
local mats = mats
local matOf = matOf
if not (used and used ~= 0 and used ~= "") then return 0
end
local x = c[0]
local y = c[1]
local z = c[2]
local x0 = (x - r)
local x1 = (x + r)
local y0 = (y - r)
local y1 = (y + r)
local z0 = (z - r)
local z1 = (z + r)
local known = (((((((among ~= nil) and (x0 >= among.x0)) and (x1 <= among.x1)) and (y0 >= among.y0)) and (y1 <= among.y1)) and (z0 >= among.z0)) and (z1 <= among.z1))
local from = (if known then among.boxes else boxes)
local m = (if known then among.n else boxesNear(x, y, z, r, boxes))
local count = 0
local under = 0
for b = 0, J_under(m) do local n = from[b]
if known then local k = (n * 6)
if ((((((x1 < box[k]) or (x0 > box[(k + 3)])) or (y1 < box[(k + 1)])) or (y0 > box[(k + 4)])) or (z1 < box[(k + 2)])) or (z0 > box[(k + 5)])) then continue
end
end
local s = first[n]
local e = (s + many[n])
for i = s, J_under(e) do local t = order[i]
local f = (t * 3)
local q = (t * 9)
local side = ((((x - T[q]) * F[f]) + ((y - T[(q + 1)]) * F[(f + 1)])) + ((z - T[(q + 2)]) * F[(f + 2)]))
if ((side > r) or (side < (-r * 0.6))) then continue
end
local px, py, pz, inside
do local k_i1 = (t * 9)
local ax_i1 = T[k_i1]
local ay_i1 = T[(k_i1 + 1)]
local az_i1 = T[(k_i1 + 2)]
local ux_i1 = T[(k_i1 + 3)]
local uy_i1 = T[(k_i1 + 4)]
local uz_i1 = T[(k_i1 + 5)]
local vx_i1 = T[(k_i1 + 6)]
local vy_i1 = T[(k_i1 + 7)]
local vz_i1 = T[(k_i1 + 8)]
local px_i1 = (x - ax_i1)
local py_i1 = (y - ay_i1)
local pz_i1 = (z - az_i1)
local d1_i1 = (((ux_i1 * px_i1) + (uy_i1 * py_i1)) + (uz_i1 * pz_i1))
local d2_i1 = (((vx_i1 * px_i1) + (vy_i1 * py_i1)) + (vz_i1 * pz_i1))
local s_i1 = 0
local w_i1 = 0
local inside_i1 = false
if ((d1_i1 > 0) or (d2_i1 > 0)) then local uu_i1 = (((ux_i1 * ux_i1) + (uy_i1 * uy_i1)) + (uz_i1 * uz_i1))
local uv_i1 = (((ux_i1 * vx_i1) + (uy_i1 * vy_i1)) + (uz_i1 * vz_i1))
local vv_i1 = (((vx_i1 * vx_i1) + (vy_i1 * vy_i1)) + (vz_i1 * vz_i1))
local d3_i1 = (d1_i1 - uu_i1)
local d4_i1 = (d2_i1 - uv_i1)
local d5_i1 = (d1_i1 - uv_i1)
local d6_i1 = (d2_i1 - vv_i1)
if ((d3_i1 >= 0) and (d4_i1 <= d3_i1)) then s_i1 = 1
elseif ((d6_i1 >= 0) and (d5_i1 <= d6_i1)) then w_i1 = 1
else local vc_i1 = ((d1_i1 * d4_i1) - (d3_i1 * d2_i1))
local vb_i1 = ((d5_i1 * d2_i1) - (d1_i1 * d6_i1))
local va_i1 = ((d3_i1 * d6_i1) - (d5_i1 * d4_i1))
if (((vc_i1 <= 0) and (d1_i1 >= 0)) and (d3_i1 <= 0)) then s_i1 = (d1_i1 / (d1_i1 - d3_i1))
elseif (((vb_i1 <= 0) and (d2_i1 >= 0)) and (d6_i1 <= 0)) then w_i1 = (d2_i1 / (d2_i1 - d6_i1))
elseif (((va_i1 <= 0) and ((d4_i1 - d3_i1) >= 0)) and ((d5_i1 - d6_i1) >= 0)) then w_i1 = ((d4_i1 - d3_i1) / ((d4_i1 - d3_i1) + (d5_i1 - d6_i1)))
s_i1 = (1 - w_i1)
else local q_i1 = (1 / ((va_i1 + vb_i1) + vc_i1))
s_i1 = (vb_i1 * q_i1)
w_i1 = (vc_i1 * q_i1)
inside_i1 = true
end
end
end
px, py, pz, inside = ((ax_i1 + (ux_i1 * s_i1)) + (vx_i1 * w_i1)), ((ay_i1 + (uy_i1 * s_i1)) + (vy_i1 * w_i1)), ((az_i1 + (uz_i1 * s_i1)) + (vz_i1 * w_i1)), inside_i1 end
local ex = (x - px)
local ey = (y - py)
local ez = (z - pz)
local depth = 0
local d = J_hypot3(ex, ey, ez)
if (side < 0) then if not (inside and inside ~= 0 and inside ~= "") then continue
end
ex = F[f]
ey = F[(f + 1)]
ez = F[(f + 2)]
depth = (r - side)
else if (d >= r) then continue
end
depth = (r - d)
if ((d > 0.000001) and not (inside and inside ~= 0 and inside ~= "")) then ex = (ex / d)
ey = (ey / d)
ez = (ez / d)
else ex = F[f]
ey = F[(f + 1)]
ez = F[(f + 2)]
end
end
local h = nil
local same = false
for j = 0, J_under(count) do h = hits[j]
local N = h.n
if ((((N[0] * ex) + (N[1] * ey)) + (N[2] * ez)) > 0.996) then same = true
break
end
end
if (same and same ~= 0 and same ~= "") then if (depth <= h.depth) then continue
end
if J_T(h.inside) then under = under - 1
end
else h = hits[count]
if not (h and h ~= 0 and h ~= "") then h = {n = {[0] = 0, 0, 0}, p = {[0] = 0, 0, 0}, depth = 0, mat = "concrete", inside = false}
hits[count] = h
end
count = count + 1
end
local N = h.n
local A = h.p
N[0] = ex
N[1] = ey
N[2] = ez
A[0] = px
A[1] = py
A[2] = pz
h.depth = depth
h.mat = (if J_T(mats[matOf[t]]) then mats[matOf[t]] else "concrete")
h.inside = inside
if (inside and inside ~= 0 and inside ~= "") then under = under + 1
end
end
end
if ((under > 0) and (under < count)) then do local i = 0
local _t8 = false
while true do
if _t8 then i = i + 1 end
_t8 = true
if not (i < count) then break end
do local a = hits[i]
if J_T(a.inside) then continue
end
do local j = 0
local _t9 = false
while true do
if _t9 then j = j + 1 end
_t9 = true
if not (j < count) then break end
do local b = hits[j]
if ((i == j) or not J_T(b.inside)) then continue
end
if (math.abs(((((a.p[0] - b.p[0]) * b.n[0]) + ((a.p[1] - b.p[1]) * b.n[1])) + ((a.p[2] - b.p[2]) * b.n[2]))) < 0.002) then count = count - 1
hits[i] = hits[count]
hits[count] = a
i = i - 1
break
end end
end end end
end end
end
return count end
local function surround(o, c, r) local first = first
local many = many
local order = order
local T = T
local F = F
if not (used and used ~= 0 and used ~= "") then return false
end
local x = c[0]
local y = c[1]
local z = c[2]
local boxes = o.boxes
local count = boxesNear(x, y, z, r, boxes)
o.n = count
o.x0 = (x - r)
o.x1 = (x + r)
o.y0 = (y - r)
o.y1 = (y + r)
o.z0 = (z - r)
o.z1 = (z + r)
for j = 0, J_under(count) do local n = boxes[j]
local s = first[n]
local e = (s + many[n])
for i = s, J_under(e) do local t = order[i]
local f = (t * 3)
local k = (t * 9)
local side = ((((x - T[k]) * F[f]) + ((y - T[(k + 1)]) * F[(f + 1)])) + ((z - T[(k + 2)]) * F[(f + 2)]))
if ((side > r) or (side < (-r * 0.6))) then continue
end
local px, py, pz, inside
do local k_i2 = (t * 9)
local ax_i2 = T[k_i2]
local ay_i2 = T[(k_i2 + 1)]
local az_i2 = T[(k_i2 + 2)]
local ux_i2 = T[(k_i2 + 3)]
local uy_i2 = T[(k_i2 + 4)]
local uz_i2 = T[(k_i2 + 5)]
local vx_i2 = T[(k_i2 + 6)]
local vy_i2 = T[(k_i2 + 7)]
local vz_i2 = T[(k_i2 + 8)]
local px_i2 = (x - ax_i2)
local py_i2 = (y - ay_i2)
local pz_i2 = (z - az_i2)
local d1_i2 = (((ux_i2 * px_i2) + (uy_i2 * py_i2)) + (uz_i2 * pz_i2))
local d2_i2 = (((vx_i2 * px_i2) + (vy_i2 * py_i2)) + (vz_i2 * pz_i2))
local s_i2 = 0
local w_i2 = 0
local inside_i2 = false
if ((d1_i2 > 0) or (d2_i2 > 0)) then local uu_i2 = (((ux_i2 * ux_i2) + (uy_i2 * uy_i2)) + (uz_i2 * uz_i2))
local uv_i2 = (((ux_i2 * vx_i2) + (uy_i2 * vy_i2)) + (uz_i2 * vz_i2))
local vv_i2 = (((vx_i2 * vx_i2) + (vy_i2 * vy_i2)) + (vz_i2 * vz_i2))
local d3_i2 = (d1_i2 - uu_i2)
local d4_i2 = (d2_i2 - uv_i2)
local d5_i2 = (d1_i2 - uv_i2)
local d6_i2 = (d2_i2 - vv_i2)
if ((d3_i2 >= 0) and (d4_i2 <= d3_i2)) then s_i2 = 1
elseif ((d6_i2 >= 0) and (d5_i2 <= d6_i2)) then w_i2 = 1
else local vc_i2 = ((d1_i2 * d4_i2) - (d3_i2 * d2_i2))
local vb_i2 = ((d5_i2 * d2_i2) - (d1_i2 * d6_i2))
local va_i2 = ((d3_i2 * d6_i2) - (d5_i2 * d4_i2))
if (((vc_i2 <= 0) and (d1_i2 >= 0)) and (d3_i2 <= 0)) then s_i2 = (d1_i2 / (d1_i2 - d3_i2))
elseif (((vb_i2 <= 0) and (d2_i2 >= 0)) and (d6_i2 <= 0)) then w_i2 = (d2_i2 / (d2_i2 - d6_i2))
elseif (((va_i2 <= 0) and ((d4_i2 - d3_i2) >= 0)) and ((d5_i2 - d6_i2) >= 0)) then w_i2 = ((d4_i2 - d3_i2) / ((d4_i2 - d3_i2) + (d5_i2 - d6_i2)))
s_i2 = (1 - w_i2)
else local q_i2 = (1 / ((va_i2 + vb_i2) + vc_i2))
s_i2 = (vb_i2 * q_i2)
w_i2 = (vc_i2 * q_i2)
inside_i2 = true
end
end
end
px, py, pz, inside = ((ax_i2 + (ux_i2 * s_i2)) + (vx_i2 * w_i2)), ((ay_i2 + (uy_i2 * s_i2)) + (vy_i2 * w_i2)), ((az_i2 + (uz_i2 * s_i2)) + (vz_i2 * w_i2)), inside_i2 end
if J_T((if (side < 0) then inside else (J_hypot3((x - px), (y - py), (z - pz)) < r))) then return true
end
end
end
return false end
local function edgesNear(p, r) local cells = cells
local found = {}
local x = p[0]
local y = p[1]
local z = p[2]
local x1 = math.floor(((x + r) / CELL))
local z0 = math.floor(((z - r) / CELL))
local z1 = math.floor(((z + r) / CELL))
for cx = math.floor(((x - r) / CELL)), x1 do for cz = z0, z1 do local c = J.m_get(cells, ((cx * 4096) + cz))
if not (c and c ~= 0 and c ~= "") then continue
end
for i = 0, J_len(c) - 1, 2 do local e = c[i]
local s = c[(i + 1)]
local a = e.pts[s]
local d = e.dir[s]
local l = (e.cum[(s + 1)] - e.cum[s])
local ax = a[0]
local ay = a[1]
local az = a[2]
local dx = d[0]
local dy = d[1]
local dz = d[2]
local t = ((((x - ax) * dx) + ((y - ay) * dy)) + ((z - az) * dz))
t = (if (t < 0) then 0 else (if (t > l) then l else t))
local qx = (ax + (dx * t))
local qy = (ay + (dy * t))
local qz = (az + (dz * t))
local w = J_hypot3((x - qx), (y - qy), (z - qz))
if (w > r) then continue
end
local at = 0
while ((at < J_len(found)) and (found[at].edge.id ~= e.id)) do at = at + 1
end
if ((at == J_len(found)) or (w < found[at].d)) then found[at] = {edge = e, u = (e.cum[s] + t), d = w, p = {[0] = qx, qy, qz}}
end
end
end
end
return (if (J_len(found) > 1) then J.m_sort(found, function(a, b) return (a.d - b.d) end) else found) end
return {ray = ray, cast = cast, hit = hit, sphere = sphere, corner = corner, surround = surround, edgesNear = edgesNear, edges = list, edgeAt = edgeAt, triangles = used, nodes = nodes, tree = function() return {order = J.m_slice(order, 0, used), box = J.m_slice(box, 0, (nodes * 6)), first = J.m_slice(first, 0, nodes), many = J.m_slice(many, 0, nodes)} end, bounds = (if (used and used ~= 0 and used ~= "") then {[0] = box[0], box[1], box[2], box[3], box[4], box[5]} else {[0] = 0, 0, 0, 0, 0, 0})} end
return {createWorld = createWorld, edgeAt = edgeAt}
