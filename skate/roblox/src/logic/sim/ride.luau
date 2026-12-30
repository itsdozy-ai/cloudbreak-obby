--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ride.js. Change that file, not this one.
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
local wrapAngle = _t2.wrapAngle
local yawOf = _t2.yawOf
local dirOf = _t2.dirOf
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
local axle, flies, stand, settle, clearWay, ride, push, buttons, taps, special, pop, lipAhead, atLip, dropIn, faceAt, faceUnder, startDrop, follow, hopUp, ahead2, against, body, joints, startManual, holdManual, endHold, startStance, holdStance, secondFoot, startRevert, footplant, dot, cross, norm, flat, mad, turnAlong, facing, touches
axle = function(m, x, y, z, n, up, down) local W = m.W
local h = W.hit
if not J.T(W.cast((x + (n[0] * up)), (y + (n[1] * up)), (z + (n[2] * up)), -(n[0]), -(n[1]), -(n[2]), (up + down))) then return nil
end
local c = {[0] = h.nx, h.ny, h.nz}
if (dot(c, n) < 0.35) then return nil
end
return {h = (up - h.t), n = c, p = {[0] = h.x, h.y, h.z}, mat = h.mat, face = {[0] = h.fx, h.fy, h.fz}} end
flies = function(m) local p = m.p
local n = m.n
local dir = m.dir
local v = m.v
local T = m.T
local W = m.W
local t = T.ride.stickLook
local x = (p[0] + ((dir[0] * v) * t))
local y = ((p[1] + ((dir[1] * v) * t)) - (((T.g / 2) * t) * t))
local z = (p[2] + ((dir[2] * v) * t))
if not J.T(W.cast((x + (n[0] * 0.4)), (y + (n[1] * 0.4)), (z + (n[2] * 0.4)), -(n[0]), -(n[1]), -(n[2]), (0.4 + T.ride.stick))) then return true
end
return false end
stand = function(m, f, dt) local step
local T = m.T
local S = m.S
local a = T.board.axle
local n = m.n
local p = m.p
local F = axle(m, (p[0] + (f[0] * a)), (p[1] + (f[1] * a)), (p[2] + (f[2] * a)), n, 0.35, 0.15)
local R = axle(m, (p[0] - (f[0] * a)), (p[1] - (f[1] * a)), (p[2] - (f[2] * a)), n, 0.35, 0.15)
local C = axle(m, p[0], p[1], p[2], n, 0.35, 0.15)
step = function(c) return (if ((c and c ~= 0 and c ~= "") and (c.h > 0.12)) then (dot(c.n, n) > 0.9) else false) end
if J.T(step(F)) then F = nil
end
if J.T(step(R)) then R = nil
end
if J.T(step(C)) then C = nil
end
local along = (dot(f, m.dir) >= 0)
local lead = (if (along and along ~= 0 and along ~= "") then F else R)
local rear = (if (along and along ~= 0 and along ~= "") then R else F)
if (((m.v > 0.3) and (math.abs(m.slip) < 0.8)) and ((not (lead and lead ~= 0 and lead ~= "") or (dot(lead.n, m.dir) > 0.06)) or ((C and C ~= 0 and C ~= "") and (dot(C.n, m.dir) > 0.06)))) then if J.T(flies(m)) then local on = (if ((C and C ~= 0 and C ~= "") and (C.h > -0.02)) then (dot(C.n, n) > 0.985) else false)
if not (on and on ~= 0 and on ~= "") then return false
end
m.p = C.p
return settle(m, C.n, f, C, dt)
end
end
if ((F and F ~= 0 and F ~= "") and (R and R ~= 0 and R ~= "")) then local mid = v3.lerp(F.p, R.p, 0.5)
local dirF = norm(v3.sub(F.p, R.p))
local nn = norm(flat(norm(v3.add(F.n, R.n)), dirF))
if (C and C ~= 0 and C ~= "") then local up = dot(v3.sub(C.p, mid), nn)
if (up > 0.06) then mid = mad(mid, nn, (up - 0.06))
end
end
m.p = mid
return settle(m, nn, dirF, (if (C and C ~= 0 and C ~= "") then C else F), dt)
end
local one = J.either((if (C and C ~= 0 and C ~= "") then C else rear), lead)
if not (one and one ~= 0 and one ~= "") then return false
end
m.p = mad(p, n, one.h)
return settle(m, (if (C and C ~= 0 and C ~= "") then C.n else n), f, one, dt) end
settle = function(m, n, f, on, dt) local S = m.S
local old = m.n
local side = cross(old, m.dir)
local rise = (-((dot(n, m.dir) - dot(old, m.dir))) / math.max(dt, 0.0001))
m.bendRate = damp(m.bendRate, clamp(rise, -40, 40), 22, dt)
m.dir = norm(flat(turnAlong(m.dir, old, n), n))
m.n = n
f = norm(flat(f, n))
local q = quat.look(f, n)
local jump = v3.len(quat.toVec(quat.mul(q, quat.inv(m.q))))
local fair = (((math.abs(m.v) * 1.1) + 5) * dt)
if ((jump > fair) and (jump < 1)) then local e = quat.mul(q, quat.inv(m.q))
local k = ((jump - fair) / jump)
local d = quat.toVec(e)
for i = 0, 2 do m.dr[i] = (m.dr[i] - (d[i] * k))
end
end
m.q = q
m.mat = on.mat
S.ground = {n = n, mat = on.mat, slope = math.acos(clamp(n[1], -1, 1)), vert = false, wall = false}
return true end
clearWay = function(m, d, far) local t = far
for _, h in J.each({[0] = 0.3, 0.55, 1}) do if J.T(m.W.cast(m.p[0], (m.p[1] + h), m.p[2], d[0], d[1], d[2], t)) then t = m.W.hit.t
end
end
return t end
ride = function(m, I, dt) local brake, press, pull, hold, a, timed, wall, manual, stance
local S = m.S
local T = m.T
local A = m.A
local R = T.ride
local P = T.pop
if J.T(m.guide) then return follow(m, I, dt)
end
local x = (if (math.abs(I.x) < 0.12) then 0 else (math.sign(I.x) * math.pow(((math.abs(I.x) - 0.12) / 0.88), 1.25)))
local big = J.hypot(I.x, I.y)
manual = (S.mode == "manual")
stance = (S.mode == "stance")
local busy = J.either((if (manual and manual ~= 0 and manual ~= "") then manual else stance), (not not J.T(m.foot)))
local level = (m.n[1] > 0.95)
local steep = (1 - smooth(0.6, 0.9, m.n[1]))
local y = I.y
if (((((m.v < 0.25) and (level and level ~= 0 and level ~= "")) and not (busy and busy ~= 0 and busy ~= "")) and (math.abs(m.slip) < 0.3)) and (S.travel < 0)) then m.dir = v3.mul(m.dir, -1)
S.travel = 1
end
if ((big < 0.3) or (y > 0.3)) then m.away = (if (J.T(m.away) and (big > 0.3)) then (y < 0.3) else false)
end
local pivot = 0
if (((((m.v < 0.9) and (level and level ~= 0 and level ~= "")) and not (busy and busy ~= 0 and busy ~= "")) and (big > 0.35)) and (S.crouch < 0.2)) then if (y < -0.3) then m.downT = ((if J.T(m.downT) then m.downT else 0) + dt)
if ((m.v < 0.12) and (m.downT > 0.12)) then m.away = true
end
end
if ((y > -0.3) or J.T(m.away)) then local err = wrapAngle(((m.cam - math.atan2(I.x, I.y)) - yawOf(m.dir)))
if (math.abs(err) > 0.5) then m.pivoting = true
elseif (math.abs(err) < 0.02) then m.pivoting = false
end
if J.T(m.pivoting) then pivot = (clamp((err * 5), -(R.kickturn), R.kickturn) * (1 - smooth(0.5, 0.9, m.v)))
end
end
else m.pivoting = false
if (y > -0.3) then m.downT = 0
end
end
if (J.T(m.away) and (y < 0)) then y = big
end
if (((((m.v < 0.3) and (y > 0.3)) and not (busy and busy ~= 0 and busy ~= "")) and J.T(m.W.cast((m.p[0] + (m.n[0] * 0.1)), (m.p[1] + (m.n[1] * 0.1)), (m.p[2] + (m.n[2] * 0.1)), m.dir[0], m.dir[1], m.dir[2], (T.board.reach + 0.12)))) and (dot({[0] = m.W.hit.fx, m.W.hit.fy, m.W.hit.fz}, m.n) < 0.6)) then m.blocked = true
end
if (((y > 0.3) and not (busy and busy ~= 0 and busy ~= "")) and ((S.time - (if J.T(m.bumpT) then m.bumpT else -9)) < 0.8)) then m.blocked = true
end
m.blockT = (if (m.v > 0.9) then 0 else (if (J.T(m.blocked) and (m.v < 0.4)) then ((if J.T(m.blockT) then m.blockT else 0) + dt) else math.max(0, ((if J.T(m.blockT) then m.blockT else 0) - (dt * 0.4)))))
m.blocked = false
if ((((m.blockT > 0.3) and not J.T(m.turnAway)) and not (busy and busy ~= 0 and busy ~= "")) and (level and level ~= 0 and level ~= "")) then local see = function(a) return clearWay(m, turnAbout(m.dir, m.n, a), 6) end
local s = (if J.T(I.x) then -(math.sign(I.x)) else (if ((see(1.2) + see(1.8)) > (see(-1.2) + see(-1.8))) then 1 else -1))
m.turnAway = {t = 0, s = s}
m.blockT = 0
end
if J.T(m.turnAway) then local q = m.turnAway
q.t = (q.t + dt)
pivot = 0
if not J.T(q.free) then pivot = (q.s * 3.4)
if (((clearWay(m, m.dir, 1.5) >= 1.5) and (q.t > 0.25)) or (q.t > 1.6)) then q.free = q.t
m.bumpT = -9
end
end
if (((busy and busy ~= 0 and busy ~= "") or (J.T(q.free) and (q.t > (q.free + 1.6)))) or (big < 0.2)) then m.turnAway = nil
end
end
if J.T(S.revert) then m.noBrake = true
elseif (I.y > -0.25) then m.noBrake = false
end
brake = (if ((((y < -0.3) and not (busy and busy ~= 0 and busy ~= "")) and not J.T(m.away)) and not J.T(m.noBrake)) then smooth(0.3, 0.7, -y) else 0)
S.brake = damp(S.brake, brake, 10, dt)
local slipTo = 0
local aside = 0
if ((((brake > 0.2) and (math.abs(x) > 0.3)) and (m.v > (if J.T(m.sliding) then 0.8 else 2.4))) and (steep < 0.5)) then aside = -(math.sign(x))
m.sliding = true
else m.sliding = false
end
if (((((((S.travel < 0) and (level and level ~= 0 and level ~= "")) and not (busy and busy ~= 0 and busy ~= "")) and not J.T(m.sliding)) and (y > 0.3)) and (m.v > 1)) and (S.crouch < 0.1)) then m.backT = ((if J.T(m.backT) then m.backT else 0) + dt)
elseif not J.T(S.revert) then m.backT = 0
end
if (((J.T(A.revert) and (m.backT > R.revertAfter)) and not J.T(S.revert)) and not J.T(m.W.cast((m.p[0] + (m.n[0] * 0.4)), (m.p[1] + (m.n[1] * 0.4)), (m.p[2] + (m.n[2] * 0.4)), m.dir[0], m.dir[1], m.dir[2], (1 + m.v)))) then startRevert(m, 0)
end
if (I.y > -0.2) then m.backUp = S.time
end
if (((((S.land.t < R.revertIn) and not J.T(S.revert)) and not (busy and busy ~= 0 and busy ~= "")) and (m.v > 1.2)) and (S.crouch < 0.2)) then local flick = ((I.y < -0.55) and ((S.time - m.backUp) < 0.2))
local button = (if (m.n[1] < 0.96) then (if J.T(I.pressed.grind) then I.pressed.grind else (if (J.T(m.taps.grind) and ((S.time - m.taps.grind.t) < (0.18 + S.land.t))) then m.landGrind else nil)) else false)
if ((flick and flick ~= 0 and flick ~= "") or (button and button ~= 0 and button ~= "")) then m.landGrind = false
startRevert(m, I.x)
end
end
if J.T(S.revert) then local r = S.revert
local a = smooth(0, 1, (r.t / r.dur))
r.t = math.min(r.dur, (r.t + dt))
local b = smooth(0, 1, (r.t / r.dur))
m.slip = (m.slip + (((b - a) * math.pi) * r.dir))
slipTo = nil
if (r.t >= r.dur) then S.revert = nil
m.backT = 0
S.travel = -(S.travel)
m.slip = wrapAngle((m.slip + math.pi))
end
end
if (slipTo ~= nil) then m.slip = damp(m.slip, slipTo, 9, dt)
end
S.slide = damp(S.slide, aside, 9, dt)
if (not (aside and aside ~= 0 and aside ~= "") and (math.abs(S.slide) < 0.01)) then S.slide = 0
end
local slid = math.min(1, (math.abs(math.sin(m.slip)) + math.abs(math.sin((S.slide * 1.43)))))
if ((((slid > 0.45) and (m.v > 1.2)) and (not J.T(S.revert))) ~= (not not J.T(m.slideOn))) then m.slideOn = (not J.T(m.slideOn))
m.bus.emit("slide", {on = m.slideOn})
end
S.slip = m.slip
local steer = (if (busy and busy ~= 0 and busy ~= "") then (x * 0.35) else (if J.T(S.revert) then 0 else x))
m.turn = damp(m.turn, -steer, R.turnQuick, dt)
press = clamp(m.load, 0.55, 2.4)
local w = (m.turn * math.min((m.v / R.turnRadius), (((R.carveG * T.g) * press) / math.max(m.v, 0.1))))
if J.T(m.sliding) then w = (w * 0.45)
end
if not (level and level ~= 0 and level ~= "") then w = (w + ((m.turn * R.kickturn) * (1 - smooth(0.4, 1.9, m.v))))
end
w = (w + pivot)
local lft = cross(m.n, m.dir)
pull = (-(T.g) * lft[1])
hold = ((R.grip * math.max(0, (if m.loadNow ~= nil then m.loadNow else 1))) * T.g)
local over = ((math.sign(pull) * math.max(0, (math.abs(pull) - hold))) + ((pull * steep) * (1 - smooth(0.4, 1.6, m.v))))
w = (w + clamp((over / math.max(m.v, 0.9)), -7, 7))
if ((busy and busy ~= 0 and busy ~= "") and (stance and stance ~= 0 and stance ~= "")) then w = 0
end
m.dir = turnAbout(m.dir, m.n, (w * dt))
S.spin = w
S.lean = damp(S.lean, clamp(((m.turn * S.travel) * smooth(0.2, 2.5, m.v)), -1, 1), 14, dt)
if ((math.abs(m.turn) > 0.75) and (m.v > 3.5)) then m.carveT = ((if J.T(m.carveT) then m.carveT else 0) + dt)
if ((m.carveT > 0.25) and not J.T(m.carved)) then m.carved = true
m.bus.emit("carve", {hard = (m.v > 5.5)})
end
else m.carveT = 0
m.carved = false
end
a = (-(T.g) * m.dir[1])
local rolling = ((R.roll + ((R.drag * m.v) * m.v)) * (if ((m.mat == "grass") or (m.mat == "dirt")) then 14 else 1))
local curve = math.max(0, m.bendRate)
local room = (1 - smooth(R.pumpFade[0], R.pumpFade[1], m.v))
if ((I.y > 0.5) and not ((if J.T(m.wasUp) then m.wasUp else 0) > 0.5)) then m.legT = S.time
end
m.wasUp = (if (I.y > 0.5) then 1 else (if (I.y < 0.3) then 0 else m.wasUp))
if ((curve > 0.8) and not J.T(m.inCurve)) then m.inCurve = true
m.curveT = S.time
elseif (curve < 0.3) then m.inCurve = false
end
timed = (if (J.T(m.inCurve) and ((S.time - m.legT) < 0.7)) then (1 - smooth(0.12, 0.28, math.abs((m.legT - m.curveT)))) else 0)
local work = (((R.pumpIdle + (R.pumpStick * clamp(y, 0, 1))) + (R.pumpCrouch * S.crouch)) + (R.pumpTimed * timed))
if (not (busy and busy ~= 0 and busy ~= "") and (curve > 0.2)) then a = (a + (((m.v * curve) * work) * room))
end
S.pump = damp(S.pump, (if ((curve > 0.4) and (y > 0.2)) then clamp((curve / 3), 0, 1) else 0), 10, dt)
a = (a - ((rolling + ((S.brake * R.footBrake) * (1 - slid))) + (((slid * (if J.T(S.revert) then 0.25 else 1)) * R.slideBrake) * smooth(0, 1.5, m.v))))
if (manual and manual ~= 0 and manual ~= "") then a = (a - 0.1)
end
if (stance and stance ~= 0 and stance ~= "") then a = (a - 4)
end
if J.T(m.foot) then a = (a - 3)
end
S.tuck = damp(S.tuck, (smooth(6.5, 9, m.v) * (if (m.dir[1] < 0.2) then 1 else 0.3)), 4, dt)
push(m, y, (function() local _t6 = J.either(J.either(J.either(J.either(J.either(((m.blockT > 0) or (if J.T(m.turnAway) then (not J.T(m.turnAway.free)) else m.turnAway)), busy), pivot), (S.crouch > 0.05)), (slid > 0.3)), S.revert); return if J.T(_t6) then _t6 else (if J.T(m.away) then m.pivoting else m.away) end)(), dt)
if (((m.v < 0.06) and (math.abs((T.g * m.dir[1])) < 0.3)) and (m.pushing <= 0)) then m.v = 0
a = 0
end
local before = m.v
m.v = (m.v + ((a + m.pushing) * dt))
if (m.v < 0) then if ((math.abs(m.dir[1]) < 0.03) or ((before > 0) and (m.dir[1] < -0.02))) then m.v = 0
else m.v = -(m.v)
m.dir = v3.mul(m.dir, -1)
S.travel = -(S.travel)
m.turn = -(m.turn)
end
end
m.v = math.min(m.v, R.maxSpeed)
if J.T(buttons(m, I, dt, busy)) then return
end
if (not (busy and busy ~= 0 and busy ~= "") or (manual and manual ~= 0 and manual ~= "")) then if J.T(dropIn(m)) then return
end
end
if J.T(atLip(m, I, dt)) then return
end
local step = (m.v * dt)
wall = ahead2(m, step)
if ((S.mode == "bail") or (S.mode == "air")) then return
end
if (wall ~= nil) then step = math.min(step, wall)
end
local from = m.p
m.p = mad(m.p, m.dir, step)
m.free = m.v
if not J.T(stand(m, facing(m), dt)) then m.p = from
_t3.launch(m, (if J.T(m.lipPop) then m.lipPop.power else 0), I)
if J.T(m.fly) then _t3.air(m, J.assign({}, I, {pressed = {}, released = {}}), dt)
end
return
end
joints(m, from)
body(m)
if (S.mode == "bail") then return
end
local press2 = (m.n[1] + ((m.v * m.bendRate) / T.g))
m.loadNow = math.max(0, press2)
m.load = damp(m.load, m.loadNow, 12, dt)
if (S.land.t < 0.25) then m.load = (m.load + ((S.land.v * dt) * 3))
end
S.load = m.load
S.vel = v3.mul(m.dir, m.v)
S.speed = m.v
if ((manual and manual ~= 0 and manual ~= "") and (S.mode == "manual")) then holdManual(m, I, dt)
elseif ((stance and stance ~= 0 and stance ~= "") and (S.mode == "stance")) then holdStance(m, I, dt)
end
m.rough = math.max(0, (m.rough - (dt * 1.3)))
if ((((S.mode == "ride") and (level and level ~= 0 and level ~= "")) and (m.v > 0.5)) and ((S.time - (if J.T(m.safeT) then m.safeT else -9)) > 0.7)) then m.safeT = S.time
J.m_push(m.safe, {t = S.time, p = J.join(J.list(m.p)), yaw = yawOf(m.dir)})
if (J.len(m.safe) > 8) then J.m_shift(m.safe)
end
end end
push = function(m, y, no, dt) local S = m.S
local T = m.T
local R = T.ride
m.pushing = 0
local goal = (R.cruise * clamp(((y - 0.2) / 0.6), 0.35, 1))
if J.T(S.push) then local p = S.push
p.t = (p.t + dt)
local s = (p.t / p.dur)
if (no and no ~= 0 and no ~= "") then S.push = nil
return
end
if ((s > R.pushFrom) and (s < R.pushTo)) then local k = ((s - R.pushFrom) / (R.pushTo - R.pushFrom))
if not J.T(p.on) then p.on = true
local g = R.pushGain
p.gain = (clamp((g[0] - (g[1] * m.v)), 0, g[2]) * clamp((((goal + 0.5) - m.v) / 0.9), 0, 1))
m.bus.emit("push", {foot = (if ((S.travel * -(S.pop)) > 0) then "back" else "front")})
end
m.pushing = ((((p.gain * math.pi) / 2) * math.sin((math.pi * k))) / ((R.pushTo - R.pushFrom) * p.dur))
end
if (p.t >= p.dur) then S.push = nil
end
return
end
m.restT = ((if J.T(m.restT) then m.restT else 0) + dt)
local wait = (if (m.v < 2.5) then 0.02 else (0.02 + (0.35 * clamp(((m.v - 2.5) / 2.5), 0, 1))))
if (((((((no and no ~= 0 and no ~= "") or (y < 0.25)) or (math.abs(m.dir[1]) > 0.2)) or (m.n[1] < 0.95)) or (m.v > (goal - 0.35))) or (m.restT < wait)) or (S.land.t < 0.35)) then return
end
m.restT = 0
S.push = {t = 0, dur = R.pushTime, foot = "back"} end
buttons = function(m, I, dt, busy) local S = m.S
local T = m.T
local P = T.pop
local hit = I.pressed
local let1 = I.released
if ((((busy and busy ~= 0 and busy ~= "") and (S.mode == "manual")) and J.T(hit.grind)) and (S.hold.t < T.trick.twoTap)) then local d2 = (if (taps(m, "manual") == 2) then pick(m, "manual", I.dir, 2) else false)
if ((d2 and d2 ~= 0 and d2 ~= "") and (d2 ~= S.hold.def)) then S.hold = {def = d2, t = S.hold.t}
m.bus.emit("manualStart", {def = d2})
end
return false
end
if (J.T(I.ollie) and not J.T(m.foot)) then if ((J.T(hit.ollie) or (m.charge > 0)) or J.T(m.bufHeld)) then m.charge = (m.charge + dt)
m.bufHeld = false
end
end
if J.T(m.queue) then m.queue.t = (m.queue.t - dt)
S.crouch = math.max(S.crouch, damp(S.crouch, P.flip, 40, dt))
if (m.queue.t <= 0) then local q = m.queue
m.queue = nil
return (if J.T(q.none) then pop(m, 0.3, I) else pop(m, math.max(P.flip, smooth(0, P.charge, m.charge)), I, q))
end
return false
end
if J.T(m.foot) then return footplant(m, I, dt)
end
S.crouch = (if (m.charge > 0) then math.max((S.crouch * (if J.T(I.ollie) then 1 else 0.98)), smooth(-0.02, P.charge, m.charge)) else damp(S.crouch, 0, 12, dt))
if J.T(m.lipPop) then m.lipPop.t = (m.lipPop.t - dt)
if (m.lipPop.t < 0) then local w = m.lipPop.power
m.lipPop = nil
return pop(m, w, I)
end
return false
end
if (J.T(let1.ollie) and (m.charge > 0)) then return pop(m, math.max(P.tap, smooth(0, P.charge, m.charge)), I)
end
if (not J.T(I.ollie) and (m.charge > 0)) then m.charge = 0
end
if J.T(hit.flip) then m.queue = J.assign({}, {t = math.max(0, (P.wind - m.charge))}, _t3.bufferTrick(m, "flip", I))
return false
end
if (J.T(hit.grab) or J.T(hit.special)) then local def = (if (J.T(I.special) or J.T(hit.special)) then pick(m, "special", I.dir) else nil)
if (def and def ~= 0 and def ~= "") then return special(m, def, I)
end
if J.T(hit.grab) then if ((S.mode == "stance") or ((m.v < 0.7) and (m.n[1] > 0.97))) then return startStance(m, pick(m, "stance", I.dir, taps(m, "stance")), I)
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
if (((J.T(hit.grind) and not (busy and busy ~= 0 and busy ~= "")) and (m.n[1] > 0.9)) and (m.v > 0.6)) then startManual(m, I)
end
return false end
taps = function(m, name) local t = m.S.time
local k = m.taps[name]
local n = (if ((k and k ~= 0 and k ~= "") and ((t - k.t) < m.T.trick.twoTap)) then (math.fmod(k.n, 2) + 1) else 1)
m.taps[name] = {t = t, n = n}
return n end
special = function(m, def, I) local f = def.family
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
pop = function(m, power, I, trick) local S = m.S
local T = m.T
local P = T.pop
m.charge = 0
if ((not J.T(m.lipPop) and (m.n[1] < 0.72)) and (m.dir[1] > 0.25)) then local e = lipAhead(m, ((0.3 * m.v) + 0.15))
if ((e and e ~= 0 and e ~= "") and (e.t < 0.3)) then m.lipPop = {power = power, t = (e.t + 0.12)}
if (trick and trick ~= 0 and trick ~= "") then m.next = J.assign({}, trick, J.all({t = ((S.time + e.t) + 0.2)}, {"t"}))
end
return false
end
end
if ((S.mode == "manual") or (S.mode == "stance")) then endHold(m)
end
local h = lerp(P.low, P.high, power)
local up = math.sqrt(((2 * T.g) * h))
local n = m.n
local way = (if (n[1] > 0.75) then norm({[0] = (n[0] * 0.45), ((n[1] * 0.45) + 0.55), (n[2] * 0.45)}) else norm({[0] = n[0], (n[1] + 0.35), n[2]}))
local k = (if (n[1] > 0.75) then up else (up * 0.6))
m.vel = mad(v3.mul(m.dir, m.v), way, k)
if (trick and trick ~= 0 and trick ~= "") then m.next = J.assign({}, trick, J.all({t = (S.time + 0.3)}, {"t"}))
end
_t3.takeoff(m, {popped = true, power = power, windUp = (if J.T(I.special) then 0 else I.x)})
return true end
lipAhead = function(m, reach) local best = nil
for _, e in J.each(m.W.edgesNear(m.p, (reach + 0.2))) do if (e.edge.type ~= "coping") then continue
end
local d = v3.sub(e.p, m.p)
local up = dot(d, m.dir)
local side = math.abs(dot(d, m.n))
if ((side > 0.35) or (up < -0.1)) then continue
end
local s = (if (m.dir[1] > 0.1) then (d[1] / m.dir[1]) else up)
if (s > reach) then continue
end
if (not (best and best ~= 0 and best ~= "") or (s < best.d)) then best = J.assign({}, e, J.all({d = s, t = (s / math.max(m.v, 0.3))}, {"d"}))
end
end
return best end
atLip = function(m, I, dt) if (((not (J.T(I.grind) or J.T(m.want)) or (m.n[1] > 0.8)) or (m.dir[1] < 0.12)) or (m.noLock > 0)) then return false
end
local e = lipAhead(m, 0.32)
if not (e and e ~= 0 and e ~= "") then return false
end
m.vel = v3.mul(m.dir, m.v)
return _t4.lockNear(m, I, 0.5, true) end
dropIn = function(m) local A = m.A
if (((m.n[1] < 0.93) or (m.v < 0.25)) or (m.v > A.dropMax)) then return false
end
for _, e in J.each(m.W.edgesNear(m.p, (0.34 + (m.v * 0.012)))) do if ((e.edge.type ~= "coping") or (math.abs((e.p[1] - m.p[1])) > 0.12)) then continue
end
local at = m.W.edgeAt(e.edge, e.u)
local o = norm({[0] = at.out[0], 0, at.out[2]})
local into = dot(o, m.dir)
if ((into < 0.4) or (dot(v3.sub(e.p, m.p), o) < -0.02)) then continue
end
return startDrop(m, e.edge, e.u, {kind = "drop-in"})
end
return false end
faceAt = function(m, lip, o, tan, depth, wide) if wide == nil then wide = 1.1 end
local h = m.W.hit
if not J.T(m.W.cast((lip[0] + (o[0] * wide)), (lip[1] - depth), (lip[2] + (o[2] * wide)), -(o[0]), 0, -(o[2]), (wide + 0.6))) then return nil
end
local n = {[0] = h.nx, h.ny, h.nz}
if (((n[1] > 0.88) or (n[1] < -0.2)) or (dot(n, o) < 0.3)) then return nil
end
return {p = {[0] = h.x, h.y, h.z}, n = n, out = o, tan = J.join(J.list(tan)), lip = J.join(J.list(lip)), down = norm(flat({[0] = 0, -1, 0}, n)), mat = h.mat} end
faceUnder = function(m, edge, u, depth, wide) local at = m.W.edgeAt(edge, u)
local o = norm({[0] = at.out[0], 0, at.out[2]})
return (if J.T(dot(o, o)) then faceAt(m, at.p, o, at.tan, depth, wide) else nil) end
startDrop = function(m, edge, u, _t7) if _t7 == nil then _t7 = {} end
local kind = _t7.kind
local _t8 = _t7.fakie; if _t8 == nil then _t8 = false end
local fakie = _t8
local _t9 = _t7.soft; if _t9 == nil then _t9 = 15 end
local soft = _t9
local S = m.S
local T = m.T
local side = (dot(m.W.edgeAt(edge, u).tan, m.dir) * m.v)
local depth = clamp((0.42 + (m.v * 0.07)), 0.42, 0.9)
local F = nil
for _, d in J.each({[0] = depth, 0.5, 0.35, 0.25, n = 4}) do if J.T((function() F = faceUnder(m, edge, clamp((u + (side * 0.3)), 0.05, (if J.T(edge.closed) then 1000000000 else (J.len(edge) - 0.05))), d); return F end)()) then break
end
end
if not (F and F ~= 0 and F ~= "") then return false
end
if ((S.mode == "manual") or (S.mode == "stance")) then endHold(m)
end
local v1 = (math.sqrt(((m.v * m.v) + ((2 * T.g) * math.max(0.1, (m.p[1] - F.p[1]))))) * 0.95)
local slide = clamp(side, (-v1 * 0.8), (v1 * 0.8))
local to = norm(v3.add(v3.mul(F.down, math.sqrt(((v1 * v1) - (slide * slide)))), v3.mul(norm(flat(F.tan, F.n)), slide)))
local far = v3.dist(m.p, F.p)
local dur = clamp(((far * 1.25) / ((m.v + v1) / 2)), 0.2, 0.6)
local end_ = quat.rot(quat.between(m.n, F.n), ahead(m))
local yaw = angleAbout(end_, v3.mul(to, (if (fakie and fakie ~= 0 and fakie ~= "") then -1 else 1)), F.n)
if ((S.travel < 0) and (kind == "drop-in")) then yaw = angleAbout(end_, v3.mul(to, -1), F.n)
end
if ((math.abs(yaw) > 3) and (S.stance == "goofy")) then yaw = math.abs(yaw)
end
m.guide = {t = 0, dur = dur, p0 = J.join(J.list(m.p)), v0 = v3.mul(m.dir, m.v), p1 = F.p, v1 = v3.mul(to, v1), n0 = J.join(J.list(m.n)), n1 = F.n, yaw = yaw, mat = F.mat, done = 0}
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
follow = function(m, I, dt) local S = m.S
local g = m.guide
g.t = math.min(g.dur, (g.t + dt))
local s = (g.t / g.dur)
local e = smooth(0, 1, s)
local n = bend(g.n0, g.n1, e)
m.p = hermite(g.p0, g.v0, g.p1, g.v1, s, g.dur)
local vel = hermiteV(g.p0, g.v0, g.p1, g.v1, s, g.dur)
m.q = quat.mul(quat.between(m.n, n), m.q)
m.q = quat.norm(quat.mul(quat.axis(n, (g.yaw * (e - g.done))), m.q))
g.done = e
m.n = n
S.vel = vel
S.speed = v3.len(vel); m.v = S.speed
m.dir = norm(vel)
S.spin = 0
S.drop = J.assign({}, S.drop, J.all({t = g.t}, {"t"}))
S.load = damp(m.load, 0.5, 8, dt); m.load = S.load
if (J.T(I.ollie) and J.T(I.pressed.ollie)) then m.bufHeld = true
end
if (g.t >= g.dur) then m.guide = nil
S.drop = nil
m.v = v3.len(g.v1)
m.dir = norm(flat(g.v1, g.n1))
m.n = g.n1
m.bendRate = 0
m.loadNow = 0.5
local f = ahead(m)
S.travel = (if (dot(f, m.dir) >= 0) then 1 else -1)
m.slip = angleAbout(v3.mul(m.dir, S.travel), f, m.n)
if J.T(I.ollie) then m.bufHeld = true
end
S.ground = {n = m.n, mat = g.mat, slope = math.acos(clamp(m.n[1], -1, 1)), vert = false, wall = false}
end end
hopUp = function(m, reach) local p = m.p
local dir = m.dir
local W = m.W
local T = m.T
local A = m.A
local h = W.hit
if ((not J.T(W.cast(p[0], (p[1] + 0.05), p[2], dir[0], dir[1], dir[2], reach)) or (h.fy > 0.35)) or (((dir[0] * h.fx) + (dir[2] * h.fz)) > -0.45)) then return false
end
local t = h.t
local x = (h.x + (dir[0] * 0.06))
local y = h.y
local z = (h.z + (dir[2] * 0.06))
if (not J.T(W.cast(x, (y + 0.6), z, 0, -1, 0, 0.65)) or (h.ny < 0.9)) then return false
end
local up = (h.y - p[1])
if ((up <= 0.03) or (up > A.hop)) then return false
end
local vy = math.sqrt(((2 * T.g) * (up + 0.1)))
local rise = ((vy - math.sqrt(((vy * vy) - ((2 * T.g) * up)))) / T.g)
if ((t - T.board.reach) > (m.v * rise)) then return false
end
m.vel = v3.mul(dir, (m.v * 0.94))
m.vel[1] = vy
_t3.takeoff(m, {popped = false, hop = true})
return true end
ahead2 = function(m, step) local p = m.p
local n = m.n
local dir = m.dir
local W = m.W
local T = m.T
local S = m.S
local A = m.A
local h = W.hit
local near = (T.board.reach + step)
local reach = (near + (if J.T(A.auto) then (m.v * 0.2) else 0))
if (((J.T(A.auto) and (m.v > 1.2)) and (n[1] > 0.9)) and J.T(hopUp(m, reach))) then return nil
end
if ((m.v < 0.02) or not J.T(W.cast((p[0] + (n[0] * 0.05)), (p[1] + (n[1] * 0.05)), (p[2] + (n[2] * 0.05)), dir[0], dir[1], dir[2], reach))) then return nil
end
local f = {[0] = h.fx, h.fy, h.fz}
if (((dot(f, n) > 0.6) or (dot(f, dir) > -0.12)) or (h.t > near)) then return nil
end
local free = math.max(0, (h.t - T.board.reach))
m.blocked = true
against(m, norm(flat(f, n)), (if (m.v > 0) then "wall" else ""))
return free end
against = function(m, f, cause) local S = m.S
local A = m.A
local into = (-(dot(m.dir, f)) * m.v)
if (into <= 0) then return
end
if ((J.T(A.auto) and (into > (0.75 * m.v))) and ((S.time - (if J.T(m.slipT) then m.slipT else -9)) > 0.6)) then local l = cross(m.n, m.dir)
local free = function(s) return ((not J.T(m.W.cast((m.p[0] + (m.n[0] * 0.5)), (m.p[1] + (m.n[1] * 0.5)), (m.p[2] + (m.n[2] * 0.5)), (l[0] * math.sign(s)), (l[1] * math.sign(s)), (l[2] * math.sign(s)), 0.5))) and (not J.T(m.W.cast(((m.p[0] + (l[0] * s)) + (m.n[0] * 0.5)), ((m.p[1] + (l[1] * s)) + (m.n[1] * 0.5)), ((m.p[2] + (l[2] * s)) + (m.n[2] * 0.5)), m.dir[0], m.dir[1], m.dir[2], 0.9)))) end
local want = J.either(-(math.sign(J.either((S.lean * S.travel), (math.fmod((m.p[0] * 7919), 1) - 0.5)))), 1)
local side = (if J.T(free((0.42 * -want))) then -want else (if J.T(free((0.42 * want))) then want else 0))
if (side and side ~= 0 and side ~= "") then m.slipT = S.time
shift(m, mad(m.p, l, (side * 0.06)), m.q, nil, 14)
m.dir = turnAbout(m.dir, m.n, (side * 0.3))
m.v = (m.v * 0.93)
return
end
end
if (into > A.crash) then S.vel = v3.mul(m.dir, m.v)
return _t5.bail(m, (if (cause and cause ~= 0 and cause ~= "") then cause else "wall"))
end
local vel = mad(v3.mul(m.dir, m.v), f, into)
local v = v3.len(vel)
if (into > 1.2) then m.bus.emit("boardHit", {v = into, pos = J.join(J.list(m.p)), mat = m.mat})
end
if (v < 0.35) then m.bumpT = S.time
m.v = (math.min(m.v, 0) + 0)
m.p = mad(m.p, f, 0.012)
return
end
local to = norm(vel)
local turn = angleAbout(m.dir, to, m.n)
m.dir = to
m.v = (v * 0.97)
m.slip = wrapAngle((m.slip - turn))
if (math.abs(m.slip) > 1.5) then m.slip = 0
end end
body = function(m) local p = m.p
local n = m.n
local S = m.S
for _, h in J.each({[0] = 0.5, 1}) do local c = mad(p, n, h)
local k = m.W.sphere(c, 0.2, touches)
for i = 0, J.under(k) do local t = touches[i]
local f = flat(t.n, n)
local l = v3.len(f)
if ((l < 0.75) or (dot(t.n, n) > 0.55)) then continue
end
local g = v3.mul(f, (1 / l))
m.p = mad(m.p, g, math.min(t.depth, 0.03))
against(m, g, "wall")
if (S.mode == "bail") then return
end
end
end end
joints = function(m, a) local j = m.joint
local b = m.p
if ((not (j and j ~= 0 and j ~= "") or (m.n[1] < 0.97)) or (m.v < 0.8)) then return
end
for _, s in J.each({[0] = 0.18, -0.18}) do local x = (m.dir[0] * s)
local z = (m.dir[2] * s)
if ((math.floor(((a[0] + x) / j)) ~= math.floor(((b[0] + x) / j))) or (math.floor(((a[2] + z) / j)) ~= math.floor(((b[2] + z) / j)))) then m.bus.emit("joint", {v = m.v})
end
end end
startManual = function(m, I, def) local S = m.S
def = (if (def and def ~= 0 and def ~= "") then def else pick(m, "manual", I.dir, taps(m, "manual")))
if not (def and def ~= 0 and def ~= "") then return
end
if (J.T(S.hold) and (S.mode == "manual")) then return
end
mode(m, "manual")
S.hold = {def = def, t = 0}
S.push = nil
startBalance(m, (S.lean * 0.2))
m.manualBtn = true
m.bus.emit("manualStart", {def = def}) end
holdManual = function(m, I, dt) local S = m.S
local A = m.A
S.hold.t = (S.hold.t + dt)
local fell = balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, S.hold.t)
if (fell and fell ~= 0 and fell ~= "") then local hard = ((A == m.T.assist.real) or (((not J.T(A.softFall)) and (m.v > 3.5)) and (m.rnd() < 0.5)))
endHold(m)
if (hard and hard ~= 0 and hard ~= "") then S.vel = v3.mul(m.dir, m.v)
return _t5.bail(m, "manual")
end
S.land = {t = 0, v = 0.5, quality = "sketchy"}
m.v = (m.v * 0.85)
return
end
if (((not J.T(I.grind) and (S.hold.t > 0.25)) or (m.v < 0.35)) or (m.n[1] < 0.8)) then endHold(m)
end end
endHold = function(m) local S = m.S
if not J.T(S.hold) then return
end
local was = S.mode
if (was == "manual") then m.bus.emit("manualEnd", {def = S.hold.def, t = S.hold.t})
end
S.hold = nil
S.balance = 0
S.balanceV = 0
if ((was == "manual") or (was == "stance")) then mode(m, "ride")
end end
startStance = function(m, def, I) if not (def and def ~= 0 and def ~= "") then return false
end
local S = m.S
local v = (if J.T(def.move) then def.move else {})
local timed = (((v.holds == false) or (v.roll ~= nil)) or (v.shuv ~= nil))
S.push = nil
mode(m, "stance")
S.modeT = 0
S.hold = {def = def, t = 0, dur = (if (timed and timed ~= 0 and timed ~= "") then 0.95 else 0)}
startBalance(m)
m.stickT = 0
m.bus.emit("stance", {def = def})
return false end
holdStance = function(m, I, dt) local S = m.S
local H = S.hold
H.t = (H.t + dt)
local fell = (if not J.T(H.dur) then balance(m, (if (math.abs(I.x) < 0.1) then 0 else I.x), dt, H.t, 0.6) else false)
m.stickT = (if (I.y > 0.6) then ((if J.T(m.stickT) then m.stickT else 0) + dt) else 0)
if (((((fell and fell ~= 0 and fell ~= "") or (J.T(H.dur) and (H.t > H.dur))) or (m.stickT > 0.3)) or J.T(I.pressed.grind)) or J.T(I.pressed.ollie)) then endHold(m)
if ((fell and fell ~= 0 and fell ~= "") and (m.level == "real")) then S.vel = {[0] = 0, 0, 0}
_t5.bail(m, "balance")
end
end end
secondFoot = function(m, I) local S = m.S
local t = S.trick
if ((not (t and t ~= 0 and t ~= "") or (t.kind ~= "foot")) or (taps(m, "foot") ~= 2)) then return
end
local d = pick(m, "foot", I.dir, 2)
if (not (d and d ~= 0 and d ~= "") or (d == t.def)) then return
end
t.def = d
if J.T(m.foot) then m.foot.def = d
end
m.bus.emit("footplant", {def = d})
m.bus.emit("trick", {def = d, kind = "foot"}) end
startRevert = function(m, x) local S = m.S
S.revert = {t = 0, dur = 0.46, dir = (if (math.abs(x) > 0.3) then -(math.sign(x)) else (if (S.stance == "goofy") then 1 else -1))}
m.bus.emit("revert", {}) end
footplant = function(m, I, dt) local S = m.S
local T = m.T
local f = m.foot
f.t = (f.t + dt)
if J.T(I.pressed.grab) then secondFoot(m, I)
end
S.trick.t = f.t
S.trick.p = math.min(0.25, (f.t / S.trick.dur))
S.crouch = damp(S.crouch, 0.8, 14, dt)
if (f.t < f.dur) then return false
end
m.foot = nil
local up = math.sqrt(((2 * T.g) * T.pop.foot))
m.vel = mad(v3.mul(m.dir, m.v), norm({[0] = (m.n[0] * 0.4), ((m.n[1] * 0.4) + 0.6), (m.n[2] * 0.4)}), up)
_t3.takeoff(m, {popped = true, power = 0.8, foot = f.def})
if (J.T(m.fly) and (math.abs(I.x) > 0.25)) then m.fly.hush = true
end
return true end
dot = v3.dot
cross = v3.cross
norm = v3.norm
flat = v3.flat
mad = v3.mad
turnAlong = function(d, a, b) return (if (dot(a, b) > 0.99999) then d else quat.rot(quat.between(a, b), d)) end
facing = function(m) return v3.mul(turnAbout(m.dir, m.n, m.slip), m.S.travel) end
touches = {}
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
