--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/figure.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local _t2 = require(script.Parent.Parent.core.rig)
local OFFSET = _t2.OFFSET
local B = _t2.B
local ANKLE = _t2.ANKLE
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local RAD = _t3.RAD
local footOnDeck = _t3.footOnDeck
local mix, nudge, toward, track, build, tip, NEUTRAL, KEYS, fig, facing, boardTurn
mix = function(a, b, t, out) if out == nil then out = {} end
if ((t <= 0) and (out == a)) then return a
end
for i = 0, J.under(J.len(KEYS)) do local k = KEYS[i]
out[k] = (a[k] + ((b[k] - a[k]) * t))
end
return out end
nudge = function(P, part, t) if (t and t ~= 0 and t ~= "") then for _, k in J.each(J.keys(part)) do P[k] = (P[k] + (part[k] * t))
end
end
return P end
toward = function(P, part, t) if (t > 0) then for _, k in J.each(J.keys(part)) do P[k] = (P[k] + ((part[k] - P[k]) * t))
end
end
return P end
track = function(keys, base) if base == nil then base = NEUTRAL end
local t = {}
local K = {}
local last = base
for _, _t4 in J.each(keys) do local at, part = _t4[0], _t4[1]
last = (if (part and part ~= 0 and part ~= "") then fig(part, last) else last)
J.m_push(t, at)
J.m_push(K, last)
end
local S = J.m_map(K, function(k, i) local s = {}
for _, n in J.each(KEYS) do if ((i == 0) or (i == (J.len(K) - 1))) then s[n] = 0
continue
end
local a = ((k[n] - K[(i - 1)][n]) / (t[i] - t[(i - 1)]))
local b = ((K[(i + 1)][n] - k[n]) / (t[(i + 1)] - t[i]))
s[n] = (if ((a * b) <= 0) then 0 else (((2 * a) * b) / (a + b)))
end
return s end)
return function(x, out) if out == nil then out = {} end
local n = (J.len(t) - 1)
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
for j = 0, J.under(J.len(KEYS)) do local k = KEYS[j]
out[k] = ((((A[k] * a) + (s[k] * b)) + (E[k] * c)) + (e[k] * d))
end
return out end end
build = function(P, C) local bq = boardTurn(P.bdYaw, P.bdNose, P.bdRoll)
local piv = {[0] = 0, P.bdPiv, 0}
C.board.q = bq
C.board.p = v3.sub({[0] = P.bdX, (P.bdY + P.bdPiv), P.bdZ}, quat.rot(bq, piv))
C.whole.p = {[0] = 0, 0, 0}
C.whole.q = {[0] = 0, 0, 0, 1}
local hq = facing(P.hipYaw, P.hipFwd, P.hipSide)
local cq = quat.mul(quat.mul(quat.y((P.hipYaw * RAD)), quat.mul(quat.x((P.chFwd * RAD)), quat.z((P.chSide * RAD)))), quat.y(((P.chYaw - P.hipYaw) * RAD)))
local reach = J.m_add(v3, quat.rot(hq, OFFSET[B.spine]), quat.rot(cq, {[0] = 0, 0.36, 0}))
C.hips.p = {[0] = (P.hipX - (reach[0] * P.bal)), (DECK.top + P.hipH), (P.hipZ - (reach[2] * P.bal))}
C.hips.q = hq
C.chest = cq
C.head = facing(P.lkYaw, P.lkDown, P.lkTilt)
local sh = J.m_add(v3, C.hips.p, J.m_add(v3, quat.rot(hq, OFFSET[B.spine]), quat.rot(quat.slerp(hq, cq, 0.5), OFFSET[B.chest])))
local aq = quat.slerp(quat.y((P.chYaw * RAD)), cq, P.arm)
for i = 0, 1 do local s = (if (i and i ~= 0 and i ~= "") then -1 else 1)
local h = C.hand[i]
local o = (if (i and i ~= 0 and i ~= "") then P.bOut else P.fOut)
local u = (if (i and i ~= 0 and i ~= "") then P.bUp else P.fUp)
local f = (if (i and i ~= 0 and i ~= "") then P.bFwd else P.fFwd)
local j = J.m_add(v3, sh, quat.rot(cq, {[0] = (s * 0.185), 0.185, -0.005}))
h.free.p = J.m_add(v3, j, quat.rot(aq, {[0] = (s * o), u, f}))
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
if ((J.T(P.pitch) or J.T(P.bank)) or J.T(P.twist)) then local q = quat.mul(quat.y((P.twist * RAD)), quat.mul(quat.x((P.pitch * RAD)), quat.z((-(P.bank) * RAD))))
tip(C, q, {[0] = 0, P.pivY, 0}, P.tipAll)
end
return C end
tip = function(C, q, at, board) if board == nil then board = true end
local go = function(s) s.p = J.m_add(v3, at, quat.rot(q, v3.sub(s.p, at)))
s.q = quat.mul(q, s.q) end
go(C.hips)
C.chest = quat.mul(q, C.chest)
C.head = quat.mul(q, C.head)
for i = 0, 1 do go(C.foot[i].free)
go(C.hand[i].free)
end
if (board and board ~= 0 and board ~= "") then go(C.board)
end end
NEUTRAL = {hipH = 0.8, hipX = 0, hipZ = 0, hipYaw = -76, hipFwd = 14, hipSide = 0, chYaw = -52, chFwd = 24, chSide = 3, lkYaw = -6, lkDown = 8, lkTilt = 0, fOut = 0.27, fUp = -0.38, fFwd = 0.13, fElb = 0, fTw = 35, fFl = 8, fCurl = 28, bOut = 0.27, bUp = -0.38, bFwd = 0.1, bElb = 0, bTw = 35, bFl = 8, bCurl = 28, arm = 0.5, ffZ = 0.15, ffX = 0, ffYaw = -64, ffLift = 0, ffHeel = 0, ffRoll = 0, ffKnee = 4, ffOn = 1, ffToe = 0, bfZ = -0.245, bfX = 0, bfYaw = -86, bfLift = 0, bfHeel = 0, bfRoll = 0, bfKnee = 4, bfOn = 1, bfToe = 0, fpX = 0.05, fpY = 0.195, fpZ = 0.15, fpYaw = -64, fpDown = 0, fpRoll = 0, bpX = 0.05, bpY = 0.195, bpZ = -0.245, bpYaw = -86, bpDown = 0, bpRoll = 0, bdX = 0, bdY = 0, bdZ = 0, bdYaw = 0, bdNose = 0, bdRoll = 0, bdPiv = 0.07, bal = 0.5, pitch = 0, bank = 0, twist = 0, pivY = 0.6}
KEYS = J.keys(NEUTRAL)
fig = function(part, base) if base == nil then base = NEUTRAL end
return J.assign({}, base, part) end
local Y = {[0] = 0, 1, 0}
facing = function(yaw, fwd, side) return quat.mul(quat.y((yaw * RAD)), quat.mul(quat.x((fwd * RAD)), quat.z((side * RAD)))) end
boardTurn = function(yaw, nose, roll) return quat.mul(quat.y((yaw * RAD)), quat.mul(quat.x((-nose * RAD)), quat.z((roll * RAD)))) end
local over = function(C, q, from, to) if to == nil then to = from end
C.whole.q = q
C.whole.p = v3.sub(to, quat.rot(q, from)) end
return {NEUTRAL = NEUTRAL, KEYS = KEYS, fig = fig, mix = mix, nudge = nudge, toward = toward, track = track, facing = facing, boardTurn = boardTurn, build = build, over = over, tip = tip}
