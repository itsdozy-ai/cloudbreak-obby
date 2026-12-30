--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/holds.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local smooth = _t1.smooth
local lerp = _t1.lerp
local TAU = _t1.TAU
local _t2 = require(script.Parent.Parent.anim.figure)
local fig = _t2.fig
local mix = _t2.mix
local toward = _t2.toward
local nudge = _t2.nudge
local facing = _t2.facing
local over = _t2.over
local tip = _t2.tip
local _t3 = require(script.Parent.Parent.anim.deck)
local RAD = _t3.RAD
local handTurn = _t3.handTurn
local deckTop = _t3.deckTop
local DECK = _t3.DECK
local _t4 = require(script.Parent.Parent.anim.seat)
local seat = _t4.seat
local balancing = _t4.balancing
local feetUnder = _t4.feetUnder
local onBoard = _t4.onBoard
local REST_ON = _t4.REST_ON
local _t5 = require(script.Parent.Parent.anim.grabs)
local hold = _t5.hold
local _t6 = require(script.Parent.Parent.links)("anim/grinds")
local planted, handstand, lie, onTail, seatAt, flick, copingFoot, swing, dog, holding, STAND, set, onBoardFlat, hopUp, HOLDS, holdPose
planted = function(P, K, t, _t7) local _t8 = _t7.hand; if _t8 == nil then _t8 = 1 end
local hand = _t8
local _t9 = _t7.edge; if _t9 == nil then _t9 = "toe" end
local edge = _t9
local _t10 = _t7.where; if _t10 == nil then _t10 = 0 end
local where = _t10
local _t11 = _t7.both; if _t11 == nil then _t11 = false end
local both = _t11
local _t12 = _t7.part; if _t12 == nil then _t12 = {} end
local part = _t12
local _t13 = _t7.turn; if _t13 == nil then _t13 = 0 end
local turn = _t13
local _t14 = _t7.tilt; if _t14 == nil then _t14 = 0 end
local tilt = _t14
local _t15 = _t7.stand; if _t15 == nil then _t15 = 0.6 end
local stand = _t15
local _t16 = _t7["in"]; if _t16 == nil then _t16 = 0.42 end
local from = _t16
local through = _t7.through
local _t17 = _t7.arm; if _t17 == nil then _t17 = {[0] = 0.03, 0.525, 0.06} end
local arm = _t17
local up = smooth(0, from, t)
local other = (1 - hand)
set(P, J.assign({}, {hipH = 0.5, hipFwd = 44, chFwd = 64, chYaw = -76, chSide = (if (hand and hand ~= 0 and hand ~= "") then -8 else 8), hipYaw = -86, bal = 0.35, arm = 0.1, bdY = 0.05, ffZ = 0.18, bfZ = -0.24, ffKnee = 14, bfKnee = 14, lkYaw = -84, lkDown = -34}, part))
local o = (if (hand and hand ~= 0 and hand ~= "") then "b" else "f")
local r = v3.lerp({[0] = 0.24, 0.26, 0.26}, arm, up)
P[(J.str(o) .. "Out")] = r[0]
P[(J.str(o) .. "Up")] = r[1]
P[(J.str(o) .. "Fwd")] = r[2]
P[(J.str(o) .. "Elb")] = (0.5 * up)
if not (both and both ~= 0 and both ~= "") then hold(K, other, edge, where, {open = 0.45, inside = (through == "between-legs")})
else local q = (if (hand and hand ~= 0 and hand ~= "") then "f" else "b")
P[(J.str(q) .. "Out")] = r[0]
P[(J.str(q) .. "Up")] = r[1]
P[(J.str(q) .. "Fwd")] = r[2]
P[(J.str(q) .. "Elb")] = (0.5 * up)
end
K.rate = 13
K.post(function(C) local a = (lerp(-70, (-178 + tilt), up) * RAD)
local palm = (if (both and both ~= 0 and both ~= "") then v3.lerp(C.hand[0].free.p, C.hand[1].free.p, 0.5) else J.m_slice(C.hand[hand].free.p))
local at = {[0] = 0, 0.05, 0.02}
local h = quat.rot(quat.x(a), v3.sub(C.hips.p, palm))
tip(C, quat.z(((-(math.atan2(h[0], math.max(0.2, h[1]))) * stand) * up)), palm)
local q = quat.mul(quat.y((turn * RAD)), quat.x(a))
over(C, q, palm, at)
local back = quat.inv(q)
for _, i in J.each((if (both and both ~= 0 and both ~= "") then {[0] = 0, 1} else {[0] = hand})) do local h = C.hand[i]
h.free.p = {[0] = (if (both and both ~= 0 and both ~= "") then ((if (i and i ~= 0 and i ~= "") then 1 else -1) * 0.2) else 0), 0.045, 0.02}
h.free.p = (if (both and both ~= 0 and both ~= "") then v3.add(at, quat.rot(quat.y((turn * RAD)), {[0] = 0, 0, ((if (i and i ~= 0 and i ~= "") then 0.21 else -0.21))})) else J.m_slice(at))
h.free.q = handTurn(quat.rot(quat.y((turn * RAD)), {[0] = -0.4, -0.25, ((if (i and i ~= 0 and i ~= "") then 0.6 else -0.6))}), {[0] = 0, -1, 0}, (not (i and i ~= 0 and i ~= "")))
h.turn = 1
h.plant = 1
h.curl = 30
h.on = 0
h.free.p = v3.add(palm, quat.rot(back, v3.sub(h.free.p, at)))
h.free.q = quat.mul(back, h.free.q)
end end) end
handstand = function(P, K, t, _t18) local _t19 = _t18.hands; if _t19 == nil then _t19 = {[0] = 0.3, -0.3} end
local hands = _t19
local _t20 = _t18.legs; if _t20 == nil then _t20 = {} end
local legs = _t20
local _t21 = _t18.nose; if _t21 == nil then _t21 = 0 end
local nose = _t21
local _t22 = _t18.arms; if _t22 == nil then _t22 = 0.52 end
local arms = _t22
local up = smooth(0, 0.55, t)
local sway = ((math.sin((K.time * 1.9)) * 3) + (clamp((if J.T(K.S.balance) then K.S.balance else 0), -1, 1) * 9))
if (nose and nose ~= 0 and nose ~= "") then seat(P, {[0] = 0, DECK.wheel, -(DECK.truck)}, 0, nose, 0, {at = {[0] = 0, DECK.wheel, -(DECK.truck)}})
end
P.bfOn = 0; P.ffOn = P.bfOn
P.bal = 0
P.twist = 0
K.post(function(C) local a = (lerp(70, 180, up) * RAD)
local y = quat.y((-86 * RAD))
local hq = quat.mul(quat.mul(quat.x((sway * RAD)), y), quat.x(a))
local cq = quat.mul(y, quat.x((lerp(95, 176, up) * RAD)))
local hz = J.m_filter(hands, function(h) return (h ~= nil) end)
local mid = v3.add(onBoard(C, {[0] = 0, 0.105, (J.m_reduce(hz, function(s, h) return (s + h) end, 0) / J.len(hz))}), {[0] = 0, arms, 0})
local ch = v3.sub(mid, quat.rot(cq, {[0] = 0, 0.185, -0.005}))
local sq = quat.slerp(hq, cq, 0.5)
local sp = v3.sub(ch, quat.rot(sq, {[0] = 0, 0.17, -0.01}))
C.hips.p = v3.sub(sp, quat.rot(hq, {[0] = 0, 0.11, -0.005}))
C.hips.q = hq
C.chest = cq
C.head = quat.mul(y, quat.x((lerp(70, 140, up) * RAD)))
J.m_forEach(hands, function(z, i) local h = C.hand[i]
if (z == nil) then h.free.p = v3.add(ch, quat.rot(cq, {[0] = ((if (i and i ~= 0 and i ~= "") then -1 else 1) * 0.6), 0.2, 0}))
return
end
h.held.p = {[0] = 0.01, (deckTop(z) + 0.045), z}
h.held.q = handTurn({[0] = -0.75, 0, ((if (i and i ~= 0 and i ~= "") then -0.65 else 0.65))}, {[0] = 0, -1, 0}, (not (i and i ~= 0 and i ~= "")))
h.on = 1
h.curl = 10
h.elbow = 0.3 end)
for _, i in J.each({[0] = 0, 1}) do local f = C.foot[i]
local L = (if J.T(legs[i]) then legs[i] else {})
local s = (if (i and i ~= 0 and i ~= "") then -1 else 1)
local q = quat.mul(hq, facing(0, (if J.T(L.fwd) then L.fwd else 0), 0))
f.free.p = v3.add(C.hips.p, quat.rot(q, {[0] = ((s * 0.1) + ((if J.T(L.out) then L.out else 0) * s)), -((if J.T(L.len) then L.len else 0.86)), (if J.T(L.z) then L.z else 0)}))
f.free.p = v3.lerp({[0] = 0.05, 0.15, ((if (i and i ~= 0 and i ~= "") then -0.2 else 0.2))}, f.free.p, smooth(0.05, 0.6, t))
f.free.q = quat.mul(q, quat.x(((if L.point ~= nil then L.point else 50) * RAD)))
f.on = 0
f.w = 0
end end) end
lie = function(P, K) P.bal = 0
P.bfOn = 0; P.ffOn = P.bfOn
K.post(function(C) local top = (C.board.p[1] + 0.105)
local back = quat.mul(quat.y(0), quat.x((-88 * RAD)))
C.hips.p = {[0] = 0, (top + 0.115), 0.14}
C.hips.q = back
C.chest = quat.x((-84 * RAD))
C.head = quat.x((-58 * RAD))
for _, i in J.each({[0] = 0, 1}) do local s = (if (i and i ~= 0 and i ~= "") then -1 else 1)
local f = C.foot[i]
local h = C.hand[i]
f.free.p = {[0] = (s * 0.07), (top + 0.075), 0.955}
f.free.q = quat.mul(quat.y(((s * 12) * RAD)), quat.x((-62 * RAD)))
f.on = 0
h.free.p = {[0] = (-s * 0.07), (top + 0.27), (-0.16 + (if (i and i ~= 0 and i ~= "") then 0.03 else 0))}
h.free.q = handTurn({[0] = -s, 0.05, -0.35}, {[0] = 0, -1, 0}, (not (i and i ~= 0 and i ~= "")))
h.turn = 1
h.on = 0
h.elbow = 0.4
end end) end
onTail = function(P, K, a, _t23) if _t23 == nil then _t23 = {} end
local _t24 = _t23.front; if _t24 == nil then _t24 = "truck" end
local front = _t24
local _t25 = _t23.hop; if _t25 == nil then _t25 = 0 end
local hop = _t25
local _t26 = _t23.roll; if _t26 == nil then _t26 = 0 end
local roll = _t26
local _t27 = _t23.holdNose; if _t27 == nil then _t27 = true end
local holdNose = _t27
local c = (if (a > 85) then {[0] = 0, 0.147, -0.405} else {[0] = 0, (deckTop(-0.405) - 0.012), -0.405})
set(P, {hipYaw = -176, chYaw = -172, lkYaw = -176, hipH = 0.8, hipFwd = 12, chFwd = 14, chSide = 0, fOut = 0.3, fUp = -0.2, bOut = 0.42, bUp = -0.02, bal = 0.4, hipX = 0, hipZ = 0.2, ffOn = 0, bfOn = 0})
local q = {[0] = 0, 0, 0}
seatAt(P, c, 0, a, roll, {[0] = 0, hop, 0})
P.hipH = (P.hipH + ((0.26 - 0.105) + hop))
K.post(function(C) local tr = v3.add(quat.rot(quat.inv(quat.z(0)), {[0] = 0, 0, 0}), onBoardFlat(C, roll, {[0] = 0, 0.04, -(DECK.truck)}))
local b = C.foot[1]
local f = C.foot[0]
b.free.p = {[0] = -0.055, (tr[1] + 0.105), (tr[2] + 0.055)}
b.free.q = facing(-172, 10, 0)
if (front == "truck") then f.free.p = {[0] = 0.055, (tr[1] + 0.105), (tr[2] + 0.055)}
f.free.q = facing(172, 10, 0)
elseif (front == "clamp") then f.free.p = {[0] = 0.05, (tr[1] + 0.2), (tr[2] - 0.13)}
f.free.q = facing(-100, 12, 0)
elseif (front == "free") then f.free.p = {[0] = 0.26, (tr[1] + 0.34), (tr[2] + 0.36)}
f.free.q = facing(150, 40, 0)
else f.free.p = v3.add({[0] = 0, tr[1], tr[2]}, front)
f.free.q = facing(160, 20, 0)
end
if (holdNose and holdNose ~= 0 and holdNose ~= "") then local n = onBoardFlat(C, roll, {[0] = 0, 0.16, 0.405})
local h = C.hand[0]
h.free.p = {[0] = (n[0] + 0.02), (n[1] + 0.055), (n[2] + 0.03)}
h.free.q = handTurn({[0] = -0.2, -0.75, -0.6}, {[0] = 0, -0.7, -0.5}, true)
h.turn = 1
h.curl = 65
h.plant = 1
end end) end
seatAt = function(P, c, yaw, nose, roll, at) local h = P.hipH
local x = P.hipX
local z = P.hipZ
seat(P, c, yaw, nose, 0, {at = at})
P.bdRoll = roll
P.hipH = h
P.hipX = x
P.hipZ = z end
flick = function(P, K, t, mv, _t28) if _t28 == nil then _t28 = {} end
local _t29 = _t28.start; if _t29 == nil then _t29 = 0.3 end
local start = _t29
local _t30 = _t28["end"]; if _t30 == nil then _t30 = 0.72 end
local end_ = _t30
local _t31 = _t28.height; if _t31 == nil then _t31 = 0.3 end
local height = _t31
local _t32 = _t28.hand; if _t32 == nil then _t32 = false end
local hand = _t32
local _t33 = _t28.low; if _t33 == nil then _t33 = false end
local low = _t33
local h = hopUp(t, start, (end_ + 0.04))
local k = smooth((start + 0.02), (end_ - 0.02), t)
local load = (smooth(0, 0.18, t) * (1 - smooth((start - 0.04), (start + 0.05), t)))
local sink = (smooth(end_, (end_ + 0.08), t) * (1 - smooth((end_ + 0.1), (end_ + 0.4), t)))
toward(P, {hipH = 0.5, chFwd = (if (hand and hand ~= 0 and hand ~= "") then 58 else 40), hipFwd = 32, hipZ = (if (hand and hand ~= 0 and hand ~= "") then 0.06 else 0)}, math.max(load, (sink * 0.6)))
P.hipH = (P.hipH + (h * (height + 0.02)))
P.fUp = (P.fUp + (0.25 * h))
P.bUp = (P.bUp + (0.25 * h))
local rel = ((if J.T(mv.shuv) then mv.shuv else 0) - (if J.T(mv.body) then mv.body else 0))
P.bdY = (P.bdY + ((h * height) * (if (low and low ~= 0 and low ~= "") then 0.35 else 0.5)))
P.bdRoll = (P.bdRoll - ((360 * (if J.T(mv.roll) then mv.roll else 0)) * k))
P.bdYaw = (P.bdYaw + (function() K.spun = ((-rel * k) * K.signY); return K.spun end)())
P.bdNose = (P.bdNose + ((360 * (if J.T(mv.pitch) then mv.pitch else 0)) * k))
if ((t > start) and (t < end_)) then P.bfOn = 0; P.ffOn = P.bfOn
local y = ((0.197 + ((h * height) * 1.05)) + (0.06 * hopUp(t, start, end_)))
set(P, {fpX = 0.052, fpY = y, fpZ = P.ffZ, fpYaw = P.ffYaw, bpX = 0.052, bpY = y, bpZ = P.bfZ, bpYaw = P.bfYaw, fpDown = (6 * h), bpDown = (6 * h)})
end
if ((hand and hand ~= 0 and hand ~= "") and (t < (start + 0.05))) then hold(K, 0, "nose", 0, {open = 0.5})
end end
copingFoot = function(P, K, t, edge, where, part) local u = smooth(0, 0.35, t)
set(P, J.assign({}, {hipH = 0.8, hipFwd = 22, chFwd = 34, chYaw = -62, chSide = 6, hipZ = 0.1, bdY = 0.34, bdZ = 0.26, bdNose = 8, bfOn = 0, ffZ = 0.12, fUp = 0.12, fOut = 0.42, ffKnee = 14}, part))
P.twist = ((K.lipSign * 100) * u)
P.pivY = 0
hold(K, 1, edge, where)
K.post(function(C) local f = C.foot[1]
f.free.p = {[0] = (-0.26 * math.sin((math.pi * clamp((t / 0.34))))), 0.09, 0}
f.free.q = quat.y(((P.twist - 80) * RAD))
f.plant = 1 end) end
swing = function(P, z) local a = (P.bdYaw * RAD)
P.bdX = (P.bdX + (-(math.sin(a)) * z))
P.bdZ = (P.bdZ + (z - (math.cos(a) * z))) end
dog = function(P, K, t) local n = 2
local u = (clamp((t / 0.92)) * n)
local i = math.min((n - 1), math.floor(u))
local k = smooth(0.12, 0.88, (u - i))
local a = ((K.spinSign * 180) * (i + k))
set(P, {ffZ = 0, hipH = 0.72, hipZ = 0.02})
K.spun = a; P.bdYaw = K.spun
P.bdNose = ((7 * math.sin((math.pi * k))) * (if (math.fmod(i, 2) ~= 0) then -1 else 1))
P.ffOn = 0
set(P, {fpX = 0.04, fpY = 0.197, fpZ = 0, fpYaw = (-48 + (22 * math.sin((math.pi * k)))), fpDown = 4})
P.bfOn = 0
local s = math.sin((math.pi * k))
set(P, {bpX = (0.06 + (0.1 * s)), bpY = (0.215 + (0.13 * s)), bpZ = -0.29, bpYaw = -86, bpDown = (10 * s)})
P.chYaw = (P.chYaw + ((18 * K.spinSign) * s))
P.fFwd = (P.fFwd + (0.1 * s)) end
holding = function(P, K) local S = K.S
local def = (if S.hold then S.hold.def else nil)
mix(STAND, STAND, 1, P)
if not (def and def ~= 0 and def ~= "") then return
end
local t = (if S.hold.t ~= nil then S.hold.t else S.modeT)
local m = def.move
local id = holdPose(def)
local spin = J.nn((if m.spin ~= nil then m.spin else -((if J.T(m.body) then m.body else 0))), 0)
P.lkYaw = K.look
K.spinSign = ((if (spin < 0) then 1 else -1) * K.signY)
K.lipSign = (if ((if m.spin ~= nil then m.spin else 180) < 0) then 1 else -1)
K.turned = function(x, a, b) return ((K.lipSign * math.abs((if J.T(m.spin) then m.spin else 180))) * smooth(a, b, x)) end
K.plantTurn = function(x) return (K.lipSign * lerp(0, math.min(150, (math.abs((if J.T(m.spin) then m.spin else 90)) * 0.55)), smooth(0.1, (if J.T(S.hold.dur) then S.hold.dur else 1.7), x))) end
if (id and id ~= 0 and id ~= "") then HOLDS[id](P, K, t)
elseif (S.mode == "manual") then HOLDS.manual(P, K, t)
else toward(P, {hipH = 0.66}, 1)
end
nudge(P, {hipH = -0.07, chFwd = 5}, ((smooth(0, 0.08, t) * (1 - smooth(0.12, 0.45, t))) * (if (S.mode == "plant") then 0 else 1))) end
STAND = fig({hipH = 0.72, hipFwd = 14, chFwd = 15, chYaw = -52, fOut = 0.42, fUp = -0.1, fFwd = 0.08, bOut = 0.42, bUp = -0.08, bFwd = 0, fElb = 0.12, bElb = 0.12, lkDown = 22})
set = function(P, part) return J.assign(P, part) end
local wheelie = function(P, K, back, part, nose, yaw) if part == nil then part = {} end
if nose == nil then nose = 12 end
if yaw == nil then yaw = 0 end
set(P, (if (back and back ~= 0 and back ~= "") then J.assign({}, {bfZ = -0.335, ffZ = 0.155, hipH = 0.73, chSide = 5}, part) else J.assign({}, {ffZ = 0.33, bfZ = -0.175, ffYaw = -60, hipH = 0.72, chFwd = 19, chSide = -5}, part)))
local z = (if (back and back ~= 0 and back ~= "") then -(DECK.truck) else DECK.truck)
seat(P, {[0] = 0, DECK.wheel, z}, yaw, (if (back and back ~= 0 and back ~= "") then nose else -nose), 0, {at = {[0] = 0, DECK.wheel, z}, w = (if (back and back ~= 0 and back ~= "") then 0.22 else 0.78), pull = 0.72}) end
local TOES = function(z) return {ffZ = z, bfZ = z, ffX = 0.056, bfX = -0.056, ffYaw = 4, bfYaw = -8, hipYaw = -8, chYaw = -6, ffKnee = 2, bfKnee = 2, chSide = 0} end
local spinTurn = function(P, K, rate, t) local a = (rate * (if (t < 0.5) then (t * t) else (t - 0.25)))
P.twist = (P.twist + a)
P.lkYaw = (P.lkYaw + (math.sign(rate) * 18))
toward(P, {fOut = 0.18, bOut = 0.18, fUp = -0.2, bUp = -0.2, fFwd = 0.26, bFwd = 0.26}, (0.75 * smooth(0.3, 1.2, t))) end
local lipped = function(P, K, c, yaw, nose, part, o) if o == nil then o = {} end
set(P, J.assign({}, part, {twist = 0}))
local face = (if o.turn ~= nil then o.turn else yaw)
seat(P, (if J.T(REST_ON[c]) then REST_ON[c] else c), 0, nose, 0, {w = (if o.w ~= nil then o.w else 0.5), pull = (if o.pull ~= nil then o.pull else 0.6)})
P.twist = face
P.pivY = 0
P.lkYaw = clamp(P.lkYaw, (P.chYaw - 74), (P.chYaw + 74)) end
local DECKLEAN = {hipH = 0.6, hipFwd = 22, chFwd = 26}
onBoardFlat = function(C, roll, p) local q = quat.mul(C.board.q, quat.z((-roll * RAD)))
return v3.add(C.board.p, v3.add(quat.rot(C.board.q, {[0] = 0, 0.07, 0}), quat.rot(q, v3.sub(p, {[0] = 0, 0.07, 0})))) end
local casper = function(P, K) set(P, {hipH = 0.74, hipFwd = 14, chFwd = 20, hipZ = 0, bfZ = -0.3, ffZ = 0.1})
seat(P, REST_ON.tailtip, 0, 24, 180, {w = 0.22, pull = 0.25})
_t6.casperFeet(P, K) end
local primo = function(P, K) set(P, {hipH = 0.72, hipFwd = 14, chFwd = 18, ffZ = 0.17, bfZ = -0.17})
seat(P, {[0] = -0.105, 0.09, 0}, 0, 0, 90, {w = 0.5, pull = 0.1})
_t6.edgeFeet(P, K) end
hopUp = function(t, a, b) return (if ((t > a) and (t < b)) then (((4 * (t - a)) * (b - t)) / ((b - a) * (b - a))) else 0) end
HOLDS = {manual = function(P, K) wheelie(P, K, true)
balancing(P, K, "z") end, ["nose-manual"] = function(P, K) wheelie(P, K, false)
balancing(P, K, "z") end, ["one-foot-manual"] = function(P, K) wheelie(P, K, true, {ffOn = 0, hipH = 0.76, chFwd = 10, chSide = 9})
set(P, {fpX = -0.06, fpY = 0.5, fpZ = 0.52, fpYaw = -38, fpDown = -4})
balancing(P, K, "z") end, ["one-foot-nose-manual"] = function(P, K) wheelie(P, K, false, {bfOn = 0, hipH = 0.76, chSide = -10, chFwd = 22})
set(P, {bpX = 0.04, bpY = 0.52, bpZ = -0.5, bpYaw = -80, bpDown = 34})
balancing(P, K, "z") end, ["hang-ten-nose-manual"] = function(P, K) wheelie(P, K, false, J.assign({}, TOES(0.3), {hipH = 0.74}))
balancing(P, K, "z") end, heelie = function(P, K) wheelie(P, K, true, J.assign({}, TOES(-0.305), {hipH = 0.7, chFwd = 24}))
balancing(P, K, "z") end, ["swedish-nose-wheelie"] = function(P, K) wheelie(P, K, false, {bfOn = 0, hipH = 0.74}, 15)
K.post(function(C) local a = onBoard(C, {[0] = 0, 0.1, -0.33})
C.foot[1].free.p = {[0] = (a[0] + 0.06), (a[1] - 0.045), (a[2] - 0.01)}
C.foot[1].free.q = facing(-88, -12, 0) end)
balancing(P, K, "z") end, ["g-turn"] = function(P, K, t) wheelie(P, K, false, {}, 10)
spinTurn(P, K, (K.spinSign * 150), t)
balancing(P, K, "z") end, ["360-spin"] = function(P, K, t) wheelie(P, K, true, {}, 8)
spinTurn(P, K, (K.spinSign * 420), t)
balancing(P, K, "z") end, ["nose-spin"] = function(P, K, t) wheelie(P, K, false, {}, 8)
spinTurn(P, K, (K.spinSign * 420), t)
balancing(P, K, "z") end, ["one-foot-spin"] = function(P, K, t) wheelie(P, K, true, {ffOn = 0, hipH = 0.77}, 8)
set(P, {fpX = -0.24, fpY = 0.62, fpZ = -0.02, fpYaw = -60, fpDown = 28})
spinTurn(P, K, (K.spinSign * 460), t)
balancing(P, K, "z") end, ["crossfoot-spin"] = function(P, K, t) wheelie(P, K, true, {ffZ = -0.33, ffYaw = -70, bfZ = -0.16, bfX = -0.05, bfYaw = -108, ffX = 0.03, hipH = 0.74, ffKnee = -4, bfKnee = -4}, 8)
spinTurn(P, K, (K.spinSign * 420), t)
balancing(P, K, "z") end, ["hang-ten-spin"] = function(P, K, t) wheelie(P, K, false, J.assign({}, TOES(0.3), {hipH = 0.76}), 9)
spinTurn(P, K, (K.spinSign * 420), t)
balancing(P, K, "z") end, spacewalk = function(P, K, t) local a = math.sin((t * 4.6))
wheelie(P, K, true, {}, 9)
P.pivZ = -0.18
P.bdYaw = (30 * a)
swing(P, -0.18)
P.hipYaw = (P.hipYaw + (14 * a))
P.chYaw = (P.chYaw - (26 * a))
P.fFwd = (P.fFwd + (0.16 * a))
P.bFwd = (P.bFwd - (0.16 * a))
balancing(P, K, "z") end, ["tic-tac"] = function(P, K, t) local s = (t * 6.6)
local a = math.sin(s)
local up = math.abs(math.cos(s))
wheelie(P, K, true, {bfZ = -0.32, hipH = 0.7}, (1 + (9 * up)))
P.bdYaw = (24 * a)
swing(P, -0.18)
P.hipYaw = (P.hipYaw + (12 * a))
P.chYaw = (P.chYaw - (30 * a))
P.fFwd = (P.fFwd + (0.18 * a))
P.bFwd = (P.bFwd - (0.18 * a))
P.hipH = (P.hipH - (0.03 * (1 - up))) end, endover = function(P, K, t) local k = clamp((t / 0.47))
local n = clamp(((t - 0.47) / 0.46))
local e = function(x) return ((x * x) * (3 - (2 * x))) end
local up = math.sin((math.pi * (if (t < 0.47) then k else n)))
set(P, {bfZ = -0.32, ffZ = 0.3, hipH = 0.68})
P.bdNose = ((if (t < 0.47) then -9 else 9) * math.max(0, up))
P.twist = ((K.spinSign * 180) * (e(k) + e(n)))
P.hipZ = (P.hipZ + ((if (t < 0.47) then 0.1 else -0.1) * up))
P.chYaw = (P.chYaw + ((K.spinSign * 20) * up))
P.pivY = 0 end, ["monster-walk"] = function(P, K, t) local k = clamp((t / 0.47))
local n = clamp(((t - 0.47) / 0.46))
local e = function(x) return ((x * x) * (3 - (2 * x))) end
local up = math.sin((math.pi * (if (t < 0.47) then k else n)))
set(P, {bfZ = -0.32, ffZ = 0.3, hipH = 0.66})
P.bdNose = ((if (t < 0.47) then -9 else 9) * math.max(0, up))
P.twist = ((K.spinSign * 180) * (e(k) - e(n)))
P.hipZ = (P.hipZ + ((if (t < 0.47) then 0.1 else -0.1) * up))
P.chYaw = (P.chYaw + ((K.spinSign * (if (t < 0.47) then 24 else -24)) * up))
P.pivY = 0 end, ["walk-the-dog"] = dog, toespin = function(P, K, t) local k = smooth(0.18, 0.74, t)
local off = ((t > 0.1) and (t < 0.8))
set(P, {hipH = 0.76, hipZ = 0.02})
K.spun = ((K.spinSign * 360) * k); P.bdYaw = K.spun
P.ffOn = 0
P.bfOn = (if (off and off ~= 0 and off ~= "") then 0 else 1)
local c = (smooth(0.02, 0.14, t) * (1 - smooth(0.8, 0.93, t)))
set(P, {fpX = 0.052, fpY = (0.197 + (0.012 * c)), fpZ = lerp(0.15, 0, c), fpYaw = lerp(-64, -50, c), fpDown = (14 * c)})
set(P, {bpX = (0.05 + (0.16 * c)), bpY = (0.2 + (0.16 * c)), bpZ = (-0.26 - (0.1 * c)), bpYaw = -86, bpDown = (18 * c)})
P.hipZ = (P.hipZ + (0.05 * c)) end, casper = function(P, K) casper(P, K)
balancing(P, K, "z") end, ["rail-stand"] = function(P, K) primo(P, K)
balancing(P, K, "x") end, pogo = function(P, K, t) local h = math.max(0, math.sin((t * 9.5)))
onTail(P, K, 89, {front = "clamp", hop = ((0.11 * h) * smooth(0.3, 0.6, t))})
P.hipH = (P.hipH - (0.05 * (1 - h)))
P.bUp = (P.bUp + (0.12 * h))
balancing(P, K, "x") end, ["50-50-truckstand"] = function(P, K) onTail(P, K, 74, {front = "free"})
balancing(P, K, "x") end, ["50-50-saran-wrap"] = function(P, K, t) local a = (TAU * smooth(0.12, 0.78, t))
onTail(P, K, 74, {front = {[0] = ((0.24 * math.cos(a)) - 0.1), (0.3 + (0.42 * math.sin((a / 2)))), (0.2 - (0.42 * (math.sin((a / 2)) ^ 2)))}, holdNose = ((t < 0.28) or (t > 0.62))}) end, ["fan-flip"] = function(P, K, t) onTail(P, K, 89, {front = (if ((t < 0.2) or (t > 0.78)) then "clamp" else "free"), roll = (-360 * smooth(0.22, 0.72, t)), holdNose = ((t < 0.24) or (t > 0.72)), hop = (0.16 * hopUp(t, 0.18, 0.76))})
P.hipH = (P.hipH + (0.1 * hopUp(t, 0.18, 0.76))) end, coffin = function(P, K) return lie(P, K) end, handstand = function(P, K, t) return handstand(P, K, t, {legs = {[0] = {}, {}}}) end, ["one-handed-handstand"] = function(P, K, t) return handstand(P, K, t, {hands = (if (t < 0.7) then {[0] = 0.1, -0.12} else {[0] = nil, 0, n = 2}), legs = {[0] = {out = 0.32, len = 0.76}, {out = 0.32, len = 0.76}}}) end, headstand = function(P, K, t) return handstand(P, K, t, {hands = {[0] = 0.19, -0.19}, arms = 0.27, legs = {[0] = {}, {}}}) end, ["handstand-wheelie"] = function(P, K, t) return handstand(P, K, t, {nose = (12 * smooth(0.4, 0.9, t)), legs = {[0] = {z = 0.12}, {z = -0.1}}}) end, ["handstand-flip"] = function(P, K, t) if (t < 0.55) then handstand(P, K, (math.min(t, 0.5) * 1.3), {legs = {[0] = {}, {}}})
else local h = (1 - smooth(0.55, 0.8, t))
P.bdRoll = (-360 * smooth(0.55, 0.78, t))
P.hipH = (P.hipH + (0.3 * h))
P.bdY = (P.bdY + (0.06 * h))
P.bfOn = (if (t > 0.8) then 1 else 0); P.ffOn = P.bfOn
set(P, {fpY = (0.2 + (0.4 * h)), bpY = (0.2 + (0.4 * h)), fpZ = 0.17, bpZ = -0.24})
end end, ["casper-360-flip"] = function(P, K, t) if (t < 0.32) then casper(P, K)
else flick(P, K, t, {roll = 0, shuv = K.def.move.shuv}, {start = 0.3, ["end"] = 0.74, height = 0.34})
P.bdRoll = (P.bdRoll + (180 * (1 - smooth(0.34, 0.7, t))))
end end, fingerflip = function(P, K, t) return flick(P, K, t, K.def.move, {hand = true, height = 0.32}) end, gingersnap = function(P, K, t) set(P, (if (t < 0.32) then TOES(0.28) else {}))
flick(P, K, t, K.def.move, {height = 0.36})
P.bdNose = (P.bdNose - (60 * hopUp(t, 0.3, 0.72))) end, ["old-school-kickflip"] = function(P, K, t) return flick(P, K, t, K.def.move, {height = 0.22, low = true}) end, ["body-varial"] = function(P, K, t) return flick(P, K, t, K.def.move, {height = 0.3}) end, ["rock-to-fakie"] = function(P, K, t) return lipped(P, K, {[0] = 0, 0.093, 0.03}, 0, ((2 - ((11 * math.sin((math.min(1, (t / 0.5)) * math.pi))) * 0.9)) + 4), J.assign({}, DECKLEAN, {hipZ = -0.05}), {w = 0.45, pull = 0.4}) end, ["rock-and-roll"] = function(P, K, t) local k = K.turned(t, 0.32, 0.85)
lipped(P, K, {[0] = 0, 0.093, (lerp(0.03, -0.15, smooth(0.25, 0.4, t)))}, 0, (lerp(-7, 12, smooth(0.2, 0.42, t)) * (1 - smooth(0.7, 0.95, t))), J.assign({}, DECKLEAN, {hipZ = -0.05}), {turn = k, pull = 0.5})
P.chYaw = (P.chYaw + (((math.sign(K.lipSign) * 26) * smooth(0.12, 0.35, t)) * (1 - smooth(0.7, 0.95, t)))) end, ["axle-stall"] = function(P, K) lipped(P, K, "both-trucks", (K.lipSign * 90), 0, J.assign({}, DECKLEAN, {hipH = 0.64}))
balancing(P, K, "x") end, ["tail-stall"] = function(P, K) lipped(P, K, {[0] = 0, 0.12, -0.345}, (K.lipSign * 180), 5, J.assign({}, DECKLEAN, {bfZ = -0.335, ffZ = 0.16, hipH = 0.66, chSide = 7}), {w = 0.12, pull = 0.75})
balancing(P, K, "z") end, ["nose-stall"] = function(P, K) lipped(P, K, {[0] = 0, 0.12, 0.345}, 0, -5, J.assign({}, DECKLEAN, {ffZ = 0.33, bfZ = -0.18, hipH = 0.66, chSide = -7}), {w = 0.88, pull = 0.75})
balancing(P, K, "z") end, disaster = function(P, K) lipped(P, K, {[0] = 0, 0.093, -0.03}, (K.lipSign * 180), -9, J.assign({}, DECKLEAN, {hipH = 0.56, chFwd = 34}), {w = 0.45}) end, ["blunt-to-fakie"] = function(P, K) lipped(P, K, "blunt", 0, 66, {hipH = 0.66, hipFwd = 26, chFwd = 30, bfZ = -0.32, ffZ = 0.12, hipZ = -0.08, chSide = -6}, {w = 0.25, pull = 0.45})
balancing(P, K, "z") end, ["noseblunt-stall"] = function(P, K) lipped(P, K, "noseblunt", (K.lipSign * 180), -66, {hipH = 0.66, hipFwd = 26, chFwd = 32, ffZ = 0.32, bfZ = -0.12, hipZ = 0.08}, {w = 0.75, pull = 0.45})
balancing(P, K, "z") end, ["pivot-stall"] = function(P, K) lipped(P, K, "back-truck", (K.lipSign * 112), 15, J.assign({}, DECKLEAN, {bfZ = -0.32, hipH = 0.66, chSide = 4}), {w = 0.15, pull = 0.8})
balancing(P, K, "z") end, ["pivot-to-fakie"] = function(P, K) lipped(P, K, "back-truck", 0, 18, J.assign({}, DECKLEAN, {bfZ = -0.32, hipH = 0.66, chSide = 4}), {w = 0.15, pull = 0.8})
balancing(P, K, "z") end, ["smith-stall"] = function(P, K) lipped(P, K, "back-truck", (K.lipSign * 112), -15, J.assign({}, DECKLEAN, {hipH = 0.6, ffZ = 0.21, hipSide = 4, bUp = 0.04}), {w = 0.2, pull = 0.7})
balancing(P, K, "x") end, ["feeble-stall"] = function(P, K) lipped(P, K, "back-truck", (K.lipSign * 66), -13, J.assign({}, DECKLEAN, {hipH = 0.61, ffZ = 0.21, bUp = 0.02}), {w = 0.2, pull = 0.7})
balancing(P, K, "x") end, nosepick = function(P, K) lipped(P, K, "front-truck", 0, -24, {hipH = 0.52, hipFwd = 36, chFwd = 50, chYaw = -62, ffZ = 0.22, bfZ = -0.23, fUp = 0.12, fOut = 0.38}, {w = 0.72, pull = 0.6})
hold(K, 1, "toe", 0)
balancing(P, K, "x") end, ["sally-rock"] = function(P, K, t) lipped(P, K, {[0] = 0, 0.093, 0.05}, (K.lipSign * 40), (5 - (14 * math.sin((math.min(1, (t / 0.6)) * math.pi)))), J.assign({}, DECKLEAN), {pull = 0.4}) end, layback = function(P, K, t) lipped(P, K, "back-truck", (K.lipSign * 90), 16, {hipH = 0.4, hipFwd = -4, chFwd = -18, chSide = 20, bfZ = -0.32, fUp = 0.12}, {turn = (K.lipSign * lerp(60, 130, smooth(0, 0.8, t))), w = 0.2})
_t6.press(K, 1, {[0] = 0.02, 0, -0.1})
K.post(function(C) C.hand[1].free.p = v3.add(quat.rot(quat.y((P.twist * RAD)), {[0] = 0.42, 0, -0.55}), {[0] = 0, 0.03, 0})
C.hand[1].free.p[1] = (if (C.hand[1].free.p[2] > 0) then 0.035 else -0.12) end) end, ["bertlemann-turn"] = function(P, K, t) lipped(P, K, {[0] = 0, 0, 0}, 0, 0, {hipH = 0.32, hipFwd = 40, chFwd = 52, fUp = 0.04, bfHeel = 10}, {turn = K.turned(t, 0.1, 0.8)})
K.post(function(C) local h = C.hand[1]
local q = quat.y((P.twist * RAD))
h.free.p = v3.add(quat.rot(q, {[0] = -0.5, 0, -0.05}), {[0] = 0, 0.04, 0})
h.free.q = handTurn(quat.rot(q, {[0] = -1, 0, -0.3}), {[0] = 0, -1, 0}, false)
h.turn = 1
h.plant = 1 end) end, ["crail-stall"] = function(P, K) lipped(P, K, {[0] = 0, 0.12, -0.345}, (K.lipSign * 180), 9, {hipH = 0.52, hipFwd = 38, chFwd = 62, chYaw = -40, bfZ = -0.335, ffZ = 0.14, fUp = 0.18, fOut = 0.36, fFwd = -0.06}, {w = 0.25, pull = 0.6})
hold(K, 1, "nose", 0, {open = 0.6})
balancing(P, K, "z") end, invert = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0}) end, ["frontside-invert"] = function(P, K, t) return planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = 0}) end, ["andrecht-invert"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "heel", where = 0.2, tilt = 10, part = {hipFwd = -14, chFwd = -8, bdRoll = 60, bdX = 0.3, bdY = 0.26, hipH = 0.62, bal = 0.25, arm = 0.5}}) end, eggplant = function(P, K, t) return planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = -0.05, part = {chFwd = 70}}) end, ["one-foot-eggplant"] = function(P, K, t) planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = -0.05, part = {chFwd = 70, ffOn = (if (t < 0.35) then 1 else 0), fpX = -0.06, fpY = 0.03, fpZ = 0.55, fpYaw = -50, fpDown = 36}}) end, ["gymnast-plant"] = function(P, K, t) return planted(P, K, t, {both = true, turn = K.plantTurn(t), part = {hipH = 0.8, hipFwd = 2, chFwd = 0, chYaw = -84, chSide = 0, ffZ = 0.14, bfZ = -0.18}}) end, ["layback-air"] = function(P, K, t) return planted(P, K, t, {turn = (K.lipSign * (90 + (20 * smooth(0, 1, t)))), edge = "toe", where = 0, tilt = 58, stand = 0, arm = {[0] = 0.46, 0.02, -0.12}, part = {hipH = 0.46, chFwd = 62, hipFwd = 40, arm = 0.5}}) end, ["tuck-knee-invert"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0.05, part = {hipFwd = 40, chFwd = 64, bdRoll = 14, bdX = 0.03, bdY = 0.05, hipH = 0.54, ffKnee = -20, bfKnee = -26}}) end, sadplant = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0, part = {bdNose = -26, hipZ = -0.13, hipH = 0.55, ffKnee = 0}}) end, ["happy-plant"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0.3, part = {bdNose = 26, hipZ = 0.1, hipH = 0.55, bfKnee = 0}}) end, ["smith-vert"] = function(P, K, t) return planted(P, K, t, {turn = (K.plantTurn(t) + 50), edge = "toe", where = 0.1, part = {bdYaw = 30, bdNose = -14, hipZ = -0.06}}) end, ["one-foot-invert"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = -0.1, part = {ffOn = (if (t < 0.35) then 1 else 0), fpX = -0.05, fpY = 0, fpZ = 0.52, fpYaw = -50, fpDown = 40}}) end, ["miller-flip"] = function(P, K, t) return planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = 0, part = {chFwd = 68}}) end, ["frontside-footplant"] = function(P, K, t) return copingFoot(P, K, t, "toe", 0.1, {}) end, ["indy-plant"] = function(P, K, t) return copingFoot(P, K, t, "toe", 0, {}) end, ["texas-plant"] = function(P, K, t) return copingFoot(P, K, t, "tail", 0, {bdZ = 0.62, bdY = 0.4, bdNose = 14, hipFwd = 34, chFwd = 42}) end}
local SAME = {["fakie-manual"] = "manual", ["anti-casper"] = "casper", ["backside-g-turn"] = "g-turn", ["double-fingerflip"] = "fingerflip", ["varial-fingerflip"] = "fingerflip", ["360-fingerflip"] = "fingerflip", ["frontside-rock-and-roll"] = "rock-and-roll", ["ho-ho-plant"] = "gymnast-plant", mcegg = "eggplant", elguerial = "invert", unit = "invert", ["jolly-mambo"] = "miller-flip", ["phillips-66"] = "invert", ["fakie-rock"] = "rock-to-fakie"}
holdPose = function(def) local id = (if J.T(def.move.pose) then def.move.pose else def.id)
return (if J.T(HOLDS[id]) then id else (if J.T(SAME[id]) then SAME[id] else (if J.T(HOLDS[def.id]) then def.id else (if J.T(SAME[def.id]) then SAME[def.id] else nil)))) end
local out = require(script.Parent.Parent.links)("anim/holds")
out.lie = lie
out.HOLDS = HOLDS
out.holdPose = holdPose
out.holding = holding
return out
