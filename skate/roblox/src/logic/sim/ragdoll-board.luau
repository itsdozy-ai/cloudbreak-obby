--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll-board.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local _t2 = require(script.Parent.Parent.sim["ragdoll-solver"])
local createSolver = _t2.createSolver
local createLooseBoard, MID, KICK, spots, spot
createLooseBoard = function(_t3) local world = _t3.world
local _t4 = _t3.bus; if _t4 == nil then _t4 = nil end
local bus = _t4
local meets, S, on, c, r, d, n, LB
meets = function(R) local B = R.solver
local met = false
for s = 0, J.under(J.len(B.balls)) do local k
local b = B.balls[s]
local i = b.body
if (((math.abs((B.X[(i * 3)] - S.X[0])) > 0.9) or (math.abs((B.X[((i * 3) + 1)] - S.X[1])) > 0.9)) or (math.abs((B.X[((i * 3) + 2)] - S.X[2])) > 0.9)) then continue
end
B.axis(i, b.at, r)
for k = 0, 2 do c[k] = ((B.X[((i * 3) + k)] + r[k]) - S.X[k])
end
S.back(0, c, d)
local x = clamp(d[0], -0.097, 0.097)
local z = clamp(d[2], -0.4, 0.4)
local top = ((0.0985 - MID[1]) + (math.max(0, (math.abs(z) - 0.255)) * KICK))
local y = clamp(d[1], (top - 0.03), (top + 0.006))
n[0] = (d[0] - x)
n[1] = (d[1] - y)
n[2] = (d[2] - z)
local l = J.hypot(n[0], n[1], n[2])
if ((l >= b.r) or (l < 0.00001)) then continue
end
n[0] = (n[0] / l)
n[1] = (n[1] / l)
n[2] = (n[2] / l)
S.axis(0, n, n)
S.axis(0, {[0] = x, y, z}, d)
local rb = {[0] = (r[0] - (n[0] * b.r)), (r[1] - (n[1] * b.r)), (r[2] - (n[2] * b.r))}
local apart = (B.speedAt(i, rb, n) - S.speedAt(0, d, n))
local want = (math.min(1.2, ((b.r - l) * 12)) - apart)
if (want <= 0) then continue
end
k = (want / (B.giveAt(i, rb, n) + S.giveAt(0, d, n)))
B.knock(i, rb, n, k)
S.knock(0, d, n, -k)
met = true
end
return met end
S = createSolver({world = world, bodies = {[0] = {mass = 2.7, along = 0.013, across = 0.115, axis = {[0] = 0, 0, 1}, reach = 0.41}}, balls = spots, bounce = 0.34})
S.rolling = 0.028
local was = J.zeros(7)
local SLICES = 4
on = false
local wait = 0
local hitAt = -9
local hitV = 0
LB = J.getters({p = {[0] = 0, 0, 0}, q = {[0] = 0, 0, 0, 1}, v = {[0] = 0, 0, 0}, w = {[0] = 0, 0, 0}, settled = true, roll = 0, scrape = 0, t = 0, solver = S}, {lies = function() local u = quat.rot(LB.q, {[0] = 0, 1, 0})[1]
return (if (u > 0.6) then "wheels" else (if (u < -0.6) then "upside" else "side")) end})
local read = function() LB.q = {[0] = S.Q[0], S.Q[1], S.Q[2], S.Q[3]}
LB.p = v3.sub({[0] = S.X[0], S.X[1], S.X[2]}, quat.rot(LB.q, MID))
for k = 0, 2 do LB.v[k] = S.V[k]
LB.w[k] = S.W[k]
end end
LB.start = function(p, q, v, w) if v == nil then v = {[0] = 0, 0, 0} end
if w == nil then w = {[0] = 0, 0, 0} end
S.reset()
q = quat.norm(q)
J.m_set(S.Q, q)
J.m_set(S.X, J.m_add(v3, p, quat.rot(q, MID)))
J.m_set(S.V, v)
J.m_set(S.W, w)
LB.settled = false
LB.t = 0
LB.scrape = 0; LB.roll = LB.scrape
on = true
wait = 0
hitAt = -9
hitV = 0
J.m_fill(was, 1000000000)
read() end
LB.from = function(pose, prev, dt, vel) if vel == nil then vel = {[0] = 0, 0, 0} end
local a = pose.board
local v = vel
local w = {[0] = 0, 0, 0}
if ((prev and prev ~= 0 and prev ~= "") and (prev ~= pose)) then local b = prev.board
local mid = function(o) return J.m_add(v3, o.p, quat.rot(o.q, MID)) end
v = v3.mul(v3.sub(mid(a), mid(b)), (1 / dt))
w = v3.mul(quat.toVec(quat.mul(a.q, quat.inv(b.q))), (1 / dt))
local off = v3.sub(v, vel)
local l = v3.len(off)
local m = v3.len(w)
if (l > 5) then v = v3.mad(vel, off, (5 / l))
end
if (m > 30) then w = v3.mul(w, (30 / m))
end
end
LB.start(a.p, a.q, v, w) end
LB.step = function(dt, R) if R == nil then R = nil end
if not (on and on ~= 0 and on ~= "") then return
end
if J.T(LB.settled) then if (((R and R ~= 0 and R ~= "") and not J.T(R.settled)) and J.T(meets(R))) then LB.settled = false
wait = 0
else return
end
end
LB.t = (LB.t + dt)
S.clearHit()
local h = (dt / SLICES)
for k = 0, J.under(SLICES) do if ((R and R ~= 0 and R ~= "") and not J.T(R.settled)) then meets(R)
end
J.m_slice(S, h, 0.02, 0.15)
end
read()
local wheels = 0
for i = 0, 3 do if (S.press[i] > 0) then wheels = wheels + 1
end
end
local ahead = quat.rot(LB.q, {[0] = 0, 0, 1})
LB.roll = (if (wheels > 1) then math.abs(v3.dot(LB.v, ahead)) else 0)
LB.scrape = (if ((wheels > 1) and ((S.touching - wheels) < 1)) then (clamp((S.scrape / 5)) * 0.7) else (if J.T(S.touching) then clamp((S.scrape / 4)) else 0))
local H = S.hit
if ((((bus and bus ~= 0 and bus ~= "") and (H.ball >= 0)) and (H.v > 0.7)) and (((LB.t - hitAt) > 0.07) or (H.v > (hitV * 1.5)))) then hitAt = LB.t
hitV = H.v
bus.emit("boardHit", {v = H.v, pos = J.join(J.list(H.p)), mat = (if J.T(H.mat) then H.mat else "concrete"), part = (if (H.ball < 4) then "wheel" else (if (H.ball < 10) then "truck" else "deck"))})
end
wait = (wait + dt)
if (wait > 0.33) then wait = 0
local far = 0
for k = 0, 2 do far = math.max(far, math.abs((S.X[k] - was[k])))
end
local turn = 0
for k = 0, 3 do turn = math.max(turn, math.abs((S.Q[k] - was[(3 + k)])))
end
if (((far < 0.004) and (turn < 0.008)) and J.T(S.touching)) then LB.settled = true
LB.scrape = 0; LB.roll = LB.scrape
J.m_fill(S.V, 0)
J.m_fill(S.W, 0)
end
for k = 0, 2 do was[k] = S.X[k]
end
for k = 0, 3 do was[(3 + k)] = S.Q[k]
end
end
if (S.X[1] < -60) then LB.settled = true
end end
c = {[0] = 0, 0, 0}
r = {[0] = 0, 0, 0}
d = {[0] = 0, 0, 0}
n = {[0] = 0, 0, 0}
return LB end
MID = {[0] = 0, 0.074, 0}
local WHEEL = 0.7
local WOOD = 0.42
local METAL = 0.32
KICK = math.tan(((20 * math.pi) / 180))
spots = {}
spot = function(x, y, z, r, grip, axle) return J.m_push(spots, {body = 0, at = v3.sub({[0] = x, y, z}, MID), r = r, grip = grip, axle = axle}) end
for _, z in J.each({[0] = -0.18, 0.18}) do for _, x in J.each({[0] = -0.078, 0.078}) do spot(x, 0.027, z, 0.027, WHEEL, {[0] = 1, 0, 0})
end
end
for _, z in J.each({[0] = -0.18, 0.18}) do spot(0, 0.052, z, 0.022, METAL)
spot(-0.04, 0.045, z, 0.014, METAL)
spot(0.04, 0.045, z, 0.014, METAL)
end
for _, x in J.each({[0] = -0.097, 0.097}) do for _, z in J.each({[0] = -0.22, -0.11, 0, 0.11, 0.22}) do spot(x, 0.0975, z, 0.0078, WOOD)
end
end
for _, x in J.each({[0] = -0.055, 0, 0.055}) do for _, z in J.each({[0] = -0.09, 0, 0.09}) do spot(x, 0.089, z, 0.016, WOOD)
end
end
for _, e in J.each({[0] = -1, 1}) do for _, _t5 in J.each({[0] = {[0] = -0.09, 0.3}, {[0] = 0.09, 0.3}, {[0] = -0.075, 0.355}, {[0] = 0.075, 0.355}, {[0] = -0.032, 0.392}, {[0] = 0.032, 0.392}, {[0] = 0, 0.33}}) do local x, z = _t5[0], _t5[1]
spot(x, (0.0975 + ((z - 0.255) * KICK)), (z * e), 0.008, WOOD)
end
end
return {createLooseBoard = createLooseBoard}
