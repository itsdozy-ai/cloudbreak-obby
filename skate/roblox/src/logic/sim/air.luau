--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/air.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local smooth = _t1.smooth
local lerp = _t1.lerp
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
local clamp = _t2.clamp
local damp = _t2.damp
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
local launch, takeoff, begin, planTo, back, spine, toDeck, predict, air, blocked, spins, turnBody, startTrick, tricks, meet, touch, dot, cross, norm, flat, mad, level, fallTime, bufferTrick
launch = function(m, power, I) local e
local T = m.T
local V = T.vert
m.lipPop = nil
local wind = (if ((power and power ~= 0 and power ~= "") and not J.T(I.special)) then I.x else 0)
m.vel = v3.mul(m.dir, m.v)
if (((J.T(I.grind) or J.T(m.want)) and (m.n[1] < 0.8)) and J.T(_t4.lockNear(m, I, 0.5, true))) then return
end
e = (if ((m.n[1] < 0.8) and (m.dir[1] > 0.15)) then J.m_find(m.W.edgesNear(m.p, 0.5), function(e) return (e.edge.type == "coping") end) else false)
if ((m.dir[1] > 0.15) and (m.n[1] < (if (e and e ~= 0 and e ~= "") then V.steep else V.steepBare))) then m.vel[1] = (m.vel[1] + (if (power and power ~= 0 and power ~= "") then lerp(T.pop.vertLow, T.pop.vertHigh, power) else 0))
local plan = (function() local _t6 = (if (I.y > 0.5) then spine(m, e) else false); return if J.T(_t6) then _t6 else back(m, e) end)()
if (plan and plan ~= 0 and plan ~= "") then return takeoff(m, {popped = (power > 0), power = power, plan = plan, windUp = wind})
end
end
if (power and power ~= 0 and power ~= "") then m.vel[1] = (m.vel[1] + (math.sqrt(((2 * T.g) * lerp(T.pop.low, T.pop.high, power))) * 0.8))
end
if (m.v < T.ride.dropSpeed) then m.vel = mad(m.vel, m.dir, (T.ride.dropSpeed - m.v))
end
takeoff(m, {popped = (power > 0), power = power, windUp = wind}) end
takeoff = function(m, _t7) if _t7 == nil then _t7 = {} end
local _t8 = _t7.popped; if _t8 == nil then _t8 = false end
local popped = _t8
local _t9 = _t7.power; if _t9 == nil then _t9 = 0 end
local power = _t9
local _t10 = _t7.plan; if _t10 == nil then _t10 = nil end
local plan = _t10
local _t11 = _t7.windUp; if _t11 == nil then _t11 = 0 end
local windUp = _t11
local _t12 = _t7.hop; if _t12 == nil then _t12 = false end
local hop = _t12
local _t13 = _t7.foot; if _t13 == nil then _t13 = nil end
local foot = _t13
local _t14 = _t7.quiet; if _t14 == nil then _t14 = false end
local quiet = _t14
local S = m.S
local T = m.T
local F = (function() m.fly = {t = 0, y0 = m.p[1], top = m.p[1], from = J.join(J.list(m.p)), w = 0, yaw = 0, extra = 0, used = false, want = nil, plan = plan, popped = popped, glide = false, land = nil, look = 0, upHeld = true, foot = foot, side = 0}; return m.fly end)()
if (J.T(m.next) and (math.abs(windUp) > 0.25)) then F.hush = true
windUp = 0
end
if ((popped and popped ~= 0 and popped ~= "") and (math.abs(windUp) > 0.3)) then F.w = ((-windUp * T.air.spinMax) * T.air.windUp)
F.used = true
end
if not (plan and plan ~= 0 and plan ~= "") then for i = 0, 2 do m.dp[i] = (m.dp[i] - (m.n[i] * 0.006))
end
m.p = mad(m.p, m.n, 0.006)
F.land = predict(m)
end
local L = F.land
local drop = (if (L and L ~= 0 and L ~= "") then (m.p[1] - L.p[1]) else 9)
if ((((((not (popped and popped ~= 0 and popped ~= "") and not (plan and plan ~= 0 and plan ~= "")) and not (quiet and quiet ~= 0 and quiet ~= "")) and (L and L ~= 0 and L ~= "")) and (L.t < 0.2)) and (dot(L.n, m.n) > 0.75)) and (S.mode ~= "air")) then F.glide = true
end
if (((((((((not (popped and popped ~= 0 and popped ~= "") and not (plan and plan ~= 0 and plan ~= "")) and not (hop and hop ~= 0 and hop ~= "")) and not (quiet and quiet ~= 0 and quiet ~= "")) and (drop > 0.09)) and (drop < 0.7)) and (L and L ~= 0 and L ~= "")) and (L.t < 0.45)) and (L.n[1] > 0.9)) and (m.n[1] > 0.9)) then m.rough = (m.rough + 1)
if ((m.rough > (if J.T(m.A.softFall) then 3.4 else 2.4)) and (m.v > 1.6)) then S.vel = m.vel
m.fly = nil
return _t5.bail(m, "stairs")
end
end
S.push = nil
S.revert = nil
S.crouch = 0
m.charge = 0
m.queue = nil
m.foot = nil
m.sliding = false
m.offT = 0
if J.T(m.slideOn) then m.slideOn = false
m.bus.emit("slide", {on = false})
end
if (popped and popped ~= 0 and popped ~= "") then S.popT = 0
m.bus.emit("pop", {power = power, pos = J.join(J.list(S.pos)), pop = S.pop})
end
if not J.T(F.glide) then begin(m)
end end
begin = function(m) local S = m.S
local F = m.fly
F.glide = false
if (S.mode == "air") then S.modeT = 0
end
mode(m, "air")
S.hold = nil
S.drop = nil
S.air = {t = 0, height = 0, peak = 0, body = 0, left = (if J.T(F.plan) then F.plan.tf else (if J.T(F.land) then F.land.t else 3))}
S.ground = (if (J.T(F.plan) and (F.plan.kind == "vert")) then {n = m.n, mat = m.mat, slope = math.acos(clamp(m.n[1], -1, 1)), vert = true, wall = false} else nil) end
planTo = function(m, F, kind, vT) local T = m.T
local g = T.g
local tf = fallTime(m.vel[1], (m.p[1] - F.p[1]), g)
if not (tf > 0.04) then return nil
end
local vy = (m.vel[1] - (g * tf))
local n = F.n
local tan = level(F.tan)
local v1
if (kind == "deck") then v1 = v3.mul(F.out, -(clamp(-(dot(m.vel, F.out)), 1.6, 2.6)))
else local b = (-(((vy * n[1]) + (vT * dot(tan, n)))) / math.max(0.3, dot(F.out, n)))
v1 = v3.add(v3.mul(tan, vT), v3.mul(F.out, clamp(b, -1, 9)))
end
local v0 = {[0] = m.vel[0], 0, m.vel[2]}
local most = (if (kind == "vert") then (1.7 / tf) else 9)
local a = -(dot(v0, F.out))
if (a > most) then v0[0] = (v0[0] + (F.out[0] * (a - most)))
v0[2] = (v0[2] + (F.out[2] * (a - most)))
end
return {kind = kind, t = 0, tf = tf, p0 = J.join(J.list(m.p)), vy = m.vel[1], v0 = v0, p1 = F.p, v1 = v1, n0 = J.join(J.list(m.n)), n1 = n, out = F.out, tan = tan, mat = F.mat, vT = vT, tall = smooth(0.35, 1.3, tf), drift = (if (kind == "vert") then (T.vert.drift * smooth(0.3, 1.2, tf)) else 0)} end
back = function(m, e) local vT
local T = m.T
local p = m.p
local vel = m.vel
local W = m.W
local D = T.vert.depth
if not (e and e ~= 0 and e ~= "") then local o = level(m.n)
local tan = cross(UP, o)
local vT = dot(vel, tan)
local F = nil
for _, d in J.each({[0] = D, 0.45, 0.2, n = 3}) do local s = (vT * fallTime(vel[1], d, T.g))
if J.T((function() F = (function() local _t15 = _t3.faceAt(m, mad(p, tan, s), o, tan, d); return if J.T(_t15) then _t15 else _t3.faceAt(m, p, o, tan, d) end)(); return F end)()) then break
end
end
return (if (F and F ~= 0 and F ~= "") then planTo(m, F, "vert", vT) else F)
end
local E = e.edge
vT = dot(vel, level(W.edgeAt(E, e.u).tan))
for _, d in J.each({[0] = D, 0.42, 0.55, 0.2, n = 4}) do local tf = fallTime(vel[1], d, T.g)
local u = (e.u + (vT * tf))
local F = nil
for i = 0, 1 do local q = W.edgeAt(E, u).p[1]
tf = J.either(fallTime(vel[1], ((p[1] - q) + d), T.g), (tf * 0.6))
u = (e.u + (vT * tf))
end
local past = (if J.T(E.closed) then 0 else (if (u < 0) then u else (if (u > J.len(E)) then (u - J.len(E)) else 0)))
local c = W.edgeAt(E, u)
local o = level(c.out)
if not (past and past ~= 0 and past ~= "") then F = _t3.faceAt(m, c.p, o, c.tan, d)
else local t = J.join(J.list(c.tan))
local q = mad(c.p, t, past)
local other = J.m_find(W.edgesNear(q, 1.4), function(k) return (((k.edge.type == "coping") and (k.edge ~= E)) and (math.abs((k.p[1] - q[1])) < 0.7)) end)
if (other and other ~= 0 and other ~= "") then local k = W.edgeAt(other.edge, clamp(other.u, 0.25, math.max(0.25, (J.len(other.edge) - 0.25))))
F = _t3.faceAt(m, k.p, level(k.out), (if (dot(k.tan, t) < 0) then v3.mul(k.tan, -1) else k.tan), d)
end
F = (if (F and F ~= 0 and F ~= "") then F else _t3.faceAt(m, q, o, t, d))
if not (F and F ~= 0 and F ~= "") then local v = W.edgeAt(E, clamp(u, 0.35, (J.len(E) - 0.35)))
F = _t3.faceAt(m, v.p, level(v.out), v.tan, d)
if (F and F ~= 0 and F ~= "") then return planTo(m, F, "vert", clamp(vT, -0.6, 0.6))
end
end
end
local plan = (if (F and F ~= 0 and F ~= "") then planTo(m, F, "vert", vT) else F)
if (plan and plan ~= 0 and plan ~= "") then return plan
end
end
return nil end
spine = function(m, e) if (not (e and e ~= 0 and e ~= "") or (m.vel[1] < 1.6)) then return nil
end
local W = m.W
local T = m.T
local p = m.p
local a = W.edgeAt(e.edge, e.u)
local o = level(a.out)
local tan = level(a.tan)
local vT = dot(m.vel, tan)
local half = (T.vert.spine / 2)
local best = nil
for _, k in J.each(W.edgesNear(mad(mad(p, tan, (((vT * 2) * m.vel[1]) / T.g)), o, -half), (half + 0.4))) do if ((k.edge.type ~= "coping") or (k.edge == e.edge)) then continue
end
local b = W.edgeAt(k.edge, k.u)
local o2 = level(b.out)
if (((dot(o2, o) > -0.4) or (dot(v3.sub(k.p, p), o) > 0.1)) or (math.abs((k.p[1] - p[1])) > 1)) then continue
end
if (not (best and best ~= 0 and best ~= "") or (k.d < best.d)) then best = {d = k.d, lip = J.join(J.list(b.p)), o2 = o2, tan = J.join(J.list(b.tan))}
end
end
if not (best and best ~= 0 and best ~= "") then return nil
end
local F = _t3.faceAt(m, best.lip, best.o2, (if (dot(best.tan, tan) < 0) then v3.mul(best.tan, -1) else best.tan), (T.vert.depth + 0.1))
return (if (F and F ~= 0 and F ~= "") then planTo(m, F, "spine", vT) else F) end
toDeck = function(m) local W = m.W
local T = m.T
local p = m.p
local fly = m.fly
local P = fly.plan
local o = P.out
local h = W.hit
local away = (dot(v3.sub(p, P.p0), o) + T.vert.deck)
if ((not J.T(W.cast((p[0] - (o[0] * away)), (p[1] + 0.6), (p[2] - (o[2] * away)), 0, -1, 0, 8)) or (h.ny < 0.93)) or (math.abs((h.y - P.p0[1])) > 0.35)) then return
end
local q = planTo(m, {p = {[0] = h.x, h.y, h.z}, n = {[0] = h.nx, h.ny, h.nz}, out = o, tan = P.tan, mat = h.mat}, "deck", P.vT)
if ((q and q ~= 0 and q ~= "") and (q.tf > 0.2)) then fly.plan = q
fly.want = nil
m.S.ground = nil
end end
predict = function(m) local W = m.W
local T = m.T
local h = W.hit
local g = T.g
local step = 0.06
local v = J.join(J.list(m.vel))
local p = mad(m.p, m.n, 0.04)
do local t = 0
local _t16 = false
while true do
if _t16 then t = (t + step) end
_t16 = true
if not (t < 4) then break end
do local q = {[0] = (p[0] + (v[0] * step)), ((p[1] + (v[1] * step)) - (((g / 2) * step) * step)), (p[2] + (v[2] * step))}
local d = v3.sub(q, p)
local l = J.either(v3.len(d), 0.000001)
if J.T(W.cast(p[0], p[1], p[2], (d[0] / l), (d[1] / l), (d[2] / l), l)) then local k = (h.t / l)
if not ((h.ny < 0.2) and (t < 0.03)) then return {t = (t + (k * step)), p = {[0] = h.x, h.y, h.z}, n = {[0] = h.nx, h.ny, h.nz}, v = {[0] = v[0], (v[1] - ((g * k) * step)), v[2]}, mat = h.mat}
end
end
p = q
v[1] = (v[1] - (g * step)) end
end end
return nil end
air = function(m, I, dt) local S = m.S
local T = m.T
local F = m.fly
local g = T.g
F.t = (F.t + dt)
local from = m.p
local P = F.plan
if (P and P ~= 0 and P ~= "") then if ((P.kind == "vert") and (I.y < 0.3)) then F.upHeld = false
end
if ((((P.kind == "vert") and not J.T(F.upHeld)) and (I.y > T.vert.flick)) and (P.t < (P.tf * 0.6))) then F.upHeld = true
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
elseif J.T(F.land) then F.land.t = (F.land.t - dt)
end
end
local leftT = (if (P and P ~= 0 and P ~= "") then (P.tf - P.t) else (if J.T(F.land) then math.max(0, F.land.t) else 2))
local old = m.n
local n
if (P and P ~= 0 and P ~= "") then local s = (P.t / P.tf)
n = bend(P.n0, P.n1, smooth(0, 1, s))
if (P.kind == "vert") then n = norm(v3.lerp(n, UP, ((T.vert.upright * P.tall) * (math.sin((math.pi * s)) ^ 2))))
end
else local L = F.land
local to = (if ((L and L ~= 0 and L ~= "") and (L.n[1] > 0.3)) then L.n else UP)
local goal = (if ((F.t < 0.5) and (leftT > 0.5)) then UP else to)
n = bend(old, goal, clamp((dt * (if (leftT > 0.5) then 3 else (1.8 / math.max(0.05, leftT)))), 0, 0.25))
end
m.q = quat.mul(quat.between(old, n), m.q)
m.n = n
if not J.T(F.glide) then spins(m, I, dt, leftT)
end
m.q = quat.norm(m.q)
S.vel = m.vel
S.speed = v3.len(m.vel)
S.lean = damp(S.lean, 0, 5, dt)
m.turn = damp(m.turn, 0, 5, dt)
S.brake = damp(S.brake, 0, 10, dt)
m.load = damp(m.load, 0, 16, dt)
S.load = m.load
m.loadNow = 0
m.bendRate = 0
m.slip = 0
S.slip = damp(S.slip, 0, 8, dt)
S.slide = damp(S.slide, 0, 14, dt)
S.pump = damp(S.pump, 0, 8, dt)
F.top = math.max(F.top, m.p[1])
local late = function(why) F.popped = true
m.vel[1] = (math.max(m.vel[1], 0) + math.sqrt((((2 * g) * T.pop.low) * 1.2)))
S.popT = 0
F.look = 0
m.charge = 0
S.crouch = 0
m.bus.emit("pop", {power = 0.4, pos = J.join(J.list(S.pos)), pop = S.pop}) end
if not J.T(F.glide) then J.assign(S.air, J.all({t = F.t, height = (m.p[1] - F.y0), peak = (F.top - F.y0), body = (deg(F.yaw) * bodySign(S)), left = leftT}, {"t", "left"}))
if ((P and P ~= 0 and P ~= "") and (P.kind == "vert")) then S.ground = {n = n, mat = P.mat, slope = math.acos(clamp(n[1], -1, 1)), vert = true, wall = false}
end
S.tuck = damp(S.tuck, (if (J.T(S.trick) and J.T(S.trick.hold)) then 1 else 0), 8, dt)
tricks(m, I, dt, leftT)
if J.T(I.pressed.ollie) then m.offT = S.time
end
if ((J.T(I.released.ollie) and ((S.time - (if J.T(m.offT) then m.offT else -9)) < 0.6)) and (leftT < T.pop.buffer)) then m.late = S.time
end
if (((not J.T(F.popped) and (F.t < T.pop.coyote)) and J.T(I.released.ollie)) and not (P and P ~= 0 and P ~= "")) then late()
end
elseif (J.T(I.released.ollie) or J.T(I.pressed.flip)) then begin(m)
late()
if J.T(I.pressed.flip) then m.next = J.assign({}, bufferTrick(m, "flip", I), J.all({t = (S.time + 0.3)}, {"t"}))
end
end
if ((((J.T(I.grind) or J.T(m.want)) and (m.noLock <= 0)) and (F.t > 0.04)) and J.T(_t4.lockNear(m, I))) then return
end
if (P and P ~= 0 and P ~= "") then if (((P.t > 0.1) and (leftT > 0.12)) and J.T(blocked(m, from))) then F.plan = nil
F.look = 0
return
end
if (P.t >= P.tf) then m.p = J.join(J.list(P.p1))
touch(m, {n = P.n1, mat = P.mat, p = P.p1}, I)
if (not J.T(m.fly) and (S.mode ~= "bail")) then m.p = mad(m.p, m.dir, (m.v * m.rest))
end
end
return
end
meet(m, from, I, dt) end
blocked = function(m, a) local d = v3.sub(m.p, a)
local l = v3.len(d)
return (if (l > 0.00001) then m.W.cast(a[0], a[1], a[2], (d[0] / l), (d[1] / l), (d[2] / l), (l + 0.02)) else false) end
spins = function(m, I, dt, leftT) local a, vert
local S = m.S
local T = m.T
local A = m.A
local F = m.fly
local P = F.plan
local K = T.air
local u = m.n
if (math.abs(I.x) < 0.25) then F.hush = false
elseif (J.T(I.special) and not (((if J.T(F.spun) then F.spun else 0) > 0.12) or (math.abs(F.w) > 3.5))) then F.hush = true
end
local x = (if (J.T(F.hush) or (math.abs(I.x) < 0.25)) then 0 else ((I.x - (math.sign(I.x) * 0.15)) / 0.85))
vert = (if (P and P ~= 0 and P ~= "") then (P.kind == "vert") else P)
local n1 = (if (P and P ~= 0 and P ~= "") then P.n1 else (if J.T(F.land) then F.land.n else UP))
local v1 = (if (P and P ~= 0 and P ~= "") then {[0] = P.v1[0], (P.vy - (T.g * P.tf)), P.v1[2]} else (if J.T(F.land) then F.land.v else m.vel))
local way = flat(v1, n1)
local f1 = quat.rot(quat.between(u, n1), ahead(m))
local c = nil
if (x and x ~= 0 and x ~= "") then F.used = true
F.spun = ((if J.T(F.spun) then F.spun else 0) + dt)
F.letGo = false
elseif J.T(F.used) then F.letGo = true
end
if (v3.len(way) > 0.6) then local off = (angleAbout(f1, way, n1) - F.extra)
local guess
if (x and x ~= 0 and x ~= "") then guess = ((F.w * leftT) * 0.92)
elseif J.T(F.used) then guess = ((F.w * leftT) * 0.6)
elseif ((vert and vert ~= 0 and vert ~= "") and (I.y > -0.5)) then if not J.T(F.side) then local s = dot(cross(u, ahead(m)), v3.mul(P.tan, P.vT))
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
if J.T((if (x and x ~= 0 and x ~= "") then ((leftT > A.pullT) or (miss > A.pull)) else (if (miss > A.free) then F.used else false))) then c = nil
end
end
local most = ((if (((vert and vert ~= 0 and vert ~= "") or ((P and P ~= 0 and P ~= "") and (P.tf > 1.1))) or ((F.top - F.y0) > 1.2)) then K.spinVert else K.spinMax) * (if ((J.T(S.trick) and (S.trick.kind == "grab")) and J.T(S.trick.hold)) then K.spinTuck else 1))
if ((x and x ~= 0 and x ~= "") and (c == nil)) then a = clamp((((-x * most) - F.w) * 14), -(K.spinUp), K.spinUp)
elseif (c ~= nil) then local t = math.max(0.05, leftT)
a = clamp((((6 * c) - ((4 * F.w) * t)) / (t * t)), -60, 60)
else a = clamp((-(F.w) * 5), -(K.spinDown), K.spinDown)
end
F.w = clamp((F.w + (a * dt)), (-most * 1.15), (most * 1.15))
turnBody(m, (F.w * dt))
S.spin = F.w end
turnBody = function(m, r) m.q = quat.mul(quat.axis(m.n, r), m.q)
m.fly.yaw = (m.fly.yaw + r) end
startTrick = function(m, q, leftT) local grab
local S = m.S
local T = m.T
local K = T.trick
local def = (function() local _t17 = (if J.T(q.def) then q.def else (if J.T(q.special) then pick(m, "special", q.dir) else q.special)); return if J.T(_t17) then _t17 else pick(m, q.kind, q.dir, q.taps) end)()
if not (def and def ~= 0 and def ~= "") then return
end
if (((math.abs(J.either(((if J.T(def.move) then def.move else {})).body, 0)) / 360) * K.bodyTurn) > (leftT - 0.1)) then q = J.assign({}, q, {special = false})
def = pick(m, q.kind, q.dir, 1)
if (not (def and def ~= 0 and def ~= "") or (((math.abs(J.either(((if J.T(def.move) then def.move else {})).body, 0)) / 360) * K.bodyTurn) > (leftT - 0.1))) then return
end
end
local v = (if J.T(def.move) then def.move else {})
grab = (def.family == "grab")
local body = (rad((if J.T(v.body) then v.body else 0)) * bodySign(S))
local turns = math.max(math.abs((if J.T(v.roll) then v.roll else 0)), (math.abs((if J.T(v.shuv) then v.shuv else 0)) / 300), math.abs((if J.T(v.pitch) then v.pitch else 0)), 1)
local dur = K.reach
if not (grab and grab ~= 0 and grab ~= "") then dur = (if J.T(v.dur) then v.dur else clamp((K.short + (0.11 * (turns - 1))), K.short, K.long))
if (math.abs((if J.T(v.body) then v.body else 0)) > 90) then dur = math.max(dur, ((math.abs(v.body) / 360) * 0.52))
end
dur = math.max((K.tight * math.max(1, (turns * 0.62))), math.min(dur, ((leftT - 0.1) * 0.92)))
end
S.trick = {def = def, t = 0, dur = dur, p = 0, caught = false, hold = grab, kind = (if (grab and grab ~= 0 and grab ~= "") then "grab" else (if J.T(v.late) then "late" else "flip")), by = q.kind, special = (not not J.T(q.special))}
m.bodyTo = body
m.bodyAt = 0
m.bodyP0 = 0
m.fly.extra = body
if (body and body ~= 0 and body ~= "") then m.fly.used = true
end
m.startTime = S.time
m.bus.emit("trick", {def = def, kind = S.trick.kind, instead = (not not J.T(q.instead))}) end
tricks = function(m, I, dt, leftT) local S = m.S
local T = m.T
local A = m.A
local K = T.trick
local F = m.fly
local t = S.trick
if ((((J.T(I.pressed.flip) or J.T(I.pressed.grab)) or J.T(I.pressed.special)) and (math.abs(I.x) > 0.25)) and not (((if J.T(F.spun) then F.spun else 0) > 0.12) or (math.abs(F.w) > 3.5))) then F.hush = true
F.w = (F.w * 0.3)
if (math.abs(F.yaw) < 0.4) then F.used = false
end
end
if (((J.T(I.pressed.grab) and (t and t ~= 0 and t ~= "")) and (t.kind == "foot")) and ((S.time - (if J.T(m.taps.foot) then m.taps.foot.t else -9)) < K.twoTap)) then _t3.secondFoot(m, I)
return
end
for _, kind in J.each({[0] = "flip", "grab"}) do if J.T(I.pressed[kind]) then local q = bufferTrick(m, kind, I)
if ((((((t and t ~= 0 and t ~= "") and (t.by == kind)) and (q.taps == 2)) and (t.p < 0.45)) and ((S.time - m.startTime) < K.twoTap)) and not J.T(q.special)) then local def = pick(m, kind, q.dir, 2)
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
if ((J.T(I.pressed.special) and not J.T(I.pressed.flip)) and not J.T(I.pressed.grab)) then local def = pick(m, "special", I.dir)
if (def and def ~= 0 and def ~= "") then if J.m_test(J.regex("grind|slide|lip|^plant", ""), def.family) then m.want = {def = def, t = 1.2}
else m.next = {kind = (if (def.family == "grab") then "grab" else "flip"), dir = I.dir, def = def, special = true, t = (S.time + K.wait)}
end
end
end
if J.T(m.next) then if (S.time > m.next.t) then m.next = nil
elseif (((F.t > 0.03) and (leftT > 0.16)) and ((not (t and t ~= 0 and t ~= "") or J.T((if (t.kind == "grab") then (not J.T(t.hold)) else t.caught))) or ((t.kind == "foot") and (t.p > 0.6)))) then local q = m.next
m.next = nil
startTrick(m, q, leftT)
t = S.trick
end
end
if not (t and t ~= 0 and t ~= "") then return
end
t.t = (t.t + dt)
if (t.kind == "grab") then local keep = (if J.T(t.special) then J.either((if J.T(I.special) then I.special else I.grab), (t.t < 0.5)) else (if J.T(I.grab) then I.grab else (t.t < 0.24)))
if (J.T(t.hold) and (not (keep and keep ~= 0 and keep ~= "") or ((leftT < 0.15) and (m.level ~= "real")))) then t.hold = false
end
if J.T(t.hold) then t.p = math.min(1, (t.p + (dt / K.reach)))
if (t.p >= 1) then t.caught = true
end
else t.p = math.max(0, (t.p - (dt / K.letGo)))
if (t.p <= 0) then S.trick = nil
end
end
elseif (t.kind == "foot") then if not J.T(F.whole) then F.whole = math.max(0.25, (leftT - 0.1))
local b = (rad(J.either(((if J.T(t.def.move) then t.def.move else {})).body, 0)) * bodySign(S))
m.bodyTo = b
m.bodyAt = 0
m.bodyP0 = t.p
F.extra = b
if (b and b ~= 0 and b ~= "") then F.used = true
end
end
t.p = math.min(1, (t.p + ((dt * 0.75) / F.whole)))
if ((t.p > 0.9) and not J.T(t.caught)) then t.caught = true
t["end"] = t.t
m.bus.emit("catch", {def = t.def})
end
else local need = ((1 - t.p) * t.dur)
local have = (leftT - 0.07)
local k = (if (need > have) then clamp((need / math.max(0.02, have)), 1, A.hurry) else 1)
t.p = math.min(1, (t.p + ((dt / t.dur) * k)))
if ((t.p >= K.caughtAt) and not J.T(t.caught)) then t.caught = true
t["end"] = t.t
m.bus.emit("catch", {def = t.def})
end
end
if J.T(m.bodyTo) then local at = (m.bodyTo * smooth((m.bodyP0 + 0.02), 0.96, (if (t.kind == "grab") then math.min(1, (t.t / 0.6)) else t.p)))
if (math.abs(at) > math.abs(m.bodyAt)) then turnBody(m, (at - m.bodyAt))
m.bodyAt = at
F.extra = (m.bodyTo - at)
end
end
if (((J.T(S.trick) and (t.kind ~= "grab")) and (t.p >= 1)) and ((t.t - t["end"]) > K.keep)) then S.trick = nil
end
if not J.T(S.trick) then m.bodyTo = 0
F.extra = 0
end end
meet = function(m, from, I, dt) local f, a
local S = m.S
local T = m.T
local W = m.W
local p = m.p
local F = m.fly
local h = W.hit
local U = (if ((J.T(F.land) and (F.land.n[1] > 0.3)) and (F.land.t < 0.4)) then F.land.n else (if (m.n[1] > 0.4) then m.n else UP))
local vh = {[0] = m.vel[0], 0, m.vel[2]}
local vl = v3.len(vh)
if ((vl > 0.3) and (F.t > 0.03)) then local d = v3.mul(vh, (1 / vl))
for _, up in J.each({[0] = 0.1, 0.75}) do if ((J.T(W.cast(((p[0] + (m.n[0] * up)) - (d[0] * 0.1)), (p[1] + (m.n[1] * up)), ((p[2] + (m.n[2] * up)) - (d[2] * 0.1)), d[0], 0, d[2], (0.38 + (vl * dt)))) and (h.fy < 0.45)) and (h.ny < 0.5)) then local f = {[0] = h.fx, h.fy, h.fz}
local hp = {[0] = h.x, h.y, h.z}
local hh = {[0] = h.nx, h.ny, h.nz}
if (((((up < 0.2) and J.T(F.land)) and (F.land.t < 0.12)) and (F.land.n[1] > 0.3)) and (dot(hh, F.land.n) > 0.5)) then continue
end
if (up < 0.2) then local top = (if (J.T(W.cast((hp[0] + (d[0] * 0.08)), (p[1] + 0.6), (hp[2] + (d[2] * 0.08)), 0, -1, 0, 0.7)) and (h.ny > 0.8)) then (h.y - p[1]) else 9)
if ((top < (0.03 + m.A.below)) and (-(dot(f, d)) > 0.3)) then local v = {[0] = m.vel[0], math.max(m.vel[1], 0.5), m.vel[2]}
shift(m, {[0] = p[0], ((p[1] + math.max(0, top)) + 0.03), p[2]}, m.q, v, 18)
m.vel = v
F.look = 0
return
end
end
if J.T(_t4.hitWall(m, hh, hp, I)) then return
end
break
end
end
end
if ((F.t < 0.1) and (dot(m.vel, U) > 0.6)) then return
end
f = ahead(m)
a = T.board.axle
local best = nil
for _, s in J.each({[0] = 0, a, -a, n = 3}) do if ((((s and s ~= 0 and s ~= "") and ((dot(f, m.vel) * s) < 0)) and (F.t < 0.4)) and not J.T(F.popped)) then continue
end
local x = (p[0] + (f[0] * s))
local y = (p[1] + (f[1] * s))
local z = (p[2] + (f[2] * s))
if not J.T(W.cast((x + (U[0] * 0.4)), (y + (U[1] * 0.4)), (z + (U[2] * 0.4)), -(U[0]), -(U[1]), -(U[2]), 0.4)) then continue
end
local n = {[0] = h.nx, h.ny, h.nz}
if ((dot(n, U) < 0.35) or (dot(m.vel, n) > 0.25)) then continue
end
local hit = {h = (0.4 - h.t), n = n, s = s, mat = h.mat, p = {[0] = (h.x - (f[0] * s)), (h.y - (f[1] * s)), (h.z - (f[2] * s))}}
if (s == 0) then best = hit
break
end
if ((hit.h > 0.05) and (not (best and best ~= 0 and best ~= "") or (hit.h > best.h))) then best = hit
end
end
if not (best and best ~= 0 and best ~= "") then if (J.T(F.glide) or not J.T(blocked(m, from))) then return
end
local n = {[0] = h.nx, h.ny, h.nz}
if (n[1] < 0.3) then if (F.t > 0.05) then _t4.hitWall(m, n, {[0] = h.x, h.y, h.z}, I)
end
return
end
best = {n = n, mat = h.mat, p = {[0] = h.x, h.y, h.z}, s = 0, h = 0}
end
if J.T(best.s) then local q = mad(best.p, f, best.s)
best.p = (if J.T(W.cast((q[0] + (U[0] * 0.4)), (q[1] + (U[1] * 0.4)), (q[2] + (U[2] * 0.4)), -(U[0]), -(U[1]), -(U[2]), 0.5)) then {[0] = h.x, h.y, h.z} else q)
end
if (not J.T(F.glide) and (F.t > 0.1)) then local e
e = J.m_find(W.edgesNear(best.p, 0.16), function(e) return (e.edge.type == "rail") end)
if (e and e ~= 0 and e ~= "") then if (J.T(m.A.auto) and J.T(_t4.lockNear(m, I, 0.5, false, true))) then return
end
if not J.T(m.A.auto) then S.vel = m.vel
return _t5.bail(m, "rail")
end
end
end
touch(m, best, I) end
touch = function(m, hit, I) local late, flip
local S = m.S
local T = m.T
local A = m.A
local F = m.fly
local n = hit.n
local v = m.vel
local vn = math.max(0, -(dot(v, n)))
local vt = mad(v, n, -(dot(v, n)))
local speed = v3.len(vt)
local f = norm(flat(quat.rot(quat.between(m.n, n), ahead(m)), n))
local quiet = F.glide
local t = S.trick
local travel = S.travel
local miss = 0
if (speed > 0.25) then travel = (if (dot(f, vt) >= 0) then 1 else -1)
miss = math.acos(clamp((math.abs(dot(f, vt)) / speed), 0, 1))
end
local tilt = math.acos(clamp(dot(m.n, n), -1, 1))
flip = (if (t and t ~= 0 and t ~= "") then ((t.kind == "flip") or (t.kind == "late")) else t)
if not (quiet and quiet ~= 0 and quiet ~= "") then local cause = nil
if ((flip and flip ~= 0 and flip ~= "") and (t.p < A.caught)) then cause = "uncaught"
elseif ((((t and t ~= 0 and t ~= "") and (t.kind == "grab")) and J.T(t.hold)) and (m.level == "real")) then cause = "grab"
elseif (((miss > A.yaw) and (speed > 1.6)) and not (J.T(F.letGo) and (m.level == "easy"))) then cause = "sideways"
elseif (tilt > A.tilt) then cause = "tilt"
elseif (vn > A.impact) then cause = "slam"
end
if (cause and cause ~= 0 and cause ~= "") then S.vel = v
m.p = mad(hit.p, n, 0.03)
return _t5.bail(m, cause, {n = n, mat = hit.mat})
end
end
m.fly = nil
m.n = n
m.mat = hit.mat
shift(m, J.join(J.list(hit.p)), quat.look(f, n), nil, 20)
m.dpv = {[0] = 0, 0, 0}
do local d = dot(m.dp, n)
if (d < 0) then m.dp = mad(m.dp, n, -d)
end end
m.dir = (if (speed > 0.05) then v3.mul(vt, (1 / speed)) else v3.mul(f, travel))
S.travel = travel
m.slip = angleAbout(v3.mul(m.dir, travel), f, n)
m.v = (speed * (if ((quiet and quiet ~= 0 and quiet ~= "") or (miss < 0.36)) then 1 else lerp(0.92, 0.55, smooth(0.36, 1.1, miss))))
S.ground = {n = n, mat = hit.mat, slope = math.acos(clamp(n[1], -1, 1)), vert = false, wall = false}
m.bendRate = 0
m.loadNow = 1
m.backT = 0
S.vel = v3.mul(m.dir, m.v)
S.speed = m.v
S.spin = 0
if (quiet and quiet ~= 0 and quiet ~= "") then if (vn > 1.2) then m.load = (m.load + (vn * 0.3))
end
return
end
late = (if (flip and flip ~= 0 and flip ~= "") then (not J.T(t.caught)) else flip)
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
m.bus.emit("land", {quality = quality, v = vn, mat = hit.mat, pos = J.join(J.list(hit.p)), airT = F.t})
m.landGrind = (if J.T(I.grind) then (n[1] < 0.96) else I.grind)
if ((J.T(I.grind) and (n[1] > 0.9)) and (m.v > 0.8)) then _t3.startManual(m, I)
elseif (J.T(m.late) and ((S.time - m.late) < (T.pop.buffer + 0.05))) then m.late = 0
m.queue = {t = 0.05, none = true}
end
if J.T(I.ollie) then m.bufHeld = true
end end
dot = v3.dot
cross = v3.cross
norm = v3.norm
flat = v3.flat
mad = v3.mad
level = function(d) return norm({[0] = d[0], 0, d[2]}) end
fallTime = function(vy, dy, g) local q = ((vy * vy) + ((2 * g) * dy))
return (if (q < 0) then 0 else ((vy + math.sqrt(q)) / g)) end
bufferTrick = function(m, kind, I) return {kind = kind, dir = I.dir, taps = (if J.T(I.taps) then I.taps else _t3.taps(m, kind)), special = I.special} end
local out = require(script.Parent.Parent.links)("sim/air")
out.launch = launch
out.takeoff = takeoff
out.back = back
out.predict = predict
out.air = air
out.bufferTrick = bufferTrick
out.touch = touch
return out
