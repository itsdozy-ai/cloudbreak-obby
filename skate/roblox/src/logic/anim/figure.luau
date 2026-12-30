--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/figure.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_yTo(o, r) o[0], o[1], o[2], o[3] = 0, math.sin((r / 2)), 0, math.cos((r / 2)); return o end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local function quat_zTo(o, r) o[0], o[1], o[2], o[3] = 0, 0, math.sin((r / 2)), math.cos((r / 2)); return o end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function J_under(v) return math.ceil(v) - 1 end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local _k1 = {[0] = 0, 0.36, 0}
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function quat_normTo(o, q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
o[0], o[1], o[2], o[3] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l); return o end
local function J_set4(o, a, b, c, d) o[0], o[1], o[2], o[3] = a, b, c, d; return o end
local _quat_slerpTo1 = {[0] = 0, 0, 0, 0}
local function quat_slerpTo(o, a, b, t) local d = ((((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) + (a[3] * b[3]))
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
return quat_normTo(o, J_set4(_quat_slerpTo1, ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q)), ((a[3] * p) + (b[3] * q)))) end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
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
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _s4 = {[0] = 0, 0, 0, 0}
local _s5 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local OFFSET = _t2.OFFSET
local B = _t2.B
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local footOnDeck = _t3.footOnDeck
local NEUTRAL = {hipH = 0.8, hipX = 0, hipZ = 0, hipYaw = -76, hipFwd = 14, hipSide = 0, chYaw = -52, chFwd = 24, chSide = 3, lkYaw = -6, lkDown = 8, lkTilt = 0, fOut = 0.27, fUp = -0.38, fFwd = 0.13, fElb = 0, fTw = 35, fFl = 8, fCurl = 28, bOut = 0.27, bUp = -0.38, bFwd = 0.1, bElb = 0, bTw = 35, bFl = 8, bCurl = 28, arm = 0.5, ffZ = 0.15, ffX = 0, ffYaw = -64, ffLift = 0, ffHeel = 0, ffRoll = 0, ffKnee = 4, ffOn = 1, ffToe = 0, bfZ = -0.245, bfX = 0, bfYaw = -86, bfLift = 0, bfHeel = 0, bfRoll = 0, bfKnee = 4, bfOn = 1, bfToe = 0, fpX = 0.05, fpY = 0.195, fpZ = 0.15, fpYaw = -64, fpDown = 0, fpRoll = 0, bpX = 0.05, bpY = 0.195, bpZ = -0.245, bpYaw = -86, bpDown = 0, bpRoll = 0, bdX = 0, bdY = 0, bdZ = 0, bdYaw = 0, bdNose = 0, bdRoll = 0, bdPiv = 0.07, bal = 0.5, pitch = 0, bank = 0, twist = 0, pivY = 0.6}
local KEYS = J.keys(NEUTRAL)
local function fig(part, base) if base == nil then base = NEUTRAL end
return J.assign({}, base, part) end
local Y = {[0] = 0, 1, 0}
local function facing(yaw, fwd, side) return quat_mul(quat_yTo(_s1, (yaw * 0.017453292519943295)), quat_mulTo(_s2, quat_xTo(_s3, (fwd * 0.017453292519943295)), quat_zTo(_s4, (side * 0.017453292519943295)))) end
local function boardTurn(yaw, nose, roll) return quat_mul(quat_yTo(_s1, (yaw * 0.017453292519943295)), quat_mulTo(_s2, quat_xTo(_s3, (-nose * 0.017453292519943295)), quat_zTo(_s4, (roll * 0.017453292519943295)))) end
local function over(C, q, from, to) if to == nil then to = from end
C.whole.q = q
C.whole.p = v3_sub(to, quat_rotTo(_s1, q, from)) end
local function mix(a, b, t, out) if out == nil then out = {} end
local KEYS = KEYS
if ((t <= 0) and (out == a)) then return a
end
for i = 0, J_len(KEYS) - 1 do local k = KEYS[i]
out[k] = (a[k] + ((b[k] - a[k]) * t))
end
return out end
local function nudge(P, part, t) if (t and t ~= 0 and t ~= "") then for _, k in J.each(J.keys(part)) do P[k] = (P[k] + (part[k] * t))
end
end
return P end
local function toward(P, part, t) if (t > 0) then for _, k in J.each(J.keys(part)) do P[k] = (P[k] + ((part[k] - P[k]) * t))
end
end
return P end
local function track(keys, base) if base == nil then base = NEUTRAL end
local t = {}
local K = {}
local last = base
for _, _t4 in J_each(keys) do local at, part = _t4[0], _t4[1]
last = (if (part and part ~= 0 and part ~= "") then fig(part, last) else last)
J.m_push(t, at)
J.m_push(K, last)
end
local S = J.m_map(K, function(k, i) local KEYS = KEYS
local K = K
local t = t
local s = {}
for _, n in J_each(KEYS) do if ((i == 0) or (i == (J_len(K) - 1))) then s[n] = 0
continue
end
local a = ((k[n] - K[(i - 1)][n]) / (t[i] - t[(i - 1)]))
local b = ((K[(i + 1)][n] - k[n]) / (t[(i + 1)] - t[i]))
s[n] = (if ((a * b) <= 0) then 0 else (((2 * a) * b) / (a + b)))
end
return s end)
return function(x, out) if out == nil then out = {} end
local t = t
local K = K
local KEYS = KEYS
local n = (J_len(t) - 1)
if (x <= t[0]) then return J.assign(out, K[0])
end
if (x >= t[n]) then return J.assign(out, K[n])
end
local i = 0
while (x > t[(i + 1)]) do i = i + 1
end
local h = (t[(i + 1)] - t[i])
local u = ((x - t[i]) / h)
local u2 = (u * u)
local u3 = (u2 * u)
local a = (((2 * u3) - (3 * u2)) + 1)
local b = (((u3 - (2 * u2)) + u) * h)
local c = ((3 * u2) - (2 * u3))
local d = ((u3 - u2) * h)
local A = K[i]
local E = K[(i + 1)]
local s = S[i]
local e = S[(i + 1)]
for j = 0, J_len(KEYS) - 1 do local k = KEYS[j]
out[k] = ((((A[k] * a) + (s[k] * b)) + (E[k] * c)) + (e[k] * d))
end
return out end end
local function tip(C, q, at, board) if board == nil then board = true end
local function go(s) s.p = v3_add(at, quat_rotTo(_s1, q, v3_subTo(_s2, s.p, at)))
s.q = quat_mul(q, s.q) end
go(C.hips)
C.chest = quat_mul(q, C.chest)
C.head = quat_mul(q, C.head)
for i = 0, 1 do go(C.foot[i].free)
go(C.hand[i].free)
end
if (board and board ~= 0 and board ~= "") then go(C.board)
end end
local function build(P, C) local bq = boardTurn(P.bdYaw, P.bdNose, P.bdRoll)
local piv = {[0] = 0, P.bdPiv, 0}
C.board.q = bq
C.board.p = v3_sub(J_set3(_s1, P.bdX, (P.bdY + P.bdPiv), P.bdZ), quat_rotTo(_s2, bq, piv))
C.whole.p = {[0] = 0, 0, 0}
C.whole.q = {[0] = 0, 0, 0, 1}
local hq = facing(P.hipYaw, P.hipFwd, P.hipSide)
local cq = quat_mul(quat_mulTo(_s1, quat_yTo(_s2, (P.hipYaw * 0.017453292519943295)), quat_mulTo(_s3, quat_xTo(_s4, (P.chFwd * 0.017453292519943295)), quat_zTo(_s5, (P.chSide * 0.017453292519943295)))), quat_yTo(_s2, ((P.chYaw - P.hipYaw) * 0.017453292519943295)))
local reach = v3_add(quat_rotTo(_s1, hq, OFFSET[B.spine]), quat_rotTo(_s2, cq, _k1))
C.hips.p = {[0] = (P.hipX - (reach[0] * P.bal)), (DECK.top + P.hipH), (P.hipZ - (reach[2] * P.bal))}
C.hips.q = hq
C.chest = cq
C.head = facing(P.lkYaw, P.lkDown, P.lkTilt)
local sh = v3_add(C.hips.p, v3_addTo(_s1, quat_rotTo(_s2, hq, OFFSET[B.spine]), quat_rotTo(_s3, quat_slerpTo(_s4, hq, cq, 0.5), OFFSET[B.chest])))
local aq = quat_slerp(quat_yTo(_s1, (P.chYaw * 0.017453292519943295)), cq, P.arm)
for i = 0, 1 do local s = (if (i and i ~= 0 and i ~= "") then -1 else 1)
local h = C.hand[i]
local o = (if (i and i ~= 0 and i ~= "") then P.bOut else P.fOut)
local u = (if (i and i ~= 0 and i ~= "") then P.bUp else P.fUp)
local f = (if (i and i ~= 0 and i ~= "") then P.bFwd else P.fFwd)
local j = v3_add(sh, quat_rotTo(_s1, cq, J_set3(_s2, (s * 0.185), 0.185, -0.005)))
h.free.p = v3_add(j, quat_rotTo(_s1, aq, J_set3(_s2, (s * o), u, f)))
h.elbow = (if (i and i ~= 0 and i ~= "") then P.bElb else P.fElb)
h.twist = (if (i and i ~= 0 and i ~= "") then P.bTw else P.fTw)
h.flex = (if (i and i ~= 0 and i ~= "") then P.bFl else P.fFl)
h.curl = (if (i and i ~= 0 and i ~= "") then P.bCurl else P.fCurl)
h.on = 0
h.turn = 0
h.plant = 0
local l = C.foot[i]
if (i and i ~= 0 and i ~= "") then footOnDeck(l.held.p, l.held.q, P.bfX, P.bfZ, P.bfYaw, P.bfLift, P.bfHeel, P.bfRoll)
l.free.p = {[0] = P.bpX, P.bpY, P.bpZ}
l.free.q = facing(P.bpYaw, P.bpDown, P.bpRoll)
l.on = P.bfOn
l.knee = P.bfKnee
l.toe = (P.bfHeel + P.bfToe)
else footOnDeck(l.held.p, l.held.q, P.ffX, P.ffZ, P.ffYaw, P.ffLift, P.ffHeel, P.ffRoll)
l.free.p = {[0] = P.fpX, P.fpY, P.fpZ}
l.free.q = facing(P.fpYaw, P.fpDown, P.fpRoll)
l.on = P.ffOn
l.knee = P.ffKnee
l.toe = (P.ffHeel + P.ffToe)
end
l.plant = 0
end
if ((J_T(P.pitch) or J_T(P.bank)) or J_T(P.twist)) then local q = quat_mul(quat_yTo(_s1, (P.twist * 0.017453292519943295)), quat_mulTo(_s2, quat_xTo(_s3, (P.pitch * 0.017453292519943295)), quat_zTo(_s4, (-(P.bank) * 0.017453292519943295))))
tip(C, q, {[0] = 0, P.pivY, 0}, P.tipAll)
end
return C end
return {NEUTRAL = NEUTRAL, KEYS = KEYS, fig = fig, mix = mix, nudge = nudge, toward = toward, track = track, facing = facing, boardTurn = boardTurn, build = build, over = over, tip = tip}
