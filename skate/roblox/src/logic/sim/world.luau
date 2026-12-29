--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/world.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local createWorld, measure, edgeAt, LEAF, BINS
createWorld = function(solid, edges) if edges == nil then edges = {} end
local fit, cast, smoothNormal, ray, closest, sphere, put, edgesNear, nor, index, count, mats, matOf, T, F, lo, hi, used, order, box, first, many, area, stack, hit, cp, cpInside, spare, cells, CELL
fit = function(n, s, e) local a = math.huge
local b = math.huge
local c = math.huge
local x = -math.huge
local y = -math.huge
local z = -math.huge
for i = s, J.under(e) do local t = (order[i] * 3)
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
cast = function(ox, oy, oz, dx, dy, dz, max) local f
if not (used and used ~= 0 and used ~= "") then return false
end
local ix = (1 / (if (dx and dx ~= 0 and dx ~= "") then dx else 1e-12))
local iy = (1 / (if (dy and dy ~= 0 and dy ~= "") then dy else 1e-12))
local iz = (1 / (if (dz and dz ~= 0 and dz ~= "") then dz else 1e-12))
local top = 0
local n = 0
local bt = max
local bi = -1
local bu = 0
local bv = 0
do 
local _t1 = false
while true do
if _t1 then  end
_t1 = true
do if (many[n] > 0) then do local i = first[n]
local e = (i + many[n])
local _t2 = false
while true do
if _t2 then i = i + 1 end
_t2 = true
if not (i < e) then break end
do local t = order[i]
local f = (t * 3)
if ((((dx * F[f]) + (dy * F[(f + 1)])) + (dz * F[(f + 2)])) >= -1e-7) then continue
end
local k = (t * 9)
local ax = T[(k + 3)]
local ay = T[(k + 4)]
local az = T[(k + 5)]
local cxx = T[(k + 6)]
local cyy = T[(k + 7)]
local czz = T[(k + 8)]
local px = ((dy * czz) - (dz * cyy))
local py = ((dz * cxx) - (dx * czz))
local pz = ((dx * cyy) - (dy * cxx))
local det = (((ax * px) + (ay * py)) + (az * pz))
if ((det < 1e-14) and (det > -1e-14)) then continue
end
local q = (1 / det)
local sx = (ox - T[k])
local sy = (oy - T[(k + 1)])
local sz = (oz - T[(k + 2)])
local u = ((((sx * px) + (sy * py)) + (sz * pz)) * q)
if ((u < -0.00001) or (u > 1.00001)) then continue
end
local qx = ((sy * az) - (sz * ay))
local qy = ((sz * ax) - (sx * az))
local qz = ((sx * ay) - (sy * ax))
local v = ((((dx * qx) + (dy * qy)) + (dz * qz)) * q)
if ((v < -0.00001) or ((u + v) > 1.00001)) then continue
end
local d = ((((cxx * qx) + (cyy * qy)) + (czz * qz)) * q)
if ((d >= 0) and (d < bt)) then bt = d
bi = t
bu = u
bv = v
end end
end end
if not (top and top ~= 0 and top ~= "") then break
end
n = stack[(function() top = top - 1; return top end)()]
continue
end
local a = first[n]
local b = (a + 1)
local ka = (a * 6)
local ta
local tb
do local x1 = ((box[ka] - ox) * ix)
local x2 = ((box[(ka + 3)] - ox) * ix)
local y1 = ((box[(ka + 1)] - oy) * iy)
local y2 = ((box[(ka + 4)] - oy) * iy)
local z1 = ((box[(ka + 2)] - oz) * iz)
local z2 = ((box[(ka + 5)] - oz) * iz)
local s = math.max((if (x1 < x2) then x1 else x2), (if (y1 < y2) then y1 else y2), (if (z1 < z2) then z1 else z2), 0)
local e = math.min((if (x1 < x2) then x2 else x1), (if (y1 < y2) then y2 else y1), (if (z1 < z2) then z2 else z1), bt)
ta = (if (s <= e) then s else math.huge) end
ka = (ka + 6)
do local x1 = ((box[ka] - ox) * ix)
local x2 = ((box[(ka + 3)] - ox) * ix)
local y1 = ((box[(ka + 1)] - oy) * iy)
local y2 = ((box[(ka + 4)] - oy) * iy)
local z1 = ((box[(ka + 2)] - oz) * iz)
local z2 = ((box[(ka + 5)] - oz) * iz)
local s = math.max((if (x1 < x2) then x1 else x2), (if (y1 < y2) then y1 else y2), (if (z1 < z2) then z1 else z2), 0)
local e = math.min((if (x1 < x2) then x2 else x1), (if (y1 < y2) then y2 else y1), (if (z1 < z2) then z2 else z1), bt)
tb = (if (s <= e) then s else math.huge) end
if ((ta == math.huge) and (tb == math.huge)) then if not (top and top ~= 0 and top ~= "") then break
end
n = stack[(function() top = top - 1; return top end)()]
elseif (ta <= tb) then if (tb ~= math.huge) then stack[(function() local _t3 = top; top = _t3 + 1; return _t3 end)()] = b
end
n = a
else if (ta ~= math.huge) then stack[(function() local _t4 = top; top = _t4 + 1; return _t4 end)()] = a
end
n = b
end end
end end
if (bi < 0) then return false
end
f = (bi * 3)
local h = hit
h.t = bt
h.tri = bi
h.mat = (if J.T(mats[matOf[bi]]) then mats[matOf[bi]] else "concrete")
h.x = (ox + (dx * bt))
h.y = (oy + (dy * bt))
h.z = (oz + (dz * bt))
h.fx = F[f]
h.fy = F[(f + 1)]
h.fz = F[(f + 2)]
smoothNormal(bi, bu, bv)
return true end
smoothNormal = function(tri, u, v) local h = hit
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
local l = J.hypot(x, y, z)
if ((l < 0.000001) or (((((x * h.fx) + (y * h.fy)) + (z * h.fz)) / l) < 0.6)) then h.nx = h.fx
h.ny = h.fy
h.nz = h.fz
return
end
h.nx = (x / l)
h.ny = (y / l)
h.nz = (z / l) end
ray = function(o, d, max) if max == nil then max = 1000 end
if not J.T(cast(o[0], o[1], o[2], d[0], d[1], d[2], max)) then return nil
end
local h = hit
return {t = h.t, p = {[0] = h.x, h.y, h.z}, n = {[0] = h.nx, h.ny, h.nz}, face = {[0] = h.fx, h.fy, h.fz}, mat = h.mat} end
closest = function(k, x, y, z) local ax = T[k]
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
cpInside = false
local s
local t
if ((d1 <= 0) and (d2 <= 0)) then s = 0
t = 0
else local uu = (((ux * ux) + (uy * uy)) + (uz * uz))
local uv = (((ux * vx) + (uy * vy)) + (uz * vz))
local vv = (((vx * vx) + (vy * vy)) + (vz * vz))
local d3 = (d1 - uu)
local d4 = (d2 - uv)
local d5 = (d1 - uv)
local d6 = (d2 - vv)
if ((d3 >= 0) and (d4 <= d3)) then s = 1
t = 0
elseif ((d6 >= 0) and (d5 <= d6)) then s = 0
t = 1
else local vc = ((d1 * d4) - (d3 * d2))
local vb = ((d5 * d2) - (d1 * d6))
local va = ((d3 * d6) - (d5 * d4))
if (((vc <= 0) and (d1 >= 0)) and (d3 <= 0)) then s = (d1 / (d1 - d3))
t = 0
elseif (((vb <= 0) and (d2 >= 0)) and (d6 <= 0)) then s = 0
t = (d2 / (d2 - d6))
elseif (((va <= 0) and ((d4 - d3) >= 0)) and ((d5 - d6) >= 0)) then t = ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
s = (1 - t)
else local q = (1 / ((va + vb) + vc))
s = (vb * q)
t = (vc * q)
cpInside = true
end
end
end
cp[0] = ((ax + (ux * s)) + (vx * t))
cp[1] = ((ay + (uy * s)) + (vy * t))
cp[2] = ((az + (uz * s)) + (vz * t)) end
sphere = function(c, r, hits) if hits == nil then hits = spare end
if not (used and used ~= 0 and used ~= "") then return 0
end
local count = 0
local top = 0
local n = 0
local x = c[0]
local y = c[1]
local z = c[2]
stack[(function() local _t5 = top; top = _t5 + 1; return _t5 end)()] = 0
while (top and top ~= 0 and top ~= "") do n = stack[(function() top = top - 1; return top end)()]
local k = (n * 6)
if (((((((x + r) < box[k]) or ((x - r) > box[(k + 3)])) or ((y + r) < box[(k + 1)])) or ((y - r) > box[(k + 4)])) or ((z + r) < box[(k + 2)])) or ((z - r) > box[(k + 5)])) then continue
end
if not J.T(many[n]) then stack[(function() local _t6 = top; top = _t6 + 1; return _t6 end)()] = first[n]
stack[(function() local _t7 = top; top = _t7 + 1; return _t7 end)()] = (first[n] + 1)
continue
end
do local i = first[n]
local e = (i + many[n])
local _t8 = false
while true do
if _t8 then i = i + 1 end
_t8 = true
if not (i < e) then break end
do local t = order[i]
local f = (t * 3)
local side = ((((x - T[(t * 9)]) * F[f]) + ((y - T[((t * 9) + 1)]) * F[(f + 1)])) + ((z - T[((t * 9) + 2)]) * F[(f + 2)]))
if ((side > r) or (side < (-r * 0.6))) then continue
end
closest((t * 9), x, y, z)
local ex = (x - cp[0])
local ey = (y - cp[1])
local ez = (z - cp[2])
local d = J.hypot(ex, ey, ez)
local depth
if (side < 0) then if not (cpInside and cpInside ~= 0 and cpInside ~= "") then continue
end
ex = F[f]
ey = F[(f + 1)]
ez = F[(f + 2)]
depth = (r - side)
else if (d >= r) then continue
end
depth = (r - d)
if ((d > 0.000001) and not (cpInside and cpInside ~= 0 and cpInside ~= "")) then ex = (ex / d)
ey = (ey / d)
ez = (ez / d)
else ex = F[f]
ey = F[(f + 1)]
ez = F[(f + 2)]
end
end
local same = false
for j = 0, J.under(count) do local h = hits[j]
if ((((h.n[0] * ex) + (h.n[1] * ey)) + (h.n[2] * ez)) > 0.996) then same = true
if (depth > h.depth) then put(h, ex, ey, ez, depth, t)
end
break
end
end
if (same and same ~= 0 and same ~= "") then continue
end
if not J.T(hits[count]) then hits[count] = {n = {[0] = 0, 0, 0}, p = {[0] = 0, 0, 0}, depth = 0, mat = "concrete", inside = false}
end
put(hits[(function() local _t9 = count; count = _t9 + 1; return _t9 end)()], ex, ey, ez, depth, t) end
end end
end
do local i = 0
local _t10 = false
while true do
if _t10 then i = i + 1 end
_t10 = true
if not (i < count) then break end
do local a = hits[i]
if J.T(a.inside) then continue
end
for j = 0, J.under(count) do local b = hits[j]
if ((i == j) or not J.T(b.inside)) then continue
end
if (math.abs(((((a.p[0] - b.p[0]) * b.n[0]) + ((a.p[1] - b.p[1]) * b.n[1])) + ((a.p[2] - b.p[2]) * b.n[2]))) < 0.002) then hits[(function() local _t11 = i; i = _t11 - 1; return _t11 end)()] = hits[(function() count = count - 1; return count end)()]
hits[count] = a
break
end
end end
end end
return count end
put = function(h, x, y, z, depth, t) h.n[0] = x
h.n[1] = y
h.n[2] = z
h.p[0] = cp[0]
h.p[1] = cp[1]
h.p[2] = cp[2]
h.depth = depth
h.mat = (if J.T(mats[matOf[t]]) then mats[matOf[t]] else "concrete")
h.inside = cpInside end
edgesNear = function(p, r) local best = J.Map()
for x = math.floor(((p[0] - r) / CELL)), math.floor(((p[0] + r) / CELL)) do for z = math.floor(((p[2] - r) / CELL)), math.floor(((p[2] + r) / CELL)) do local c = J.m_get(cells, ((x * 4096) + z))
if not (c and c ~= 0 and c ~= "") then continue
end
for i = 0, J.under(J.len(c)), 2 do local e = c[i]
local s = c[(i + 1)]
local a = e.pts[s]
local d = e.dir[s]
local l = (e.cum[(s + 1)] - e.cum[s])
local t = ((((p[0] - a[0]) * d[0]) + ((p[1] - a[1]) * d[1])) + ((p[2] - a[2]) * d[2]))
t = (if (t < 0) then 0 else (if (t > l) then l else t))
local q = {[0] = (a[0] + (d[0] * t)), (a[1] + (d[1] * t)), (a[2] + (d[2] * t))}
local w = J.hypot((p[0] - q[0]), (p[1] - q[1]), (p[2] - q[2]))
if (w > r) then continue
end
local b = J.m_get(best, e.id)
if (not (b and b ~= 0 and b ~= "") or (w < b.d)) then J.m_set(best, e.id, {edge = e, u = (e.cum[s] + t), d = w, p = q})
end
end
end
end
return J.m_sort(J.join(J.list(J.m_values(best))), function(a, b) return (a.d - b.d) end) end
local pos = solid.pos
nor = solid.nor
index = solid.index
count = J.int((J.len(index) / 3))
mats = (if J.T(solid.mats) then solid.mats else {[0] = "concrete"})
matOf = (if J.T(solid.mat) then solid.mat else J.zeros(count))
T = J.zeros((count * 9))
F = J.zeros((count * 3))
local cx = J.zeros(count)
local cy = J.zeros(count)
local cz = J.zeros(count)
lo = J.zeros((count * 3))
hi = J.zeros((count * 3))
used = 0
order = J.zeros(count)
local ready = (if J.T(solid.tree) then solid.tree else nil)
local pause = (if J.T(solid.pause) then solid.pause else nil)
for i = 0, J.under(count) do if ((pause and pause ~= 0 and pause ~= "") and (math.fmod(i, 1500) == 0)) then pause((i / count))
end
local a = (index[(i * 3)] * 3)
local b = (index[((i * 3) + 1)] * 3)
local c = (index[((i * 3) + 2)] * 3)
local k = (i * 9)
for j = 0, 2 do local p = pos[(a + j)]
local q = pos[(b + j)]
local r = pos[(c + j)]
T[(k + j)] = p
T[((k + 3) + j)] = (q - p)
T[((k + 6) + j)] = (r - p)
lo[((i * 3) + j)] = math.min(p, q, r)
hi[((i * 3) + j)] = math.max(p, q, r)
end
local x = ((T[(k + 4)] * T[(k + 8)]) - (T[(k + 5)] * T[(k + 7)]))
local y = ((T[(k + 5)] * T[(k + 6)]) - (T[(k + 3)] * T[(k + 8)]))
local z = ((T[(k + 3)] * T[(k + 7)]) - (T[(k + 4)] * T[(k + 6)]))
local l = J.hypot(x, y, z)
if not (l > 1e-10) then continue
end
x = (x / l)
y = (y / l)
z = (z / l)
if ((nor and nor ~= 0 and nor ~= "") and ((((x * ((nor[a] + nor[b]) + nor[c])) + (y * ((nor[(a + 1)] + nor[(b + 1)]) + nor[(c + 1)]))) + (z * ((nor[(a + 2)] + nor[(b + 2)]) + nor[(c + 2)]))) < 0)) then x = -x
y = -y
z = -z
end
F[(i * 3)] = x
F[((i * 3) + 1)] = y
F[((i * 3) + 2)] = z
cx[i] = ((lo[(i * 3)] + hi[(i * 3)]) / 2)
cy[i] = ((lo[((i * 3) + 1)] + hi[((i * 3) + 1)]) / 2)
cz[i] = ((lo[((i * 3) + 2)] + hi[((i * 3) + 2)]) / 2)
order[(function() local _t12 = used; used = _t12 + 1; return _t12 end)()] = i
end
local maxNodes = (if (ready and ready ~= 0 and ready ~= "") then 1 else math.max(1, (used * 2)))
box = (if (ready and ready ~= 0 and ready ~= "") then ready.box else J.zeros((maxNodes * 6)))
first = (if (ready and ready ~= 0 and ready ~= "") then ready.first else J.zeros(maxNodes))
many = (if (ready and ready ~= 0 and ready ~= "") then ready.many else J.zeros(maxNodes))
if (ready and ready ~= 0 and ready ~= "") then order = ready.order
end
local nodes = 1
local mid = {[0] = cx, cy, cz}
local binLo = J.zeros((BINS * 3))
local binHi = J.zeros((BINS * 3))
local binN = J.zeros(BINS)
local rightA = J.zeros(BINS)
area = function(a, b, c) return (if (a < 0) then 0 else (((a * b) + (b * c)) + (c * a))) end
local todo = (if (ready and ready ~= 0 and ready ~= "") then {} else {[0] = {[0] = 0, 0, used}})
while J.T(J.len(todo)) do local i, j, c
local _t13 = J.m_pop(todo)
local n, s, e = _t13[0], _t13[1], _t13[2]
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
for i = s, J.under(e) do local v = m[order[i]]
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
for i = s, J.under(e) do local t = order[i]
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
for q = 0, J.under((BINS - 1)) do c = (c + binN[q])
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
i = s
j = (e - 1)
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
c = nodes
nodes = (nodes + 2)
first[n] = c
many[n] = 0
J.m_push(todo, {[0] = c, s, i}, {[0] = (c + 1), i, e})
end
stack = J.zeros(128)
hit = {t = 0, x = 0, y = 0, z = 0, nx = 0, ny = 1, nz = 0, fx = 0, fy = 1, fz = 0, tri = -1, mat = "concrete"}
cp = {[0] = 0, 0, 0}
cpInside = false
spare = {}
local list = J.m_filter(J.m_map(edges, measure), function(e) return (if (e and e ~= 0 and e ~= "") then (J.len(e) > 0.05) else e) end)
cells = J.Map()
CELL = 2
for _, e in J.each(list) do do local i = 0
local _t14 = false
while true do
if _t14 then i = i + 1 end
_t14 = true
if not (i < e.n) then break end
do local a = e.pts[i]
local b = e.pts[math.fmod((i + 1), J.len(e.pts))]
do local x = math.floor((math.min(a[0], b[0]) / CELL))
local _t15 = false
while true do
if _t15 then x = x + 1 end
_t15 = true
if not (x <= math.floor((math.max(a[0], b[0]) / CELL))) then break end
do do local z = math.floor((math.min(a[2], b[2]) / CELL))
local _t16 = false
while true do
if _t16 then z = z + 1 end
_t16 = true
if not (z <= math.floor((math.max(a[2], b[2]) / CELL))) then break end
do local k = ((x * 4096) + z)
if not J.m_has(cells, k) then J.m_set(cells, k, {})
end
J.m_push(J.m_get(cells, k), e, i) end
end end end
end end end
end end
end
return {ray = ray, cast = cast, hit = hit, sphere = sphere, edgesNear = edgesNear, edges = list, edgeAt = edgeAt, triangles = used, nodes = nodes, tree = function() return {order = J.m_slice(order, 0, used), box = J.m_slice(box, 0, (nodes * 6)), first = J.m_slice(first, 0, nodes), many = J.m_slice(many, 0, nodes)} end, bounds = (if (used and used ~= 0 and used ~= "") then {[0] = box[0], box[1], box[2], box[3], box[4], box[5]} else {[0] = 0, 0, 0, 0, 0, 0})} end
measure = function(e) if (not J.T(e.pts) or (J.len(e.pts) < 2)) then return nil
end
local pts = e.pts
local up = e.up
local out = e.out
local far = function(a, b) return (J.hypot((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) > 0.0001) end
local keep = J.m_map(pts, function(p, i) return ((i == 0) or far(p, pts[(i - 1)])) end)
if (J.T(e.closed) and not J.T(far(pts[0], pts[(J.len(pts) - 1)]))) then keep[(J.len(pts) - 1)] = false
end
if J.m_includes(keep, false) then pts = J.m_filter(pts, function(_, i) return keep[i] end)
up = (if (up and up ~= 0 and up ~= "") then J.m_filter(up, function(_, i) return keep[i] end) else up)
out = (if (out and out ~= 0 and out ~= "") then J.m_filter(out, function(_, i) return keep[i] end) else out)
end
local n = (if J.T(e.closed) then J.len(pts) else (J.len(pts) - 1))
local cum = {[0] = 0}
local dir = {}
if (n < 1) then return nil
end
do local i = 0
local _t17 = false
while true do
if _t17 then i = i + 1 end
_t17 = true
if not (i < n) then break end
do local a = pts[i]
local b = pts[math.fmod((i + 1), J.len(pts))]
local l = J.hypot((b[0] - a[0]), (b[1] - a[1]), (b[2] - a[2]))
J.m_push(cum, (cum[i] + l))
J.m_push(dir, {[0] = ((b[0] - a[0]) / l), ((b[1] - a[1]) / l), ((b[2] - a[2]) / l)}) end
end end
return J.assign(e, J.all({pts = pts, up = (if (up and up ~= 0 and up ~= "") then up else J.m_map(pts, function() return {[0] = 0, 1, 0} end)), out = (if (out and out ~= 0 and out ~= "") then out else J.m_map(pts, function() return {[0] = 0, 0, 0} end)), n = n, cum = cum, dir = dir, length = cum[n]}, {"pts", "up", "out", "n", "cum", "dir", "length"})) end
edgeAt = function(e, u, o) if o == nil then o = {p = {[0] = 0, 0, 0}, tan = {[0] = 0, 0, 1}, up = {[0] = 0, 1, 0}, out = {[0] = 0, 0, 0}} end
if J.T(e.closed) then u = math.fmod(u, J.len(e))
if (u < 0) then u = (u + J.len(e))
end
else u = (if (u < 0) then 0 else (if (u > J.len(e)) then J.len(e) else u))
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
local j = math.fmod((a + 1), J.len(e.pts))
local P = e.pts[a]
local Q = e.pts[j]
local x = e.dir[a][0]
local y = e.dir[a][1]
local z = e.dir[a][2]
local w = math.min(0.2, (l / 2))
local near = (if ((t * l) < w) then -1 else (if (((1 - t) * l) < w) then 1 else 0))
if (near and near ~= 0 and near ~= "") then local k = (a + near)
if J.T(e.closed) then k = math.fmod((k + e.n), e.n)
end
if ((k >= 0) and (k < e.n)) then local s = (0.5 * (1 - ((if (near < 0) then (t * l) else ((1 - t) * l)) / w)))
local d = e.dir[k]
x = (x + ((d[0] - x) * s))
y = (y + ((d[1] - y) * s))
z = (z + ((d[2] - z) * s))
end
end
local h = J.either(J.hypot(x, y, z), 1)
o.tan[0] = (x / h)
o.tan[1] = (y / h)
o.tan[2] = (z / h)
for i = 0, 2 do o.p[i] = (P[i] + ((Q[i] - P[i]) * t))
o.up[i] = (e.up[a][i] + ((e.up[j][i] - e.up[a][i]) * t))
o.out[i] = (e.out[a][i] + ((e.out[j][i] - e.out[a][i]) * t))
end
local ul = J.either(J.hypot(o.up[0], o.up[1], o.up[2]), 1)
local ol = J.either(J.hypot(o.out[0], o.out[1], o.out[2]), 1)
for i = 0, 2 do o.up[i] = (o.up[i] / ul)
o.out[i] = (o.out[i] / ol)
end
return o end
LEAF = 4
BINS = 12
return {createWorld = createWorld, edgeAt = edgeAt}
