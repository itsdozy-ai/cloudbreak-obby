--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/air.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function J_nn(a, b) if a ~= nil then return a end return b end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function quat_x(r) return {[0] = math.sin((r / 2)), 0, 0, (math.cos((r / 2)))} end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.anim.figure)
local fig = _t2.fig
local mix = _t2.mix
local toward = _t2.toward
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local AIR = fig({hipH = 0.62, hipYaw = -80, hipFwd = 26, chFwd = 27, chYaw = -56, chSide = 2, fOut = 0.4, fUp = -0.1, fFwd = 0.1, fElb = 0.15, bOut = 0.4, bUp = -0.08, bFwd = 0.02, bElb = 0.15, lkDown = 26, lkYaw = -10, ffZ = 0.19, bfZ = -0.28, ffYaw = -66, bfYaw = -86, bal = 0.42})
local function bump(x) return (if ((x <= 0) or (x >= 1)) then 0 else math.sin((3.141592653589793 * x))) end
local function near(a, b) return (a - (math.floor(((a - b) / 360) + 0.5) * 360)) end
local PATH = {kick = {[0] = {[0] = 0, 0, 0, 0.02, 0, 0}, {[0] = 0.13, 0.035, 0, 0.1, 6, -8}, {[0] = 0.27, 0.17, 0, 0.17, 26, 30}, {[0] = 0.44, 0.12, 0.05, 0.1, 16, 22}, {[0] = 0.7, 0.02, 0.03, 0.02, 0, 6}, {[0] = 1, 0, 0, 0, 0, 0}}, heel = {[0] = {[0] = 0, 0, 0, 0.02, 0, 0}, {[0] = 0.13, -0.05, 0, 0.09, 0, -10}, {[0] = 0.27, -0.2, 0.02, 0.15, -10, -26}, {[0] = 0.44, -0.12, 0.06, 0.09, -6, -14}, {[0] = 0.7, -0.02, 0.03, 0.02, 0, 0}, {[0] = 1, 0, 0, 0, 0, 0}}, away = {[0] = {[0] = 0, 0, 0, 0, 0, 0}, {[0] = 0.2, 0.05, 0.05, 0.05, 4, 6}, {[0] = 0.5, 0.05, 0.08, 0.05, 4, 10}, {[0] = 1, 0, 0, 0, 0, 0}}, scoopBack = {[0] = {[0] = 0, 0, 0, 0, 0, 14}, {[0] = 0.12, 0.1, -0.04, -0.02, 10, 24}, {[0] = 0.28, 0.19, 0, 0, 16, 26}, {[0] = 0.5, 0.09, 0.04, 0, 8, 14}, {[0] = 0.75, 0.02, 0.02, 0, 0, 5}, {[0] = 1, 0, 0, 0, 0, 0}}, scoopFront = {[0] = {[0] = 0, 0, 0, 0, 0, 14}, {[0] = 0.12, -0.1, -0.04, -0.02, -8, 20}, {[0] = 0.28, -0.17, 0, 0.02, -10, 16}, {[0] = 0.5, -0.08, 0.04, 0.01, -4, 10}, {[0] = 0.75, -0.02, 0.02, 0, 0, 5}, {[0] = 1, 0, 0, 0, 0, 0}}}
local function spinCurve(p) local x = _clamp(((p - 0.02) / 0.93))
local v = (1 / ((1 - 0.1) - 0.05))
local a = 0.2
local b = 0.9
return (if (x < a) then (((v * x) * x) / (2 * a)) else (if (x < b) then (v * (x - (a / 2))) else (1 - (((v * (1 - x)) * (1 - x)) / (2 * (1 - b)))))) end
local function spinning(P, K, u, T) local sp = K.spin
local open = (1 - _smooth(math.max(0.55, (1 - (0.34 / T))), 0.97, u))
local tight = _smooth(5, 11, math.abs(sp))
if (math.abs(sp) > 0.2) then P.chYaw = (P.chYaw + (_clamp((sp * 5.5), -34, 34) * (open - (0.35 * (1 - open)))))
P.hipYaw = (P.hipYaw + (_clamp((sp * 2.2), -13, 13) * open))
local s = (tight * open)
if (s ~= 0) then local left = (sp > 0)
toward(P, (if left then {fOut = 0.2, fUp = -0.16, fFwd = 0.22, bOut = 0.1, bUp = -0.2, bFwd = 0.3} else {bOut = 0.2, bUp = -0.16, bFwd = 0.2, fOut = 0.1, fUp = -0.2, fFwd = 0.3}), (s * 0.75))
P.hipH = (P.hipH - (0.03 * s))
end
end
local lead = _clamp((sp * 11), -78, 78)
local spot = _smooth(0.55, 0.8, u)
P.lkYaw = _lerp(_clamp(((P.chYaw + 40) + lead), (P.chYaw - 74), (P.chYaw + 74)), _clamp(near(K.look, P.chYaw), (P.chYaw - 76), (P.chYaw + 76)), math.max(spot, (1 - _smooth(0.5, 2, math.abs(sp)))))
P.lkDown = _lerp(P.lkDown, 34, (spot * _smooth(0.3, 1.2, J_nn((if K.S.air then K.S.air.peak else nil), 0)))) end
local function special(P, K, u) local id = J_either((function() local _t4 = (if K.S.trick then K.S.trick.def else nil); return if _t4 then _t4.id else nil end)(), "")
if (id == "ollie-nosebone") then toward(P, {bdNose = -14, hipZ = -0.1, ffZ = 0.22, hipH = 0.6, chFwd = 34, bdZ = 0.1, bdY = 0.05}, bump(((u - 0.18) / 0.7)))
end
if (id == "one-foot-ollie") then local w = (_smooth(0.24, 0.42, u) * (1 - _smooth(0.62, 0.8, u)))
if ((u > 0.26) and (u < 0.72)) then P.ffOn = 0
end
J.assign(P, J.all({fpX = _lerp(0.05, -0.04, w), fpY = _lerp(0.24, 0.33, w), fpZ = _lerp(0.2, 0.56, w), fpYaw = _lerp(-62, -30, w), fpDown = (18 * w)}, {"fpX", "fpY", "fpZ", "fpYaw"}))
P.bdNose = (P.bdNose + (5 * w))
end end
local function flying(P, K) local S = K.S
local t = J_nn(J_nn((if S.air then S.air.t else nil), S.modeT), 0)
local left = math.max(0, J_nn((if S.air then S.air.left else nil), 0.3))
local T = math.max(0.24, (t + left))
local u = _clamp((t / T))
local peak = J_nn((if S.air then S.air.peak else nil), ((T * T) * 1.23))
local big = _smooth(0.12, 0.75, peak)
local pop = K.popped
mix(AIR, AIR, 1, P)
local tuck = _lerp(0.68, (if (pop and pop ~= 0 and pop ~= "") then 0.49 else 0.56), big)
local t1 = math.min((0.42 * T), 0.3)
local start = (if (pop and pop ~= 0 and pop ~= "") then (0.6 + (0.16 * _smooth(0, 0.1, t))) else 0.66)
P.hipH = _lerp(_lerp(start, tuck, _smooth((if (pop and pop ~= 0 and pop ~= "") then 0.05 else 0), t1, t)), 0.74, _smooth(math.max(0.5, (1 - (0.42 / T))), 0.985, u))
local k = _smooth(0.74, 0.46, P.hipH)
P.hipFwd = (14 + (22 * k))
P.chFwd = (16 + (24 * k))
if (pop and pop ~= 0 and pop ~= "") then local h = math.max(0, J_nn((if S.air then S.air.height else nil), 0))
local max = _lerp(24, 44, _smooth(0.1, 0.8, peak))
local flat = _smooth(0.06, math.min(0.27, (0.46 * T)), t)
P.bdNose = (((math.min((math.asin(_clamp(((h + 0.12) / 0.405), 0, 0.8)) / 0.017453292519943295), max) * _smooth(-0.012, 0.03, t)) * (1 - flat)) - ((6 * bump(((u - 0.4) / 0.5))) * big))
local drag = _smooth(0.015, 0.13, t)
local done = _smooth(0.62, 0.95, u)
P.ffZ = _lerp(_lerp(0.105, 0.265, drag), 0.18, done)
P.ffRoll = (-30 * bump(((t + 0.01) / 0.24)))
P.ffYaw = _lerp(-68, -60, drag)
P.bfZ = _lerp(-0.335, -0.27, _smooth(0.1, (0.9 * T), t))
P.bfHeel = ((30 * (1 - _smooth(0.03, 0.14, t))) + (6 * (1 - done)))
P.ffKnee = (10 * k)
P.bfKnee = (6 * k)
local arms = (_smooth(0, 0.14, t) * (1 - (_smooth(0.6, 1, u) * 0.6)))
P.fUp = _lerp(-0.34, 0.04, arms)
P.bUp = _lerp(-0.36, 0.08, arms)
P.fOut = _lerp(0.3, 0.41, arms)
P.bOut = _lerp(0.28, 0.43, arms)
P.bFwd = _lerp(0.1, -0.03, arms)
P.hipZ = (-0.02 + ((0.05 * _smooth(0.05, 0.2, t)) * (1 - done)))
else P.ffZ = _lerp(0.165, 0.18, u)
P.bfZ = -0.25
P.fUp = -0.1
P.bUp = -0.12
P.bdNose = (5 * bump(u))
end
spinning(P, K, u, T)
special(P, K, u)
return P end
local function along(path, p) local i = 0
while ((i < (J_len(path) - 2)) and (p > path[(i + 1)][0])) do i = i + 1
end
local function at(j) return path[_clamp(j, 0, (J_len(path) - 1))] end
local a = at(i)
local b = at((i + 1))
local h = (b[0] - a[0])
local u = _clamp(((p - a[0]) / h))
local o = {}
local function sl(j, n) return (if ((j <= 0) or (j >= (J_len(path) - 1))) then 0 else ((path[(j + 1)][n] - path[(j - 1)][n]) / (path[(j + 1)][0] - path[(j - 1)][0]))) end
do local n = 1
local _t5 = false
while true do
if _t5 then n = n + 1 end
_t5 = true
if not (n < 6) then break end
do local u2 = (u * u)
local u3 = (u2 * u)
J.m_push(o, ((((a[n] * (((2 * u3) - (3 * u2)) + 1)) + ((sl(i, n) * h) * ((u3 - (2 * u2)) + u))) + (b[n] * ((3 * u2) - (2 * u3)))) + ((sl((i + 1), n) * h) * (u3 - u2)))) end
end end
return o end
local function amount(mv, p, name) if not J_T(mv.phases) then return ((if J_T(mv[name]) then mv[name] else 0) * spinCurve(p))
end
local n = J_len(mv.phases)
local s = 0
J.m_forEach(mv.phases, function(f, i) s = (s + ((if J_T(f[name]) then f[name] else 0) * spinCurve(_clamp(((p * n) - i))))) end)
return s end
local function impossible(P, K, pitch, p) local back = (pitch > 0)
local a = ((360 * spinCurve(p)) * pitch)
local w = (_smooth(0, 0.12, p) * (1 - _smooth(0.86, 0.97, p)))
local z0 = (if back then -0.27 else 0.23)
local F = {x = 0.045, y = P.bpY, z = z0}
local fx = (if back then {bpX = 0.135, bpZ = (z0 - 0.05), bpYaw = -58, bpDown = 34} else {fpX = 0.135, fpZ = (z0 - 0.02), fpYaw = -62, fpDown = 28})
P.bdNose = a
toward(P, fx, w)
if back then P.bfOn = (if ((p > 0.93) or (p < 0.04)) then 1 else 0)
else P.ffOn = (if ((p > 0.93) or (p < 0.04)) then 1 else 0)
end
local q = quat_x((-a * 0.017453292519943295))
local touch = ((_lerp(z0, (if back then -0.08 else 0.08), _smooth(0.05, 0.5, p)) * (1 - _smooth(0.5, 0.95, p))) + (z0 * _smooth(0.5, 0.95, p)))
local o = v3_sub(J_set3(_s1, 0, (F.y - 0.075), (F.z + 0.02)), quat_rotTo(_s2, q, J_set3(_s3, 0, (DECK.top + 0.045), touch)))
local c = v3_add(o, quat_rotTo(_s1, q, J_set3(_s2, 0, P.bdPiv, 0)))
P.bdX = _lerp(P.bdX, -0.03, w)
P.bdY = _lerp(P.bdY, (c[1] - P.bdPiv), w)
P.bdZ = _lerp(P.bdZ, c[2], w)
if back then toward(P, {fpY = (P.fpY + 0.1), fpZ = 0.34, fpX = 0.1, hipH = 0.74}, w)
else toward(P, {bpY = (P.bpY + 0.1), bpZ = -0.4, bpX = 0.1, hipH = 0.74}, w)
end end
local function flipping(P, K, mv, p) local roll = (if J_T(mv.roll) then mv.roll else 0)
local shuv = (K.signY * (if J_T(mv.shuv) then mv.shuv else 0))
local pitch = (if J_T(mv.pitch) then mv.pitch else 0)
local anyRoll = (if (roll and roll ~= 0 and roll ~= "") then roll else (function() local _t6 = mv.phases; return if _t6 then J.m_some(_t6, function(f) return f.roll end) else nil end)())
local anyPitch = (if (pitch and pitch ~= 0 and pitch ~= "") then pitch else (function() local _t7 = mv.phases; return if _t7 then J.m_some(_t7, function(f) return f.pitch end) else nil end)())
local rel = (-((amount(mv, p, "shuv") - amount(mv, p, "body"))) * K.signY)
local wait = bump(p)
local hold = math.pow(wait, 0.6)
local clear = (if ((anyRoll and anyRoll ~= 0 and anyRoll ~= "") or (anyPitch and anyPitch ~= 0 and anyPitch ~= "")) then 0.175 else (if ((math.abs(rel) > 0) or (shuv ~= 0)) then 0.1 else 0.1))
P.hipH = math.max(P.hipH, _lerp(P.hipH, (if ((anyRoll and anyRoll ~= 0 and anyRoll ~= "") or (anyPitch and anyPitch ~= 0 and anyPitch ~= "")) then 0.7 else 0.64), hold))
P.bdY = (P.bdY - (0.045 * hold))
P.bdYaw = (P.bdYaw + rel)
K.spun = (rel + (if (J_T(mv.phases) and J_T(mv.pitch)) then (360 * amount(mv, p, "pitch")) else 0))
P.bdRoll = (P.bdRoll + (-360 * amount(mv, p, "roll")))
P.bdNose = (P.bdNose + (360 * amount(mv, p, "pitch")))
local wrap = ((math.abs(pitch) >= 1) and (not J_T(mv.phases)))
local steep = (if ((((roll and roll ~= 0 and roll ~= "") and (math.sign(roll) == -(math.sign(shuv)))) and (math.abs(shuv) == 180)) and not J_T(mv.body)) then 1 else 0)
P.bdNose = (P.bdNose + ((steep * 48) * bump(_clamp((p * 1.25)))))
toward(P, {lkDown = 48, lkYaw = (P.chYaw + 14)}, ((0.8 * _smooth(0.02, 0.2, p)) * (1 - _smooth(0.7, 1, p))))
local front = ((mv.foot ~= "back") and (mv.foot ~= "none"))
local up = ((((DECK.top + 0.092) + (clear * hold)) + P.bdY) + (if (steep ~= 0) then (0.05 * hold) else 0))
local f = along(PATH[(if (not front or not (anyRoll and anyRoll ~= 0 and anyRoll ~= "")) then "away" else (if (roll < 0) then "heel" else "kick"))], p)
local dir = (shuv - ((K.signY * (if J_T(mv.body) then mv.body else 0)) * 0.5))
local b = along(PATH[(if ((mv.foot == "back") and (roll and roll ~= 0 and roll ~= "")) then (if (roll > 0) then "kick" else "heel") else (if (dir > 0) then "scoopBack" else (if (dir < 0) then "scoopFront" else "away")))], p)
local spread = ((0.05 * hold) * (if (steep ~= 0) then 1.8 else 1))
P.fpX = (0.052 + f[0])
P.fpY = (up + f[1])
P.fpZ = ((0.17 + spread) + f[2])
P.fpYaw = (-62 + f[3])
P.fpDown = f[4]
P.fpRoll = 0
P.bpX = (0.052 + b[0])
P.bpY = ((up + b[1]) + (0.02 * hold))
P.bpZ = ((-0.25 - (spread * 0.5)) + b[2])
P.bpYaw = (-86 + b[3])
P.bpDown = b[4]
P.bpRoll = 0
P.ffKnee = (P.ffKnee + (10 * hold))
P.bfKnee = (P.bfKnee + (10 * hold))
local on = ((p < 0.05) or (p > 0.93))
P.ffOn = (if ((p < 0.075) or (p > 0.955)) then 1 else 0)
P.bfOn = (if on then 1 else 0)
if wrap then impossible(P, K, pitch, p)
end end
return {flying = flying, spinning = spinning, near = near, flipping = flipping}
