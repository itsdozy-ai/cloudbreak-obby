--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/holds.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_zTo(o, r) o[0], o[1], o[2], o[3] = 0, 0, math.sin((r / 2)), math.cos((r / 2)); return o end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local _k1 = {[0] = 0, 0.07, 0}
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local _k2 = {[0] = 0, 0, 0}
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function quat_yTo(o, r) o[0], o[1], o[2], o[3] = 0, math.sin((r / 2)), 0, math.cos((r / 2)); return o end
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local function quat_x(r) return {[0] = math.sin((r / 2)), 0, 0, (math.cos((r / 2)))} end
local _k3 = {[0] = 0, 1}
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function quat_y(r) return {[0] = 0, math.sin((r / 2)), 0, (math.cos((r / 2)))} end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local _k4 = {[0] = 0, 0.185, (-0.005)}
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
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
local _k5 = {[0] = 0, 0.17, (-0.01)}
local _k6 = {[0] = 0, 0.11, (-0.005)}
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local _k7 = {[0] = 0.24, 0.26, 0.26}
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function quat_z(r) return {[0] = 0, 0, math.sin((r / 2)), (math.cos((r / 2)))} end
local function quat_inv(q) return {[0] = -(q[0]), -(q[1]), -(q[2]), q[3]} end
local _k8 = {[0] = 0.42, 0, (-0.55)}
local _k9 = {[0] = 0, 0.03, 0}
local _k10 = {[0] = (-0.5), 0, (-0.05)}
local _k11 = {[0] = 0, 0.04, 0}
local _k12 = {[0] = (-1), 0, (-0.3)}
local function J_nn(a, b) if a ~= nil then return a end return b end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _s4 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local clamp = _t1.clamp
local _t2 = require(script.Parent.Parent.anim.figure)
local fig = _t2.fig
local mix = _t2.mix
local toward = _t2.toward
local nudge = _t2.nudge
local facing = _t2.facing
local over = _t2.over
local tip = _t2.tip
local _t3 = require(script.Parent.Parent.anim.deck)
local handTurn = _t3.handTurn
local deckTop = _t3.deckTop
local DECK = _t3.DECK
local _t4 = require(script.Parent.Parent.anim.seat)
local seat = _t4.seat
local balancing = _t4.balancing
local onBoard = _t4.onBoard
local REST_ON = _t4.REST_ON
local _t5 = require(script.Parent.Parent.anim.grabs)
local hold = _t5.hold
local _t6 = require(script.Parent.Parent.links)("anim/grinds")
local STAND = fig({hipH = 0.72, hipFwd = 14, chFwd = 15, chYaw = -52, fOut = 0.42, fUp = -0.1, fFwd = 0.08, bOut = 0.42, bUp = -0.08, bFwd = 0, fElb = 0.12, bElb = 0.12, lkDown = 22})
local function set(P, part) return J.assign(P, part) end
local function wheelie(P, K, back, part, nose, yaw) if part == nil then part = {} end
if nose == nil then nose = 12 end
if yaw == nil then yaw = 0 end
set(P, (if (back and back ~= 0 and back ~= "") then J.assign({}, {bfZ = -0.335, ffZ = 0.155, hipH = 0.73, chSide = 5}, part) else J.assign({}, {ffZ = 0.33, bfZ = -0.175, ffYaw = -60, hipH = 0.72, chFwd = 19, chSide = -5}, part)))
local z = (if (back and back ~= 0 and back ~= "") then -(DECK.truck) else DECK.truck)
seat(P, {[0] = 0, DECK.wheel, z}, yaw, (if (back and back ~= 0 and back ~= "") then nose else -nose), 0, {at = {[0] = 0, DECK.wheel, z}, w = (if (back and back ~= 0 and back ~= "") then 0.22 else 0.78), pull = 0.72}) end
local function TOES(z) return {ffZ = z, bfZ = z, ffX = 0.056, bfX = -0.056, ffYaw = 4, bfYaw = -8, hipYaw = -8, chYaw = -6, ffKnee = 2, bfKnee = 2, chSide = 0} end
local function spinTurn(P, K, rate, t) local a = (rate * (if (t < 0.5) then (t * t) else (t - 0.25)))
P.twist = (P.twist + a)
P.lkYaw = (P.lkYaw + (math.sign(rate) * 18))
toward(P, {fOut = 0.18, bOut = 0.18, fUp = -0.2, bUp = -0.2, fFwd = 0.26, bFwd = 0.26}, (0.75 * _smooth(0.3, 1.2, t))) end
local function lipped(P, K, c, yaw, nose, part, o) if o == nil then o = {} end
set(P, J.assign({}, part, {twist = 0}))
local face = (if o.turn ~= nil then o.turn else yaw)
seat(P, (if J_T(REST_ON[c]) then REST_ON[c] else c), 0, nose, 0, {w = (if o.w ~= nil then o.w else 0.5), pull = (if o.pull ~= nil then o.pull else 0.6)})
P.twist = face
P.pivY = 0
P.lkYaw = _clamp(P.lkYaw, (P.chYaw - 74), (P.chYaw + 74)) end
local DECKLEAN = {hipH = 0.6, hipFwd = 22, chFwd = 26}
local function onBoardFlat(C, roll, p) local q = quat_mul(C.board.q, quat_zTo(_s1, (-roll * 0.017453292519943295)))
return v3_add(C.board.p, v3_addTo(_s1, quat_rotTo(_s2, C.board.q, _k1), quat_rotTo(_s3, q, v3_subTo(_s4, p, _k1)))) end
local function casper(P, K) set(P, {hipH = 0.74, hipFwd = 14, chFwd = 20, hipZ = 0, bfZ = -0.3, ffZ = 0.1})
seat(P, REST_ON.tailtip, 0, 24, 180, {w = 0.22, pull = 0.25})
_t6.casperFeet(P, K) end
local function primo(P, K) set(P, {hipH = 0.72, hipFwd = 14, chFwd = 18, ffZ = 0.17, bfZ = -0.17})
seat(P, {[0] = -0.105, 0.09, 0}, 0, 0, 90, {w = 0.5, pull = 0.1})
_t6.edgeFeet(P, K) end
local function hopUp(t, a, b) return (if ((t > a) and (t < b)) then (((4 * (t - a)) * (b - t)) / ((b - a) * (b - a))) else 0) end
local function swing(P, z) local a = (P.bdYaw * 0.017453292519943295)
P.bdX = (P.bdX + (-(math.sin(a)) * z))
P.bdZ = (P.bdZ + (z - (math.cos(a) * z))) end
local function dog(P, K, t) local n = 2
local u = (_clamp((t / 0.92)) * n)
local i = math.min((n - 1), math.floor(u))
local k = _smooth(0.12, 0.88, (u - i))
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
local function seatAt(P, c, yaw, nose, roll, at) local h = P.hipH
local x = P.hipX
local z = P.hipZ
seat(P, c, yaw, nose, 0, {at = at})
P.bdRoll = roll
P.hipH = h
P.hipX = x
P.hipZ = z end
local function onTail(P, K, a, _t7) if _t7 == nil then _t7 = {} end
local _t8 = _t7.front; if _t8 == nil then _t8 = "truck" end
local front = _t8
local _t9 = _t7.hop; if _t9 == nil then _t9 = 0 end
local hop = _t9
local _t10 = _t7.roll; if _t10 == nil then _t10 = 0 end
local roll = _t10
local _t11 = _t7.holdNose; if _t11 == nil then _t11 = true end
local holdNose = _t11
local c = (if (a > 85) then {[0] = 0, 0.147, -0.405} else {[0] = 0, (deckTop(-0.405) - 0.012), -0.405})
set(P, {hipYaw = -176, chYaw = -172, lkYaw = -176, hipH = 0.8, hipFwd = 12, chFwd = 14, chSide = 0, fOut = 0.3, fUp = -0.2, bOut = 0.42, bUp = -0.02, bal = 0.4, hipX = 0, hipZ = 0.2, ffOn = 0, bfOn = 0})
local q = {[0] = 0, 0, 0}
seatAt(P, c, 0, a, roll, {[0] = 0, hop, 0})
P.hipH = (P.hipH + ((0.26 - 0.105) + hop))
K.post(function(C) local front = front
local tr = v3_add(quat_rot(quat_invTo(_s1, quat_zTo(_s2, 0)), _k2), onBoardFlat(C, roll, {[0] = 0, 0.04, -(DECK.truck)}))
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
else f.free.p = v3_add(J_set3(_s1, 0, tr[1], tr[2]), front)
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
local function lie(P, K) P.bal = 0
P.bfOn = 0; P.ffOn = P.bfOn
K.post(function(C) local top = (C.board.p[1] + 0.105)
local back = quat_mul(quat_yTo(_s1, 0), quat_xTo(_s2, (-88 * 0.017453292519943295)))
C.hips.p = {[0] = 0, (top + 0.115), 0.14}
C.hips.q = back
C.chest = quat_x((-84 * 0.017453292519943295))
C.head = quat_x((-58 * 0.017453292519943295))
for _, i in J_next, _k3, -1 do local s = (if (i and i ~= 0 and i ~= "") then -1 else 1)
local f = C.foot[i]
local h = C.hand[i]
f.free.p = {[0] = (s * 0.07), (top + 0.075), 0.955}
f.free.q = quat_mul(quat_yTo(_s1, ((s * 12) * 0.017453292519943295)), quat_xTo(_s2, (-62 * 0.017453292519943295)))
f.on = 0
h.free.p = {[0] = (-s * 0.07), (top + 0.27), (-0.16 + (if (i and i ~= 0 and i ~= "") then 0.03 else 0))}
h.free.q = handTurn({[0] = -s, 0.05, -0.35}, {[0] = 0, -1, 0}, (not (i and i ~= 0 and i ~= "")))
h.turn = 1
h.on = 0
h.elbow = 0.4
end end) end
local function handstand(P, K, t, _t12) local _t13 = _t12.hands; if _t13 == nil then _t13 = {[0] = 0.3, -0.3} end
local hands = _t13
local _t14 = _t12.legs; if _t14 == nil then _t14 = {} end
local legs = _t14
local _t15 = _t12.nose; if _t15 == nil then _t15 = 0 end
local nose = _t15
local _t16 = _t12.arms; if _t16 == nil then _t16 = 0.52 end
local arms = _t16
local up = _smooth(0, 0.55, t)
local sway = ((math.sin((K.time * 1.9)) * 3) + (_clamp((if J_T(K.S.balance) then K.S.balance else 0), -1, 1) * 9))
if (nose and nose ~= 0 and nose ~= "") then seat(P, {[0] = 0, DECK.wheel, -(DECK.truck)}, 0, nose, 0, {at = {[0] = 0, DECK.wheel, -(DECK.truck)}})
end
P.bfOn = 0; P.ffOn = P.bfOn
P.bal = 0
P.twist = 0
K.post(function(C) local legs = legs
local t = t
local a = (_lerp(70, 180, up) * 0.017453292519943295)
local y = quat_y((-86 * 0.017453292519943295))
local hq = quat_mul(quat_mulTo(_s1, quat_xTo(_s2, (sway * 0.017453292519943295)), y), quat_xTo(_s2, a))
local cq = quat_mul(y, quat_xTo(_s1, (_lerp(95, 176, up) * 0.017453292519943295)))
local hz = J.m_filter(hands, function(h) return (h ~= nil) end)
local mid = v3_add(onBoard(C, {[0] = 0, 0.105, (J.m_reduce(hz, function(s, h) return (s + h) end, 0) / J_len(hz))}), J_set3(_s1, 0, arms, 0))
local ch = v3_sub(mid, quat_rotTo(_s1, cq, _k4))
local sq = quat_slerp(hq, cq, 0.5)
local sp = v3_sub(ch, quat_rotTo(_s1, sq, _k5))
C.hips.p = v3_sub(sp, quat_rotTo(_s1, hq, _k6))
C.hips.q = hq
C.chest = cq
C.head = quat_mul(y, quat_xTo(_s1, (_lerp(70, 140, up) * 0.017453292519943295)))
J.m_forEach(hands, function(z, i) local h = C.hand[i]
if (z == nil) then h.free.p = v3_add(ch, quat_rotTo(_s1, cq, J_set3(_s2, ((if (i and i ~= 0 and i ~= "") then -1 else 1) * 0.6), 0.2, 0)))
return
end
h.held.p = {[0] = 0.01, (deckTop(z) + 0.045), z}
h.held.q = handTurn({[0] = -0.75, 0, ((if (i and i ~= 0 and i ~= "") then -0.65 else 0.65))}, {[0] = 0, -1, 0}, (not (i and i ~= 0 and i ~= "")))
h.on = 1
h.curl = 10
h.elbow = 0.3 end)
for _, i in J_next, _k3, -1 do local f = C.foot[i]
local L = (if J_T(legs[i]) then legs[i] else {})
local s = (if (i and i ~= 0 and i ~= "") then -1 else 1)
local q = quat_mul(hq, facing(0, (if J_T(L.fwd) then L.fwd else 0), 0))
f.free.p = v3_add(C.hips.p, quat_rotTo(_s1, q, J_set3(_s2, ((s * 0.1) + ((if J_T(L.out) then L.out else 0) * s)), -((if J_T(L.len) then L.len else 0.86)), (if J_T(L.z) then L.z else 0))))
f.free.p = v3_lerp(J_set3(_s1, 0.05, 0.15, ((if (i and i ~= 0 and i ~= "") then -0.2 else 0.2))), f.free.p, _smooth(0.05, 0.6, t))
f.free.q = quat_mul(q, quat_xTo(_s1, ((if L.point ~= nil then L.point else 50) * 0.017453292519943295)))
f.on = 0
f.w = 0
end end) end
local function flick(P, K, t, mv, _t17) if _t17 == nil then _t17 = {} end
local _t18 = _t17.start; if _t18 == nil then _t18 = 0.3 end
local start = _t18
local _t19 = _t17["end"]; if _t19 == nil then _t19 = 0.72 end
local end_ = _t19
local _t20 = _t17.height; if _t20 == nil then _t20 = 0.3 end
local height = _t20
local _t21 = _t17.hand; if _t21 == nil then _t21 = false end
local hand = _t21
local _t22 = _t17.low; if _t22 == nil then _t22 = false end
local low = _t22
local h = hopUp(t, start, (end_ + 0.04))
local k = _smooth((start + 0.02), (end_ - 0.02), t)
local load = (_smooth(0, 0.18, t) * (1 - _smooth((start - 0.04), (start + 0.05), t)))
local sink = (_smooth(end_, (end_ + 0.08), t) * (1 - _smooth((end_ + 0.1), (end_ + 0.4), t)))
toward(P, {hipH = 0.5, chFwd = (if (hand and hand ~= 0 and hand ~= "") then 58 else 40), hipFwd = 32, hipZ = (if (hand and hand ~= 0 and hand ~= "") then 0.06 else 0)}, math.max(load, (sink * 0.6)))
P.hipH = (P.hipH + (h * (height + 0.02)))
P.fUp = (P.fUp + (0.25 * h))
P.bUp = (P.bUp + (0.25 * h))
local rel = ((if J_T(mv.shuv) then mv.shuv else 0) - (if J_T(mv.body) then mv.body else 0))
P.bdY = (P.bdY + ((h * height) * (if (low and low ~= 0 and low ~= "") then 0.35 else 0.5)))
P.bdRoll = (P.bdRoll - ((360 * (if J_T(mv.roll) then mv.roll else 0)) * k))
P.bdYaw = (P.bdYaw + (function() K.spun = ((-rel * k) * K.signY); return K.spun end)())
P.bdNose = (P.bdNose + ((360 * (if J_T(mv.pitch) then mv.pitch else 0)) * k))
if ((t > start) and (t < end_)) then P.bfOn = 0; P.ffOn = P.bfOn
local y = ((0.197 + ((h * height) * 1.05)) + (0.06 * hopUp(t, start, end_)))
set(P, {fpX = 0.052, fpY = y, fpZ = P.ffZ, fpYaw = P.ffYaw, bpX = 0.052, bpY = y, bpZ = P.bfZ, bpYaw = P.bfYaw, fpDown = (6 * h), bpDown = (6 * h)})
end
if ((hand and hand ~= 0 and hand ~= "") and (t < (start + 0.05))) then hold(K, 0, "nose", 0, {open = 0.5})
end end
local function planted(P, K, t, _t23) local _t24 = _t23.hand; if _t24 == nil then _t24 = 1 end
local hand = _t24
local _t25 = _t23.edge; if _t25 == nil then _t25 = "toe" end
local edge = _t25
local _t26 = _t23.where; if _t26 == nil then _t26 = 0 end
local where = _t26
local _t27 = _t23.both; if _t27 == nil then _t27 = false end
local both = _t27
local _t28 = _t23.part; if _t28 == nil then _t28 = {} end
local part = _t28
local _t29 = _t23.turn; if _t29 == nil then _t29 = 0 end
local turn = _t29
local _t30 = _t23.tilt; if _t30 == nil then _t30 = 0 end
local tilt = _t30
local _t31 = _t23.stand; if _t31 == nil then _t31 = 0.6 end
local stand = _t31
local _t32 = _t23["in"]; if _t32 == nil then _t32 = 0.42 end
local from = _t32
local through = _t23.through
local _t33 = _t23.arm; if _t33 == nil then _t33 = {[0] = 0.03, 0.525, 0.06} end
local arm = _t33
local up = _smooth(0, from, t)
local other = (1 - hand)
set(P, J.assign({}, {hipH = 0.5, hipFwd = 44, chFwd = 64, chYaw = -76, chSide = (if (hand and hand ~= 0 and hand ~= "") then -8 else 8), hipYaw = -86, bal = 0.35, arm = 0.1, bdY = 0.05, ffZ = 0.18, bfZ = -0.24, ffKnee = 14, bfKnee = 14, lkYaw = -84, lkDown = -34}, part))
local o = (if (hand and hand ~= 0 and hand ~= "") then "b" else "f")
local r = v3_lerp(_k7, arm, up)
P[(o .. "Out")] = r[0]
P[(o .. "Up")] = r[1]
P[(o .. "Fwd")] = r[2]
P[(o .. "Elb")] = (0.5 * up)
if not (both and both ~= 0 and both ~= "") then hold(K, other, edge, where, {open = 0.45, inside = (through == "between-legs")})
else local q = (if (hand and hand ~= 0 and hand ~= "") then "f" else "b")
P[(q .. "Out")] = r[0]
P[(q .. "Up")] = r[1]
P[(q .. "Fwd")] = r[2]
P[(q .. "Elb")] = (0.5 * up)
end
K.rate = 13
K.post(function(C) local both = both
local hand = hand
local turn = turn
local a = (_lerp(-70, (-178 + tilt), up) * 0.017453292519943295)
local palm = (if (both and both ~= 0 and both ~= "") then v3_lerp(C.hand[0].free.p, C.hand[1].free.p, 0.5) else J_copy(C.hand[hand].free.p))
local at = {[0] = 0, 0.05, 0.02}
local h = quat_rot(quat_xTo(_s1, a), v3_subTo(_s2, C.hips.p, palm))
tip(C, quat_z(((-(math.atan2(h[0], math.max(0.2, h[1]))) * stand) * up)), palm)
local q = quat_mul(quat_yTo(_s1, (turn * 0.017453292519943295)), quat_xTo(_s2, a))
over(C, q, palm, at)
local back = quat_inv(q)
for _, i in J_each((if (both and both ~= 0 and both ~= "") then {[0] = 0, 1} else {[0] = hand})) do local h = C.hand[i]
h.free.p = {[0] = (if (both and both ~= 0 and both ~= "") then ((if (i and i ~= 0 and i ~= "") then 1 else -1) * 0.2) else 0), 0.045, 0.02}
h.free.p = (if (both and both ~= 0 and both ~= "") then v3_add(at, quat_rotTo(_s1, quat_yTo(_s2, (turn * 0.017453292519943295)), J_set3(_s3, 0, 0, ((if (i and i ~= 0 and i ~= "") then 0.21 else -0.21))))) else J_copy(at))
h.free.q = handTurn(quat_rot(quat_yTo(_s1, (turn * 0.017453292519943295)), J_set3(_s2, -0.4, -0.25, ((if (i and i ~= 0 and i ~= "") then 0.6 else -0.6)))), {[0] = 0, -1, 0}, (not (i and i ~= 0 and i ~= "")))
h.turn = 1
h.plant = 1
h.curl = 30
h.on = 0
h.free.p = v3_add(palm, quat_rotTo(_s1, back, v3_subTo(_s2, h.free.p, at)))
h.free.q = quat_mul(back, h.free.q)
end end) end
local function copingFoot(P, K, t, edge, where, part) local u = _smooth(0, 0.35, t)
set(P, J.assign({}, {hipH = 0.8, hipFwd = 22, chFwd = 34, chYaw = -62, chSide = 6, hipZ = 0.1, bdY = 0.34, bdZ = 0.26, bdNose = 8, bfOn = 0, ffZ = 0.12, fUp = 0.12, fOut = 0.42, ffKnee = 14}, part))
P.twist = ((K.lipSign * 100) * u)
P.pivY = 0
hold(K, 1, edge, where)
K.post(function(C) local f = C.foot[1]
f.free.p = {[0] = (-0.26 * math.sin((math.pi * _clamp((t / 0.34))))), 0.09, 0}
f.free.q = quat_y(((P.twist - 80) * 0.017453292519943295))
f.plant = 1 end) end
local HOLDS = {manual = function(P, K) wheelie(P, K, true)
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
P.hipH = (P.hipH - (0.03 * (1 - up))) end, endover = function(P, K, t) local k = _clamp((t / 0.47))
local n = _clamp(((t - 0.47) / 0.46))
local function e(x) return ((x * x) * (3 - (2 * x))) end
local up = math.sin((math.pi * (if (t < 0.47) then k else n)))
set(P, {bfZ = -0.32, ffZ = 0.3, hipH = 0.68})
P.bdNose = ((if (t < 0.47) then -9 else 9) * math.max(0, up))
P.twist = ((K.spinSign * 180) * (e(k) + e(n)))
P.hipZ = (P.hipZ + ((if (t < 0.47) then 0.1 else -0.1) * up))
P.chYaw = (P.chYaw + ((K.spinSign * 20) * up))
P.pivY = 0 end, ["monster-walk"] = function(P, K, t) local k = _clamp((t / 0.47))
local n = _clamp(((t - 0.47) / 0.46))
local function e(x) return ((x * x) * (3 - (2 * x))) end
local up = math.sin((math.pi * (if (t < 0.47) then k else n)))
set(P, {bfZ = -0.32, ffZ = 0.3, hipH = 0.66})
P.bdNose = ((if (t < 0.47) then -9 else 9) * math.max(0, up))
P.twist = ((K.spinSign * 180) * (e(k) - e(n)))
P.hipZ = (P.hipZ + ((if (t < 0.47) then 0.1 else -0.1) * up))
P.chYaw = (P.chYaw + ((K.spinSign * (if (t < 0.47) then 24 else -24)) * up))
P.pivY = 0 end, ["walk-the-dog"] = dog, toespin = function(P, K, t) local k = _smooth(0.18, 0.74, t)
local off = ((t > 0.1) and (t < 0.8))
set(P, {hipH = 0.76, hipZ = 0.02})
K.spun = ((K.spinSign * 360) * k); P.bdYaw = K.spun
P.ffOn = 0
P.bfOn = (if off then 0 else 1)
local c = (_smooth(0.02, 0.14, t) * (1 - _smooth(0.8, 0.93, t)))
set(P, {fpX = 0.052, fpY = (0.197 + (0.012 * c)), fpZ = _lerp(0.15, 0, c), fpYaw = _lerp(-64, -50, c), fpDown = (14 * c)})
set(P, {bpX = (0.05 + (0.16 * c)), bpY = (0.2 + (0.16 * c)), bpZ = (-0.26 - (0.1 * c)), bpYaw = -86, bpDown = (18 * c)})
P.hipZ = (P.hipZ + (0.05 * c)) end, casper = function(P, K) casper(P, K)
balancing(P, K, "z") end, ["rail-stand"] = function(P, K) primo(P, K)
balancing(P, K, "x") end, pogo = function(P, K, t) local h = math.max(0, math.sin((t * 9.5)))
onTail(P, K, 89, {front = "clamp", hop = ((0.11 * h) * _smooth(0.3, 0.6, t))})
P.hipH = (P.hipH - (0.05 * (1 - h)))
P.bUp = (P.bUp + (0.12 * h))
balancing(P, K, "x") end, ["50-50-truckstand"] = function(P, K) onTail(P, K, 74, {front = "free"})
balancing(P, K, "x") end, ["50-50-saran-wrap"] = function(P, K, t) local a = (6.283185307179586 * _smooth(0.12, 0.78, t))
onTail(P, K, 74, {front = {[0] = ((0.24 * math.cos(a)) - 0.1), (0.3 + (0.42 * math.sin((a / 2)))), (0.2 - (0.42 * (math.sin((a / 2)) ^ 2)))}, holdNose = ((t < 0.28) or (t > 0.62))}) end, ["fan-flip"] = function(P, K, t) onTail(P, K, 89, {front = (if ((t < 0.2) or (t > 0.78)) then "clamp" else "free"), roll = (-360 * _smooth(0.22, 0.72, t)), holdNose = ((t < 0.24) or (t > 0.72)), hop = (0.16 * hopUp(t, 0.18, 0.76))})
P.hipH = (P.hipH + (0.1 * hopUp(t, 0.18, 0.76))) end, coffin = function(P, K) return lie(P, K) end, handstand = function(P, K, t) return handstand(P, K, t, {legs = {[0] = {}, {}}}) end, ["one-handed-handstand"] = function(P, K, t) return handstand(P, K, t, {hands = (if (t < 0.7) then {[0] = 0.1, -0.12} else {[0] = nil, 0, n = 2}), legs = {[0] = {out = 0.32, len = 0.76}, {out = 0.32, len = 0.76}}}) end, headstand = function(P, K, t) return handstand(P, K, t, {hands = {[0] = 0.19, -0.19}, arms = 0.27, legs = {[0] = {}, {}}}) end, ["handstand-wheelie"] = function(P, K, t) return handstand(P, K, t, {nose = (12 * _smooth(0.4, 0.9, t)), legs = {[0] = {z = 0.12}, {z = -0.1}}}) end, ["handstand-flip"] = function(P, K, t) if (t < 0.55) then handstand(P, K, (math.min(t, 0.5) * 1.3), {legs = {[0] = {}, {}}})
else if (J_T(K.M.key) and not J_T(K.M.off)) then K.M.slow = 0.6
K.M.over = true
K.cut = true
end
K.M.off = K.time
local h = (1 - _smooth(0.55, 0.8, t))
P.bdRoll = (-360 * _smooth(0.55, 0.78, t))
P.hipH = (P.hipH + (0.3 * h))
P.bdY = (P.bdY + (0.06 * h))
P.bfOn = (if (t > 0.8) then 1 else 0); P.ffOn = P.bfOn
set(P, {fpY = (0.2 + (0.4 * h)), bpY = (0.2 + (0.4 * h)), fpZ = 0.17, bpZ = -0.24})
end end, ["casper-360-flip"] = function(P, K, t) if (t < 0.32) then casper(P, K)
else flick(P, K, t, {roll = 0, shuv = K.def.move.shuv}, {start = 0.3, ["end"] = 0.74, height = 0.34})
P.bdRoll = (P.bdRoll + (180 * (1 - _smooth(0.34, 0.7, t))))
end end, fingerflip = function(P, K, t) return flick(P, K, t, K.def.move, {hand = true, height = 0.32}) end, gingersnap = function(P, K, t) set(P, (if (t < 0.32) then TOES(0.28) else {}))
flick(P, K, t, K.def.move, {height = 0.36})
P.bdNose = (P.bdNose - (60 * hopUp(t, 0.3, 0.72))) end, ["old-school-kickflip"] = function(P, K, t) return flick(P, K, t, K.def.move, {height = 0.22, low = true}) end, ["body-varial"] = function(P, K, t) return flick(P, K, t, K.def.move, {height = 0.3}) end, ["rock-to-fakie"] = function(P, K, t) return lipped(P, K, {[0] = 0, 0.093, 0.03}, 0, ((2 - ((11 * math.sin((math.min(1, (t / 0.5)) * math.pi))) * 0.9)) + 4), J.assign({}, DECKLEAN, {hipZ = -0.05}), {w = 0.45, pull = 0.4}) end, ["rock-and-roll"] = function(P, K, t) local k = K.turned(t, 0.32, 0.85)
lipped(P, K, {[0] = 0, 0.093, (_lerp(0.03, -0.15, _smooth(0.25, 0.4, t)))}, 0, (_lerp(-7, 12, _smooth(0.2, 0.42, t)) * (1 - _smooth(0.7, 0.95, t))), J.assign({}, DECKLEAN, {hipZ = -0.05}), {turn = k, pull = 0.5})
P.chYaw = (P.chYaw + (((math.sign(K.lipSign) * 26) * _smooth(0.12, 0.35, t)) * (1 - _smooth(0.7, 0.95, t)))) end, ["axle-stall"] = function(P, K) lipped(P, K, "both-trucks", (K.lipSign * 90), 0, J.assign({}, DECKLEAN, {hipH = 0.64}))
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
balancing(P, K, "x") end, ["sally-rock"] = function(P, K, t) lipped(P, K, {[0] = 0, 0.093, 0.05}, (K.lipSign * 40), (5 - (14 * math.sin((math.min(1, (t / 0.6)) * math.pi)))), J.assign({}, DECKLEAN), {pull = 0.4}) end, layback = function(P, K, t) lipped(P, K, "back-truck", (K.lipSign * 90), 16, {hipH = 0.4, hipFwd = -4, chFwd = -18, chSide = 20, bfZ = -0.32, fUp = 0.12}, {turn = (K.lipSign * _lerp(60, 130, _smooth(0, 0.8, t))), w = 0.2})
_t6.press(K, 1, {[0] = 0.02, 0, -0.1})
K.post(function(C) C.hand[1].free.p = v3_add(quat_rotTo(_s1, quat_yTo(_s2, (P.twist * 0.017453292519943295)), _k8), _k9)
C.hand[1].free.p[1] = (if (C.hand[1].free.p[2] > 0) then 0.035 else -0.12) end) end, ["bertlemann-turn"] = function(P, K, t) lipped(P, K, {[0] = 0, 0, 0}, 0, 0, {hipH = 0.32, hipFwd = 40, chFwd = 52, fUp = 0.04, bfHeel = 10}, {turn = K.turned(t, 0.1, 0.8)})
K.post(function(C) local h = C.hand[1]
local q = quat_y((P.twist * 0.017453292519943295))
h.free.p = v3_add(quat_rotTo(_s1, q, _k10), _k11)
h.free.q = handTurn(quat_rot(q, _k12), {[0] = 0, -1, 0}, false)
h.turn = 1
h.plant = 1 end) end, ["crail-stall"] = function(P, K) lipped(P, K, {[0] = 0, 0.12, -0.345}, (K.lipSign * 180), 9, {hipH = 0.52, hipFwd = 38, chFwd = 62, chYaw = -40, bfZ = -0.335, ffZ = 0.14, fUp = 0.18, fOut = 0.36, fFwd = -0.06}, {w = 0.25, pull = 0.6})
hold(K, 1, "nose", 0, {open = 0.6})
balancing(P, K, "z") end, invert = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0}) end, ["frontside-invert"] = function(P, K, t) return planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = 0}) end, ["andrecht-invert"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "heel", where = 0.2, tilt = 10, part = {hipFwd = -14, chFwd = -8, bdRoll = 60, bdX = 0.3, bdY = 0.26, hipH = 0.62, bal = 0.25, arm = 0.5}}) end, eggplant = function(P, K, t) return planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = -0.05, part = {chFwd = 70}}) end, ["one-foot-eggplant"] = function(P, K, t) planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = -0.05, part = {chFwd = 70, ffOn = (if (t < 0.35) then 1 else 0), fpX = -0.06, fpY = 0.03, fpZ = 0.55, fpYaw = -50, fpDown = 36}}) end, ["gymnast-plant"] = function(P, K, t) return planted(P, K, t, {both = true, turn = K.plantTurn(t), part = {hipH = 0.8, hipFwd = 2, chFwd = 0, chYaw = -84, chSide = 0, ffZ = 0.14, bfZ = -0.18}}) end, ["layback-air"] = function(P, K, t) return planted(P, K, t, {turn = (K.lipSign * (90 + (20 * _smooth(0, 1, t)))), edge = "toe", where = 0, tilt = 58, stand = 0, arm = {[0] = 0.46, 0.02, -0.12}, part = {hipH = 0.46, chFwd = 62, hipFwd = 40, arm = 0.5}}) end, ["tuck-knee-invert"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0.05, part = {hipFwd = 40, chFwd = 64, bdRoll = 14, bdX = 0.03, bdY = 0.05, hipH = 0.54, ffKnee = -20, bfKnee = -26}}) end, sadplant = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0, part = {bdNose = -26, hipZ = -0.13, hipH = 0.55, ffKnee = 0}}) end, ["happy-plant"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = 0.3, part = {bdNose = 26, hipZ = 0.1, hipH = 0.55, bfKnee = 0}}) end, ["smith-vert"] = function(P, K, t) return planted(P, K, t, {turn = (K.plantTurn(t) + 50), edge = "toe", where = 0.1, part = {bdYaw = 30, bdNose = -14, hipZ = -0.06}}) end, ["one-foot-invert"] = function(P, K, t) return planted(P, K, t, {turn = K.plantTurn(t), edge = "toe", where = -0.1, part = {ffOn = (if (t < 0.35) then 1 else 0), fpX = -0.05, fpY = 0, fpZ = 0.52, fpYaw = -50, fpDown = 40}}) end, ["miller-flip"] = function(P, K, t) return planted(P, K, t, {hand = 0, turn = K.plantTurn(t), edge = "toe", where = 0, part = {chFwd = 68}}) end, ["frontside-footplant"] = function(P, K, t) return copingFoot(P, K, t, "toe", 0.1, {}) end, ["indy-plant"] = function(P, K, t) return copingFoot(P, K, t, "toe", 0, {}) end, ["texas-plant"] = function(P, K, t) return copingFoot(P, K, t, "tail", 0, {bdZ = 0.62, bdY = 0.4, bdNose = 14, hipFwd = 34, chFwd = 42}) end}
local SAME = {["fakie-manual"] = "manual", ["anti-casper"] = "casper", ["backside-g-turn"] = "g-turn", ["double-fingerflip"] = "fingerflip", ["varial-fingerflip"] = "fingerflip", ["360-fingerflip"] = "fingerflip", ["frontside-rock-and-roll"] = "rock-and-roll", ["ho-ho-plant"] = "gymnast-plant", mcegg = "eggplant", elguerial = "invert", unit = "invert", ["jolly-mambo"] = "miller-flip", ["phillips-66"] = "invert", ["fakie-rock"] = "rock-to-fakie"}
local function holdPose(def) local id = (if J_T(def.move.pose) then def.move.pose else def.id)
return (if J_T(HOLDS[id]) then id else (if J_T(SAME[id]) then SAME[id] else (if J_T(HOLDS[def.id]) then def.id else (if J_T(SAME[def.id]) then SAME[def.id] else nil)))) end
local function holding(P, K) local S = K.S
local def = (if S.hold then S.hold.def else nil)
mix(STAND, STAND, 1, P)
if not (def and def ~= 0 and def ~= "") then return
end
local t = (if S.hold.t ~= nil then S.hold.t else S.modeT)
local m = def.move
local id = holdPose(def)
local spin = J_nn((if m.spin ~= nil then m.spin else -((if J_T(m.body) then m.body else 0))), 0)
P.lkYaw = K.look
K.spinSign = ((if (spin < 0) then 1 else -1) * K.signY)
K.lipSign = (if ((if m.spin ~= nil then m.spin else 180) < 0) then 1 else -1)
K.turned = function(x, a, b) return ((K.lipSign * math.abs((if J_T(m.spin) then m.spin else 180))) * _smooth(a, b, x)) end
K.plantTurn = function(x) return (K.lipSign * _lerp(0, math.min(150, (math.abs((if J_T(m.spin) then m.spin else 90)) * 0.55)), _smooth(0.1, (if J_T(S.hold.dur) then S.hold.dur else 1.7), x))) end
if (id and id ~= 0 and id ~= "") then HOLDS[id](P, K, t)
elseif (S.mode == "manual") then HOLDS.manual(P, K, t)
else toward(P, {hipH = 0.66}, 1)
end
nudge(P, {hipH = -0.07, chFwd = 5}, ((_smooth(0, 0.08, t) * (1 - _smooth(0.12, 0.45, t))) * (if (S.mode == "plant") then 0 else 1))) end
local out = require(script.Parent.Parent.links)("anim/holds")
out.lie = lie
out.HOLDS = HOLDS
out.holdPose = holdPose
out.holding = holding
return out
