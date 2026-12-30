--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/foot.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function quat_y(r) return {[0] = 0, math.sin((r / 2)), 0, (math.cos((r / 2)))} end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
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
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function v3_dist(a, b) return J_hypot3((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) end
local function v3_lerpTo(o, a, b, t) o[0], o[1], o[2] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t)); return o end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function v3_flat(a, n) local d = v3_dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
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
local function quat_basisTo(o, x, y, z) local t = ((x[0] + y[1]) + z[2])
if (t > 0) then local s = (math.sqrt((t + 1)) * 2)
o[0], o[1], o[2], o[3] = ((y[2] - z[1]) / s), ((z[0] - x[2]) / s), ((x[1] - y[0]) / s), (s / 4); return o
end
if ((x[0] > y[1]) and (x[0] > z[2])) then local s = (math.sqrt((((1 + x[0]) - y[1]) - z[2])) * 2)
o[0], o[1], o[2], o[3] = (s / 4), ((y[0] + x[1]) / s), ((z[0] + x[2]) / s), ((y[2] - z[1]) / s); return o
end
if (y[1] > z[2]) then local s = (math.sqrt((((1 + y[1]) - x[0]) - z[2])) * 2)
o[0], o[1], o[2], o[3] = ((y[0] + x[1]) / s), (s / 4), ((z[1] + y[2]) / s), ((z[0] - x[2]) / s); return o
end
local s = (math.sqrt((((1 + z[2]) - x[0]) - y[1])) * 2)
o[0], o[1], o[2], o[3] = ((z[0] + x[2]) / s), ((z[1] + y[2]) / s), (s / 4), ((x[1] - y[0]) / s); return o end
local _quat_lookTo1 = {[0] = 0, 0, 0, 0}
local function quat_lookTo(o, fwd, up) local y = v3_norm(up)
local x = v3_norm(v3_crossTo(_quat_lookTo1, y, fwd))
return quat_basisTo(o, x, y, v3_crossTo(_quat_lookTo1, x, y)) end
local function v3_normTo(o, a) local l = J_hypot3(a[0], a[1], a[2])
if (l > 1e-9) then o[0], o[1], o[2] = (a[0] / l), (a[1] / l), (a[2] / l); return o else o[0], o[1], o[2] = 0, 0, 0; return o end end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local _k1 = {[0] = 0.4, 0.65, 0.95, 1.3}
local _k2 = {[0] = 0, 2}
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function _wrapAngle(a) a = math.fmod((a + 3.141592653589793), 6.283185307179586)
return (if (a < 0) then (a + 3.141592653589793) else (a - 3.141592653589793)) end
local function J_under(v) return math.ceil(v) - 1 end
local _k3 = {[0] = 0.8, (-0.8), 1.45, (-1.45)}
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
local yawOf = _t2.yawOf
local dirOf = _t2.dirOf
local mode = _t2.mode
local board = _t2.board
local shift = _t2.shift
local publish = _t2.publish
local ahead = _t2.ahead
local _t3 = require(script.Parent.Parent.links)("sim/air")
local _t4 = require(script.Parent.Parent.links)("sim/ride")
local touches = {}
local function clear(m) local S = m.S
if (J_T(S.hold) and (S.mode == "manual")) then _t4.endHold(m)
end
if J_T(S.grind) then m.bus.emit("grindEnd", {def = S.grind.def, t = S.grind.t, pos = J_copy(S.pos)})
end
if J_T(S.lip) then m.bus.emit("lipEnd", {def = (if J_T(S.hold) then S.hold.def else S.hold)})
end
if J_T(m.slideOn) then m.slideOn = false
m.bus.emit("slide", {on = false})
end
J.assign(S, J.all({air = nil, trick = nil, grind = nil, hold = nil, lip = nil, push = nil, drop = nil, revert = nil, wall = nil, climb = nil, ground = nil, crouch = 0, brake = 0, tuck = 0, slip = 0, slide = 0, pump = 0, lean = 0, balance = 0, balanceV = 0, spin = 0, plan = nil}, {"air", "trick", "grind", "hold", "lip", "push", "drop", "revert", "wall", "climb", "ground", "plan"}))
J.assign(m, J.all({fly = nil, guide = nil, wall = nil, queue = nil, next = nil, lipPop = nil, want = nil, foot = nil, charge = 0, bufHeld = false, slip = 0, turn = 0, away = false, pivoting = false, sliding = false, rough = 0, bodyTo = 0, late = 0, backT = 0, noLock = 0.2}, {"fly", "guide", "wall", "queue", "next", "lipPop", "want", "foot"})) end
local function mount(m) local S = m.S
local d = dirOf(m.yaw)
local speed = math.max(0, v3_dot(m.wv, d))
local air = m.air
S.walk = nil
S.climb = nil
board(m, "feet")
m.n = J_copy(UP)
S.travel = 1
S.pop = -1
m.q = quat_y(m.yaw)
m.charge = 0
if (air and air ~= 0 and air ~= "") then m.vel = {[0] = m.wv[0], m.vy, m.wv[2]}
m.dir = d
m.v = speed
_t3.takeoff(m, {quiet = true})
m.bus.emit("dropIn", {kind = "caveman"})
return
end
local n = (if (J_T(m.groundN) and (m.groundN[1] > 0.3)) then J_copy(m.groundN) else J_copy(UP))
m.n = n
local along = v3_norm(v3_flatTo(_s1, d, n))
shift(m, m.p, quat_look(along, n), nil, 12)
m.dir = along
m.v = (speed + 0.7)
mode(m, "ride")
S.modeT = 0
m.load = 1
m.loadNow = 1
S.ground = {n = n, mat = (if J_T(m.mat) then m.mat else "concrete"), slope = math.acos(_clamp(n[1], -1, 1)), vert = false, wall = false}
for _, e in J_each(m.W.edgesNear(m.p, 0.55)) do if ((((e.edge.type == "coping") and (math.abs((e.p[1] - m.p[1])) < 0.15)) and (v3_dot(m.W.edgeAt(e.edge, e.u).out, d) > 0.4)) and J_T(_t4.startDrop(m, e.edge, e.u, {kind = "drop-in"}))) then return
end
end end
local function carryOn(m, cause, on) local S = m.S
local W = m.W
local h = W.hit
if (S.mode == "walk") then return
end
local v = J_copy((if ((on and on ~= 0 and on ~= "") and J_T(on.n)) then S.vel else m.vel))
local k = (if (cause == "wall") then 0.25 else 1)
local fast = J_hypot2(v[0], v[2])
m.yaw = yawOf((if (fast > 0.6) then {[0] = v[0], 0, v[2]} else ahead(m)))
clear(m)
local p = m.p
local ground = (if ((v[1] < 2) and J_T(W.cast(p[0], (p[1] + 0.8), p[2], 0, -1, 0, 1.2))) then (h.ny > 0.3) else false)
m.wv = {[0] = (v[0] * k), 0, (v[2] * k)}
m.vy = math.max(0, v[1])
m.air = (not (ground and ground ~= 0 and ground ~= ""))
m.groundN = nil
if (ground and ground ~= 0 and ground ~= "") then m.p = {[0] = h.x, h.y, h.z}
m.groundN = {[0] = h.nx, h.ny, h.nz}
m.mat = h.mat
end
mount(m)
S.land = {t = 0, v = 1, quality = "sketchy"} end
local function bail(m, cause, on) local S = m.S
if (S.mode == "bail") then return
end
if (J_T(m.boss) and J_T(m.boss.never)) then return carryOn(m, cause, on)
end
local u = m.n
local vert = (function() local _t5 = ((not not ((J_T(m.fly) and J_T(m.fly.plan)) and (m.fly.plan.kind == "vert"))) or (if ((on and on ~= 0 and on ~= "") and J_T(on.n)) then (on.n[1] < 0.75) else false)); return if J_T(_t5) then _t5 else (if (J_T(S.ground) and J_T(S.ground.n)) then (S.ground.n[1] < 0.75) else false) end)()
local spin = v3_add(v3_mulTo(_s1, u, _clamp(((if J_T(m.fly) then m.fly.w else S.spin) * 0.6), -8, 8)), v3_mulTo(_s2, v3_crossTo(_s3, UP, S.vel), (if (cause == "wall") then -0.25 else 0.35)))
local vel = J_copy(S.vel)
local v = v3_len(vel)
clear(m)
S.walk = nil
m.hurry = false
m.fallN = (if ((on and on ~= 0 and on ~= "") and J_T(on.n)) then J_copy(on.n) else J_copy(u))
m.vel = J_copy(vel)
m.tracked = -9
if not (on and on ~= 0 and on ~= "") then m.p = J_copy(m.p)
end
if (cause == "wall") then local d = v3_norm(J_set3(_s1, vel[0], 0, vel[2]))
m.vel = v3_mad(vel, d, (-v * 1.12))
end
mode(m, "bail")
board(m, "loose")
S.bail = {t = 0, cause = cause, vel = J_copy(m.vel), spin = spin, knee = (if (vert and vert ~= 0 and vert ~= "") then (cause ~= "slam") else vert), n = m.fallN}
m.bus.emit("bail", {cause = cause, v = v, pos = J_copy(S.pos)}) end
local function getup(m, lying) local S = m.S
local W = m.W
if (S.mode ~= "bail") then return
end
local p = (if (lying and lying ~= 0 and lying ~= "") then J_copy(lying.pos) else J_copy(m.p))
local yaw = (if (lying and lying ~= 0 and lying ~= "") then lying.yaw else yawOf(ahead(m)))
local h = W.hit
if (J_T(W.cast(p[0], (p[1] + 0.8), p[2], 0, -1, 0, 3)) and (h.ny > 0.1)) then p = {[0] = h.x, h.y, h.z}
end
S.bail = nil
m.p = p
m.yaw = yaw
m.wv = {[0] = 0, 0, 0}
m.vy = 0
m.n = J_copy(UP)
m.q = quat_y(yaw)
m.vel = {[0] = 0, 0, 0}
S.vel = {[0] = 0, 0, 0}
S.speed = 0
publish(m, 0, true)
mode(m, "getup")
S.walk = {speed = 0, yaw = yaw, air = false, run = false}
m.bus.emit("getup", {faceUp = (if (lying and lying ~= 0 and lying ~= "") then lying.faceUp else true)}) end
local function bailStep(m, I, dt) local S = m.S
local T = m.T
local W = m.W
local B = S.bail
local h = W.hit
B.t = (B.t + dt)
if ((S.time - m.tracked) > 0.1) then local n = m.fallN
m.vel[1] = (m.vel[1] - (T.g * dt))
local q = v3_mad(m.p, m.vel, dt)
local d = v3_sub(q, m.p)
local l = v3_len(d)
if (J_T(W.cast((q[0] + (n[0] * 0.5)), (q[1] + (n[1] * 0.5)), (q[2] + (n[2] * 0.5)), -(n[0]), -(n[1]), -(n[2]), 0.52)) and (h.ny > -0.2)) then local k = {[0] = h.nx, h.ny, h.nz}
local into = v3_dot(m.vel, k)
local to = {[0] = h.x, h.y, h.z}
if (v3_dist(to, q) > 0.08) then m.p = q
shift(m, to, m.q, nil, 14)
else m.p = to
end
m.fallN = v3_norm(v3_lerpTo(_s1, n, k, 0.5))
if (into < 0) then m.vel = v3_mad(m.vel, k, -into)
local v = v3_len(m.vel)
local rub = ((((if J_T(B.knee) then 0.3 else 0.62) * T.g) * dt) * _clamp((k[1] + (math.abs(into) * 2)), 0.1, 6))
m.vel = v3_mul(m.vel, (if (v > rub) then (1 - (rub / v)) else 0))
end
elseif ((l > 0.000001) and J_T(W.cast((m.p[0] + (n[0] * 0.05)), (m.p[1] + (n[1] * 0.05)), (m.p[2] + (n[2] * 0.05)), (d[0] / l), (d[1] / l), (d[2] / l), (l + 0.15)))) then local k = {[0] = h.nx, h.ny, h.nz}
local into = v3_dot(m.vel, k)
if (into < 0) then m.vel = v3_mad(m.vel, k, (-into * 1.2))
end
if (k[1] > 0.3) then m.p = {[0] = h.x, h.y, h.z}
m.fallN = k
end
else m.p = q
m.fallN = v3_norm(v3_lerpTo(_s1, n, UP, 0.02))
end
S.vel = J_copy(m.vel)
S.speed = v3_len(m.vel)
local go = v3_flat(m.vel, m.fallN)
if (v3_len(go) > 0.6) then m.q = quat_slerp(m.q, quat_lookTo(_s1, v3_normTo(_s2, go), m.fallN), _clamp((dt * 9), 0, 1))
else m.q = quat_slerp(m.q, quat_lookTo(_s1, v3_flatTo(_s2, ahead(m), m.fallN), m.fallN), _clamp((dt * 9), 0, 1))
end
if ((B.t > T.bail.longest) or ((B.t > 1.3) and (S.speed < 0.35))) then return getup(m)
end
elseif (B.t > 9) then return getup(m)
end
if ((B.t > T.bail.least) and (J_T(I.pressed.board) or J_T(I.pressed.ollie))) then m.hurry = I.pressed.board
getup(m)
end end
local function drop(m) board(m, "drop")
m.bus.emit("boardDown", {}) end
local function getupStep(m, I, dt) local S = m.S
local T = m.T
if J_T(I.pressed.board) then m.hurry = true
end
if ((S.modeT > (if J_T(m.hurry) then 0.08 else 0.45)) and (S.board == "loose")) then S.blink = m.hurry
board(m, "fly")
end
if ((S.board == "fly") and (S.boardT > (if J_T(S.blink) then 0.2 else 0.5))) then S.blink = false
board(m, "hand")
m.bus.emit("boardHand", {})
end
if ((S.modeT > (T.bail.getup * (if J_T(m.hurry) then 0.75 else 1))) and (S.board == "hand")) then mode(m, "walk")
m.steps = 0
if J_T(m.hurry) then m.hurry = false
drop(m)
end
end end
local function boardButton(m, I) local S = m.S
if ((S.mode == "bail") or (S.mode == "getup")) then return
end
local quick = ((S.time - (if m.asked ~= nil then m.asked else -9)) < 0.75)
m.asked = S.time
if ((quick and (S.mode ~= "walk")) and J_T(m.got)) then return
end
m.got = (S.mode == "walk")
if (S.mode == "walk") then if (S.board == "hand") then drop(m)
elseif (S.board == "loose") then S.blink = true
board(m, "fly")
end
return
end
local vel = (if J_T(m.fly) then J_copy(m.vel) else J_copy(S.vel))
local flying = ((not not J_T(m.fly)) or J.m_includes({[0] = "grind", "lip", "plant", "wall"}, S.mode))
local k = J_hypot2(vel[0], vel[2])
local run = (if (k > 0.05) then v3_mul(J_set3(_s1, vel[0], 0, vel[2]), (math.min((k * 0.85), 4.6) / k)) else {[0] = 0, 0, 0})
local face = v3_flat(ahead(m), UP)
local dir = (if (k > 0.8) then run else (if (v3_len(face) > 0.2) then v3_mul(face, S.travel) else {[0] = -(m.n[0]), 0, -(m.n[2])}))
local n = m.n
clear(m)
m.yaw = yawOf(dir)
m.wv = run
m.vy = (if flying then vel[1] else math.min(vel[1], 1.5))
m.air = flying
m.fell = m.p[1]
m.n = J_copy(UP)
m.steps = 0
shift(m, (if flying then m.p else v3_mad(m.p, n, (if (n[1] < 0.6) then 0.12 else 0))), quat_y(m.yaw), nil, (if (S.travel < 0) then 9 else 13))
m.dpv = {[0] = 0, 0, 0}
mode(m, "walk")
S.walk = {speed = math.min(k, 4.6), yaw = m.yaw, air = flying, run = (k > 2.5)}
board(m, "hand")
m.bus.emit("boardHand", {}) end
local function climbing(m, dt) local S = m.S
local C = S.climb
C.t = math.min(C.dur, (C.t + dt))
local s = (C.t / C.dur)
local y = _smooth(0, 0.72, s)
local a = _smooth(0.45, 1, s)
m.p = {[0] = (C.from[0] + ((C.to[0] - C.from[0]) * a)), (C.from[1] + (C.up * y)), (C.from[2] + ((C.to[2] - C.from[2]) * a))}
local q = quat_y(m.yaw)
m.q = quat_slerp(m.q, q, _clamp((dt * 10), 0, 1))
S.vel = {[0] = 0, (C.up / C.dur), 0}
S.speed = 0.6
S.walk = {speed = 0.3, yaw = m.yaw, air = false, run = false}
if (C.t >= C.dur) then S.climb = nil
m.groundN = J_copy(UP)
m.air = false
m.p = J_copy(C.to)
end end
local function settle(m, p, fy) if (math.abs((fy - p[1])) > 0.05) then m.p = J_copy(p)
shift(m, {[0] = p[0], fy, p[2]}, m.q, nil, 16)
m.dpv = {[0] = 0, 0, 0}
end
p[1] = fy end
local function climbUp(m, p, dir) local touches = touches
local S = m.S
local T = m.T
local W = m.W
local K = T.walk
local h = W.hit
for _, d in J_next, _k1, -1 do local x = (p[0] + (dir[0] * d))
local z = (p[2] + (dir[2] * d))
if (not J_T(W.cast(x, ((p[1] + K.climb) + 0.3), z, 0, -1, 0, (K.climb + 0.3))) or (h.ny < 0.9)) then continue
end
local up = (h.y - p[1])
local to = {[0] = h.x, h.y, h.z}
if ((up < (K.step * 0.8)) or (up > K.climb)) then continue
end
if J_T(W.sphere({[0] = x, (to[1] + 0.95), z}, 0.2, touches)) then continue
end
local dur = (K.climbTime * _clamp((0.45 + (up * 0.5)), 0.6, 1.4))
S.climb = {t = 0, dur = dur, up = up, from = J_copy(p), to = to}
m.air = false
m.vy = 0
m.wv = {[0] = 0, 0, 0}
m.p = p
m.pressT = 0
m.yaw = math.atan2(dir[0], dir[2])
return true
end
return false end
local function walk(m, I, dt) local touches = touches
local S = m.S
local T = m.T
local W = m.W
local K = T.walk
local h = W.hit
if ((S.board == "fly") and (S.boardT > (if J_T(S.blink) then 0.2 else 0.45))) then S.blink = false
board(m, "hand")
m.bus.emit("boardHand", {})
end
if ((S.board == "drop") and (S.boardT > K.drop)) then return mount(m)
end
if J_T(S.climb) then return climbing(m, dt)
end
local big = math.min(1, J_hypot2(I.x, I.y))
local want = (if (big > 0.15) then (m.cam - math.atan2(I.x, I.y)) else nil)
local run = (big > 0.75)
local top = (if (big < 0.15) then 0 else (if run then (K.run * ((big * 0.6) + 0.4)) else (K.speed * (0.4 + (big * 0.8)))))
if (S.board == "drop") then top = math.max(top, v3_len(m.wv))
end
local dir = (if (want == nil) then {[0] = 0, 0, 0} else dirOf(want))
local g = (if J_T(m.air) then nil else m.groundN)
local slide = nil
if ((g and g ~= 0 and g ~= "") and (g[1] < K.steep)) then local down = v3_norm(J_set3(_s1, g[0], 0, g[2]))
local up = -(v3_dot(dir, down))
if ((big > 0.15) and (up > 0.2)) then top = math.min(top, (K.slow * _clamp(((g[1] / K.steep) + 0.25), 0, 1)))
else slide = v3_mul(down, 1.5)
end
if (g[1] < 0.16) then slide = v3_mul(down, 1)
end
end
local goal = (if (slide and slide ~= 0 and slide ~= "") then v3_add(v3_mulTo(_s1, dir, (top * 0.5)), slide) else v3_mul(dir, top))
local rate = (if J_T(m.air) then 1.6 else (if ((S.modeT < 0.6) and (big < 0.15)) then 3.5 else K.quick))
for _, i in J_next, _k2, -1 do m.wv[i] = _damp(m.wv[i], goal[i], rate, dt)
end
local speed = J_hypot2(m.wv[0], m.wv[2])
if (want ~= nil) then m.yaw = (m.yaw + _clamp(((_wrapAngle((want - m.yaw)) * K.turn) * dt), (-11 * dt), (11 * dt)))
end
local p = {[0] = (m.p[0] + (m.wv[0] * dt)), m.p[1], (m.p[2] + (m.wv[2] * dt))}
local held = 0
for _, c in J_next, {[0] = (K.step + K.radius), 1.45, n = 2}, -1 do local k = W.sphere({[0] = p[0], (p[1] + c), p[2]}, K.radius, touches)
for i = 0, J_under(k) do local t = touches[i]
local f = {[0] = t.n[0], 0, t.n[2]}
local l = J_hypot2(f[0], f[2])
if (((t.n[1] > 0.6) or (t.n[1] < -0.8)) or (l < 0.3)) then continue
end
local a = math.min((t.depth / l), 0.06)
p[0] = (p[0] + ((f[0] / l) * a))
p[2] = (p[2] + ((f[2] / l) * a))
local into = (((m.wv[0] * f[0]) + (m.wv[2] * f[2])) / l)
if (into < 0) then m.wv[0] = (m.wv[0] - ((f[0] / l) * into))
m.wv[2] = (m.wv[2] - ((f[2] / l) * into))
held = math.max(held, -into)
end
end
end
local deep = (if J_T(m.air) then math.max(0.02, ((-(m.vy) * dt) + 0.02)) else 0.32)
local high = (K.step + 0.01)
local function floor(x, z, lift) return (if J_T(W.cast(x, (p[1] + lift), z, 0, -1, 0, (lift + deep))) then (h.ny > 0.12) else false) end
local found = floor(p[0], p[2], (K.step + 0.4))
if ((found and found ~= 0 and found ~= "") and ((h.y - p[1]) > high)) then local dx = (p[0] - m.p[0])
local dz = (p[2] - m.p[2])
local way = nil
for _, a in J_next, _k3, -1 do local c = math.cos(a)
local s = math.sin(a)
local x = (m.p[0] + (((dx * c) + (dz * s)) * c))
local z = (m.p[2] + (((dz * c) - (dx * s)) * c))
found = floor(x, z, (K.step + 0.4))
if (not (found and found ~= 0 and found ~= "") or ((h.y - p[1]) <= high)) then way = {[0] = x, z}
break
end
end
if (way and way ~= 0 and way ~= "") then p[0] = way[0]
p[2] = way[1]
else p[0] = m.p[0]
p[2] = m.p[2]
found = floor(p[0], p[2], (K.step + 0.4))
if (((found and found ~= 0 and found ~= "") and ((h.y - p[1]) > high)) and not J_T(floor(p[0], p[2], K.step))) then found = floor(p[0], p[2], (K.step + 0.4))
end
end
held = math.max(held, speed)
m.wv[0] = ((p[0] - m.p[0]) / dt)
m.wv[2] = ((p[2] - m.p[2]) / dt)
end
local fy = h.y
local fn = (if (found and found ~= 0 and found ~= "") then {[0] = h.nx, h.ny, h.nz} else nil)
local rise = (if (found and found ~= 0 and found ~= "") then _clamp((-(((m.wv[0] * h.nx) + (m.wv[2] * h.nz))) / h.ny), -6, 6) else 0)
if J_T(m.air) then m.vy = (m.vy - (T.g * dt))
p[1] = (p[1] + (m.vy * dt))
if (m.vy < -0.1) then m.fell = math.max((if J_T(m.fell) then m.fell else -1000000000), p[1])
end
if (((found and found ~= 0 and found ~= "") and ((m.vy - math.max(0, rise)) <= 0.3)) and (p[1] <= (fy + 0.03))) then local v = -(m.vy)
m.air = false
settle(m, p, fy)
m.groundN = fn
m.vy = 0
if ((v > 9.6) and (fn[1] > 0.6)) then S.vel = {[0] = m.wv[0], -v, m.wv[2]}
m.p = p
return bail(m, "fall", {n = fn})
end
S.land = {t = 0, v = v, quality = "clean"}
m.bus.emit("footstep", {foot = "L", run = true, mat = h.mat})
m.wv = v3_mul(m.wv, (if (v > 5) then 0.5 else 0.9))
end
elseif (found and found ~= 0 and found ~= "") then settle(m, p, fy)
m.groundN = fn
m.mat = h.mat
else m.air = true
m.vy = 0
m.groundN = nil
m.fell = p[1]
end
if ((not J_T(m.air) and J_T(I.pressed.ollie)) and (S.board ~= "drop")) then m.air = true
m.vy = (math.sqrt(((2 * T.g) * K.jump)) + _clamp(rise, 0, 2.5))
m.groundN = nil
if ((g and g ~= 0 and g ~= "") and (g[1] < K.steep)) then m.wv[0] = (m.wv[0] + (g[0] * 1.5))
m.wv[2] = (m.wv[2] + (g[2] * 1.5))
end
end
if ((big > 0.5) and (((held > 0.5) or ((g and g ~= 0 and g ~= "") and (g[1] < 0.8))) or (J_T(m.air) and (held > 0.2)))) then m.pressT = ((if J_T(m.pressT) then m.pressT else 0) + dt)
if ((m.pressT > 0.12) and J_T(climbUp(m, p, dir))) then return
end
else m.pressT = 0
end
m.p = p
m.q = quat_y(m.yaw)
S.vel = {[0] = m.wv[0], (if J_T(m.air) then m.vy else 0), m.wv[2]}
S.speed = speed
m.load = _damp(m.load, (if J_T(m.air) then 0 else 1), 12, dt); S.load = m.load
S.walk = {speed = speed, yaw = m.yaw, air = (not not J_T(m.air)), run = (speed > 2.6)}
S.ground = (if J_T(m.air) then nil else {n = (if J_T(m.groundN) then m.groundN else UP), mat = m.mat, slope = 0, vert = false, wall = false})
if (not J_T(m.air) and (speed > 0.3)) then m.steps = ((if J_T(m.steps) then m.steps else 0) + ((speed * dt) / (if (speed > 2.6) then 1.15 else 0.72)))
if (m.steps > 1) then m.steps = (m.steps - 1)
m.stepL = (not J_T(m.stepL))
m.bus.emit("footstep", {foot = (if J_T(m.stepL) then "L" else "R"), run = (speed > 2.6), mat = m.mat})
end
end end
local function nearest(m) local b = nil
local d = math.huge
for _, s in J_each(m.spawns) do local q = v3_dist(s.pos, m.S.pos)
if (q < d) then d = q
b = s
end
end
return (if (b and b ~= 0 and b ~= "") then b else {pos = {[0] = 0, 0, 0}, yaw = 0}) end
local function put(m, s) local S = m.S
local W = m.W
clear(m)
local p = J_copy(s.pos)
local n = J_copy(UP)
if (J_T(W.cast(p[0], (p[1] + 1), p[2], 0, -1, 0, 4)) and (W.hit.ny > 0.8)) then p = {[0] = W.hit.x, W.hit.y, W.hit.z}
n = {[0] = W.hit.nx, W.hit.ny, W.hit.nz}
m.mat = W.hit.mat
end
m.p = p
m.n = n
m.dir = v3_norm(v3_flatTo(_s1, dirOf((if J_T(s.yaw) then s.yaw else 0)), n))
m.v = 0
m.vel = {[0] = 0, 0, 0}
m.q = quat_look(m.dir, n)
m.bendRate = 0
m.load = 1
m.loadNow = 1
m.soft = 15
J.assign(S, J.all({vel = {[0] = 0, 0, 0}, speed = 0, travel = 1, pop = -1, walk = nil, bail = nil, load = 1, land = {t = 9, v = 0, quality = "clean"}, popT = 9, ground = {n = n, mat = (if J_T(m.mat) then m.mat else "concrete"), slope = 0, vert = false, wall = false}}, {"walk", "bail"}))
m.hurry = false
m.foot = nil
mode(m, "ride")
S.modeT = 0
board(m, "feet")
publish(m, 0, true)
m.jumped = true
m.bus.emit("respawn", {pos = J_copy(p), yaw = (if J_T(s.yaw) then s.yaw else 0)}) end
local function respawn(m, i) local S = m.S
clear(m)
local s
if ((i == nil) or (i == nil)) then local old = J.m_filter(m.safe, function(q) return ((S.time - q.t) > 0.8) end)
s = (function() local _t6 = J.m_pop(old); return if J_T(_t6) then _t6 else nearest(m) end)()
if J_T(s.p) then s = {pos = s.p, yaw = s.yaw}
end
m.safe = {}
else s = m.spawns[math.fmod((math.fmod(i, J_len(m.spawns)) + J_len(m.spawns)), J_len(m.spawns))]
end
put(m, (if (s and s ~= 0 and s ~= "") then s else {pos = {[0] = 0, 0, 0}, yaw = 0})) end
local out = require(script.Parent.Parent.links)("sim/foot")
out.clear = clear
out.bail = bail
out.bailStep = bailStep
out.getup = getup
out.getupStep = getupStep
out.boardButton = boardButton
out.walk = walk
out.respawn = respawn
out.put = put
return out
