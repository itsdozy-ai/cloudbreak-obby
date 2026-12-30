--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/walk.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function J_nn(a, b) if a ~= nil then return a end return b end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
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
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local _k1 = {[0] = (-0.265), 0.045, 0.06}
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local _k2 = {[0] = 0, 0.09, 0}
local function quat_yTo(o, r) o[0], o[1], o[2], o[3] = 0, math.sin((r / 2)), 0, math.cos((r / 2)); return o end
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local _k3 = {[0] = 0, 0, 0}
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function quat_id() return {[0] = 0, 0, 0, 1} end
local _k4 = {[0] = (-0.22), 0.1, 0.42}
local _k5 = {[0] = 0, 0.1, 0.36}
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local _k6 = {[0] = 0, 0.03, 0}
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local _k7 = {[0] = 0, 0, 1}
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _s4 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.anim.figure)
local fig = _t2.fig
local mix = _t2.mix
local toward = _t2.toward
local nudge = _t2.nudge
local track = _t2.track
local boardTurn = _t2.boardTurn
local _t3 = require(script.Parent.Parent.anim.deck)
local handTurn = _t3.handTurn
local DECK = _t3.DECK
local WALKS = {[0] = "stand", "walk", "run", "jump", "board-to-hand", "board-to-feet", "get-up-back", "get-up-front", "celebrate"}
local G = -(DECK.top)
local UP = fig({hipH = (0.968 + G), hipYaw = 0, hipFwd = 3, chYaw = 0, chFwd = 4, chSide = 0, lkYaw = 0, lkDown = 5, bal = 0.35, arm = 0.6, ffOn = 0, bfOn = 0, fpX = 0.095, fpY = 0.09, fpZ = 0.03, fpYaw = 9, bpX = -0.095, bpY = 0.09, bpZ = -0.03, bpYaw = -9, ffKnee = 3, bfKnee = 3, fOut = 0.1, fUp = -0.52, fFwd = 0.05, fTw = 20, bOut = 0.12, bUp = -0.5, bFwd = 0.04})
local L = {}
local R = {}
local function tiptoe(d) local r = (d * 0.017453292519943295)
local s = math.sin(math.abs(r))
return (if (d > 0) then ((0.115 * s) - (0.09 * (1 - math.cos(r)))) else ((0.075 * s) - (0.09 * (1 - math.cos(r))))) end
local STAMP = track({[0] = {[0] = 0, {}}, {[0] = 0.1, {bpX = -0.1, bpY = 0.24, bpZ = 0.16, bpDown = 14, hipH = (0.93 + G), hipX = 0.03, bFwd = 0.26, bUp = -0.36, bOut = 0.1, chFwd = 12, lkDown = 34, lkYaw = -10}}, {[0] = 0.17, {bpX = -0.1, bpY = 0.12, bpZ = 0.17, bpDown = 6, hipH = (0.915 + G), chFwd = 16, bFwd = 0.36, bUp = -0.3, lkDown = 40}}, {[0] = 0.3, {bpY = 0.1, bpZ = 0.1, bpDown = 0, bFwd = 0.34, bUp = -0.24, chFwd = 10, lkDown = 30}}, {[0] = 0.5, J.assign({}, UP)}}, UP)
local Q = {}
local BACK = track({[0] = {[0] = 0, {hipH = (0.115 + G), hipZ = 0, hipFwd = -84, chFwd = -80, lkDown = -62, fpX = 0.14, fpY = 0.075, fpZ = 0.8, fpDown = -58, bpX = -0.14, bpY = 0.075, bpZ = 0.74, bpDown = -58, fOut = 0.34, fUp = -0.38, fFwd = -0.02, bOut = 0.34, bUp = -0.36, bFwd = -0.02, bal = 0, arm = 1}}, {[0] = 0.28, {hipH = (0.14 + G), hipFwd = -38, chFwd = 14, chYaw = -14, lkDown = 14, fpZ = 0.5, fpY = 0.09, fpDown = 0, bpZ = 0.44, bpY = 0.09, bpDown = 0, fOut = 0.3, fUp = -0.22, fFwd = 0.24, bOut = 0.26, bUp = -0.42, bFwd = -0.26}}, {[0] = 0.52, {hipH = (0.34 + G), hipZ = 0.2, hipFwd = 18, chFwd = 52, chYaw = -10, lkDown = 24, bpZ = 0.1, fpZ = 0.46, bpDown = 20, bpY = 0.12, fOut = 0.2, fUp = -0.28, fFwd = 0.36, bOut = 0.3, bUp = -0.4, bFwd = 0.06}}, {[0] = 0.76, {hipH = (0.66 + G), hipZ = 0.24, hipFwd = 30, chFwd = 46, bpZ = 0.1, bpDown = 6, bpY = 0.095, fpZ = 0.4, lkDown = 14, fUp = -0.44, fFwd = 0.2, bUp = -0.46, bFwd = 0.14}}, {[0] = 1, J.assign({}, UP, {hipZ = 0.25, fpZ = 0.28, bpZ = 0.22})}}, UP)
local FRONT = track({[0] = {[0] = 0, {hipH = (0.12 + G), hipFwd = 86, chFwd = 84, lkDown = 62, lkYaw = 30, fpX = 0.12, fpY = 0.13, fpZ = -0.8, fpDown = 78, bpX = -0.12, bpY = 0.13, bpZ = -0.76, bpDown = 78, fOut = 0.24, fUp = 0.1, fFwd = 0.1, bOut = 0.24, bUp = 0.1, bFwd = 0.1, bal = 0, arm = 1}}, {[0] = 0.26, {hipH = (0.24 + G), hipFwd = 74, chFwd = 54, lkDown = 30, lkYaw = 10, fOut = 0.1, fUp = -0.1, fFwd = 0.44, bOut = 0.1, bUp = -0.1, bFwd = 0.44}}, {[0] = 0.5, {hipH = (0.44 + G), hipZ = -0.1, hipFwd = 66, chFwd = 66, lkDown = 26, fpX = 0.11, fpZ = 0.12, fpY = 0.09, fpDown = 4, bpZ = -0.52, bpY = 0.15, bpDown = 48, fUp = -0.24, fFwd = 0.4, bUp = -0.26, bFwd = 0.4}}, {[0] = 0.76, {hipH = (0.7 + G), hipZ = 0.02, hipFwd = 36, chFwd = 46, lkDown = 16, bpZ = -0.16, bpY = 0.14, bpDown = 26, fUp = -0.44, fFwd = 0.24, bUp = -0.46, bFwd = 0.1}}, {[0] = 1, J.assign({}, UP, {hipZ = 0.06, fpZ = 0.1, bpZ = 0.02})}}, UP)
local function gait(v) local r = _smooth(1.9, 3.2, v)
return {r = r, step = _lerp((0.36 + (0.31 * math.min(1.2, (v / 1.5)))), _clamp((0.5 + (0.25 * v)), 0.9, 1.8), r), duty = _lerp(0.62, _clamp((0.44 - (0.02 * v)), 0.28, 0.4), r)} end
local function leg(u, g, half, o) if (u < g.duty) then local s = (u / g.duty)
o.z = (half * (1 - (2 * s)))
o.y = 0
o.down = true
o.tip = (_lerp((_lerp(-16, -5, g.r) * (1 - _smooth(0, 0.18, s))), 0, 0) + (_lerp(34, 40, g.r) * (_smooth(0.6, 1, s) ^ 1.4)))
else local s = ((u - g.duty) / (1 - g.duty))
local e = ((s * s) * (3 - (2 * s)))
local sp = ((((2 * half) / g.duty) * (1 - g.duty)) * 0.5)
local h1 = ((((s ^ 3) - ((2 * s) * s)) + s) * -sp)
local h2 = (((s ^ 3) - (s * s)) * -sp)
o.z = ((_lerp(-half, half, e) + h1) + h2)
o.down = false
o.y = ((_lerp(0.055, 0.2, g.r) * (math.sin((math.pi * math.min(1, (s * 1.05)))) ^ 1.2)) + (_lerp(0.02, 0.13, g.r) * math.max(0, math.sin((math.pi * _clamp((s / 0.62)))))))
o.tip = _lerp(_lerp(34, 62, g.r), _lerp(-16, -5, g.r), _smooth(0.12, 0.85, s))
end
return o end
local function walking(P, K) local L = L
local R = R
local S = K.S
local M = K.M.walk
local v = math.abs(J_nn(J_nn((if S.walk then S.walk.speed else nil), K.speed), 0))
local go = _smooth(0.12, 0.7, v)
local g = gait(math.max(0.5, v))
local dt = K.dt
M.phase = math.fmod((M.phase + ((if (go > 0.01) then (v / (2 * g.step)) else 0) * dt)), 1)
local lead = ((v - (if M.v ~= nil then M.v else v)) / dt)
M.acc = _damp((if J_T(M.acc) then M.acc else 0), _clamp(lead, -8, 8), 6, dt)
M.v = v
local half = (g.step * g.duty)
leg(M.phase, g, half, L)
leg(math.fmod((M.phase + 0.5), 1), g, half, R)
local a = (6.283185307179586 * M.phase)
local c = math.cos(a)
local s2 = math.cos(((2 * a) + _lerp(2.4, 0.95, g.r)))
mix(UP, UP, 1, P)
if (go > 0) then local w = _lerp(0.055, 0.075, g.r)
local function put(o, side, n) local P = P
local go = go
P[(J.str(n) .. "X")] = _lerp(P[(J.str(n) .. "X")], (side * w), go)
P[(J.str(n) .. "Z")] = _lerp(P[(J.str(n) .. "Z")], (o.z - 0.02), go)
P[(J.str(n) .. "Y")] = _lerp(0.09, ((0.09 + o.y) + tiptoe(o.tip)), go)
P[(J.str(n) .. "Down")] = (o.tip * go)
P[(J.str(n) .. "Yaw")] = _lerp(P[(J.str(n) .. "Yaw")], (side * _lerp(6, 3, g.r)), go) end
put(L, 1, "fp")
put(R, -1, "bp")
P.hipH = (P.hipH + (go * (_lerp(-0.034, -0.08, g.r) + (s2 * _lerp(0.016, 0.036, g.r)))))
P.hipX = (P.hipX + (((-go * _lerp(0.022, 0.01, g.r)) * math.cos((a - ((6.283185307179586 * g.duty) / 2)))) * -1))
P.hipYaw = (P.hipYaw + ((go * -(_lerp(6, 9, g.r))) * c))
P.chYaw = (P.chYaw + ((go * _lerp(6, 11, g.r)) * c))
P.hipSide = (P.hipSide + ((go * 3.5) * math.cos((a - 0.7))))
P.chFwd = (P.chFwd + ((go * _lerp(2, 12, g.r)) + (M.acc * 1.6)))
P.hipFwd = (P.hipFwd + ((go * _lerp(1, 8, g.r)) + M.acc))
P.lkDown = (P.lkDown - (go * 3))
local sw = -c
local A = _lerp(0.17, 0.26, g.r)
P.fFwd = (P.fFwd + (go * ((A * sw) + (0.06 * g.r))))
P.fUp = (P.fUp + (go * ((0.03 + (0.05 * math.max(0, sw))) + (g.r * (0.19 + (0.1 * sw))))))
P.fOut = (P.fOut + (go * 0.03))
P.fElb = ((-0.5 * go) * g.r)
if ((go > 0.6) and J_T(L.down)) then K.pin(0, (L.z > (-half * 0.97)), L.tip)
end
if ((go > 0.6) and J_T(R.down)) then K.pin(1, (R.z > (-half * 0.97)), R.tip)
end
end
if (go < 0.5) then local t = K.M.turn
P.chYaw = (P.chYaw + _clamp((t * 6), -20, 20))
P.lkYaw = (P.lkYaw + _clamp((t * 14), -45, 45))
local st = (math.min(1, (math.abs(t) / 2)) * (1 - (go * 2)))
if (st > 0.05) then local q = (K.time * 13)
P.fpY = (P.fpY + ((st * 0.05) * math.max(0, math.sin(q))))
P.bpY = (P.bpY + ((st * 0.05) * math.max(0, -(math.sin(q)))))
end
else local t = K.M.turn
P.chSide = (P.chSide - _clamp(((t * v) * 1.4), -14, 14))
P.hipSide = (P.hipSide - _clamp(((t * v) * 0.8), -8, 8))
P.lkYaw = (P.lkYaw + _clamp((t * 9), -30, 30))
end
if (go < 1) then local w = math.sin((K.time * 0.42))
local k = ((1 - go) * _smooth(0.6, 2, S.modeT))
P.hipX = (P.hipX + ((0.03 * w) * k))
P.hipSide = (P.hipSide + ((3 * w) * k))
P.chSide = (P.chSide - ((2.5 * w) * k))
P.ffKnee = (P.ffKnee + ((4 * math.max(0, -w)) * k))
P.lkYaw = (P.lkYaw + ((16 * math.sin((K.time * 0.23))) * k))
end end
local function carry(P, K) J.assign(P, {bOut = 0.1, bUp = -0.46, bFwd = 0.06, bElb = 0.1})
K.post(function(C) local sw = ((4 * math.sin((((6.283185307179586 * K.M.walk.phase) * 1) + 0.6))) * _smooth(0.2, 1, math.abs(J_either((if K.S.walk then K.S.walk.speed else nil), 0))))
local cy = quat_slerp(C.hips.q, C.chest, 0.6)
local at = v3_add(C.hips.p, quat_rotTo(_s1, cy, _k1))
local q = quat_mul(cy, boardTurn((4 + (sw * 0.4)), (9 + sw), -80))
C.board.q = q
C.board.p = v3_sub(at, quat_rotTo(_s1, q, _k2))
local h = C.hand[1]
h.held.p = {[0] = (-0.105 - 0), 0.105, -0.01}
h.held.q = h.held.q
h.on = 1
h.curl = 62
local low = {[0] = 0.105, 0.1, 0}
h.held.p = {[0] = (low[0] - 0.035), (low[1] - 0.075), low[2]}
h.held.q = handTurn({[0] = 0.93, 0.35, 0.1}, {[0] = -0.1, 1, 0}, false)
h.elbow = 0.15 end) end
local function toHand(P, K, t) STAMP(t, Q)
mix(P, Q, (1 - _smooth(0.42, 0.56, t)), P)
local up = _smooth(0.13, 0.31, t)
local tuck = _smooth(0.33, 0.55, t)
if (t < 0.55) then local carried = J.m_splice(K.posts, 0)
K.post(function(C) local up = up
local carried = carried
local tail = {[0] = -0.1, 0.147, 0.1}
local a = ((_lerp(0, 82, up) * (1 - 0)) + (4 * math.sin((math.pi * up))))
local q = quat_mul(quat_yTo(_s1, 0), quat_xTo(_s2, (-a * 0.017453292519943295)))
local lift = (0.3 * _smooth(0.22, 0.42, t))
local p = v3_add(J_set3(_s1, tail[0], (_lerp(0, 0, up) + lift), tail[2]), v3_subTo(_s2, _k3, quat_rotTo(_s3, q, J_set3(_s4, 0, _lerp(0, 0.147, up), -0.405))))
local A = {p = p, q = q}
for _, f in J_each(carried) do f(C)
end
local B = {p = C.board.p, q = C.board.q}
C.board.p = v3_lerp(A.p, B.p, tuck)
C.board.q = quat_slerp(A.q, B.q, tuck)
local h = C.hand[1]
h.on = (if (t > 0.24) then 1 else 0)
h.quick = 12
if (t < 0.4) then h.held.p = {[0] = 0.02, 0.16, 0.44}
h.held.q = handTurn({[0] = 0, -0.55, -0.8}, {[0] = 0, -0.8, 0.5}, false)
end end)
end end
local function toFeet(P, K, t, dur) local u = _clamp((t / dur))
local out = _smooth(0, 0.38, u)
local step = _smooth(0.42, 0.72, u)
toward(P, {hipH = (0.8 + G), hipFwd = 26, chFwd = 40, bFwd = 0.42, bUp = -0.42, bOut = 0.08, lkDown = 42, fOut = 0.22, fUp = -0.42, fFwd = -0.06}, (out * (1 - step)))
toward(P, {hipH = 0.84, hipYaw = -50, chYaw = -34, hipFwd = 14, chFwd = 22, bUp = -0.3, bOut = 0.3, bFwd = 0.08, fUp = -0.3, fOut = 0.3}, step)
local s1 = _clamp(((u - 0.4) / 0.28))
local s2 = _clamp(((u - 0.68) / 0.3))
J.assign(P, J.all({fpX = _lerp(0.095, 0.05, s1), fpY = (_lerp(0.09, 0.197, _smooth(0, 1, s1)) + (0.12 * math.sin((math.pi * s1)))), fpZ = _lerp(0.03, 0.15, s1), fpYaw = _lerp(9, -50, s1)}, {"fpX", "fpY", "fpZ", "fpYaw"}))
J.assign(P, J.all({bpX = _lerp(-0.095, 0.05, s2), bpY = (_lerp(0.09, 0.24, _smooth(0, 1, s2)) + (0.12 * math.sin((math.pi * s2)))), bpZ = _lerp(-0.1, -0.245, s2), bpYaw = _lerp(-9, -84, s2)}, {"bpX", "bpY", "bpZ", "bpYaw"}))
P.ffOn = (if (s1 >= 1) then 1 else 0)
local carried = J.m_splice(K.posts, 0)
K.post(function(C) local carried = carried
for _, f in J_each(carried) do f(C)
end
local k = _smooth(0.05, 0.42, u)
local drop = _smooth(0.28, 0.44, u)
local H = {p = C.board.p, q = C.board.q}
local lay = {p = {[0] = 0, (0.2 * (1 - drop)), 0}, q = quat_id()}
C.board.p = v3_lerp(H.p, lay.p, k)
C.board.p[1] = (C.board.p[1] + ((0.1 * math.sin((math.pi * k))) * (1 - k)))
C.board.q = quat_slerp(H.q, lay.q, k)
local h = C.hand[1]
h.on = (if (u < 0.3) then 1 else 0)
h.quick = 12 end) end
local function jumping(P, K) local S = K.S
local w = S.walk
local v = math.abs((if J_T(w.speed) then w.speed else 0))
local vy = ((if J_T(S.vel) then S.vel else {[0] = 0, 0, 0}))[1]
local fall = _smooth(1, -3, vy)
mix(UP, UP, 1, P)
local r = _smooth(0.5, 3, v)
toward(P, {hipH = (0.93 + G), hipFwd = 8, chFwd = _lerp(16, 10, fall), fOut = 0.4, fUp = _lerp(0.04, -0.06, fall), fFwd = 0.1, fpY = _lerp(0.24, 0.12, fall), bpY = _lerp(0.34, 0.14, fall), fpZ = _lerp(0.1, 0.22, r), bpZ = (_lerp(-0.06, -0.3, r) * (1 - (0.4 * fall))), fpDown = _lerp(20, 6, fall), bpDown = _lerp(34, 14, fall), lkDown = (14 + (14 * fall))}, 1) end
local function cheer(P, t) local k = (_smooth(0, 0.18, t) * (1 - _smooth(1.05, 1.5, t)))
local h = math.sin((t * 11))
toward(P, {fOut = 0.22, fUp = (0.34 + (0.07 * h)), fFwd = 0.1, fElb = 0.3, fCurl = 85, lkDown = -8, chFwd = -2, chSide = 4}, k) end
local function keepBoard(K) K.post(function(C) C.board.p = {[0] = 0.5, 0, 0}
C.board.q = quat_id() end) end
local function reach(P, K, t) local out = (_smooth(0, 0.16, t) * (1 - _smooth(0.34, 0.6, t)))
P.lkDown = (P.lkDown + (16 * out))
P.chFwd = (P.chFwd + (8 * out))
K.post(function(C) local out = out
local h = C.hand[1]
local at = v3_add(C.hips.p, _k4)
local q = quat_mul(quat_yTo(_s1, -0.3), quat_xTo(_s2, -1.2))
local p = v3_sub(at, quat_rotTo(_s1, q, _k5))
C.board.p = v3_lerp(C.board.p, p, out)
C.board.q = quat_slerp(C.board.q, q, out)
h.on = (if (t > 0.34) then 1 else 0)
h.free.p = v3_lerp(h.free.p, v3_addTo(_s1, at, _k6), out)
if (out > 0.4) then h.held.p = {[0] = 0.02, 0.16, 0.44}
h.held.q = handTurn({[0] = 0, -0.55, -0.8}, {[0] = 0, -0.8, 0.5}, false)
end
h.quick = 12 end) end
local function climbing(P, K, c) local s = _clamp((c.t / c.dur))
local S = K.S
local high = _smooth(0.5, 1.4, c.up)
local top = (c.to[1] - S.pos[1])
local far = J_hypot2((c.to[0] - S.pos[0]), (c.to[2] - S.pos[2]))
mix(UP, UP, 1, P)
local on = (_smooth(0, 0.15, s) * (1 - _smooth(0.8, 1, s)))
local knee = (_smooth(0.28, 0.52, s) * (1 - _smooth(0.78, 0.98, s)))
toward(P, {chFwd = _lerp(26, 38, high), hipFwd = 22, hipH = (0.92 + G), lkDown = (-10 * (1 - s)), fpDown = 26, bpDown = 34, bpZ = -0.1, bpY = 0.12}, on)
P.hipH = (P.hipH - (0.2 * knee))
P.fpY = _lerp(P.fpY, math.max(0.09, (top + 0.11)), knee)
P.fpZ = _lerp(P.fpZ, 0.3, knee)
P.fpDown = (P.fpDown * (1 - knee))
K.post(function(C) local h = C.hand[0]
local w = (_smooth(0, 0.12, s) * (1 - _smooth(0.62, 0.78, s)))
if (w <= 0) then return
end
local p = {[0] = 0.2, _clamp((top + 0.03), 0.55, 2), (math.max(0.22, (far - 0.1)))}
h.free.p = v3_lerp(h.free.p, p, w)
h.plant = w
h.free.q = handTurn({[0] = -0.15, 0.1, 1}, {[0] = 0, -1, 0.1}, true)
h.turn = w
h.elbow = 0.35
h.curl = 12 end) end
local function onFoot(P, K) local S = K.S
local w = (if J_T(S.walk) then S.walk else {})
local key = "walk"
if (S.board == "feet") then K.rate = 14
end
if (S.mode == "bail") then mix(UP, UP, 1, P)
toward(P, {hipH = (0.72 + G), fOut = 0.4, fUp = 0.05, bOut = 0.4, bUp = 0.08, chFwd = 24, hipFwd = 14}, 1)
P.bfOn = 0; P.ffOn = P.bfOn
keepBoard(K)
return "bail"
end
if (S.mode == "getup") then local u = _clamp((S.modeT / 1.25))
local M = K.M
if ((S.modeT < 0.05) or (M.faceUp == nil)) then M.faceUp = (if J_T(M.lay) then (v3_dot(M.lay, quat_rotTo(_s1, S.rot, _k7)) < 0.05) else true)
end
local up = M.faceUp
local _ = (if (up and up ~= 0 and up ~= "") then BACK else FRONT)(u, P)
if (S.board == "hand") then carry(P, K)
elseif (S.board == "fly") then carry(P, K)
reach(P, K, S.boardT)
else keepBoard(K)
end
if (S.board ~= "feet") then M.walk.flew = true
end
K.rate = 9
return (("getup" .. J.str(up)) .. (if (S.board == "hand") then "h" else (if (S.board == "fly") then "f" else "")))
end
if J_T(S.climb) then climbing(P, K, S.climb)
key = "climb"
elseif J_T(w.air) then jumping(P, K)
key = "jump"
else walking(P, K)
end
local land = K.M.walk
if J_T(w.air) then land.air = math.min(0, ((if J_T(S.vel) then S.vel else {[0] = 0, 0, 0}))[1])
elseif (land.air ~= nil) then land.hit = {t = 0, v = -(land.air)}
land.air = nil
end
if J_T(land.hit) then local h = land.hit
h.t = (h.t + K.dt)
local d = (_clamp((h.v * 0.055), 0.03, 0.3) * math.sin((math.pi * math.min(1, ((h.t / 0.34) ^ 0.6)))))
P.hipH = (P.hipH - d)
nudge(P, {chFwd = 60, hipFwd = 50}, d)
if (h.t > 0.34) then land.hit = nil
end
end
if ((S.board == "fly") or (S.board == "loose")) then land.flew = true
elseif (S.board ~= "hand") then land.flew = false
end
if (S.board == "hand") then carry(P, K)
if ((S.boardT < 0.56) and not J_T(land.flew)) then toHand(P, K, S.boardT)
key = (J.str(key) .. "h")
end
elseif (S.board == "drop") then carry(P, K)
toFeet(P, K, S.boardT, 0.24)
key = "drop"
K.rate = 20
elseif (S.board == "fly") then carry(P, K)
reach(P, K, S.boardT)
key = (J.str(key) .. "f")
else keepBoard(K)
end
if (S.modeT < 0.3) then K.rate = 14
end
return (J.str(key) .. J.str((if J_T(w.air) then 1 else 0))) end
return {WALKS = WALKS, cheer = cheer, onFoot = onFoot}
