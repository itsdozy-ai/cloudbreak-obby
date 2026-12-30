--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll-board.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local _k1 = {[0] = (-0.18), 0.18}
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local _k2 = {[0] = (-0.078), 0.078}
local _k3 = {[0] = (-0.097), 0.097}
local _k4 = {[0] = (-0.22), (-0.11), 0, 0.11, 0.22}
local _k5 = {[0] = (-0.055), 0, 0.055}
local _k6 = {[0] = (-0.09), 0, 0.09}
local _k7 = {[0] = (-1), 1}
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local _k8 = {[0] = 0, 1, 0}
local function J_under(v) return math.ceil(v) - 1 end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function quat_toVecTo(o, q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then o[0], o[1], o[2] = 0, 0, 0; return o
end
local a = ((2 * math.atan2(s, q[3])) / s)
o[0], o[1], o[2] = (q[0] * a), (q[1] * a), (q[2] * a); return o end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local _k9 = {[0] = 0, 0, 1}
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.sim["ragdoll-solver"])
local createSolver = _t2.createSolver
local MID = {[0] = 0, 0.074, 0}
local WHEEL = 0.7
local WOOD = 0.42
local METAL = 0.32
local KICK = math.tan(((20 * math.pi) / 180))
local spots = {}
local function spot(x, y, z, r, grip, axle) return J.m_push(spots, {body = 0, at = v3_sub(J_set3(_s1, x, y, z), MID), r = r, grip = grip, axle = axle}) end
for _, z in J_next, _k1, -1 do for _, x in J_next, _k2, -1 do spot(x, 0.027, z, 0.027, WHEEL, {[0] = 1, 0, 0})
end
end
for _, z in J_next, _k1, -1 do spot(0, 0.052, z, 0.022, METAL)
spot(-0.04, 0.045, z, 0.014, METAL)
spot(0.04, 0.045, z, 0.014, METAL)
end
for _, x in J_next, _k3, -1 do for _, z in J_next, _k4, -1 do spot(x, 0.0975, z, 0.0078, WOOD)
end
end
for _, x in J_next, _k5, -1 do for _, z in J_next, _k6, -1 do spot(x, 0.089, z, 0.016, WOOD)
end
end
for _, e in J_next, _k7, -1 do for _, _t3 in J_next, {[0] = {[0] = -0.09, 0.3}, {[0] = 0.09, 0.3}, {[0] = -0.075, 0.355}, {[0] = 0.075, 0.355}, {[0] = -0.032, 0.392}, {[0] = 0.032, 0.392}, {[0] = 0, 0.33}}, -1 do local x, z = _t3[0], _t3[1]
spot(x, (0.0975 + ((z - 0.255) * KICK)), (z * e), 0.008, WOOD)
end
end
local function createLooseBoard(_t4) local world = _t4.world
local _t5 = _t4.bus; if _t5 == nil then _t5 = nil end
local bus = _t5
local S = createSolver({world = world, bodies = {[0] = {mass = 2.7, along = 0.013, across = 0.115, axis = {[0] = 0, 0, 1}, reach = 0.41}}, balls = spots, bounce = 0.34})
S.rolling = 0.028
local was = J.zeros(7)
local SLICES = 4
local on = false
local wait = 0
local hitAt = -9
local hitV = 0
local LB
LB = J.getters({p = {[0] = 0, 0, 0}, q = {[0] = 0, 0, 0, 1}, v = {[0] = 0, 0, 0}, w = {[0] = 0, 0, 0}, settled = true, roll = 0, scrape = 0, t = 0, solver = S}, {lies = function() local u = quat_rotTo(_s1, LB.q, _k8)[1]
return (if (u > 0.6) then "wheels" else (if (u < -0.6) then "upside" else "side")) end})
local function read() local LB = LB
local S = S
LB.q = {[0] = S.Q[0], S.Q[1], S.Q[2], S.Q[3]}
LB.p = v3_sub(J_set3(_s1, S.X[0], S.X[1], S.X[2]), quat_rotTo(_s2, LB.q, MID))
for k = 0, 2 do LB.v[k] = S.V[k]
LB.w[k] = S.W[k]
end end
LB.start = function(p, q, v, w) if v == nil then v = {[0] = 0, 0, 0} end
if w == nil then w = {[0] = 0, 0, 0} end
local S = S
local LB = LB
S.reset()
q = quat_norm(q)
J.m_set(S.Q, q)
J.m_set(S.X, v3_add(p, quat_rotTo(_s1, q, MID)))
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
local function mid(o) return v3_add(o.p, quat_rotTo(_s1, o.q, MID)) end
v = v3_mul(v3_subTo(_s1, mid(a), mid(b)), (1 / dt))
w = v3_mul(quat_toVecTo(_s1, quat_mulTo(_s2, a.q, quat_invTo(_s3, b.q))), (1 / dt))
local off = v3_sub(v, vel)
local l = v3_len(off)
local m = v3_len(w)
if (l > 5) then v = v3_mad(vel, off, (5 / l))
end
if (m > 30) then w = v3_mul(w, (30 / m))
end
end
LB.start(a.p, a.q, v, w) end
local close
local r
local c
local d
local n
local function meets(R) local S = S
local close = close
local r = r
local c = c
local d = d
local MID = MID
local KICK = KICK
local n = n
local B = R.solver
local X = B.X
local x0 = S.X[0]
local x1 = S.X[1]
local x2 = S.X[2]
local balls = B.balls
local met = false
local some = false
for i = 0, J_under(B.n) do local k = (i * 3)
local is = (not (((math.abs((X[k] - x0)) > 0.9) or (math.abs((X[(k + 1)] - x1)) > 0.9)) or (math.abs((X[(k + 2)] - x2)) > 0.9)))
close[i] = is
if is then some = true
end
end
if not (some and some ~= 0 and some ~= "") then return false
end
for s = 0, J_len(balls) - 1 do local b = balls[s]
local i = b.body
if (close[i] == false) then continue
end
local i3 = (i * 3)
B.axis(i, b.at, r)
c[0] = ((X[i3] + r[0]) - x0)
c[1] = ((X[(i3 + 1)] + r[1]) - x1)
c[2] = ((X[(i3 + 2)] + r[2]) - x2)
S.back(0, c, d)
local x = _clamp(d[0], -0.097, 0.097)
local z = _clamp(d[2], -0.4, 0.4)
local top = ((0.0985 - MID[1]) + (math.max(0, (math.abs(z) - 0.255)) * KICK))
local y = _clamp(d[1], (top - 0.03), (top + 0.006))
n[0] = (d[0] - x)
n[1] = (d[1] - y)
n[2] = (d[2] - z)
local l = J_hypot3(n[0], n[1], n[2])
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
local k = (want / (B.giveAt(i, rb, n) + S.giveAt(0, d, n)))
B.knock(i, rb, n, k)
S.knock(0, d, n, -k)
met = true
end
return met end
LB.step = function(dt, R) if R == nil then R = nil end
local LB = LB
local S = S
local was = was
if not (on and on ~= 0 and on ~= "") then return
end
if J_T(LB.settled) then if (((R and R ~= 0 and R ~= "") and not J_T(R.settled)) and J_T(meets(R))) then LB.settled = false
wait = 0
else return
end
end
LB.t = (LB.t + dt)
S.clearHit()
local h = (dt / SLICES)
for k = 0, J_under(SLICES) do if ((R and R ~= 0 and R ~= "") and not J_T(R.settled)) then meets(R)
end
J.m_slice(S, h, 0.02, 0.15)
end
read()
local wheels = 0
for i = 0, 3 do if (S.press[i] > 0) then wheels = wheels + 1
end
end
local ahead = quat_rot(LB.q, _k9)
LB.roll = (if (wheels > 1) then math.abs(v3_dot(LB.v, ahead)) else 0)
LB.scrape = (if ((wheels > 1) and ((S.touching - wheels) < 1)) then (_clamp((S.scrape / 5)) * 0.7) else (if J_T(S.touching) then _clamp((S.scrape / 4)) else 0))
local H = S.hit
if ((((bus and bus ~= 0 and bus ~= "") and (H.ball >= 0)) and (H.v > 0.7)) and (((LB.t - hitAt) > 0.07) or (H.v > (hitV * 1.5)))) then hitAt = LB.t
hitV = H.v
bus.emit("boardHit", {v = H.v, pos = J_copy(H.p), mat = (if J_T(H.mat) then H.mat else "concrete"), part = (if (H.ball < 4) then "wheel" else (if (H.ball < 10) then "truck" else "deck"))})
end
wait = (wait + dt)
if (wait > 0.33) then wait = 0
local far = 0
for k = 0, 2 do far = math.max(far, math.abs((S.X[k] - was[k])))
end
local turn = 0
for k = 0, 3 do turn = math.max(turn, math.abs((S.Q[k] - was[(3 + k)])))
end
if (((far < 0.004) and (turn < 0.008)) and J_T(S.touching)) then LB.settled = true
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
close = {}
return LB end
return {createLooseBoard = createLooseBoard}
