--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/index.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local smooth = _t1.smooth
local damp = _t1.damp
local TAU = _t1.TAU
local _t2 = require(script.Parent.Parent.core.rig)
local newPose = _t2.newPose
local COUNT = _t2.COUNT
local ANKLE = _t2.ANKLE
local B = _t2.B
local OFFSET = _t2.OFFSET
local LENGTH = _t2.LENGTH
local _t3 = require(script.Parent.Parent.anim.deck)
local RAD = _t3.RAD
local _t4 = require(script.Parent.Parent.anim.controls)
local newControls = _t4.newControls
local mirror = _t4.mirror
local _t5 = require(script.Parent.Parent.anim.figure)
local NEUTRAL = _t5.NEUTRAL
local build = _t5.build
local _t6 = require(script.Parent.Parent.anim.blend)
local Blend = _t6.Blend
local _t7 = require(script.Parent.Parent.anim.body)
local solve = _t7.solve
local _t8 = require(script.Parent.Parent.anim.ride)
local rolling = _t8.rolling
local pushing = _t8.pushing
local braking = _t8.braking
local powerslide = _t8.powerslide
local dropping = _t8.dropping
local walling = _t8.walling
local _t9 = require(script.Parent.Parent.anim.air)
local flying = _t9.flying
local flipping = _t9.flipping
local near = _t9.near
local _t10 = require(script.Parent.Parent.anim.grabs)
local grabbing = _t10.grabbing
local GRABS = _t10.GRABS
require(script.Parent.Parent.anim.holds)
local _t11 = require(script.Parent.Parent.anim.grinds)
local grinding = _t11.grinding
local GRINDS = _t11.GRINDS
require(script.Parent.Parent.anim.grinds)
local _t12 = require(script.Parent.Parent.anim.holds)
local holding = _t12.holding
local HOLDS = _t12.HOLDS
local _t13 = require(script.Parent.Parent.anim.flipover)
local tipOver = _t13.tipOver
local _t14 = require(script.Parent.Parent.anim.walk)
local onFoot = _t14.onFoot
local cheer = _t14.cheer
local WALKS = _t14.WALKS
local _t15 = require(script.Parent.Parent.anim.footplants)
local stepOff = _t15.stepOff
local flyOff = _t15.flyOff
local _t16 = require(script.Parent.Parent.anim.stage)
local stage = _t16.stage
local createAnimator, add, sub, mul, len, rot, qm, LEG, BALL, HALF
createAnimator = function() local read, move, boardWay, turnHead, update, life, pin, leave, C, blend, pose, P, M, K, book
read = function(S, dt) K.S = S
K.dt = dt
K.time = M.time
J.cut(K.posts, 0)
K.part = ""
K.rate = 16
K.cut = false
K.spun = nil
K.pins[1] = nil; K.pins[0] = K.pins[1]
local foot = (((S.mode == "walk") or (S.mode == "getup")) or (S.mode == "bail"))
K.mx = (if (S.stance == "goofy") then -1 else 1)
K.mz = (if (foot and foot ~= 0 and foot ~= "") then 1 else (if (S.pop > 0) then -1 else 1))
if ((S.mode == "ride") and J.T(S.push)) then K.mz = (if (S.travel < 0) then -1 else 1)
end
local def = (function() local _t18 = (function() local _t17 = (if S.trick then S.trick.def else nil); return if J.T(_t17) then _t17 else (if S.grind then S.grind.def else nil) end)(); return if J.T(_t18) then _t18 else (if S.hold then S.hold.def else nil) end)()
K.def = def
if ((if def then def.id else nil) == "anti-casper") then K.mz = -(K.mz)
end
if ((S.mode == "lip") or ((S.mode == "plant") and ((if def then def.family else nil) ~= "footplant"))) then K.mz = 1
if (S.travel < 0) then K.mx = -(K.mx)
end
end
local my = (function() K.my = (K.mx * K.mz); return K.my end)()
K.ct = (S.travel * K.mz)
K.signY = (if (((K.mz < 0) and (def and def ~= 0 and def ~= "")) and J.m_test(J.regex("^nollie|^gingersnap|^helipop|^ghetto-bird", ""), def.id)) then -1 else 1)
K.speed = math.abs((if S.speed ~= nil then S.speed else len(S.vel)))
local w = (if J.T(S.spin) then S.spin else 0)
if (J.T(M.F) and (foot and foot ~= 0 and foot ~= "")) then local m = (quat.toVec(qm(quat.inv(M.F.q), S.rot))[1] / dt)
if (math.abs(m) < 25) then w = m
end
end
K.spin = (w * my)
M.turn = damp(M.turn, (if (S.mode == "air") then 0 else clamp(w, -4, 4)), (if (foot and foot ~= 0 and foot ~= "") then 14 else 9), dt)
K.turn = (M.turn * my)
K.lean = ((if J.T(S.lean) then S.lean else 0) * K.mx)
local b = 0
if ((S.mode == "ride") or (S.mode == "manual")) then local up = rot(quat.inv(S.rot), {[0] = 0, 1, 0})
b = (math.atan2(((up[0] * 0.8) + clamp((((M.turn * K.speed) * S.travel) / 9.81), -0.7, 0.7)), math.max(0.7, (if S.load ~= nil then S.load else 1))) / RAD)
b = (clamp((b + ((if J.T(S.lean) then S.lean else 0) * 5)), -32, 32) * smooth(0.2, 1.5, K.speed))
elseif (S.mode == "wall") then b = (24 * J.either((if S.wall then S.wall.side else nil), 0))
end
M.bank = damp(M.bank, b, 9, dt)
K.bank = (M.bank * K.mx)
local look = (if (K.ct > 0) then 0 else 180)
if ((S.mode == "air") or (((((S.mode == "ride") or (S.mode == "manual")) or (S.mode == "wall")) and (K.speed > 0.6)) and J.T(S.vel))) then local v = rot(quat.inv(S.rot), (if J.T(S.vel) then S.vel else {[0] = 0, 0, 0}))
look = (if (J.hypot(v[0], v[2]) > 0.8) then (math.atan2((v[0] * K.mx), (v[2] * K.mz)) / RAD) else (if (S.mode == "air") then M.look else look))
end
K.back = (0.5 - (0.5 * math.cos((look * RAD))))
M.look = look
K.look = (near(look, -75) + (if (math.abs(look) < 1) then -6 else (if (math.abs(look) > 179) then 15 else 0)))
K.popped = (if J.T(S.air) then (S.popT <= (S.air.t + 0.09)) else false) end
move = function(S) local key = S.mode
if (((S.mode == "bail") or (S.mode == "getup")) or (S.mode == "walk")) then return onFoot(P, K)
end
if ((S.mode == "ride") or (S.mode == "wall")) then rolling(P, K)
if (S.mode == "wall") then walling(P, K)
end
if J.T(S.drop) then dropping(P, K, S.drop)
key = (J.str(key) .. "drop")
end
if J.T(S.push) then pushing(P, K)
key = (J.str(key) .. J.str(K.part))
else if (((S.brake > 0.03) and not J.T(S.slide)) and (K.speed > 0.3)) then braking(P, K, smooth(0, 1, S.brake))
end
if J.T(S.slide) then powerslide(P, K, ((S.slide * 82) * K.my))
end
end
if ((if S.trick then S.trick.kind else nil) == "foot") then stepOff(P, K, clamp((S.trick.t / 0.2)))
key = (J.str(key) .. "foot")
end
key = (J.str(key) .. J.str(K.mz))
elseif (S.mode == "air") then flying(P, K)
local tr = S.trick
local mv = (function() local _t19 = (if tr then tr.def else nil); return if _t19 then _t19.move else nil end)()
if (((tr and tr ~= 0 and tr ~= "") and (mv and mv ~= 0 and mv ~= "")) and (tr.kind == "foot")) then local u = clamp((S.air.t / math.max(0.35, (S.air.t + S.air.left))))
if (u < 0.75) then flyOff(P, K, mv, u)
end
key = (J.str(key) .. ("foot" .. J.str((u < 0.66))))
elseif ((tr and tr ~= 0 and tr ~= "") and (mv and mv ~= 0 and mv ~= "")) then local hand = (if (tr.kind == "grab") then tr.hold else ((not not (J.T(mv.hand) or J.T(mv.hands))) or ((math.abs((if J.T(mv.body) then mv.body else 0)) >= 540) and (tr.def.id ~= "ollie-540"))))
local first = (if ((((hand and hand ~= 0 and hand ~= "") and (tr.kind ~= "grab")) and J.T(mv.roll)) and not J.T(mv.boardOff)) then 0.4 else 0)
if ((((tr.kind ~= "grab") and not J.T(tr.caught)) and (not (hand and hand ~= 0 and hand ~= "") or (tr.p < first))) and (((J.T(mv.roll) or J.T(mv.pitch)) or J.T(mv.phases)) or ((if J.T(mv.shuv) then mv.shuv else 0) ~= (if J.T(mv.body) then mv.body else 0)))) then flipping(P, K, mv, clamp((if (first and first ~= 0 and first ~= "") then (tr.p / first) else tr.p)))
key = (J.str(key) .. "flip")
elseif ((tr.kind == "grab") and (hand and hand ~= 0 and hand ~= "")) then grabbing(P, K, tr)
key = (J.str(key) .. J.str(tr.def.id))
elseif (((hand and hand ~= 0 and hand ~= "") and (tr.p > (first + 0.04))) and (tr.p < 0.86)) then grabbing(P, K, {def = tr.def, t = ((tr.p - first) * tr.dur), p = tr.p})
key = (J.str(key) .. J.str(tr.def.id))
end
if J.T(mv.invert) then tipOver(P, K, mv, tr.p)
end
end
if (not (tr and tr ~= 0 and tr ~= "") or not J.T((if mv then mv.invert else nil))) then M.tip = nil
end
if (S.modeT < 0.2) then K.rate = 24
end
elseif (S.mode == "grind") then grinding(P, K)
key = (J.str(key) .. J.str((function() local _t20 = (if S.grind then S.grind.def else nil); return if _t20 then _t20.id else nil end)()))
else holding(P, K)
key = (J.str(key) .. (J.str(J.either((function() local _t21 = (if S.hold then S.hold.def else nil); return if _t21 then _t21.id else nil end)(), "")) .. J.str(K.part)))
end
if ((M.cheer ~= nil) and (S.mode == "ride")) then M.cheer = (M.cheer + K.dt)
if ((M.cheer > 1.5) or (S.crouch > 0.1)) then M.cheer = nil
else cheer(P, M.cheer)
end
end
return key end
boardWay = function() if (K.spun == nil) then if J.T(M.swapped) then M.half = (not J.T(M.half))
M.swapped = false
end
return
end
M.swapped = (math.fmod(math.abs(math.floor((K.spun / 180) + 0.5)), 2) == 1)
if J.T(M.swapped) then P.bdYaw = (P.bdYaw - (180 * math.sign(K.spun)))
P.bdNose = -(P.bdNose)
P.bdRoll = -(P.bdRoll)
end end
turnHead = function(dt) local my = K.my
local want = (clamp((near(P.lkYaw, P.chYaw) - P.chYaw), -80, 80) * my)
local d = (want - (if M.neck ~= nil then M.neck else want))
local top = (620 * dt)
M.neck = ((if M.neck ~= nil then M.neck else want) + clamp((d * (1 - math.exp((-22 * dt)))), -top, top))
P.lkYaw = (P.chYaw + (M.neck * my)) end
update = function(S, dt) dt = clamp((if (dt and dt ~= 0 and dt ~= "") then dt else (1 / 60)), (1 / 480), 0.1)
M.time = (M.time + dt)
read(S, dt)
local F = {p = S.pos, q = S.rot}
local key = move(S)
local vel = (if J.T(S.vel) then S.vel else {[0] = 0, 0, 0})
boardWay()
turnHead(dt)
if (M.was ~= S.mode) then M.slow = (if ((M.was == "plant") or (M.was == "stance")) then 0.6 else 0)
M.was = S.mode
M.over = (rot(C.hips.q, {[0] = 0, 1, 0})[1] < -0.3)
end
if (M.slow > 0) then M.slow = (M.slow - dt)
K.rate = math.min(K.rate, 9)
end
for _, l in J.each(C.foot) do l.quick = (if (M.slow > 0) then (if J.T(M.over) then 2.7 else 3.4) else 0)
l.hang = (if ((M.slow > 0) and J.T(M.over)) then (M.slow / 0.3) else 0)
end
for _, h in J.each(C.hand) do h.quick = (if ((S.mode == "plant") or (M.slow > 0)) then 3.2 else 0)
end
build(P, C)
for _, f in J.each(K.posts) do f(C)
end
mirror(C, K.mx, K.mz)
if (M.half ~= M.swapped) then C.board.q = qm(C.board.q, HALF)
for _, l in J.each(J.join(J.list(C.foot), J.list(C.hand))) do l.held.p[0] = (l.held.p[0] * -1)
l.held.p[2] = (l.held.p[2] * -1)
l.held.q = qm(HALF, l.held.q)
end
end
local jump = nil
local kick = nil
local cut = ((key ~= M.key) or K.cut)
if J.T(M.F) then local inv = quat.inv(F.q)
local g = {p = add(M.F.p, mul(M.F.v, dt)), q = qm(quat.fromVec(mul(M.F.w, dt)), M.F.q)}
local d = sub(g.p, F.p)
local a = len(quat.toVec(qm(g.q, inv)))
if (len(sub(M.F.p, F.p)) > (1.5 + ((len(M.F.v) * dt) * 2))) then blend.reset()
M.pins = {[0] = nil, nil, n = 2}
M.F = nil
else local now
if (if (cut and cut ~= 0 and cut ~= "") then ((len(d) > 0.004) or (a > 0.01)) else ((len(d) > (0.03 + ((60 * dt) * dt))) or (a > (0.12 + ((120 * dt) * dt))))) then jump = {r = qm(inv, g.q), m = rot(inv, d)}
end
now = {v = mul(sub(F.p, M.F.p), (1 / dt)), w = mul(quat.toVec(qm(F.q, quat.inv(M.F.q))), (1 / dt))}
local cap = function(v, m) local l = len(v)
return (if (l > m) then mul(v, (m / l)) else v) end
if (((cut and cut ~= 0 and cut ~= "") and not J.T(M.fresh)) and J.T(M.F.now)) then M.held = M.F.now
kick = {v = {[0] = 0, 0, 0}, w = {[0] = 0, 0, 0}}
elseif ((J.T(M.fresh) and J.T(M.held)) and not (jump and jump ~= 0 and jump ~= "")) then kick = {v = rot(inv, mul(cap(sub(M.held.v, now.v), 7), (if J.T(K.popped) then 0.5 else 1))), w = rot(inv, cap(sub(M.held.w, now.w), 9))}
M.held = nil
end
M.fresh = cut
F.now = (if (jump and jump ~= 0 and jump ~= "") then M.F.now else now)
end
end
M.key = key
blend.step(C, dt, {cut = cut, rate = K.rate, jump = jump, kick = kick})
for _, l in J.each(C.foot) do if ((l.hang > 0) and (l.free.p[1] < 0.12)) then l.free.p[1] = 0.12
end
end
life(S, dt, F, (not not (kick and kick ~= 0 and kick ~= "")))
pin(dt, F)
C.air = (S.mode == "air")
solve(C, pose, dt)
for i = 0, J.under(COUNT) do pose.p[i] = add(F.p, rot(F.q, pose.p[i]))
pose.q[i] = quat.norm(qm(F.q, pose.q[i]))
end
pose.board.p = add(F.p, rot(F.q, pose.board.p))
pose.board.q = quat.norm(qm(F.q, pose.board.q))
M.F = {p = J.m_slice(F.p), q = J.m_slice(F.q), v = J.m_slice(vel), w = rot(F.q, {[0] = 0, (if J.T(S.spin) then S.spin else 0), 0}), now = (if J.T(F.now) then F.now else nil)}
return (if J.T(M.old) then leave(dt) else pose) end
life = function(S, dt, F, kicked) local t = M.time
local vel = (if J.T(S.vel) then S.vel else {[0] = 0, 0, 0})
if (J.T(M.vel) and not (kicked and kicked ~= 0 and kicked ~= "")) then local dv = rot(quat.inv(F.q), sub(vel, M.vel))
local l = len(dv)
if (l > 6) then dv = mul(dv, (6 / l))
end
for _, a in J.each(M.arms) do a.v = sub(a.v, mul(dv, 0.34))
end
end
M.vel = J.m_slice(vel)
for i = 0, 1 do local a = M.arms[i]
local h = C.hand[i]
local w = (13 + i)
local z = 0.55
local n = math.ceil((dt / 0.012))
local e = (dt / n)
for k = 0, J.under(n) do a.v = add(a.v, mul(add(mul(a.p, (-w * w)), mul(a.v, ((-2 * z) * w))), e))
a.p = add(a.p, mul(a.v, e))
end
local l = len(a.p)
if (l > 0.13) then a.p = mul(a.p, (0.13 / l))
end
local free = (1 - math.max(h.w, (if J.T(h.plant) then h.plant else 0), h.turn))
local s = (i * 1.7)
h.free.p = add(h.free.p, mul(add(a.p, {[0] = (0.0075 * (math.sin(((t * 1.31) + s)) + (0.6 * math.sin(((t * 2.17) + (2 * s)))))), (0.0075 * (math.sin((((t * 1.07) + 1) + s)) + (0.5 * math.sin(((t * 2.63) + s))))), (0.0075 * math.sin((((t * 0.93) + 2) + s)))}), free))
end
local ok = (if (S.mode == "plant") then 0.4 else 1)
local breath = math.sin((t * 1.9))
C.hips.p = add(C.hips.p, {[0] = (((0.006 * ok) * math.sin(((t * 3.4) + 0.4))) * math.sin((t * 0.7))), ((0.003 * ok) * breath), ((0.006 * ok) * math.sin((t * 2.3)))})
C.chest = qm(quat.fromVec({[0] = ((0.01 * math.sin((t * 1.23))) * ok), ((0.014 * math.sin(((t * 0.91) + 1))) * ok), ((0.01 * math.sin(((t * 1.57) + 2))) * ok)}), qm(C.chest, quat.x((-0.012 * breath))))
C.head = qm(quat.fromVec({[0] = (0.012 * math.sin((t * 0.83))), ((0.03 * math.sin(((t * 0.47) + 1))) + (0.012 * math.sin((t * 1.9)))), 0}), C.head)
local idle = (((((S.mode == "ride") and (not J.T(S.push))) and (K.speed < 0.3)) and (not (S.crouch > 0.05))) or (((S.mode == "walk") and (J.either((if S.walk then S.walk.speed else nil), 0) < 0.2)) and (not J.T((if S.walk then S.walk.air else nil)))))
M.nod = damp(M.nod, (if ((idle and idle ~= 0 and idle ~= "") and (S.modeT > 1.2)) then 1 else 0), 2, dt)
if (M.nod > 0.01) then local beat = (((t * TAU) * 92) / 60)
local n = (math.pow((0.5 + (0.5 * math.cos(beat))), 2) - 0.35)
C.head = qm(C.head, quat.x(((0.16 * n) * M.nod)))
C.chest = qm(C.chest, quat.x(((0.022 * n) * M.nod)))
C.hips.p[1] = (C.hips.p[1] - ((0.006 * (0.5 + (0.5 * math.cos(beat)))) * M.nod))
end end
pin = function(dt, F) local inv = quat.inv(F.q)
local swap = ((K.mx * K.mz) < 0)
local tread = nil
M.step = (if J.T(M.next) then M.next else {[0] = nil, nil, n = 2})
M.next = {[0] = nil, nil, n = 2}
if J.T(M.F) then local go = mul((if J.T(K.S.vel) then K.S.vel else {[0] = 0, 0, 0}), dt)
if ((len(go) > (0.5 * dt)) and (len(sub(F.p, M.F.p)) < (0.2 * len(go)))) then tread = {[0] = go[0], 0, go[2]}
end
end
for i = 0, 1 do local ball, q, p, l
local f = C.foot[i]
local heel = K.pins[(if (swap and swap ~= 0 and swap ~= "") then (1 - i) else i)]
local n = M.pins[i]
if (heel == nil) then M.next[i] = (if (f.w > 0) then nil else add(F.p, rot(F.q, add(f.free.p, rot(f.free.q, {[0] = 0, -ANKLE, BALL})))))
end
if (heel == nil) then if (n and n ~= 0 and n ~= "") then M.pins[i] = nil
blend.letGo(i, n.p, n.v, n.q)
f.free.p = J.m_slice(n.p)
f.free.q = J.m_slice(n.q)
end
continue
end
if ((n and n ~= 0 and n ~= "") and (tread and tread ~= 0 and tread ~= "")) then n.at = sub(n.at, tread)
end
if (f.w > 0) then continue
end
local q0 = f.free.q
local z = rot(q0, {[0] = 0, 0, 1})
if not (n and n ~= 0 and n ~= "") then local ball = add(f.free.p, rot(q0, {[0] = 0, -ANKLE, BALL}))
ball[1] = 0
M.pins[i] = {at = add(F.p, rot(F.q, ball)), face = qm(F.q, quat.y(math.atan2(z[0], z[2]))), t = 0, y0 = f.free.p[1], tilt = math.asin(clamp(-(z[1]), -1, 1)), v = {[0] = 0, 0, 0}, p = f.free.p, q = q0, o = {[0] = 0, 0, 0}, ov = {[0] = 0, 0, 0}}; n = M.pins[i]
if (J.T(M.step) and J.T(M.step[i])) then local v = mul(sub(n.at, M.step[i]), (1 / dt))
local l = J.hypot(v[0], v[2])
local c = (if (l > 7) then (7 / l) else 1)
if (l < 20) then n.ov = {[0] = (v[0] * c), 0, (v[2] * c)}
end
end
end
if (n.t > 0) then local w = 30
local e = math.exp((-w * dt))
for _, j in J.each({[0] = 0, 2}) do local u = (n.ov[j] + (w * n.o[j]))
n.o[j] = ((n.o[j] + (u * dt)) * e)
n.ov[j] = ((n.ov[j] - ((u * w) * dt)) * e)
end
end
n.t = (n.t + dt)
ball = rot(inv, sub(add(n.at, n.o), F.p))
local k = smooth(0, 0.06, n.t)
q = qm(qm(inv, n.face), quat.x((((heel * RAD) * k) + (n.tilt * (1 - k)))))
p = add(ball, rot(q, {[0] = 0, ANKLE, -BALL}))
p[1] = (p[1] + ((1 - k) * math.max(0, (n.y0 - p[1]))))
local top = add(C.hips.p, rot(C.hips.q, OFFSET[(if (i and i ~= 0 and i ~= "") then B.thighR else B.thighL)]))
local d = sub(p, top)
l = len(d)
local far = (LEG * 0.95)
if (l > far) then local m = mul(d, (-((l - far)) / l))
m[1] = 0
p = add(p, m)
n.at = add(n.at, rot(F.q, m))
end
n.v = mul(sub(p, n.p), (1 / dt))
n.p = p
n.q = q
f.free.p = J.m_slice(p)
f.free.q = q
f.plant = 1
f.toe = (heel * k)
end
for i = 0, 1 do M.toes[i] = (M.toes[i] + ((C.foot[i].toe - M.toes[i]) * (1 - math.exp((-32 * dt))))); C.foot[i].toe = M.toes[i]
end end
leave = function(dt) local O = M.old
O.t = (O.t + dt)
local k = smooth(0, O.dur, O.t)
if (k >= 1) then M.old = nil
return pose
end
for i = 0, J.under(COUNT) do pose.p[i] = v3.lerp(O.pose.p[i], pose.p[i], k)
pose.q[i] = quat.slerp(O.pose.q[i], pose.q[i], k)
end
return pose end
C = newControls()
blend = Blend.new()
pose = newPose()
P = J.assign({}, NEUTRAL)
M = {F = nil, key = "", time = 0, half = false, pins = {[0] = nil, nil, n = 2}, turn = 0, bank = 0, look = 0, arms = J.m_map({[0] = 0, 1}, function() return {p = {[0] = 0, 0, 0}, v = {[0] = 0, 0, 0}} end), nod = 0, toes = {[0] = 0, 0}, swapped = false, walk = {phase = 0}, old = nil}
K = {S = nil, dt = 0, time = 0, posts = {}, pins = {[0] = nil, nil, n = 2}, M = M}
K.pin = function(i, on, heel) if heel == nil then heel = 0 end
K.pins[i] = (if (on and on ~= 0 and on ~= "") then heel else nil) end
K.post = function(fn) return J.m_push(K.posts, fn) end
book = {def = nil, run = nil, A = nil, last = -1, pose = nil}
return {update = update, from = function(old, dur) if dur == nil then dur = 0.45 end
M.lay = v3.sub((if J.T(old.p[2]) then old.p[2] else old.p[1]), old.p[0])
M.old = {pose = {p = J.m_map(old.p, function(v) return J.m_slice(v) end), q = J.m_map(old.q, function(v) return J.m_slice(v) end)}, t = 0, dur = dur} end, celebrate = function() M.cheer = 0 end, preview = function(def, t) if (book.def ~= def) then book.def = def
book.run = stage(def)
book.last = -1
end
local R = book.run
local x = math.fmod((math.fmod(t, R.dur) + R.dur), R.dur)
if ((x < book.last) or (book.last < 0)) then book.A = createAnimator()
book.last = 0
book.pose = book.A.update(J.m_at(R, 0), (1 / 60))
end
while (book.last < (x - 0.000001)) do local d = math.min((1 / 60), (x - book.last))
book.last = (book.last + d)
book.pose = book.A.update(J.m_at(R, book.last), d)
end
return book.pose end, poses = {grabs = J.keys(GRABS), grinds = J.keys(GRINDS), holds = J.keys(HOLDS), walk = WALKS}, debug = {C = C, P = P, K = K, M = M, blend = blend}} end
add = v3.add
sub = v3.sub
mul = v3.mul
len = v3.len
rot = quat.rot
qm = quat.mul
LEG = (LENGTH[B.shinL] + LENGTH[B.footL])
BALL = 0.115
HALF = {[0] = 0, 1, 0, 0}
return {createAnimator = createAnimator}
