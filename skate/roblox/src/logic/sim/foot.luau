--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/foot.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local smooth = _t1.smooth
local _t2 = require(script.Parent.Parent.sim.mover)
local UP = _t2.UP
local clamp = _t2.clamp
local damp = _t2.damp
local wrapAngle = _t2.wrapAngle
local yawOf = _t2.yawOf
local dirOf = _t2.dirOf
local hermite = _t2.hermite
local mode = _t2.mode
local board = _t2.board
local shift = _t2.shift
local publish = _t2.publish
local ahead = _t2.ahead
local _t3 = require(script.Parent.Parent.links)("sim/air")
local _t4 = require(script.Parent.Parent.links)("sim/ride")
local clear, bail, carryOn, bailStep, getup, getupStep, boardButton, drop, mount, walk, settle, climbUp, climbing, respawn, put, nearest, dot, cross, norm, flat, mad, touches
clear = function(m) local S = m.S
if (J.T(S.hold) and (S.mode == "manual")) then _t4.endHold(m)
end
if J.T(S.grind) then m.bus.emit("grindEnd", {def = S.grind.def, t = S.grind.t, pos = J.join(J.list(S.pos))})
end
if J.T(S.lip) then m.bus.emit("lipEnd", {def = (if J.T(S.hold) then S.hold.def else S.hold)})
end
if J.T(m.slideOn) then m.slideOn = false
m.bus.emit("slide", {on = false})
end
J.assign(S, J.all({air = nil, trick = nil, grind = nil, hold = nil, lip = nil, push = nil, drop = nil, revert = nil, wall = nil, climb = nil, ground = nil, crouch = 0, brake = 0, tuck = 0, slip = 0, slide = 0, pump = 0, lean = 0, balance = 0, balanceV = 0, spin = 0, plan = nil}, {"air", "trick", "grind", "hold", "lip", "push", "drop", "revert", "wall", "climb", "ground", "plan"}))
J.assign(m, J.all({fly = nil, guide = nil, wall = nil, queue = nil, next = nil, lipPop = nil, want = nil, foot = nil, charge = 0, bufHeld = false, slip = 0, turn = 0, away = false, pivoting = false, sliding = false, rough = 0, bodyTo = 0, late = 0, backT = 0, noLock = 0.2}, {"fly", "guide", "wall", "queue", "next", "lipPop", "want", "foot"})) end
bail = function(m, cause, on) local vert
local S = m.S
if (S.mode == "bail") then return
end
if (J.T(m.boss) and J.T(m.boss.never)) then return carryOn(m, cause, on)
end
local u = m.n
vert = (function() local _t5 = ((not not ((J.T(m.fly) and J.T(m.fly.plan)) and (m.fly.plan.kind == "vert"))) or (if ((on and on ~= 0 and on ~= "") and J.T(on.n)) then (on.n[1] < 0.75) else false)); return if J.T(_t5) then _t5 else (if (J.T(S.ground) and J.T(S.ground.n)) then (S.ground.n[1] < 0.75) else false) end)()
local spin = v3.add(v3.mul(u, clamp(((if J.T(m.fly) then m.fly.w else S.spin) * 0.6), -8, 8)), v3.mul(cross(UP, S.vel), (if (cause == "wall") then -0.25 else 0.35)))
local vel = J.join(J.list(S.vel))
local v = v3.len(vel)
clear(m)
S.walk = nil
m.fallN = (if ((on and on ~= 0 and on ~= "") and J.T(on.n)) then J.join(J.list(on.n)) else J.join(J.list(u)))
m.vel = J.join(J.list(vel))
m.tracked = -9
if not (on and on ~= 0 and on ~= "") then m.p = J.join(J.list(m.p))
end
if (cause == "wall") then local d = norm({[0] = vel[0], 0, vel[2]})
m.vel = mad(vel, d, (-v * 1.12))
end
mode(m, "bail")
board(m, "loose")
S.bail = {t = 0, cause = cause, vel = J.join(J.list(m.vel)), spin = spin, knee = (if (vert and vert ~= 0 and vert ~= "") then (cause ~= "slam") else vert), n = m.fallN}
m.bus.emit("bail", {cause = cause, v = v, pos = J.join(J.list(S.pos))}) end
carryOn = function(m, cause, on) local S = m.S
local W = m.W
local h = W.hit
if (S.mode == "walk") then return
end
local v = J.join(J.list((if ((on and on ~= 0 and on ~= "") and J.T(on.n)) then S.vel else m.vel)))
local k = (if (cause == "wall") then 0.25 else 1)
local fast = J.hypot(v[0], v[2])
m.yaw = yawOf((if (fast > 0.6) then {[0] = v[0], 0, v[2]} else ahead(m)))
clear(m)
local p = m.p
local ground = (if ((v[1] < 2) and J.T(W.cast(p[0], (p[1] + 0.8), p[2], 0, -1, 0, 1.2))) then (h.ny > 0.3) else false)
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
bailStep = function(m, I, dt) local S = m.S
local T = m.T
local W = m.W
local B = S.bail
local h = W.hit
B.t = (B.t + dt)
if ((S.time - m.tracked) > 0.1) then local n = m.fallN
m.vel[1] = (m.vel[1] - (T.g * dt))
local q = mad(m.p, m.vel, dt)
local d = v3.sub(q, m.p)
local l = v3.len(d)
if (J.T(W.cast((q[0] + (n[0] * 0.5)), (q[1] + (n[1] * 0.5)), (q[2] + (n[2] * 0.5)), -(n[0]), -(n[1]), -(n[2]), 0.52)) and (h.ny > -0.2)) then local k = {[0] = h.nx, h.ny, h.nz}
local into = dot(m.vel, k)
local to = {[0] = h.x, h.y, h.z}
if (v3.dist(to, q) > 0.08) then m.p = q
shift(m, to, m.q, nil, 14)
else m.p = to
end
m.fallN = norm(v3.lerp(n, k, 0.5))
if (into < 0) then m.vel = mad(m.vel, k, -into)
local v = v3.len(m.vel)
local rub = ((((if J.T(B.knee) then 0.3 else 0.62) * T.g) * dt) * clamp((k[1] + (math.abs(into) * 2)), 0.1, 6))
m.vel = v3.mul(m.vel, (if (v > rub) then (1 - (rub / v)) else 0))
end
elseif ((l > 0.000001) and J.T(W.cast((m.p[0] + (n[0] * 0.05)), (m.p[1] + (n[1] * 0.05)), (m.p[2] + (n[2] * 0.05)), (d[0] / l), (d[1] / l), (d[2] / l), (l + 0.15)))) then local k = {[0] = h.nx, h.ny, h.nz}
local into = dot(m.vel, k)
if (into < 0) then m.vel = mad(m.vel, k, (-into * 1.2))
end
if (k[1] > 0.3) then m.p = {[0] = h.x, h.y, h.z}
m.fallN = k
end
else m.p = q
m.fallN = norm(v3.lerp(n, UP, 0.02))
end
S.vel = J.join(J.list(m.vel))
S.speed = v3.len(m.vel)
local go = flat(m.vel, m.fallN)
if (v3.len(go) > 0.6) then m.q = quat.slerp(m.q, quat.look(norm(go), m.fallN), clamp((dt * 9), 0, 1))
else m.q = quat.slerp(m.q, quat.look(flat(ahead(m), m.fallN), m.fallN), clamp((dt * 9), 0, 1))
end
if ((B.t > T.bail.longest) or ((B.t > 1.3) and (S.speed < 0.35))) then return getup(m)
end
elseif (B.t > 9) then return getup(m)
end
if ((B.t > T.bail.least) and (J.T(I.pressed.board) or J.T(I.pressed.ollie))) then m.hurry = I.pressed.board
getup(m)
end end
getup = function(m, lying) local S = m.S
local W = m.W
if (S.mode ~= "bail") then return
end
local p = (if (lying and lying ~= 0 and lying ~= "") then J.join(J.list(lying.pos)) else J.join(J.list(m.p)))
local yaw = (if (lying and lying ~= 0 and lying ~= "") then lying.yaw else yawOf(ahead(m)))
local h = W.hit
if (J.T(W.cast(p[0], (p[1] + 0.8), p[2], 0, -1, 0, 3)) and (h.ny > 0.1)) then p = {[0] = h.x, h.y, h.z}
end
S.bail = nil
m.p = p
m.yaw = yaw
m.wv = {[0] = 0, 0, 0}
m.vy = 0
m.n = J.join(J.list(UP))
m.q = quat.y(yaw)
m.vel = {[0] = 0, 0, 0}
S.vel = {[0] = 0, 0, 0}
S.speed = 0
publish(m, 0, true)
mode(m, "getup")
S.walk = {speed = 0, yaw = yaw, air = false, run = false}
m.bus.emit("getup", {faceUp = (if (lying and lying ~= 0 and lying ~= "") then lying.faceUp else true)}) end
getupStep = function(m, I, dt) local S = m.S
local T = m.T
if J.T(I.pressed.board) then m.hurry = true
end
if ((S.modeT > (if J.T(m.hurry) then 0.08 else 0.45)) and (S.board == "loose")) then S.blink = m.hurry
board(m, "fly")
end
if ((S.board == "fly") and (S.boardT > (if J.T(S.blink) then 0.2 else 0.5))) then S.blink = false
board(m, "hand")
m.bus.emit("boardHand", {})
end
if ((S.modeT > (T.bail.getup * (if J.T(m.hurry) then 0.75 else 1))) and (S.board == "hand")) then mode(m, "walk")
m.steps = 0
if J.T(m.hurry) then m.hurry = false
drop(m)
end
end end
boardButton = function(m, I) local S = m.S
if ((S.mode == "bail") or (S.mode == "getup")) then return
end
if (S.mode == "walk") then if (S.board == "hand") then drop(m)
elseif (S.board == "loose") then S.blink = true
board(m, "fly")
end
return
end
local vel = (if J.T(m.fly) then J.join(J.list(m.vel)) else J.join(J.list(S.vel)))
local flying = ((not not J.T(m.fly)) or J.m_includes({[0] = "grind", "lip", "plant", "wall"}, S.mode))
local k = J.hypot(vel[0], vel[2])
local run = (if (k > 0.05) then v3.mul({[0] = vel[0], 0, vel[2]}, (math.min((k * 0.85), 4.6) / k)) else {[0] = 0, 0, 0})
local face = flat(ahead(m), UP)
local dir = (if (k > 0.8) then run else (if (v3.len(face) > 0.2) then v3.mul(face, S.travel) else {[0] = -(m.n[0]), 0, -(m.n[2])}))
local n = m.n
clear(m)
m.yaw = yawOf(dir)
m.wv = run
m.vy = (if (flying and flying ~= 0 and flying ~= "") then vel[1] else math.min(vel[1], 1.5))
m.air = flying
m.fell = m.p[1]
m.n = J.join(J.list(UP))
m.steps = 0
shift(m, (if (flying and flying ~= 0 and flying ~= "") then m.p else mad(m.p, n, (if (n[1] < 0.6) then 0.12 else 0))), quat.y(m.yaw), nil, (if (S.travel < 0) then 9 else 13))
m.dpv = {[0] = 0, 0, 0}
mode(m, "walk")
S.walk = {speed = math.min(k, 4.6), yaw = m.yaw, air = flying, run = (k > 2.5)}
board(m, "hand")
m.bus.emit("boardHand", {}) end
drop = function(m) board(m, "drop")
m.bus.emit("boardDown", {}) end
mount = function(m) local along
local S = m.S
local d = dirOf(m.yaw)
local speed = math.max(0, dot(m.wv, d))
local air = m.air
S.walk = nil
S.climb = nil
board(m, "feet")
m.n = J.join(J.list(UP))
S.travel = 1
S.pop = -1
m.q = quat.y(m.yaw)
m.charge = 0
if (air and air ~= 0 and air ~= "") then m.vel = {[0] = m.wv[0], m.vy, m.wv[2]}
m.dir = d
m.v = speed
_t3.takeoff(m, {quiet = true})
m.bus.emit("dropIn", {kind = "caveman"})
return
end
local n = (if (J.T(m.groundN) and (m.groundN[1] > 0.3)) then J.join(J.list(m.groundN)) else J.join(J.list(UP)))
m.n = n
along = norm(flat(d, n))
shift(m, m.p, quat.look(along, n), nil, 12)
m.dir = along
m.v = (speed + 0.7)
mode(m, "ride")
S.modeT = 0
m.load = 1
m.loadNow = 1
S.ground = {n = n, mat = (if J.T(m.mat) then m.mat else "concrete"), slope = math.acos(clamp(n[1], -1, 1)), vert = false, wall = false}
for _, e in J.each(m.W.edgesNear(m.p, 0.55)) do if ((((e.edge.type == "coping") and (math.abs((e.p[1] - m.p[1])) < 0.15)) and (dot(m.W.edgeAt(e.edge, e.u).out, d) > 0.4)) and J.T(_t4.startDrop(m, e.edge, e.u, {kind = "drop-in"}))) then return
end
end end
walk = function(m, I, dt) local S = m.S
local T = m.T
local W = m.W
local K = T.walk
local h = W.hit
if ((S.board == "fly") and (S.boardT > (if J.T(S.blink) then 0.2 else 0.45))) then S.blink = false
board(m, "hand")
m.bus.emit("boardHand", {})
end
if ((S.board == "drop") and (S.boardT > K.drop)) then return mount(m)
end
if J.T(S.climb) then return climbing(m, dt)
end
local big = math.min(1, J.hypot(I.x, I.y))
local want = (if (big > 0.15) then (m.cam - math.atan2(I.x, I.y)) else nil)
local run = (big > 0.75)
local top = (if (big < 0.15) then 0 else (if (run and run ~= 0 and run ~= "") then (K.run * ((big * 0.6) + 0.4)) else (K.speed * (0.4 + (big * 0.8)))))
if (S.board == "drop") then top = math.max(top, v3.len(m.wv))
end
local dir = (if (want == nil) then {[0] = 0, 0, 0} else dirOf(want))
local g = (if J.T(m.air) then nil else m.groundN)
local slide = nil
if ((g and g ~= 0 and g ~= "") and (g[1] < K.steep)) then local down = norm({[0] = g[0], 0, g[2]})
local up = -(dot(dir, down))
if ((big > 0.15) and (up > 0.2)) then top = math.min(top, (K.slow * clamp(((g[1] / K.steep) + 0.25), 0, 1)))
else slide = v3.mul(down, 1.5)
end
if (g[1] < 0.16) then slide = v3.mul(down, 1)
end
end
local goal = (if (slide and slide ~= 0 and slide ~= "") then v3.add(v3.mul(dir, (top * 0.5)), slide) else v3.mul(dir, top))
local rate = (if J.T(m.air) then 1.6 else (if ((S.modeT < 0.6) and (big < 0.15)) then 3.5 else K.quick))
for _, i in J.each({[0] = 0, 2}) do m.wv[i] = damp(m.wv[i], goal[i], rate, dt)
end
local speed = J.hypot(m.wv[0], m.wv[2])
if (want ~= nil) then m.yaw = (m.yaw + clamp(((wrapAngle((want - m.yaw)) * K.turn) * dt), (-11 * dt), (11 * dt)))
end
local p = {[0] = (m.p[0] + (m.wv[0] * dt)), m.p[1], (m.p[2] + (m.wv[2] * dt))}
local held = 0
for _, c in J.each({[0] = (K.step + K.radius), 1.45, n = 2}) do local k = W.sphere({[0] = p[0], (p[1] + c), p[2]}, K.radius, touches)
for i = 0, J.under(k) do local t = touches[i]
local f = {[0] = t.n[0], 0, t.n[2]}
local l = J.hypot(f[0], f[2])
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
local lift = (if J.T(m.air) then 0.3 else K.step)
local found = (if J.T(W.cast(p[0], (p[1] + lift), p[2], 0, -1, 0, (lift + (if J.T(m.air) then math.max(0.02, ((-(m.vy) * dt) + 0.02)) else 0.32)))) then (h.ny > 0.12) else false)
local fy = h.y
local fn = (if (found and found ~= 0 and found ~= "") then {[0] = h.nx, h.ny, h.nz} else nil)
if J.T(m.air) then m.vy = (m.vy - (T.g * dt))
p[1] = (p[1] + (m.vy * dt))
if (m.vy < -0.1) then m.fell = math.max((if J.T(m.fell) then m.fell else -1000000000), p[1])
end
if (((found and found ~= 0 and found ~= "") and (m.vy <= 0.3)) and (p[1] <= (fy + 0.03))) then local v = -(m.vy)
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
m.wv = v3.mul(m.wv, (if (v > 5) then 0.5 else 0.9))
end
elseif ((found and found ~= 0 and found ~= "") and ((fy - p[1]) < (K.step + 0.01))) then settle(m, p, fy)
m.groundN = fn
m.mat = h.mat
else m.air = true
m.vy = 0
m.groundN = nil
m.fell = p[1]
end
if ((not J.T(m.air) and J.T(I.pressed.ollie)) and (S.board ~= "drop")) then m.air = true
m.vy = math.sqrt(((2 * T.g) * K.jump))
m.groundN = nil
if ((g and g ~= 0 and g ~= "") and (g[1] < K.steep)) then m.wv[0] = (m.wv[0] + (g[0] * 1.5))
m.wv[2] = (m.wv[2] + (g[2] * 1.5))
end
end
if ((big > 0.5) and (((held > 0.5) or ((g and g ~= 0 and g ~= "") and (g[1] < 0.8))) or (J.T(m.air) and (held > 0.2)))) then m.pressT = ((if J.T(m.pressT) then m.pressT else 0) + dt)
if ((m.pressT > 0.12) and J.T(climbUp(m, p, dir))) then return
end
else m.pressT = 0
end
m.p = p
m.q = quat.y(m.yaw)
S.vel = {[0] = m.wv[0], (if J.T(m.air) then m.vy else 0), m.wv[2]}
S.speed = speed
m.load = damp(m.load, (if J.T(m.air) then 0 else 1), 12, dt); S.load = m.load
S.walk = {speed = speed, yaw = m.yaw, air = (not not J.T(m.air)), run = (speed > 2.6)}
S.ground = (if J.T(m.air) then nil else {n = (if J.T(m.groundN) then m.groundN else UP), mat = m.mat, slope = 0, vert = false, wall = false})
if (not J.T(m.air) and (speed > 0.3)) then m.steps = ((if J.T(m.steps) then m.steps else 0) + ((speed * dt) / (if (speed > 2.6) then 1.15 else 0.72)))
if (m.steps > 1) then m.steps = (m.steps - 1)
m.stepL = (not J.T(m.stepL))
m.bus.emit("footstep", {foot = (if J.T(m.stepL) then "L" else "R"), run = (speed > 2.6), mat = m.mat})
end
end end
settle = function(m, p, fy) if (math.abs((fy - p[1])) > 0.05) then m.p = J.join(J.list(p))
shift(m, {[0] = p[0], fy, p[2]}, m.q, nil, 16)
m.dpv = {[0] = 0, 0, 0}
end
p[1] = fy end
climbUp = function(m, p, dir) local S = m.S
local T = m.T
local W = m.W
local K = T.walk
local h = W.hit
for _, d in J.each({[0] = 0.4, 0.65, 0.95, 1.3}) do local x = (p[0] + (dir[0] * d))
local z = (p[2] + (dir[2] * d))
if (not J.T(W.cast(x, ((p[1] + K.climb) + 0.3), z, 0, -1, 0, (K.climb + 0.3))) or (h.ny < 0.9)) then continue
end
local up = (h.y - p[1])
local to = {[0] = h.x, h.y, h.z}
if ((up < (K.step * 0.8)) or (up > K.climb)) then continue
end
if J.T(W.sphere({[0] = x, (to[1] + 0.95), z}, 0.2, touches)) then continue
end
local dur = (K.climbTime * clamp((0.45 + (up * 0.5)), 0.6, 1.4))
S.climb = {t = 0, dur = dur, up = up, from = J.join(J.list(p)), to = to}
m.air = false
m.vy = 0
m.wv = {[0] = 0, 0, 0}
m.p = p
m.pressT = 0
m.yaw = math.atan2(dir[0], dir[2])
return true
end
return false end
climbing = function(m, dt) local S = m.S
local C = S.climb
C.t = math.min(C.dur, (C.t + dt))
local s = (C.t / C.dur)
local y = smooth(0, 0.72, s)
local a = smooth(0.45, 1, s)
m.p = {[0] = (C.from[0] + ((C.to[0] - C.from[0]) * a)), (C.from[1] + (C.up * y)), (C.from[2] + ((C.to[2] - C.from[2]) * a))}
local q = quat.y(m.yaw)
m.q = quat.slerp(m.q, q, clamp((dt * 10), 0, 1))
S.vel = {[0] = 0, (C.up / C.dur), 0}
S.speed = 0.6
S.walk = {speed = 0.3, yaw = m.yaw, air = false, run = false}
if (C.t >= C.dur) then S.climb = nil
m.groundN = J.join(J.list(UP))
m.air = false
m.p = J.join(J.list(C.to))
end end
respawn = function(m, i) local S = m.S
clear(m)
local s
if ((i == nil) or (i == nil)) then local old = J.m_filter(m.safe, function(q) return ((S.time - q.t) > 0.8) end)
s = (function() local _t6 = J.m_pop(old); return if J.T(_t6) then _t6 else nearest(m) end)()
if J.T(s.p) then s = {pos = s.p, yaw = s.yaw}
end
m.safe = {}
else s = m.spawns[math.fmod((math.fmod(i, J.len(m.spawns)) + J.len(m.spawns)), J.len(m.spawns))]
end
put(m, (if (s and s ~= 0 and s ~= "") then s else {pos = {[0] = 0, 0, 0}, yaw = 0})) end
put = function(m, s) local S = m.S
local W = m.W
clear(m)
local p = J.join(J.list(s.pos))
local n = J.join(J.list(UP))
if (J.T(W.cast(p[0], (p[1] + 1), p[2], 0, -1, 0, 4)) and (W.hit.ny > 0.8)) then p = {[0] = W.hit.x, W.hit.y, W.hit.z}
n = {[0] = W.hit.nx, W.hit.ny, W.hit.nz}
m.mat = W.hit.mat
end
m.p = p
m.n = n
m.dir = norm(flat(dirOf((if J.T(s.yaw) then s.yaw else 0)), n))
m.v = 0
m.vel = {[0] = 0, 0, 0}
m.q = quat.look(m.dir, n)
m.bendRate = 0
m.load = 1
m.loadNow = 1
m.soft = 15
J.assign(S, J.all({vel = {[0] = 0, 0, 0}, speed = 0, travel = 1, pop = -1, walk = nil, bail = nil, load = 1, land = {t = 9, v = 0, quality = "clean"}, popT = 9, ground = {n = n, mat = (if J.T(m.mat) then m.mat else "concrete"), slope = 0, vert = false, wall = false}}, {"walk", "bail"}))
mode(m, "ride")
S.modeT = 0
board(m, "feet")
publish(m, 0, true)
m.jumped = true
m.bus.emit("respawn", {pos = J.join(J.list(p)), yaw = (if J.T(s.yaw) then s.yaw else 0)}) end
nearest = function(m) local b = nil
local d = math.huge
for _, s in J.each(m.spawns) do local q = v3.dist(s.pos, m.S.pos)
if (q < d) then d = q
b = s
end
end
return (if (b and b ~= 0 and b ~= "") then b else {pos = {[0] = 0, 0, 0}, yaw = 0}) end
dot = v3.dot
cross = v3.cross
norm = v3.norm
flat = v3.flat
mad = v3.mad
touches = {}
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
