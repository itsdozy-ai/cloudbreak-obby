--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/edges.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local lerp = _t1.lerp
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
local clamp = _t2.clamp
local damp = _t2.damp
local angleAbout = _t2.angleAbout
local mode = _t2.mode
local shift = _t2.shift
local shownTurn = _t2.shownTurn
local pick = _t2.pick
local balance = _t2.balance
local startBalance = _t2.startBalance
local ahead = _t2.ahead
local deg = _t2.deg
local _t3 = require(script.Parent.Parent.sim.air)
local takeoff = _t3.takeoff
local back = _t3.back
local bufferTrick = _t3.bufferTrick
local _t4 = require(script.Parent.Parent.sim.ride)
local startDrop = _t4.startDrop
local endHold = _t4.endHold
local _t5 = require(script.Parent.Parent.sim.foot)
local bail = _t5.bail
local lockNear, sideOf, leave, startGrind, grind, end_, off, startLip, lip, hitWall, startWall, wall, isLip, isGrind, turn
lockNear = function(m, I, reach, riding, auto) if riding == nil then riding = false end
if auto == nil then auto = false end
local at
local S = m.S
local T = m.T
local A = m.A
local W = m.W
local p = m.p
local vel = m.vel
local total = v3.len(vel)
local vh = J.hypot(vel[0], vel[2])
local best = nil
if (m.noLock > 0) then return false
end
for _, e in J.each(W.edgesNear(p, (if (reach and reach ~= 0 and reach ~= "") then reach else A.reach))) do local coping
local E = e.edge
coping = (E.type == "coping")
local dy = (p[1] - e.p[1])
local at = W.edgeAt(E, e.u)
local vt = dot(vel, at.tan)
local stall = (if (coping and coping ~= 0 and coping ~= "") then ((math.abs(vt) < 1.3) or (math.abs(vt) < (0.42 * total))) else coping)
if (if (coping and coping ~= 0 and coping ~= "") then (vel[1] > 4.4) else ((vel[1] > 0.9) and (not (auto and auto ~= 0 and auto ~= "")))) then continue
end
if (not (riding and riding ~= 0 and riding ~= "") and ((dy < -(A.below)) or (dy > (0.34 + (math.max(0, -(vel[1])) * 0.04))))) then continue
end
local away = J.hypot((p[0] - e.p[0]), (p[2] - e.p[2]))
if (((((coping and coping ~= 0 and coping ~= "") and not (riding and riding ~= 0 and riding ~= "")) and J.T(m.fly)) and J.T(m.fly.plan)) and (away > 0.45)) then continue
end
if not (stall and stall ~= 0 and stall ~= "") then if ((math.abs(vt) < 0.7) or (math.abs(vt) < (0.34 * vh))) then continue
end
if (not J.T(E.closed) and ((if (vt > 0) then (J.len(E) - e.u) else e.u) < 0.18)) then continue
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
at = W.edgeAt(e.edge, e.u)
local face = ahead(m)
local side = sideOf(m, e, at, norm(v3.mul(at.tan, (if (dot(face, at.tan) < 0) then -1 else 1))))
local angle = deg(math.acos(clamp(math.abs(dot(norm(flat(face, UP)), at.tan)), 0, 1)))
local more = {edge = e.edge, angle = angle, side = side, approach = (if ((side > 0) == (S.stance ~= "goofy")) then "backside" else "frontside")}
local special = (if (J.T(m.want) and J.T((if (stall and stall ~= 0 and stall ~= "") then isLip(m.want.def) else isGrind(m.want.def)))) then m.want.def else nil)
if ((not (special and special ~= 0 and special ~= "") and not J.T(I.grind)) and not (auto and auto ~= 0 and auto ~= "")) then return false
end
local def = (if (special and special ~= 0 and special ~= "") then special else pick(m, (if (stall and stall ~= 0 and stall ~= "") then "lip" else "grind"), I.dir, (if J.T(m.taps.grind) then m.taps.grind.n else 1), more))
if not (def and def ~= 0 and def ~= "") then return false
end
m.want = nil
if J.T(S.trick) then if (S.trick.kind == "grab") then S.trick.hold = false
elseif (S.trick.p < A.caught) then if (m.level == "real") then return false
end
end
if (not J.T(S.trick.caught) and (S.trick.kind ~= "grab")) then m.bus.emit("catch", {def = S.trick.def})
end
end
return (if (stall and stall ~= 0 and stall ~= "") then startLip(m, e, def) else startGrind(m, e, at, def, vt, side)) end
sideOf = function(m, e, at, z) local x = cross(UP, z)
local from = (if J.T(m.fly) then m.fly.from else m.p)
local s = dot(v3.sub(e.p, from), x)
if ((math.abs(s) < 0.12) or (e.edge.type == "coping")) then local o = -(dot(at.out, x))
if (math.abs(o) > 0.3) then s = o
end
end
return (if (s >= 0) then 1 else -1) end
leave = function(m) local S = m.S
if J.T(S.hold) then endHold(m)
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
startGrind = function(m, e, at, def, vt, side) local S = m.S
local T = m.T
local vh = J.hypot(m.vel[0], m.vel[2])
local z = v3.mul(at.tan, (if (dot(ahead(m), at.tan) < 0) then -1 else 1))
local q = quat.look(z, norm(flat(at.up, z)))
local entry = angleAbout(z, ahead(m), at.up)
local was = shownTurn(m)
leave(m)
m.along = (math.sign(vt) * math.min(lerp(math.abs(vt), vh, 0.4), (vh + 0.5)))
m.faces = (if (dot(z, at.tan) < 0) then -1 else 1)
local vel = v3.mul(at.tan, m.along)
shift(m, J.join(J.list(at.p)), q, vel, T.grind.pull)
m.dr = quat.toVec(quat.mul(quat.mul(was, quat.y(-entry)), quat.inv(q)))
mode(m, "grind")
S.travel = (if ((m.along * m.faces) >= 0) then 1 else -1)
S.grind = {def = def, edge = e.edge, u = e.u, side = side, entry = entry, balance = 0, t = 0}
startBalance(m, clamp((entry * 0.15), -0.2, 0.2))
m.n = norm(flat(at.up, z))
S.load = 1
S.vel = vel
S.ground = nil
m.edgeMat = (if J.T(e.edge.mat) then e.edge.mat else (if ((e.edge.type == "rail") or (e.edge.type == "coping")) then "steel" else "concrete"))
m.bus.emit("grindStart", {def = def, edge = e.edge, pos = J.join(J.list(at.p)), mat = m.edgeMat})
return true end
grind = function(m, I, dt) local S = m.S
local T = m.T
local A = m.A
local W = m.W
local G = S.grind
local E = G.edge
local K = T.grind
local at = W.edgeAt(E, G.u)
local dir = J.either(math.sign(m.along), 1)
G.t = (G.t + dt)
local rub = ((if K[E.type] ~= nil then K[E.type] else 0.12) + (if (G.def.family == "slide") then K.slide else 0))
m.along = (m.along - ((T.g * at.tan[1]) * dt))
m.along = (m.along - (dir * math.min(math.abs(m.along), (((rub * T.g) * math.max(0.3, at.up[1])) * dt))))
if ((J.T(I.pressed.grind) and (G.t < T.trick.twoTap)) and (m.taps.grind.n == 2)) then local d2 = pick(m, "grind", I.dir, 2, {edge = E, angle = math.abs(deg(G.entry)), side = G.side, approach = (if ((G.side > 0) == (S.stance ~= "goofy")) then "backside" else "frontside")})
if (d2 and d2 ~= 0 and d2 ~= "") then G.def = d2
end
end
local fell = balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, G.t)
G.balance = S.balance
local u = (G.u + (m.along * dt))
local over = ((not J.T(E.closed)) and ((u < 0) or (u > J.len(E))))
if J.T(E.closed) then u = math.fmod((u + J.len(E)), J.len(E))
end
G.u = clamp(u, 0, J.len(E))
local b = W.edgeAt(E, G.u)
local z = v3.mul(b.tan, m.faces)
m.p = J.join(J.list(b.p))
m.n = norm(flat(b.up, z))
m.q = quat.look(z, m.n)
local vel = v3.mul(b.tan, m.along)
S.vel = vel
S.speed = math.abs(m.along)
S.travel = (if ((m.along * m.faces) >= 0) then 1 else -1)
S.load = damp(S.load, 1, 8, dt)
S.spin = 0
S.lean = damp(S.lean, (S.balance * 0.5), 8, dt)
if J.T(I.ollie) then m.charge = (m.charge + dt)
end
S.crouch = (if (m.charge > 0) then clamp((m.charge / T.pop.charge), 0, 1) else damp(S.crouch, 0, 10, dt))
if J.T(I.pressed.flip) then m.next = J.assign({}, bufferTrick(m, "flip", I), {t = (S.time + 0.35)})
return off(m, I, math.max(0.4, S.crouch))
end
if (J.T(I.released.ollie) and (m.charge > 0)) then return off(m, I, math.max(0.15, S.crouch))
end
if (over and over ~= 0 and over ~= "") then return off(m, I, 0)
end
if (fell and fell ~= 0 and fell ~= "") then if J.T(A.softFall) then S.land = {t = 0, v = 1, quality = "sketchy"}
return off(m, J.assign({}, I, {x = 0}), 0.05, true)
end
end_(m)
return bail(m, "balance")
end
if ((math.abs(m.along) < K.least) and (math.abs(b.tan[1]) < 0.12)) then return off(m, I, 0, true)
end end
end_ = function(m) local S = m.S
local G = S.grind
if not (G and G ~= 0 and G ~= "") then return
end
m.bus.emit("grindEnd", {def = G.def, t = G.t, pos = J.join(J.list(S.pos))})
S.grind = nil
S.balance = 0
S.balanceV = 0 end
off = function(m, I, power, step) if step == nil then step = false end
local to, coping
local S = m.S
local T = m.T
local W = m.W
local G = S.grind
local E = G.edge
local at = W.edgeAt(E, G.u)
local dir = J.either(math.sign(m.along), 1)
local out = {[0] = at.out[0], 0, at.out[2]}
local next_ = m.next
end_(m)
m.noLock = T.grind.again
m.charge = 0
S.crouch = 0
local way = v3.mul(at.tan, dir)
local right = norm(cross(way, UP))
coping = (E.type == "coping")
local x = (if (math.abs(I.x) > 0.4) then math.sign(I.x) else 0)
to = (if (x and x ~= 0 and x ~= "") then v3.mul(right, x) else (if (dot(out, out) > 0.3) then norm(out) else v3.mul(cross(UP, v3.mul(at.tan, m.faces)), -(G.side))))
if ((power and power ~= 0 and power ~= "") or (step and step ~= 0 and step ~= "")) then if ((coping and coping ~= 0 and coping ~= "") and (dot(to, out) > 0)) then m.n = J.join(J.list(UP))
m.dir = way
m.v = math.abs(m.along)
if (not (power and power ~= 0 and power ~= "") or (step and step ~= 0 and step ~= "")) then m.v = math.max(m.v, 0.6)
if J.T(startDrop(m, E, G.u, {kind = "drop-in"})) then return
end
end
m.vel = J.m_add(v3, v3.mul(at.tan, m.along), v3.mul(out, 0.6))
m.vel[1] = (m.vel[1] + math.sqrt(((2 * T.g) * lerp(J.unpack(J.join(J.list(T.pop.grind), {[0] = power}))))))
local plan = back(m, {edge = E, u = G.u})
if (plan and plan ~= 0 and plan ~= "") then takeoff(m, {popped = true, power = power, plan = plan})
m.fly.used = true
m.next = next_
return
end
end
local h = (if (power and power ~= 0 and power ~= "") then lerp(J.unpack(J.join(J.list(T.pop.grind), {[0] = power}))) else 0.06)
m.vel = mad(v3.mul(at.tan, m.along), to, (if (coping and coping ~= 0 and coping ~= "") then 1.5 else T.grind.hopSide))
m.vel[1] = (m.vel[1] + math.sqrt(((2 * T.g) * h)))
else m.vel = v3.mul(at.tan, m.along)
end
m.p = mad(at.p, UP, 0.015)
m.v = v3.len(m.vel)
m.dir = way
takeoff(m, {popped = (power > 0.1), power = power, windUp = 0, quiet = true})
m.next = next_ end
startLip = function(m, e, def) local plant
local S = m.S
local at = m.W.edgeAt(e.edge, e.u)
local o = norm({[0] = at.out[0], 0, at.out[2]})
if not J.T(dot(o, o)) then return false
end
local z = v3.mul(o, -1)
local q = quat.look(z, UP)
local entry = angleAbout(z, flat(ahead(m), UP), UP)
plant = (def.family == "plant")
leave(m)
shift(m, J.join(J.list(at.p)), q, {[0] = 0, 0, 0}, 13)
m.n = J.join(J.list(UP))
m.dir = o
m.v = 0
S.travel = 1
S.ground = nil
S.vel = {[0] = 0, 0, 0}
S.speed = 0
S.spin = 0
mode(m, (if (plant and plant ~= 0 and plant ~= "") then "plant" else "lip"))
S.hold = {def = def, t = 0}
S.lip = {edge = e.edge, u = e.u, entry = entry}
startBalance(m)
m.bus.emit("lipStart", {def = def, pos = J.join(J.list(at.p))})
return true end
lip = function(m, I, dt) local plant, fakie
local S = m.S
local T = m.T
local A = m.A
local L = T.lip
local H = S.hold
H.t = (H.t + dt)
if ((J.T(I.pressed.grind) and (H.t < T.trick.twoTap)) and (m.taps.grind.n == 2)) then local d2 = pick(m, "lip", I.dir, 2, {edge = S.lip.edge})
if (d2 and d2 ~= 0 and d2 ~= "") then H.def = d2
mode(m, (if (d2.family == "plant") then "plant" else "lip"))
end
end
S.load = damp(S.load, 1, 8, dt)
plant = (S.mode == "plant")
local fell = balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, H.t, 0.7)
local done = J.either(((((H.t > (if (plant and plant ~= 0 and plant ~= "") then L.plant else L.least)) and (not (J.T(I.grind) or J.T(I.special)))) or (H.t > (if (plant and plant ~= 0 and plant ~= "") then 3.2 else L.longest))) or I.pressed.ollie), ((I.y < -0.6) and (H.t > L.least)))
if (not (done and done ~= 0 and done ~= "") and not (fell and fell ~= 0 and fell ~= "")) then return
end
local G = S.lip
local def = H.def
fakie = ((not (plant and plant ~= 0 and plant ~= "")) and (J.m_test(J.regex("fakie", ""), def.id) or ((I.y < -0.5) and (not J.m_test(J.regex("rock-and-roll|sally|turn", ""), def.id)))))
m.bus.emit("lipEnd", {def = def, t = H.t})
S.hold = nil
S.lip = nil
S.balance = 0
S.balanceV = 0
m.noLock = 0.5
if ((fell and fell ~= 0 and fell ~= "") and not J.T(A.softFall)) then S.vel = v3.mul(m.dir, 1.2)
return bail(m, "balance", {n = m.n})
end
m.v = L.out
m.dir = norm(m.dir)
mode(m, "ride")
if not J.T(startDrop(m, G.edge, G.u, {kind = "lip-out", fakie = fakie})) then m.vel = v3.mul(m.dir, 1.4)
m.vel[1] = 1
takeoff(m, {quiet = true})
end end
hitWall = function(m, n, at, I) local S = m.S
local T = m.T
local A = m.A
local W = m.W
local f = norm({[0] = n[0], 0, n[2]})
local v = m.vel
local into = -(dot(v, f))
local K = T.wall
if (into < 0.05) then return false
end
local along = flat({[0] = v[0], 0, v[2]}, f)
local run = v3.len(along)
if (((J.T(I.grind) or J.T(I.ollie)) and (math.abs(n[1]) < 0.25)) and (m.noLock <= 0)) then if ((run > K.least) and (into < (run * 1.9))) then return startWall(m, f, at, along, run, into)
end
local h = W.hit
if (((into > 1.2) and J.T(W.cast((at[0] - (f[0] * 0.1)), (m.p[1] + 1.3), (at[2] - (f[2] * 0.1)), 0, -1, 0, 1.3))) and (h.ny > 0.85)) then local up = (h.y - m.p[1])
m.vel = J.m_add(v3, along, v3.mul(f, -(math.max(1.3, (into * 0.5)))))
m.vel[1] = math.sqrt(((2 * T.g) * (up + 0.16)))
m.p = mad(m.p, f, 0.06)
m.fly.look = 0
m.fly.land = nil
m.noLock = 0.3
S.popT = 0
m.bus.emit("wall", {kind = "wallie"})
return true
end
end
if (into > (A.crash + 0.6)) then S.vel = v
return (function() bail(m, "wall"); return true end)()
end
if (into > 1) then m.bus.emit("boardHit", {v = into, pos = J.join(J.list(at)), mat = W.hit.mat})
end
m.vel = mad(v, f, (into * 1.12))
local gap = dot(v3.sub(m.p, at), f)
if (gap < 0.3) then shift(m, mad(m.p, f, math.min(0.12, (0.3 - gap))), m.q, nil, 18)
end
if J.T(m.fly) then m.fly.plan = nil
m.fly.look = 0
end
return true end
startWall = function(m, n, at, along, run, into) local S = m.S
local z0 = v3.mul(along, (1 / run))
local face = ahead(m)
local s = (if (dot(face, z0) < 0) then -1 else 1)
local vy = m.vel[1]
leave(m)
m.wall = {t = 0, n = n, z = z0, v = math.min((run + (into * 0.25)), (run * 1.25)), vy = clamp((vy + 0.8), -1.5, 2.6), s = s}
local q = quat.look(v3.mul(z0, s), n)
local p = {[0] = at[0], math.max(at[1], m.p[1]), at[2]}
shift(m, p, q, J.m_add(v3, v3.mul(z0, m.wall.v), {[0] = 0, m.wall.vy, 0}), 13)
m.n = n
S.travel = s
mode(m, "wall")
S.wall = {t = 0, side = (if (dot(cross(UP, v3.mul(z0, s)), n) < 0) then 1 else -1)}
S.ground = {n = n, mat = m.W.hit.mat, slope = (math.pi / 2), vert = false, wall = true}
m.bus.emit("wall", {kind = "wallride"})
return true end
wall = function(m, I, dt) local S = m.S
local T = m.T
local W = m.W
local w = m.wall
local K = T.wall
local h = W.hit
w.t = (w.t + dt)
S.wall.t = w.t
w.vy = (w.vy - ((T.g * K.gravity) * dt))
w.v = math.max(0, (w.v - (0.7 * dt)))
local vel = v3.mul(w.z, w.v)
vel[1] = w.vy
local q = mad(m.p, vel, dt)
local gone = true
if (J.T(W.cast((q[0] + (w.n[0] * 0.4)), q[1], (q[2] + (w.n[2] * 0.4)), -(w.n[0]), 0, -(w.n[2]), 0.6)) and (math.abs(h.ny) < 0.35)) then local n = norm({[0] = h.nx, 0, h.nz})
if (dot(n, w.n) > 0.7) then gone = false
m.p = {[0] = h.x, h.y, h.z}
w.z = norm(flat(turn(w.z, w.n, n), n))
w.n = n
end
end
if (gone and gone ~= 0 and gone ~= "") then m.p = q
end
m.n = w.n
m.q = quat.look(norm(v3.mul(J.m_add(v3, v3.mul(w.z, w.v), {[0] = 0, (w.vy * 0.6), 0}), w.s)), w.n)
S.ground.n = w.n
S.vel = vel
S.speed = v3.len(vel)
S.load = damp(S.load, 0.8, 10, dt)
S.spin = 0
if J.T(I.ollie) then m.charge = (m.charge + dt)
end
S.crouch = clamp((m.charge / T.pop.charge), 0, 1)
local pop = J.either((if J.T(I.released.ollie) then (w.t > 0.08) else I.released.ollie), I.pressed.flip)
local floor = (if (w.vy < 0) then W.cast((m.p[0] + (w.n[0] * 0.2)), m.p[1], (m.p[2] + (w.n[2] * 0.2)), 0, -1, 0, (0.16 - (w.vy * 0.06))) else false)
if ((((not (gone and gone ~= 0 and gone ~= "") and not (pop and pop ~= 0 and pop ~= "")) and not (floor and floor ~= 0 and floor ~= "")) and (w.t < K.longest)) and (w.v > 0.8)) then return
end
if J.T(I.pressed.flip) then m.next = J.assign({}, bufferTrick(m, "flip", I), {t = (S.time + 0.3)})
end
local next_ = m.next
local out = (if (pop and pop ~= 0 and pop ~= "") then K.hopOut else 1.1)
m.vel = mad(vel, w.n, out)
if (pop and pop ~= 0 and pop ~= "") then m.vel[1] = (math.max(0, m.vel[1]) + K.hopUp)
else m.vel[1] = (math.max(m.vel[1], -1.5) + 0.5)
end
shift(m, mad(m.p, w.n, 0.1), m.q, nil, 14)
m.wall = nil
S.wall = nil
m.v = w.v
m.dir = w.z
m.noLock = 0.35
takeoff(m, {popped = pop, power = 0.5, quiet = true})
m.next = next_ end
local dot = v3.dot
local cross = v3.cross
local norm = v3.norm
local flat = v3.flat
local mad = v3.mad
isLip = function(d) return J.m_test(J.regex("^(lip|plant)$", ""), d.family) end
isGrind = function(d) return J.m_test(J.regex("^(grind|slide)$", ""), d.family) end
turn = function(d, a, b) return (if (dot(a, b) > 0.99999) then d else quat.rot(quat.between(a, b), d)) end
return {lockNear = lockNear, grind = grind, lip = lip, hitWall = hitWall, wall = wall}
