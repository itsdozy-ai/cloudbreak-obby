--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/edges.js. Change that file, not this one.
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
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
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
local function v3_flat(a, n) local d = v3_dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local function v3_normTo(o, a) local l = J_hypot3(a[0], a[1], a[2])
if (l > 1e-9) then o[0], o[1], o[2] = (a[0] / l), (a[1] / l), (a[2] / l); return o else o[0], o[1], o[2] = 0, 0, 0; return o end end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function quat_toVec(q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then return {[0] = 0, 0, 0}
end
local a = ((2 * math.atan2(s, q[3])) / s)
return {[0] = (q[0] * a), (q[1] * a), (q[2] * a)} end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_yTo(o, r) o[0], o[1], o[2], o[3] = 0, math.sin((r / 2)), 0, math.cos((r / 2)); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _s4 = {[0] = 0, 0, 0, 0}
local _s5 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
local angleAbout = _t2.angleAbout
local mode = _t2.mode
local shift = _t2.shift
local shownTurn = _t2.shownTurn
local pick = _t2.pick
local balance = _t2.balance
local startBalance = _t2.startBalance
local ahead = _t2.ahead
local deg = _t2.deg
local _t3 = require(script.Parent.Parent.links)("sim/air")
local _t4 = require(script.Parent.Parent.links)("sim/ride")
local _t5 = require(script.Parent.Parent.links)("sim/foot")
local function isLip(d) return J.m_test(J.regex("^(lip|plant)$", ""), d.family) end
local function isGrind(d) return J.m_test(J.regex("^(grind|slide)$", ""), d.family) end
local function turn(d, a, b) return (if (v3_dot(a, b) > 0.99999) then d else quat_rot(quat_betweenTo(_s1, a, b), d)) end
local function sideOf(m, e, at, z) local x = v3_cross(UP, z)
local from = (if J_T(m.fly) then m.fly.from else m.p)
local s = v3_dot(v3_subTo(_s1, e.p, from), x)
if ((math.abs(s) < 0.12) or (e.edge.type == "coping")) then local o = -(v3_dot(at.out, x))
if (math.abs(o) > 0.3) then s = o
end
end
return (if (s >= 0) then 1 else -1) end
local function leave(m) local S = m.S
if J_T(S.hold) then _t4.endHold(m)
end
m.fly = nil
m.guide = nil
m.lipPop = nil
m.queue = nil
m.next = nil
m.foot = nil
m.charge = 0
m.bodyTo = 0
S.air = nil
S.trick = nil
S.push = nil
S.drop = nil
S.revert = nil
S.crouch = 0
m.slip = 0
S.slip = 0
S.slide = 0 end
local function startLip(m, e, def) local S = m.S
local at = m.W.edgeAt(e.edge, e.u)
local o = v3_norm(J_set3(_s1, at.out[0], 0, at.out[2]))
if not J_T(v3_dot(o, o)) then return false
end
local z = v3_mul(o, -1)
local q = quat_look(z, UP)
local entry = angleAbout(z, v3_flat(ahead(m), UP), UP)
local plant = (def.family == "plant")
leave(m)
shift(m, J_copy(at.p), q, {[0] = 0, 0, 0}, 13)
m.n = J_copy(UP)
m.dir = o
m.v = 0
S.travel = 1
S.ground = nil
S.vel = {[0] = 0, 0, 0}
S.speed = 0
S.spin = 0
mode(m, (if plant then "plant" else "lip"))
S.hold = {def = def, t = 0}
S.lip = {edge = e.edge, u = e.u, entry = entry}
startBalance(m)
m.bus.emit("lipStart", {def = def, pos = J_copy(at.p)})
return true end
local function startGrind(m, e, at, def, vt, side) local S = m.S
local T = m.T
local vh = J_hypot2(m.vel[0], m.vel[2])
local z = v3_mul(at.tan, (if (v3_dot(ahead(m), at.tan) < 0) then -1 else 1))
local q = quat_look(z, v3_normTo(_s1, v3_flatTo(_s2, at.up, z)))
local entry = angleAbout(z, ahead(m), at.up)
local was = shownTurn(m)
leave(m)
m.along = (math.sign(vt) * math.min(_lerp(math.abs(vt), vh, 0.4), (vh + 0.5)))
m.faces = (if (v3_dot(z, at.tan) < 0) then -1 else 1)
local vel = v3_mul(at.tan, m.along)
shift(m, J_copy(at.p), q, vel, T.grind.pull)
m.dr = quat_toVec(quat_mulTo(_s1, quat_mulTo(_s2, was, quat_yTo(_s3, -entry)), quat_invTo(_s3, q)))
mode(m, "grind")
S.travel = (if ((m.along * m.faces) >= 0) then 1 else -1)
S.grind = {def = def, edge = e.edge, u = e.u, side = side, entry = entry, balance = 0, t = 0}
startBalance(m, _clamp((entry * 0.15), -0.2, 0.2))
m.n = v3_norm(v3_flatTo(_s1, at.up, z))
S.load = 1
S.vel = vel
S.ground = nil
m.edgeMat = (if J_T(e.edge.mat) then e.edge.mat else (if ((e.edge.type == "rail") or (e.edge.type == "coping")) then "steel" else "concrete"))
m.bus.emit("grindStart", {def = def, edge = e.edge, pos = J_copy(at.p), mat = m.edgeMat})
return true end
local function lockNear(m, I, reach, riding, auto) if riding == nil then riding = false end
if auto == nil then auto = false end
local S = m.S
local T = m.T
local A = m.A
local W = m.W
local p = m.p
local vel = m.vel
local total = v3_len(vel)
local vh = J_hypot2(vel[0], vel[2])
local best = nil
if (m.noLock > 0) then return false
end
for _, e in J_each(W.edgesNear(p, (if (reach and reach ~= 0 and reach ~= "") then reach else A.reach))) do local E = e.edge
local coping = (E.type == "coping")
local dy = (p[1] - e.p[1])
local at = W.edgeAt(E, e.u)
local vt = v3_dot(vel, at.tan)
local stall = (coping and ((math.abs(vt) < 1.3) or (math.abs(vt) < (0.42 * total))))
if (if coping then (vel[1] > 4.4) else ((vel[1] > 0.9) and (not (auto and auto ~= 0 and auto ~= "")))) then continue
end
if (not (riding and riding ~= 0 and riding ~= "") and ((dy < -(A.below)) or (dy > (0.34 + (math.max(0, -(vel[1])) * 0.04))))) then continue
end
local away = J_hypot2((p[0] - e.p[0]), (p[2] - e.p[2]))
if ((((coping and not (riding and riding ~= 0 and riding ~= "")) and J_T(m.fly)) and J_T(m.fly.plan)) and (away > 0.45)) then continue
end
if not stall then if ((math.abs(vt) < 0.7) or (math.abs(vt) < (0.34 * vh))) then continue
end
if (not J_T(E.closed) and ((if (vt > 0) then (J_len(E) - e.u) else e.u) < 0.18)) then continue
end
end
if (not (best and best ~= 0 and best ~= "") or (e.d < best.e.d)) then best = {e = e, vt = vt, stall = stall}
end
end
if not (best and best ~= 0 and best ~= "") then return false
end
local e = best.e
local vt = best.vt
local stall = best.stall
local at = W.edgeAt(e.edge, e.u)
local face = ahead(m)
local side = sideOf(m, e, at, v3_norm(v3_mulTo(_s1, at.tan, (if (v3_dot(face, at.tan) < 0) then -1 else 1))))
local angle = deg(math.acos(_clamp(math.abs(v3_dot(v3_normTo(_s1, v3_flatTo(_s2, face, UP)), at.tan)), 0, 1)))
local more = {edge = e.edge, angle = angle, side = side, approach = (if ((side > 0) == (S.stance ~= "goofy")) then "backside" else "frontside")}
local special = (if (J_T(m.want) and J_T((if (stall and stall ~= 0 and stall ~= "") then isLip(m.want.def) else isGrind(m.want.def)))) then m.want.def else nil)
if ((not (special and special ~= 0 and special ~= "") and not J_T(I.grind)) and not (auto and auto ~= 0 and auto ~= "")) then return false
end
local def = (if (special and special ~= 0 and special ~= "") then special else pick(m, (if (stall and stall ~= 0 and stall ~= "") then "lip" else "grind"), I.dir, (if J_T(m.taps.grind) then m.taps.grind.n else 1), more))
if not (def and def ~= 0 and def ~= "") then return false
end
m.want = nil
if J_T(S.trick) then if (S.trick.kind == "grab") then S.trick.hold = false
elseif (S.trick.p < A.caught) then if (m.level == "real") then return false
end
end
if (not J_T(S.trick.caught) and (S.trick.kind ~= "grab")) then m.bus.emit("catch", {def = S.trick.def})
end
end
return (if (stall and stall ~= 0 and stall ~= "") then startLip(m, e, def) else startGrind(m, e, at, def, vt, side)) end
local function end_(m) local S = m.S
local G = S.grind
if not (G and G ~= 0 and G ~= "") then return
end
m.bus.emit("grindEnd", {def = G.def, t = G.t, pos = J_copy(S.pos)})
S.grind = nil
S.balance = 0
S.balanceV = 0 end
local function off(m, I, power, step) if step == nil then step = false end
local S = m.S
local T = m.T
local W = m.W
local G = S.grind
local E = G.edge
local at = W.edgeAt(E, G.u)
local dir = J_either(math.sign(m.along), 1)
local out = {[0] = at.out[0], 0, at.out[2]}
local next_ = m.next
end_(m)
m.noLock = T.grind.again
m.charge = 0
S.crouch = 0
local way = v3_mul(at.tan, dir)
local right = v3_norm(v3_crossTo(_s1, way, UP))
local coping = (E.type == "coping")
local x = (if (math.abs(I.x) > 0.4) then math.sign(I.x) else 0)
local to = (if (x ~= 0) then v3_mul(right, x) else (if (v3_dot(out, out) > 0.3) then v3_norm(out) else v3_mul(v3_crossTo(_s1, UP, v3_mulTo(_s2, at.tan, m.faces)), -(G.side))))
if ((power and power ~= 0 and power ~= "") or (step and step ~= 0 and step ~= "")) then if (coping and (v3_dot(to, out) > 0)) then m.n = J_copy(UP)
m.dir = way
m.v = math.abs(m.along)
if (not (power and power ~= 0 and power ~= "") or (step and step ~= 0 and step ~= "")) then m.v = math.max(m.v, 0.6)
if J_T(_t4.startDrop(m, E, G.u, {kind = "drop-in"})) then return
end
end
m.vel = v3_add(v3_mulTo(_s1, at.tan, m.along), v3_mulTo(_s2, out, 0.6))
m.vel[1] = (m.vel[1] + math.sqrt(((2 * T.g) * _lerp(J.unpack(J.join(J.list(T.pop.grind), {[0] = power}))))))
local plan = _t3.back(m, {edge = E, u = G.u})
if (plan and plan ~= 0 and plan ~= "") then _t3.takeoff(m, {popped = true, power = power, plan = plan})
m.fly.used = true
m.next = next_
return
end
end
local h = (if (power and power ~= 0 and power ~= "") then _lerp(J.unpack(J.join(J.list(T.pop.grind), {[0] = power}))) else 0.06)
m.vel = v3_mad(v3_mulTo(_s1, at.tan, m.along), to, (if coping then 1.5 else T.grind.hopSide))
m.vel[1] = (m.vel[1] + math.sqrt(((2 * T.g) * h)))
else m.vel = v3_mul(at.tan, m.along)
end
m.p = v3_mad(at.p, UP, 0.015)
m.v = v3_len(m.vel)
m.dir = way
_t3.takeoff(m, {popped = (power > 0.1), power = power, windUp = 0, quiet = true})
m.next = next_ end
local function grind(m, I, dt) local S = m.S
local T = m.T
local A = m.A
local W = m.W
local G = S.grind
local E = G.edge
local K = T.grind
local at = W.edgeAt(E, G.u)
local dir = J_either(math.sign(m.along), 1)
G.t = (G.t + dt)
local rub = ((if K[E.type] ~= nil then K[E.type] else 0.12) + (if (G.def.family == "slide") then K.slide else 0))
m.along = (m.along - ((T.g * at.tan[1]) * dt))
m.along = (m.along - (dir * math.min(math.abs(m.along), (((rub * T.g) * math.max(0.3, at.up[1])) * dt))))
if ((J_T(I.pressed.grind) and (G.t < T.trick.twoTap)) and (m.taps.grind.n == 2)) then local d2 = pick(m, "grind", I.dir, 2, {edge = E, angle = math.abs(deg(G.entry)), side = G.side, approach = (if ((G.side > 0) == (S.stance ~= "goofy")) then "backside" else "frontside")})
if (d2 and d2 ~= 0 and d2 ~= "") then G.def = d2
end
end
local fell = balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, G.t)
G.balance = S.balance
local u = (G.u + (m.along * dt))
local over = ((not J_T(E.closed)) and ((u < 0) or (u > J_len(E))))
if J_T(E.closed) then u = math.fmod((u + J_len(E)), J_len(E))
end
G.u = _clamp(u, 0, J_len(E))
local b = W.edgeAt(E, G.u)
local z = v3_mul(b.tan, m.faces)
m.p = J_copy(b.p)
m.n = v3_norm(v3_flatTo(_s1, b.up, z))
m.q = quat_look(z, m.n)
local vel = v3_mul(b.tan, m.along)
S.vel = vel
S.speed = math.abs(m.along)
S.travel = (if ((m.along * m.faces) >= 0) then 1 else -1)
S.load = _damp(S.load, 1, 8, dt)
S.spin = 0
S.lean = _damp(S.lean, (S.balance * 0.5), 8, dt)
if J_T(I.ollie) then m.charge = (m.charge + dt)
end
S.crouch = (if (m.charge > 0) then _clamp((m.charge / T.pop.charge), 0, 1) else _damp(S.crouch, 0, 10, dt))
if J_T(I.pressed.flip) then m.next = J.assign({}, _t3.bufferTrick(m, "flip", I), J.all({t = (S.time + 0.35)}, {"t"}))
return off(m, I, math.max(0.4, S.crouch))
end
if (J_T(I.released.ollie) and (m.charge > 0)) then return off(m, I, math.max(0.15, S.crouch))
end
if over then return off(m, I, 0)
end
if (fell and fell ~= 0 and fell ~= "") then if J_T(A.softFall) then S.land = {t = 0, v = 1, quality = "sketchy"}
return off(m, J.assign({}, I, {x = 0}), 0.05, true)
end
end_(m)
return _t5.bail(m, "balance")
end
if ((math.abs(m.along) < K.least) and (math.abs(b.tan[1]) < 0.12)) then return off(m, I, 0, true)
end end
local function lip(m, I, dt) local S = m.S
local T = m.T
local A = m.A
local L = T.lip
local H = S.hold
H.t = (H.t + dt)
if ((J_T(I.pressed.grind) and (H.t < T.trick.twoTap)) and (m.taps.grind.n == 2)) then local d2 = pick(m, "lip", I.dir, 2, {edge = S.lip.edge})
if (d2 and d2 ~= 0 and d2 ~= "") then H.def = d2
mode(m, (if (d2.family == "plant") then "plant" else "lip"))
end
end
S.load = _damp(S.load, 1, 8, dt)
local plant = (S.mode == "plant")
local fell = balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, H.t, 0.7)
local done = J_either(((((H.t > (if plant then L.plant else L.least)) and (not (J_T(I.grind) or J_T(I.special)))) or (H.t > (if plant then 3.2 else L.longest))) or I.pressed.ollie), ((I.y < -0.6) and (H.t > L.least)))
if (not (done and done ~= 0 and done ~= "") and not (fell and fell ~= 0 and fell ~= "")) then return
end
local G = S.lip
local def = H.def
local fakie = ((not plant) and (J.m_test(J.regex("fakie", ""), def.id) or ((I.y < -0.5) and (not J.m_test(J.regex("rock-and-roll|sally|turn", ""), def.id)))))
m.bus.emit("lipEnd", {def = def, t = H.t})
S.hold = nil
S.lip = nil
S.balance = 0
S.balanceV = 0
m.noLock = 0.5
if ((fell and fell ~= 0 and fell ~= "") and not J_T(A.softFall)) then S.vel = v3_mul(m.dir, 1.2)
return _t5.bail(m, "balance", {n = m.n})
end
m.v = L.out
m.dir = v3_norm(m.dir)
mode(m, "ride")
if not J_T(_t4.startDrop(m, G.edge, G.u, {kind = "lip-out", fakie = fakie})) then m.vel = v3_mul(m.dir, 1.4)
m.vel[1] = 1
_t3.takeoff(m, {quiet = true})
end end
local function startWall(m, n, at, along, run, into) local S = m.S
local z0 = v3_mul(along, (1 / run))
local face = ahead(m)
local s = (if (v3_dot(face, z0) < 0) then -1 else 1)
local vy = m.vel[1]
leave(m)
m.wall = {t = 0, n = n, z = z0, v = math.min((run + (into * 0.25)), (run * 1.25)), vy = _clamp((vy + 0.8), -1.5, 2.6), s = s}
local q = quat_look(v3_mulTo(_s1, z0, s), n)
local p = {[0] = at[0], math.max(at[1], m.p[1]), at[2]}
shift(m, p, q, v3_add(v3_mulTo(_s1, z0, m.wall.v), J_set3(_s2, 0, m.wall.vy, 0)), 13)
m.n = n
S.travel = s
mode(m, "wall")
S.wall = {t = 0, side = (if (v3_dot(v3_crossTo(_s1, UP, v3_mulTo(_s2, z0, s)), n) < 0) then 1 else -1)}
S.ground = {n = n, mat = m.W.hit.mat, slope = (math.pi / 2), vert = false, wall = true}
m.bus.emit("wall", {kind = "wallride"})
return true end
local function hitWall(m, n, at, I) local S = m.S
local T = m.T
local A = m.A
local W = m.W
local f = v3_norm(J_set3(_s1, n[0], 0, n[2]))
local v = m.vel
local into = -(v3_dot(v, f))
local K = T.wall
if (into < 0.05) then return false
end
local along = v3_flat(J_set3(_s1, v[0], 0, v[2]), f)
local run = v3_len(along)
if (((J_T(I.grind) or J_T(I.ollie)) and (math.abs(n[1]) < 0.25)) and (m.noLock <= 0)) then if ((run > K.least) and (into < (run * 1.9))) then return startWall(m, f, at, along, run, into)
end
local h = W.hit
if (((into > 1.2) and J_T(W.cast((at[0] - (f[0] * 0.1)), (m.p[1] + 1.3), (at[2] - (f[2] * 0.1)), 0, -1, 0, 1.3))) and (h.ny > 0.85)) then local up = (h.y - m.p[1])
m.vel = v3_add(along, v3_mulTo(_s1, f, -(math.max(1.3, (into * 0.5)))))
m.vel[1] = math.sqrt(((2 * T.g) * (up + 0.16)))
m.p = v3_mad(m.p, f, 0.06)
m.fly.look = 0
m.fly.land = nil
m.noLock = 0.3
S.popT = 0
m.bus.emit("wall", {kind = "wallie"})
return true
end
end
if (into > (A.crash + 0.6)) then S.vel = v
return (function() _t5.bail(m, "wall"); return true end)()
end
if (into > 1) then m.bus.emit("boardHit", {v = into, pos = J_copy(at), mat = W.hit.mat})
end
m.vel = v3_mad(v, f, (into * 1.12))
local gap = v3_dot(v3_subTo(_s1, m.p, at), f)
if (gap < 0.3) then shift(m, v3_mad(m.p, f, math.min(0.12, (0.3 - gap))), m.q, nil, 18)
end
if J_T(m.fly) then m.fly.plan = nil
m.fly.look = 0
end
return true end
local function wall(m, I, dt) local S = m.S
local T = m.T
local W = m.W
local w = m.wall
local K = T.wall
local h = W.hit
w.t = (w.t + dt)
S.wall.t = w.t
w.vy = (w.vy - ((T.g * K.gravity) * dt))
w.v = math.max(0, (w.v - (0.7 * dt)))
local vel = v3_mul(w.z, w.v)
vel[1] = w.vy
local q = v3_mad(m.p, vel, dt)
local gone = true
if (J_T(W.cast((q[0] + (w.n[0] * 0.4)), q[1], (q[2] + (w.n[2] * 0.4)), -(w.n[0]), 0, -(w.n[2]), 0.6)) and (math.abs(h.ny) < 0.35)) then local n = v3_norm(J_set3(_s1, h.nx, 0, h.nz))
if (v3_dot(n, w.n) > 0.7) then gone = false
m.p = {[0] = h.x, h.y, h.z}
w.z = v3_norm(v3_flatTo(_s1, turn(w.z, w.n, n), n))
w.n = n
end
end
if (gone and gone ~= 0 and gone ~= "") then m.p = q
end
m.n = w.n
m.q = quat_look(v3_normTo(_s1, v3_mulTo(_s2, v3_addTo(_s3, v3_mulTo(_s4, w.z, w.v), J_set3(_s5, 0, (w.vy * 0.6), 0)), w.s)), w.n)
S.ground.n = w.n
S.vel = vel
S.speed = v3_len(vel)
S.load = _damp(S.load, 0.8, 10, dt)
S.spin = 0
if J_T(I.ollie) then m.charge = (m.charge + dt)
end
S.crouch = _clamp((m.charge / T.pop.charge), 0, 1)
local pop = J_either((if J_T(I.released.ollie) then (w.t > 0.08) else I.released.ollie), I.pressed.flip)
local floor = (if (w.vy < 0) then W.cast((m.p[0] + (w.n[0] * 0.2)), m.p[1], (m.p[2] + (w.n[2] * 0.2)), 0, -1, 0, (0.16 - (w.vy * 0.06))) else false)
if ((((not (gone and gone ~= 0 and gone ~= "") and not (pop and pop ~= 0 and pop ~= "")) and not (floor and floor ~= 0 and floor ~= "")) and (w.t < K.longest)) and (w.v > 0.8)) then return
end
if J_T(I.pressed.flip) then m.next = J.assign({}, _t3.bufferTrick(m, "flip", I), J.all({t = (S.time + 0.3)}, {"t"}))
end
local next_ = m.next
local out = (if (pop and pop ~= 0 and pop ~= "") then K.hopOut else 1.1)
m.vel = v3_mad(vel, w.n, out)
if (pop and pop ~= 0 and pop ~= "") then m.vel[1] = (math.max(0, m.vel[1]) + K.hopUp)
else m.vel[1] = (math.max(m.vel[1], -1.5) + 0.5)
end
shift(m, v3_mad(m.p, w.n, 0.1), m.q, nil, 14)
m.wall = nil
S.wall = nil
m.v = w.v
m.dir = w.z
m.noLock = 0.35
_t3.takeoff(m, {popped = pop, power = 0.5, quiet = true})
m.next = next_ end
local out = require(script.Parent.Parent.links)("sim/edges")
out.lockNear = lockNear
out.grind = grind
out.lip = lip
out.hitWall = hitWall
out.wall = wall
return out
