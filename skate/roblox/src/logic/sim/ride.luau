--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ride.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local _k1 = {[0] = 1, 0, 0}
local _k2 = {[0] = 0, 1, 0}
local function v3_cross(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function quat_normTo(o, q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
o[0], o[1], o[2], o[3] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l); return o end
local function J_set4(o, a, b, c, d) o[0], o[1], o[2], o[3] = a, b, c, d; return o end
local _quat_betweenTo1 = {[0] = 0, 0, 0, 0}
local function quat_betweenTo(o, a, b) local d = v3_dot(a, b)
if (d < -0.999999) then local n = v3_norm((if (math.abs(a[0]) < 0.9) then v3_crossTo(_quat_betweenTo1, a, _k1) else v3_crossTo(_quat_betweenTo1, a, _k2)))
o[0], o[1], o[2], o[3] = n[0], n[1], n[2], 0; return o
end
local c = v3_cross(a, b)
return quat_normTo(o, J_set4(_quat_betweenTo1, c[0], c[1], c[2], (1 + d))) end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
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
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function quat_toVecTo(o, q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then o[0], o[1], o[2] = 0, 0, 0; return o
end
local a = ((2 * math.atan2(s, q[3])) / s)
o[0], o[1], o[2] = (q[0] * a), (q[1] * a), (q[2] * a); return o end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_toVec(q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then return {[0] = 0, 0, 0}
end
local a = ((2 * math.atan2(s, q[3])) / s)
return {[0] = (q[0] * a), (q[1] * a), (q[2] * a)} end
local function J_under(v) return math.ceil(v) - 1 end
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function v3_normTo(o, a) local l = J_hypot3(a[0], a[1], a[2])
if (l > 1e-9) then o[0], o[1], o[2] = (a[0] / l), (a[1] / l), (a[2] / l); return o else o[0], o[1], o[2] = 0, 0, 0; return o end end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local _k3 = {[0] = 0.3, 0.55, 1}
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local _k4 = {[0] = 0, (-1), 0}
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function v3_dist(a, b) return J_hypot3((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) end
local _quat_between1 = {[0] = 0, 0, 0, 0}
local function quat_between(a, b) local d = v3_dot(a, b)
if (d < -0.999999) then local n = v3_norm((if (math.abs(a[0]) < 0.9) then v3_crossTo(_quat_between1, a, _k1) else v3_crossTo(_quat_between1, a, _k2)))
return {[0] = n[0], n[1], n[2], 0}
end
local c = v3_cross(a, b)
return quat_norm(J_set4(_quat_between1, c[0], c[1], c[2], (1 + d))) end
local function _wrapAngle(a) a = math.fmod((a + 3.141592653589793), 6.283185307179586)
return (if (a < 0) then (a + 3.141592653589793) else (a - 3.141592653589793)) end
local _k5 = {[0] = 0.18, (-0.18)}
local _k6 = {[0] = 0.5, 1}
local function v3_flat(a, n) local d = v3_dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _s4 = {[0] = 0, 0, 0, 0}
local _s5 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.sim.mover)
local yawOf = _t2.yawOf
local turnAbout = _t2.turnAbout
local angleAbout = _t2.angleAbout
local bend = _t2.bend
local hermite = _t2.hermite
local hermiteV = _t2.hermiteV
local mode = _t2.mode
local shift = _t2.shift
local pick = _t2.pick
local balance = _t2.balance
local startBalance = _t2.startBalance
local ahead = _t2.ahead
local _t3 = require(script.Parent.Parent.links)("sim/air")
local _t4 = require(script.Parent.Parent.links)("sim/edges")
local _t5 = require(script.Parent.Parent.links)("sim/foot")
local function turnAlong(d, a, b) return (if (v3_dot(a, b) > 0.99999) then d else quat_rot(quat_betweenTo(_s1, a, b), d)) end
local function facing(m) return v3_mul(turnAbout(m.dir, m.n, m.slip), m.S.travel) end
local touches = {}
local function axle(m, x, y, z, n, up, down) local W = m.W
local h = W.hit
if not J_T(W.cast((x + (n[0] * up)), (y + (n[1] * up)), (z + (n[2] * up)), -(n[0]), -(n[1]), -(n[2]), (up + down))) then return nil
end
local c = {[0] = h.nx, h.ny, h.nz}
if (v3_dot(c, n) < 0.35) then return nil
end
return {h = (up - h.t), n = c, p = {[0] = h.x, h.y, h.z}, mat = h.mat, face = {[0] = h.fx, h.fy, h.fz}} end
local function flies(m) local p = m.p
local n = m.n
local dir = m.dir
local v = m.v
local T = m.T
local W = m.W
local t = T.ride.stickLook
local x = (p[0] + ((dir[0] * v) * t))
local y = ((p[1] + ((dir[1] * v) * t)) - (((T.g / 2) * t) * t))
local z = (p[2] + ((dir[2] * v) * t))
if not J_T(W.cast((x + (n[0] * 0.4)), (y + (n[1] * 0.4)), (z + (n[2] * 0.4)), -(n[0]), -(n[1]), -(n[2]), (0.4 + T.ride.stick))) then return true
end
return false end
local function settle(m, n, f, on, dt) local S = m.S
local old = m.n
local side = v3_cross(old, m.dir)
local rise = (-((v3_dot(n, m.dir) - v3_dot(old, m.dir))) / math.max(dt, 0.0001))
m.bendRate = _damp(m.bendRate, _clamp(rise, -40, 40), 22, dt)
m.dir = v3_norm(v3_flatTo(_s1, turnAlong(m.dir, old, n), n))
m.n = n
f = v3_norm(v3_flatTo(_s1, f, n))
local q = quat_look(f, n)
local jump = v3_len(quat_toVecTo(_s1, quat_mulTo(_s2, q, quat_invTo(_s3, m.q))))
local fair = (((math.abs(m.v) * 1.1) + 5) * dt)
if ((jump > fair) and (jump < 1)) then local e = quat_mul(q, quat_invTo(_s1, m.q))
local k = ((jump - fair) / jump)
local d = quat_toVec(e)
for i = 0, 2 do m.dr[i] = (m.dr[i] - (d[i] * k))
end
end
m.q = q
m.mat = on.mat
S.ground = {n = n, mat = on.mat, slope = math.acos(_clamp(n[1], -1, 1)), vert = false, wall = false}
return true end
local function stand(m, f, dt) local T = m.T
local S = m.S
local a = T.board.axle
local n = m.n
local p = m.p
local F = axle(m, (p[0] + (f[0] * a)), (p[1] + (f[1] * a)), (p[2] + (f[2] * a)), n, 0.35, 0.15)
local R = axle(m, (p[0] - (f[0] * a)), (p[1] - (f[1] * a)), (p[2] - (f[2] * a)), n, 0.35, 0.15)
local C = axle(m, p[0], p[1], p[2], n, 0.35, 0.15)
local function step(c) return (if ((c and c ~= 0 and c ~= "") and (c.h > 0.12)) then (v3_dot(c.n, n) > 0.9) else false) end
if J_T(step(F)) then F = nil
end
if J_T(step(R)) then R = nil
end
if J_T(step(C)) then C = nil
end
local along = (v3_dot(f, m.dir) >= 0)
local lead = (if along then F else R)
local rear = (if along then R else F)
if (((m.v > 0.3) and (math.abs(m.slip) < 0.8)) and ((not (lead and lead ~= 0 and lead ~= "") or (v3_dot(lead.n, m.dir) > 0.06)) or ((C and C ~= 0 and C ~= "") and (v3_dot(C.n, m.dir) > 0.06)))) then if J_T(flies(m)) then local on = (if ((C and C ~= 0 and C ~= "") and (C.h > -0.02)) then (v3_dot(C.n, n) > 0.985) else false)
if not (on and on ~= 0 and on ~= "") then return false
end
m.p = C.p
return settle(m, C.n, f, C, dt)
end
end
if ((F and F ~= 0 and F ~= "") and (R and R ~= 0 and R ~= "")) then local mid = v3_lerp(F.p, R.p, 0.5)
local dirF = v3_norm(v3_subTo(_s1, F.p, R.p))
local nn = v3_norm(v3_flatTo(_s1, v3_normTo(_s2, v3_addTo(_s3, F.n, R.n)), dirF))
if (C and C ~= 0 and C ~= "") then local up = v3_dot(v3_subTo(_s1, C.p, mid), nn)
if (up > 0.06) then mid = v3_mad(mid, nn, (up - 0.06))
end
end
m.p = mid
return settle(m, nn, dirF, (if (C and C ~= 0 and C ~= "") then C else F), dt)
end
local one = J_either((if (C and C ~= 0 and C ~= "") then C else rear), lead)
if not (one and one ~= 0 and one ~= "") then return false
end
m.p = v3_mad(p, n, one.h)
return settle(m, (if (C and C ~= 0 and C ~= "") then C.n else n), f, one, dt) end
local function clearWay(m, d, far) local t = far
for _, h in J_next, _k3, -1 do if J_T(m.W.cast(m.p[0], (m.p[1] + h), m.p[2], d[0], d[1], d[2], t)) then t = m.W.hit.t
end
end
return t end
local function follow(m, I, dt) local S = m.S
local g = m.guide
g.t = math.min(g.dur, (g.t + dt))
local s = (g.t / g.dur)
local e = _smooth(0, 1, s)
local n = bend(g.n0, g.n1, e)
m.p = hermite(g.p0, g.v0, g.p1, g.v1, s, g.dur)
local vel = hermiteV(g.p0, g.v0, g.p1, g.v1, s, g.dur)
m.q = quat_mul(quat_betweenTo(_s1, m.n, n), m.q)
m.q = quat_norm(quat_mulTo(_s1, quat_axisTo(_s2, n, (g.yaw * (e - g.done))), m.q))
g.done = e
m.n = n
S.vel = vel
S.speed = v3_len(vel); m.v = S.speed
m.dir = v3_norm(vel)
S.spin = 0
S.drop = J.assign({}, S.drop, J.all({t = g.t}, {"t"}))
S.load = _damp(m.load, 0.5, 8, dt); m.load = S.load
if (J_T(I.ollie) and J_T(I.pressed.ollie)) then m.bufHeld = true
end
if (g.t >= g.dur) then m.guide = nil
S.drop = nil
m.v = v3_len(g.v1)
m.dir = v3_norm(v3_flatTo(_s1, g.v1, g.n1))
m.n = g.n1
m.bendRate = 0
m.loadNow = 0.5
local f = ahead(m)
S.travel = (if (v3_dot(f, m.dir) >= 0) then 1 else -1)
m.slip = angleAbout(v3_mul(m.dir, S.travel), f, m.n)
if J_T(I.ollie) then m.bufHeld = true
end
S.ground = {n = m.n, mat = g.mat, slope = math.acos(_clamp(m.n[1], -1, 1)), vert = false, wall = false}
end end
local function startRevert(m, x) local S = m.S
S.revert = {t = 0, dur = 0.46, dir = (if (math.abs(x) > 0.3) then -(math.sign(x)) else (if (S.stance == "goofy") then 1 else -1))}
m.bus.emit("revert", {}) end
local function push(m, y, no, dt) local S = m.S
local T = m.T
local R = T.ride
m.pushing = 0
local goal = (R.cruise * _clamp(((y - 0.2) / 0.6), 0.35, 1))
if J_T(S.push) then local p = S.push
p.t = (p.t + dt)
local s = (p.t / p.dur)
if (no and no ~= 0 and no ~= "") then S.push = nil
return
end
if ((s > R.pushFrom) and (s < R.pushTo)) then local k = ((s - R.pushFrom) / (R.pushTo - R.pushFrom))
if not J_T(p.on) then p.on = true
local g = R.pushGain
p.gain = (_clamp((g[0] - (g[1] * m.v)), 0, g[2]) * _clamp((((goal + 0.5) - m.v) / 0.9), 0, 1))
m.bus.emit("push", {foot = (if ((S.travel * -(S.pop)) > 0) then "back" else "front")})
end
m.pushing = ((((p.gain * math.pi) / 2) * math.sin((math.pi * k))) / ((R.pushTo - R.pushFrom) * p.dur))
end
if (p.t >= p.dur) then S.push = nil
end
return
end
m.restT = ((if J_T(m.restT) then m.restT else 0) + dt)
local wait = (if (m.v < 2.5) then 0.02 else (0.02 + (0.35 * _clamp(((m.v - 2.5) / 2.5), 0, 1))))
if (((((((no and no ~= 0 and no ~= "") or (y < 0.25)) or (math.abs(m.dir[1]) > 0.2)) or (m.n[1] < 0.95)) or (m.v > (goal - 0.35))) or (m.restT < wait)) or (S.land.t < 0.35)) then return
end
m.restT = 0
S.push = {t = 0, dur = R.pushTime, foot = "back"} end
local function taps(m, name) local t = m.S.time
local k = m.taps[name]
local n = (if ((k and k ~= 0 and k ~= "") and ((t - k.t) < m.T.trick.twoTap)) then (math.fmod(k.n, 2) + 1) else 1)
m.taps[name] = {t = t, n = n}
return n end
local function lipAhead(m, reach) local best = nil
for _, e in J_each(m.W.edgesNear(m.p, (reach + 0.2))) do if (e.edge.type ~= "coping") then continue
end
local d = v3_sub(e.p, m.p)
local up = v3_dot(d, m.dir)
local side = math.abs(v3_dot(d, m.n))
if ((side > 0.35) or (up < -0.1)) then continue
end
local s = (if (m.dir[1] > 0.1) then (d[1] / m.dir[1]) else up)
if (s > reach) then continue
end
if (not (best and best ~= 0 and best ~= "") or (s < best.d)) then best = J.assign({}, e, J.all({d = s, t = (s / math.max(m.v, 0.3))}, {"d"}))
end
end
return best end
local function endHold(m) local S = m.S
if not J_T(S.hold) then return
end
local was = S.mode
if (was == "manual") then m.bus.emit("manualEnd", {def = S.hold.def, t = S.hold.t})
end
S.hold = nil
S.balance = 0
S.balanceV = 0
if ((was == "manual") or (was == "stance")) then mode(m, "ride")
end end
local function pop(m, power, I, trick) local S = m.S
local T = m.T
local P = T.pop
m.charge = 0
if ((not J_T(m.lipPop) and (m.n[1] < 0.72)) and (m.dir[1] > 0.25)) then local e = lipAhead(m, ((0.3 * m.v) + 0.15))
if ((e and e ~= 0 and e ~= "") and (e.t < 0.3)) then m.lipPop = {power = power, t = (e.t + 0.12)}
if (trick and trick ~= 0 and trick ~= "") then m.next = J.assign({}, trick, J.all({t = ((S.time + e.t) + 0.2)}, {"t"}))
end
return false
end
end
if ((S.mode == "manual") or (S.mode == "stance")) then endHold(m)
end
local h = _lerp(P.low, P.high, power)
local up = math.sqrt(((2 * T.g) * h))
local n = m.n
local way = (if (n[1] > 0.75) then v3_norm(J_set3(_s1, (n[0] * 0.45), ((n[1] * 0.45) + 0.55), (n[2] * 0.45))) else v3_norm(J_set3(_s1, n[0], (n[1] + 0.35), n[2])))
local k = (if (n[1] > 0.75) then up else (up * 0.6))
m.vel = v3_mad(v3_mulTo(_s1, m.dir, m.v), way, k)
if (trick and trick ~= 0 and trick ~= "") then m.next = J.assign({}, trick, J.all({t = (S.time + 0.3)}, {"t"}))
end
_t3.takeoff(m, {popped = true, power = power, windUp = (if J_T(I.special) then 0 else I.x)})
return true end
local function secondFoot(m, I) local S = m.S
local t = S.trick
if ((not (t and t ~= 0 and t ~= "") or (t.kind ~= "foot")) or (taps(m, "foot") ~= 2)) then return
end
local d = pick(m, "foot", I.dir, 2)
if (not (d and d ~= 0 and d ~= "") or (d == t.def)) then return
end
t.def = d
if J_T(m.foot) then m.foot.def = d
end
m.bus.emit("footplant", {def = d})
m.bus.emit("trick", {def = d, kind = "foot"}) end
local function footplant(m, I, dt) local S = m.S
local T = m.T
local f = m.foot
f.t = (f.t + dt)
if J_T(I.pressed.grab) then secondFoot(m, I)
end
S.trick.t = f.t
S.trick.p = math.min(0.25, (f.t / S.trick.dur))
S.crouch = _damp(S.crouch, 0.8, 14, dt)
if (f.t < f.dur) then return false
end
m.foot = nil
local up = math.sqrt(((2 * T.g) * T.pop.foot))
m.vel = v3_mad(v3_mulTo(_s1, m.dir, m.v), v3_normTo(_s2, J_set3(_s3, (m.n[0] * 0.4), ((m.n[1] * 0.4) + 0.6), (m.n[2] * 0.4))), up)
_t3.takeoff(m, {popped = true, power = 0.8, foot = f.def})
if (J_T(m.fly) and (math.abs(I.x) > 0.25)) then m.fly.hush = true
end
return true end
local function startManual(m, I, def) local S = m.S
def = (if (def and def ~= 0 and def ~= "") then def else pick(m, "manual", I.dir, taps(m, "manual")))
if not (def and def ~= 0 and def ~= "") then return
end
if (J_T(S.hold) and (S.mode == "manual")) then return
end
mode(m, "manual")
S.hold = {def = def, t = 0}
S.push = nil
startBalance(m, (S.lean * 0.2))
m.manualBtn = true
m.bus.emit("manualStart", {def = def}) end
local function startStance(m, def, I) if not (def and def ~= 0 and def ~= "") then return false
end
local S = m.S
local v = (if J_T(def.move) then def.move else {})
local timed = (((v.holds == false) or (v.roll ~= nil)) or (v.shuv ~= nil))
S.push = nil
mode(m, "stance")
S.modeT = 0
S.hold = {def = def, t = 0, dur = (if timed then 0.95 else 0)}
startBalance(m)
m.stickT = 0
m.bus.emit("stance", {def = def})
return false end
local function special(m, def, I) local f = def.family
if (f == "manual") then startManual(m, I, def)
return false
end
if ((f == "freestyle") and (m.v < 0.8)) then return startStance(m, def, I)
end
if (J.m_test(J.regex("grind|slide|lip|plant$", ""), f) and (f ~= "footplant")) then m.want = {def = def, t = 1.4}
return false
end
if (f == "footplant") then m.foot = {def = def, t = 0, dur = 0.2}
m.S.trick = {def = def, t = 0, dur = 0.75, p = 0, caught = false, hold = false, kind = "foot"}
m.bus.emit("footplant", {def = def})
m.bus.emit("trick", {def = def, kind = "foot"})
return false
end
m.queue = {t = m.T.pop.wind, def = def, kind = (if (f == "grab") then "grab" else "flip"), special = true}
return false end
local function buttons(m, I, dt, busy) local S = m.S
local T = m.T
local P = T.pop
local hit = I.pressed
local let1 = I.released
if ((((busy and busy ~= 0 and busy ~= "") and (S.mode == "manual")) and J_T(hit.grind)) and (S.hold.t < T.trick.twoTap)) then local d2 = (if (taps(m, "manual") == 2) then pick(m, "manual", I.dir, 2) else false)
if ((d2 and d2 ~= 0 and d2 ~= "") and (d2 ~= S.hold.def)) then S.hold = {def = d2, t = S.hold.t}
m.bus.emit("manualStart", {def = d2})
end
return false
end
if (J_T(I.ollie) and not J_T(m.foot)) then if ((J_T(hit.ollie) or (m.charge > 0)) or J_T(m.bufHeld)) then m.charge = (m.charge + dt)
m.bufHeld = false
end
end
if J_T(m.queue) then m.queue.t = (m.queue.t - dt)
S.crouch = math.max(S.crouch, _damp(S.crouch, P.flip, 40, dt))
if (m.queue.t <= 0) then local q = m.queue
m.queue = nil
return (if J_T(q.none) then pop(m, 0.3, I) else pop(m, math.max(P.flip, _smooth(0, P.charge, m.charge)), I, q))
end
return false
end
if J_T(m.foot) then return footplant(m, I, dt)
end
S.crouch = (if (m.charge > 0) then math.max((S.crouch * (if J_T(I.ollie) then 1 else 0.98)), _smooth(-0.02, P.charge, m.charge)) else _damp(S.crouch, 0, 12, dt))
if J_T(m.lipPop) then m.lipPop.t = (m.lipPop.t - dt)
if (m.lipPop.t < 0) then local w = m.lipPop.power
m.lipPop = nil
return pop(m, w, I)
end
return false
end
if (J_T(let1.ollie) and (m.charge > 0)) then return pop(m, math.max(P.tap, _smooth(0, P.charge, m.charge)), I)
end
if (not J_T(I.ollie) and (m.charge > 0)) then m.charge = 0
end
if J_T(hit.flip) then m.queue = J.assign({}, {t = math.max(0, (P.wind - m.charge))}, _t3.bufferTrick(m, "flip", I))
return false
end
if (J_T(hit.grab) or J_T(hit.special)) then local def = (if (J_T(I.special) or J_T(hit.special)) then pick(m, "special", I.dir) else nil)
if (def and def ~= 0 and def ~= "") then return special(m, def, I)
end
if J_T(hit.grab) then if ((S.mode == "stance") or ((m.v < 0.7) and (m.n[1] > 0.97))) then return startStance(m, pick(m, "stance", I.dir, taps(m, "stance")), I)
end
if (m.n[1] > 0.7) then local f = pick(m, "foot", I.dir, taps(m, "foot"))
if (f and f ~= 0 and f ~= "") then if (S.mode == "manual") then endHold(m)
end
m.foot = {def = f, t = 0, dur = 0.2}
S.trick = {def = f, t = 0, dur = 0.75, p = 0, caught = false, hold = false, kind = "foot"}
S.push = nil
m.bus.emit("footplant", {def = f})
m.bus.emit("trick", {def = f, kind = "foot"})
end
end
end
return false
end
if (((J_T(hit.grind) and not (busy and busy ~= 0 and busy ~= "")) and (m.n[1] > 0.9)) and (m.v > 0.6)) then startManual(m, I)
end
return false end
local function faceAt(m, lip, o, tan, depth, wide) if wide == nil then wide = 1.1 end
local h = m.W.hit
if not J_T(m.W.cast((lip[0] + (o[0] * wide)), (lip[1] - depth), (lip[2] + (o[2] * wide)), -(o[0]), 0, -(o[2]), (wide + 0.6))) then return nil
end
local n = {[0] = h.nx, h.ny, h.nz}
if (((n[1] > 0.88) or (n[1] < -0.2)) or (v3_dot(n, o) < 0.3)) then return nil
end
return {p = {[0] = h.x, h.y, h.z}, n = n, out = o, tan = J_copy(tan), lip = J_copy(lip), down = v3_norm(v3_flatTo(_s1, _k4, n)), mat = h.mat} end
local function faceUnder(m, edge, u, depth, wide) local at = m.W.edgeAt(edge, u)
local o = v3_norm(J_set3(_s1, at.out[0], 0, at.out[2]))
return (if J_T(v3_dot(o, o)) then faceAt(m, at.p, o, at.tan, depth, wide) else nil) end
local function startDrop(m, edge, u, _t6) if _t6 == nil then _t6 = {} end
local kind = _t6.kind
local _t7 = _t6.fakie; if _t7 == nil then _t7 = false end
local fakie = _t7
local _t8 = _t6.soft; if _t8 == nil then _t8 = 15 end
local soft = _t8
local S = m.S
local T = m.T
local side = (v3_dot(m.W.edgeAt(edge, u).tan, m.dir) * m.v)
local depth = _clamp((0.42 + (m.v * 0.07)), 0.42, 0.9)
local F = nil
for _, d in J_next, {[0] = depth, 0.5, 0.35, 0.25, n = 4}, -1 do if J_T((function() F = faceUnder(m, edge, _clamp((u + (side * 0.3)), 0.05, (if J_T(edge.closed) then 1000000000 else (J_len(edge) - 0.05))), d); return F end)()) then break
end
end
if not (F and F ~= 0 and F ~= "") then return false
end
if ((S.mode == "manual") or (S.mode == "stance")) then endHold(m)
end
local v1 = (math.sqrt(((m.v * m.v) + ((2 * T.g) * math.max(0.1, (m.p[1] - F.p[1]))))) * 0.95)
local slide = _clamp(side, (-v1 * 0.8), (v1 * 0.8))
local to = v3_norm(v3_addTo(_s1, v3_mulTo(_s2, F.down, math.sqrt(((v1 * v1) - (slide * slide)))), v3_mulTo(_s3, v3_normTo(_s4, v3_flatTo(_s5, F.tan, F.n)), slide)))
local far = v3_dist(m.p, F.p)
local dur = _clamp(((far * 1.25) / ((m.v + v1) / 2)), 0.2, 0.6)
local end_ = quat_rot(quat_between(m.n, F.n), ahead(m))
local yaw = angleAbout(end_, v3_mul(to, (if (fakie and fakie ~= 0 and fakie ~= "") then -1 else 1)), F.n)
if ((S.travel < 0) and (kind == "drop-in")) then yaw = angleAbout(end_, v3_mul(to, -1), F.n)
end
if ((math.abs(yaw) > 3) and (S.stance == "goofy")) then yaw = math.abs(yaw)
end
m.guide = {t = 0, dur = dur, p0 = J_copy(m.p), v0 = v3_mul(m.dir, m.v), p1 = F.p, v1 = v3_mul(to, v1), n0 = J_copy(m.n), n1 = F.n, yaw = yaw, mat = F.mat, done = 0}
m.soft = soft
m.charge = 0
S.push = nil
m.slip = 0
m.turn = 0
S.drop = {t = 0, dur = dur, kind = kind}
mode(m, "ride")
S.ground = {n = m.n, mat = F.mat, slope = 0, vert = false, wall = false}
m.bus.emit("dropIn", {kind = kind})
return true end
local function dropIn(m) local A = m.A
if (((m.n[1] < 0.93) or (m.v < 0.25)) or (m.v > A.dropMax)) then return false
end
for _, e in J_each(m.W.edgesNear(m.p, (0.34 + (m.v * 0.012)))) do if ((e.edge.type ~= "coping") or (math.abs((e.p[1] - m.p[1])) > 0.12)) then continue
end
local at = m.W.edgeAt(e.edge, e.u)
local o = v3_norm(J_set3(_s1, at.out[0], 0, at.out[2]))
local into = v3_dot(o, m.dir)
if ((into < 0.4) or (v3_dot(v3_subTo(_s1, e.p, m.p), o) < -0.02)) then continue
end
return startDrop(m, e.edge, e.u, {kind = "drop-in"})
end
return false end
local function atLip(m, I, dt) if (((not (J_T(I.grind) or J_T(m.want)) or (m.n[1] > 0.8)) or (m.dir[1] < 0.12)) or (m.noLock > 0)) then return false
end
local e = lipAhead(m, 0.32)
if not (e and e ~= 0 and e ~= "") then return false
end
m.vel = v3_mul(m.dir, m.v)
return _t4.lockNear(m, I, 0.5, true) end
local function hopUp(m, reach) local p = m.p
local dir = m.dir
local W = m.W
local T = m.T
local A = m.A
local h = W.hit
if ((not J_T(W.cast(p[0], (p[1] + 0.05), p[2], dir[0], dir[1], dir[2], reach)) or (h.fy > 0.35)) or (((dir[0] * h.fx) + (dir[2] * h.fz)) > -0.45)) then return false
end
local t = h.t
local x = (h.x + (dir[0] * 0.06))
local y = h.y
local z = (h.z + (dir[2] * 0.06))
if (not J_T(W.cast(x, (y + 0.6), z, 0, -1, 0, 0.65)) or (h.ny < 0.9)) then return false
end
local up = (h.y - p[1])
if ((up <= 0.03) or (up > A.hop)) then return false
end
local vy = math.sqrt(((2 * T.g) * (up + 0.1)))
local rise = ((vy - math.sqrt(((vy * vy) - ((2 * T.g) * up)))) / T.g)
if ((t - T.board.reach) > (m.v * rise)) then return false
end
m.vel = v3_mul(dir, (m.v * 0.94))
m.vel[1] = vy
_t3.takeoff(m, {popped = false, hop = true})
return true end
local function against(m, f, cause) local S = m.S
local A = m.A
local into = (-(v3_dot(m.dir, f)) * m.v)
if (into <= 0) then return
end
if ((J_T(A.auto) and (into > (0.75 * m.v))) and ((S.time - (if J_T(m.slipT) then m.slipT else -9)) > 0.6)) then local l = v3_cross(m.n, m.dir)
local function free(s) return ((not J_T(m.W.cast((m.p[0] + (m.n[0] * 0.5)), (m.p[1] + (m.n[1] * 0.5)), (m.p[2] + (m.n[2] * 0.5)), (l[0] * math.sign(s)), (l[1] * math.sign(s)), (l[2] * math.sign(s)), 0.5))) and (not J_T(m.W.cast(((m.p[0] + (l[0] * s)) + (m.n[0] * 0.5)), ((m.p[1] + (l[1] * s)) + (m.n[1] * 0.5)), ((m.p[2] + (l[2] * s)) + (m.n[2] * 0.5)), m.dir[0], m.dir[1], m.dir[2], 0.9)))) end
local want = J_either(-(math.sign(J_either((S.lean * S.travel), (math.fmod((m.p[0] * 7919), 1) - 0.5)))), 1)
local side = (if J_T(free((0.42 * -want))) then -want else (if J_T(free((0.42 * want))) then want else 0))
if (side ~= 0) then m.slipT = S.time
shift(m, v3_mad(m.p, l, (side * 0.06)), m.q, nil, 14)
m.dir = turnAbout(m.dir, m.n, (side * 0.3))
m.v = (m.v * 0.93)
return
end
end
if (into > A.crash) then S.vel = v3_mul(m.dir, m.v)
return _t5.bail(m, (if (cause and cause ~= 0 and cause ~= "") then cause else "wall"))
end
local vel = v3_mad(v3_mulTo(_s1, m.dir, m.v), f, into)
local v = v3_len(vel)
if (into > 1.2) then m.bus.emit("boardHit", {v = into, pos = J_copy(m.p), mat = m.mat})
end
if (v < 0.35) then m.bumpT = S.time
m.v = (math.min(m.v, 0) + 0)
m.p = v3_mad(m.p, f, 0.012)
return
end
local to = v3_norm(vel)
local turn = angleAbout(m.dir, to, m.n)
m.dir = to
m.v = (v * 0.97)
m.slip = _wrapAngle((m.slip - turn))
if (math.abs(m.slip) > 1.5) then m.slip = 0
end end
local function ahead2(m, step) local p = m.p
local n = m.n
local dir = m.dir
local W = m.W
local T = m.T
local S = m.S
local A = m.A
local h = W.hit
local near = (T.board.reach + step)
local reach = (near + (if J_T(A.auto) then (m.v * 0.2) else 0))
if (((J_T(A.auto) and (m.v > 1.2)) and (n[1] > 0.9)) and J_T(hopUp(m, reach))) then return nil
end
if ((m.v < 0.02) or not J_T(W.cast((p[0] + (n[0] * 0.05)), (p[1] + (n[1] * 0.05)), (p[2] + (n[2] * 0.05)), dir[0], dir[1], dir[2], reach))) then return nil
end
local f = {[0] = h.fx, h.fy, h.fz}
if (((v3_dot(f, n) > 0.6) or (v3_dot(f, dir) > -0.12)) or (h.t > near)) then return nil
end
local free = math.max(0, (h.t - T.board.reach))
m.blocked = true
against(m, v3_norm(v3_flatTo(_s1, f, n)), (if (m.v > 0) then "wall" else ""))
return free end
local function joints(m, a) local j = m.joint
local b = m.p
if ((not (j and j ~= 0 and j ~= "") or (m.n[1] < 0.97)) or (m.v < 0.8)) then return
end
for _, s in J_next, _k5, -1 do local x = (m.dir[0] * s)
local z = (m.dir[2] * s)
if ((math.floor(((a[0] + x) / j)) ~= math.floor(((b[0] + x) / j))) or (math.floor(((a[2] + z) / j)) ~= math.floor(((b[2] + z) / j)))) then m.bus.emit("joint", {v = m.v})
end
end end
local function body(m) local touches = touches
local p = m.p
local n = m.n
local S = m.S
for _, h in J_next, _k6, -1 do local c = v3_mad(p, n, h)
local k = m.W.sphere(c, 0.2, touches)
for i = 0, J_under(k) do local t = touches[i]
local f = v3_flat(t.n, n)
local l = v3_len(f)
if ((l < 0.75) or (v3_dot(t.n, n) > 0.55)) then continue
end
local g = v3_mul(f, (1 / l))
m.p = v3_mad(m.p, g, math.min(t.depth, 0.03))
against(m, g, "wall")
if (S.mode == "bail") then return
end
end
end end
local function holdManual(m, I, dt) local S = m.S
local A = m.A
S.hold.t = (S.hold.t + dt)
local fell = balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, S.hold.t)
if (fell and fell ~= 0 and fell ~= "") then local hard = ((A == m.T.assist.real) or (((not J_T(A.softFall)) and (m.v > 3.5)) and (m.rnd() < 0.5)))
endHold(m)
if hard then S.vel = v3_mul(m.dir, m.v)
return _t5.bail(m, "manual")
end
S.land = {t = 0, v = 0.5, quality = "sketchy"}
m.v = (m.v * 0.85)
return
end
if (((not J_T(I.grind) and (S.hold.t > 0.25)) or (m.v < 0.35)) or (m.n[1] < 0.8)) then endHold(m)
end end
local function holdStance(m, I, dt) local S = m.S
local H = S.hold
H.t = (H.t + dt)
local fell = (if not J_T(H.dur) then balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, H.t, 0.6) else false)
m.stickT = (if (I.y > 0.6) then ((if J_T(m.stickT) then m.stickT else 0) + dt) else 0)
if (((((fell and fell ~= 0 and fell ~= "") or (J_T(H.dur) and (H.t > H.dur))) or (m.stickT > 0.3)) or J_T(I.pressed.grind)) or J_T(I.pressed.ollie)) then endHold(m)
if ((fell and fell ~= 0 and fell ~= "") and (m.level == "real")) then S.vel = {[0] = 0, 0, 0}
_t5.bail(m, "balance")
end
end end
local function ride(m, I, dt) local S = m.S
local T = m.T
local A = m.A
local R = T.ride
local P = T.pop
if J_T(m.guide) then return follow(m, I, dt)
end
local x = (if (math.abs(I.x) < 0.12) then 0 else (math.sign(I.x) * math.pow(((math.abs(I.x) - 0.12) / 0.88), 1.25)))
local big = J_hypot2(I.x, I.y)
local manual = (S.mode == "manual")
local stance = (S.mode == "stance")
local busy = ((manual or stance) or (not not J_T(m.foot)))
local level = (m.n[1] > 0.95)
local steep = (1 - _smooth(0.6, 0.9, m.n[1]))
local y = I.y
if (((((m.v < 0.25) and level) and not busy) and (math.abs(m.slip) < 0.3)) and (S.travel < 0)) then m.dir = v3_mul(m.dir, -1)
S.travel = 1
end
if ((big < 0.3) or (y > 0.3)) then m.away = (if (J_T(m.away) and (big > 0.3)) then (y < 0.3) else false)
end
local pivot = 0
if (((((m.v < 0.9) and level) and not busy) and (big > 0.35)) and (S.crouch < 0.2)) then if (y < -0.3) then m.downT = ((if J_T(m.downT) then m.downT else 0) + dt)
if ((m.v < 0.12) and (m.downT > 0.12)) then m.away = true
end
end
if ((y > -0.3) or J_T(m.away)) then local err = _wrapAngle(((m.cam - math.atan2(I.x, I.y)) - yawOf(m.dir)))
if (math.abs(err) > 0.5) then m.pivoting = true
elseif (math.abs(err) < 0.02) then m.pivoting = false
end
if J_T(m.pivoting) then pivot = (_clamp((err * 5), -(R.kickturn), R.kickturn) * (1 - _smooth(0.5, 0.9, m.v)))
end
end
else m.pivoting = false
if (y > -0.3) then m.downT = 0
end
end
if (J_T(m.away) and (y < 0)) then y = big
end
if (((((m.v < 0.3) and (y > 0.3)) and not busy) and J_T(m.W.cast((m.p[0] + (m.n[0] * 0.1)), (m.p[1] + (m.n[1] * 0.1)), (m.p[2] + (m.n[2] * 0.1)), m.dir[0], m.dir[1], m.dir[2], (T.board.reach + 0.12)))) and (v3_dot(J_set3(_s1, m.W.hit.fx, m.W.hit.fy, m.W.hit.fz), m.n) < 0.6)) then m.blocked = true
end
if (((y > 0.3) and not busy) and ((S.time - (if J_T(m.bumpT) then m.bumpT else -9)) < 0.8)) then m.blocked = true
end
m.blockT = (if (m.v > 0.9) then 0 else (if (J_T(m.blocked) and (m.v < 0.4)) then ((if J_T(m.blockT) then m.blockT else 0) + dt) else math.max(0, ((if J_T(m.blockT) then m.blockT else 0) - (dt * 0.4)))))
m.blocked = false
if ((((m.blockT > 0.3) and not J_T(m.turnAway)) and not busy) and level) then local function see(a) return clearWay(m, turnAbout(m.dir, m.n, a), 6) end
local s = (if J_T(I.x) then -(math.sign(I.x)) else (if ((see(1.2) + see(1.8)) > (see(-1.2) + see(-1.8))) then 1 else -1))
m.turnAway = {t = 0, s = s}
m.blockT = 0
end
if J_T(m.turnAway) then local q = m.turnAway
q.t = (q.t + dt)
pivot = 0
if not J_T(q.free) then pivot = (q.s * 3.4)
if (((clearWay(m, m.dir, 1.5) >= 1.5) and (q.t > 0.25)) or (q.t > 1.6)) then q.free = q.t
m.bumpT = -9
end
end
if ((busy or (J_T(q.free) and (q.t > (q.free + 1.6)))) or (big < 0.2)) then m.turnAway = nil
end
end
if J_T(S.revert) then m.noBrake = true
elseif (I.y > -0.25) then m.noBrake = false
end
local brake = (if ((((y < -0.3) and not busy) and not J_T(m.away)) and not J_T(m.noBrake)) then _smooth(0.3, 0.7, -y) else 0)
S.brake = _damp(S.brake, brake, 10, dt)
local slipTo = 0
local aside = 0
if ((((brake > 0.2) and (math.abs(x) > 0.3)) and (m.v > (if J_T(m.sliding) then 0.8 else 2.4))) and (steep < 0.5)) then aside = -(math.sign(x))
m.sliding = true
else m.sliding = false
end
if (((((((S.travel < 0) and level) and not busy) and not J_T(m.sliding)) and (y > 0.3)) and (m.v > 1)) and (S.crouch < 0.1)) then m.backT = ((if J_T(m.backT) then m.backT else 0) + dt)
elseif not J_T(S.revert) then m.backT = 0
end
if (((J_T(A.revert) and (m.backT > R.revertAfter)) and not J_T(S.revert)) and not J_T(m.W.cast((m.p[0] + (m.n[0] * 0.4)), (m.p[1] + (m.n[1] * 0.4)), (m.p[2] + (m.n[2] * 0.4)), m.dir[0], m.dir[1], m.dir[2], (1 + m.v)))) then startRevert(m, 0)
end
if (I.y > -0.2) then m.backUp = S.time
end
if (((((S.land.t < R.revertIn) and not J_T(S.revert)) and not busy) and (m.v > 1.2)) and (S.crouch < 0.2)) then local flick = ((I.y < -0.55) and ((S.time - m.backUp) < 0.2))
local button = (if (m.n[1] < 0.96) then (if J_T(I.pressed.grind) then I.pressed.grind else (if (J_T(m.taps.grind) and ((S.time - m.taps.grind.t) < (0.18 + S.land.t))) then m.landGrind else nil)) else false)
if (flick or (button and button ~= 0 and button ~= "")) then m.landGrind = false
startRevert(m, I.x)
end
end
if J_T(S.revert) then local r = S.revert
local a = _smooth(0, 1, (r.t / r.dur))
r.t = math.min(r.dur, (r.t + dt))
local b = _smooth(0, 1, (r.t / r.dur))
m.slip = (m.slip + (((b - a) * math.pi) * r.dir))
slipTo = nil
if (r.t >= r.dur) then S.revert = nil
m.backT = 0
S.travel = -(S.travel)
m.slip = _wrapAngle((m.slip + math.pi))
end
end
if (slipTo ~= nil) then m.slip = _damp(m.slip, slipTo, 9, dt)
end
S.slide = _damp(S.slide, aside, 9, dt)
if (not (aside and aside ~= 0 and aside ~= "") and (math.abs(S.slide) < 0.01)) then S.slide = 0
end
local slid = math.min(1, (math.abs(math.sin(m.slip)) + math.abs(math.sin((S.slide * 1.43)))))
if ((((slid > 0.45) and (m.v > 1.2)) and (not J_T(S.revert))) ~= (not not J_T(m.slideOn))) then m.slideOn = (not J_T(m.slideOn))
m.bus.emit("slide", {on = m.slideOn})
end
S.slip = m.slip
local steer = (if busy then (x * 0.35) else (if J_T(S.revert) then 0 else x))
m.turn = _damp(m.turn, -steer, R.turnQuick, dt)
local press = _clamp(m.load, 0.55, 2.4)
local w = (m.turn * math.min((m.v / R.turnRadius), (((R.carveG * T.g) * press) / math.max(m.v, 0.1))))
if J_T(m.sliding) then w = (w * 0.45)
end
if not level then w = (w + ((m.turn * R.kickturn) * (1 - _smooth(0.4, 1.9, m.v))))
end
w = (w + pivot)
local lft = v3_cross(m.n, m.dir)
local pull = (-(T.g) * lft[1])
local hold = ((R.grip * math.max(0, (if m.loadNow ~= nil then m.loadNow else 1))) * T.g)
local over = ((math.sign(pull) * math.max(0, (math.abs(pull) - hold))) + ((pull * steep) * (1 - _smooth(0.4, 1.6, m.v))))
w = (w + _clamp((over / math.max(m.v, 0.9)), -7, 7))
if (busy and stance) then w = 0
end
m.dir = turnAbout(m.dir, m.n, (w * dt))
S.spin = w
S.lean = _damp(S.lean, _clamp(((m.turn * S.travel) * _smooth(0.2, 2.5, m.v)), -1, 1), 14, dt)
if ((math.abs(m.turn) > 0.75) and (m.v > 3.5)) then m.carveT = ((if J_T(m.carveT) then m.carveT else 0) + dt)
if ((m.carveT > 0.25) and not J_T(m.carved)) then m.carved = true
m.bus.emit("carve", {hard = (m.v > 5.5)})
end
else m.carveT = 0
m.carved = false
end
local a = (-(T.g) * m.dir[1])
local rolling = ((R.roll + ((R.drag * m.v) * m.v)) * (if ((m.mat == "grass") or (m.mat == "dirt")) then 14 else 1))
local curve = math.max(0, m.bendRate)
local room = (1 - _smooth(R.pumpFade[0], R.pumpFade[1], m.v))
if ((I.y > 0.5) and not ((if J_T(m.wasUp) then m.wasUp else 0) > 0.5)) then m.legT = S.time
end
m.wasUp = (if (I.y > 0.5) then 1 else (if (I.y < 0.3) then 0 else m.wasUp))
if ((curve > 0.8) and not J_T(m.inCurve)) then m.inCurve = true
m.curveT = S.time
elseif (curve < 0.3) then m.inCurve = false
end
local timed = (if (J_T(m.inCurve) and ((S.time - m.legT) < 0.7)) then (1 - _smooth(0.12, 0.28, math.abs((m.legT - m.curveT)))) else 0)
local work = (((R.pumpIdle + (R.pumpStick * _clamp(y, 0, 1))) + (R.pumpCrouch * S.crouch)) + (R.pumpTimed * timed))
if (not busy and (curve > 0.2)) then a = (a + (((m.v * curve) * work) * room))
end
S.pump = _damp(S.pump, (if ((curve > 0.4) and (y > 0.2)) then _clamp((curve / 3), 0, 1) else 0), 10, dt)
a = (a - ((rolling + ((S.brake * R.footBrake) * (1 - slid))) + (((slid * (if J_T(S.revert) then 0.25 else 1)) * R.slideBrake) * _smooth(0, 1.5, m.v))))
if manual then a = (a - 0.1)
end
if stance then a = (a - 4)
end
if J_T(m.foot) then a = (a - 3)
end
S.tuck = _damp(S.tuck, (_smooth(6.5, 9, m.v) * (if (m.dir[1] < 0.2) then 1 else 0.3)), 4, dt)
push(m, y, (function() local _t9 = J_either(J_either(J_either(J_either(J_either(((m.blockT > 0) or (if J_T(m.turnAway) then (not J_T(m.turnAway.free)) else m.turnAway)), busy), pivot), (S.crouch > 0.05)), (slid > 0.3)), S.revert); return if J_T(_t9) then _t9 else (if J_T(m.away) then m.pivoting else m.away) end)(), dt)
if (((m.v < 0.06) and (math.abs((T.g * m.dir[1])) < 0.3)) and (m.pushing <= 0)) then m.v = 0
a = 0
end
local before = m.v
m.v = (m.v + ((a + m.pushing) * dt))
if (m.v < 0) then if ((math.abs(m.dir[1]) < 0.03) or ((before > 0) and (m.dir[1] < -0.02))) then m.v = 0
else m.v = -(m.v)
m.dir = v3_mul(m.dir, -1)
S.travel = -(S.travel)
m.turn = -(m.turn)
end
end
m.v = math.min(m.v, R.maxSpeed)
if J_T(buttons(m, I, dt, busy)) then return
end
if (not busy or manual) then if J_T(dropIn(m)) then return
end
end
if J_T(atLip(m, I, dt)) then return
end
local step = (m.v * dt)
local wall = ahead2(m, step)
if ((S.mode == "bail") or (S.mode == "air")) then return
end
if (wall ~= nil) then step = math.min(step, wall)
end
local from = m.p
m.p = v3_mad(m.p, m.dir, step)
m.free = m.v
if not J_T(stand(m, facing(m), dt)) then m.p = from
_t3.launch(m, (if J_T(m.lipPop) then m.lipPop.power else 0), I)
if J_T(m.fly) then _t3.air(m, J.assign({}, I, {pressed = {}, released = {}}), dt)
end
return
end
joints(m, from)
body(m)
if (S.mode == "bail") then return
end
local press2 = (m.n[1] + ((m.v * m.bendRate) / T.g))
m.loadNow = math.max(0, press2)
m.load = _damp(m.load, m.loadNow, 12, dt)
if (S.land.t < 0.25) then m.load = (m.load + ((S.land.v * dt) * 3))
end
S.load = m.load
S.vel = v3_mul(m.dir, m.v)
S.speed = m.v
if (manual and (S.mode == "manual")) then holdManual(m, I, dt)
elseif (stance and (S.mode == "stance")) then holdStance(m, I, dt)
end
m.rough = math.max(0, (m.rough - (dt * 1.3)))
if ((((S.mode == "ride") and level) and (m.v > 0.5)) and ((S.time - (if J_T(m.safeT) then m.safeT else -9)) > 0.7)) then m.safeT = S.time
J.m_push(m.safe, {t = S.time, p = J_copy(m.p), yaw = yawOf(m.dir)})
if (J_len(m.safe) > 8) then J.m_shift(m.safe)
end
end end
local out = require(script.Parent.Parent.links)("sim/ride")
out.stand = stand
out.ride = ride
out.taps = taps
out.pop = pop
out.faceAt = faceAt
out.faceUnder = faceUnder
out.startDrop = startDrop
out.startManual = startManual
out.endHold = endHold
out.secondFoot = secondFoot
return out
