--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/ride.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.anim.figure)
local fig = _t2.fig
local mix = _t2.mix
local nudge = _t2.nudge
local toward = _t2.toward
local track = _t2.track
local FORWARD = fig({})
local BACKWARD = fig({hipYaw = -100, chYaw = -122, lkYaw = -165, chSide = -3})
local STILL = {hipH = 0.865, hipFwd = 6, chFwd = 9, chYaw = -62, hipYaw = -80, fOut = 0.17, fUp = -0.49, fFwd = 0.1, bOut = 0.17, bUp = -0.49, bFwd = 0.09, lkYaw = -28, lkDown = 5, bfZ = -0.21}
local CROUCH = {hipH = 0.46, hipFwd = 34, chFwd = 45, chSide = 1, hipX = 0.01, bfZ = -0.335, bfHeel = 14, bfYaw = -88, ffZ = 0.105, ffYaw = -66, fOut = 0.26, fUp = -0.46, fFwd = 0.1, bOut = 0.24, bUp = -0.46, bFwd = 0.02, lkDown = 14}
local TUCK = {hipH = 0.4, hipFwd = 48, chFwd = 74, chYaw = -48, fOut = 0.08, fUp = -0.1, fFwd = 0.42, bOut = 0.16, bUp = -0.12, bFwd = -0.34, bElb = 0.4, lkDown = -4, bfZ = -0.2, ffZ = 0.17, arm = 0.85}
local FAST = {hipH = -0.05, chFwd = 5, hipFwd = 4, fOut = 0.03, bOut = 0.03, fUp = 0.04, bUp = 0.04}
local TOE = {hipH = -0.09, chFwd = 10, hipFwd = 8, fUp = 0.2, fOut = 0.1, bUp = 0.1, bOut = 0.08, bFwd = -0.1, ffHeel = 5, bfHeel = 6}
local HEEL = {hipH = -0.12, chFwd = 7, hipFwd = 12, hipX = 0.03, fFwd = 0.16, bFwd = 0.18, fUp = 0.16, bUp = 0.14, chYaw = 16}
local LANDED = {hipFwd = 26, chFwd = 34, fOut = 0.12, bOut = 0.12, fUp = 0.05, bUp = 0.05, fFwd = 0.06, bFwd = 0.04, lkDown = 8}
local PUSH = track({[0] = {[0] = 0, {}}, {[0] = 0.14, {ffYaw = -24, ffZ = 0.135, hipYaw = -48, chYaw = -30, chFwd = 27, hipFwd = 18, hipH = 0.755, hipX = 0, hipZ = 0.07, bfOn = 0, bpX = -0.04, bpY = 0.3, bpZ = -0.2, bpYaw = -50, bpDown = 12, fFwd = 0.22, bFwd = 0.02, lkYaw = -3, ffKnee = 0}}, {[0] = 0.3, {ffYaw = -10, hipYaw = -26, chYaw = -10, chFwd = 34, hipFwd = 24, hipH = 0.665, hipX = -0.055, hipZ = 0.09, bpX = -0.205, bpY = 0.092, bpZ = 0.26, bpYaw = -12, bpDown = -6, fFwd = 0.33, fUp = -0.31, fOut = 0.17, bFwd = -0.2, bUp = -0.4, bOut = 0.2}}, {[0] = 0.46, {hipH = 0.685, hipZ = 0.11, chFwd = 37, bpZ = -0.1, bpDown = 0, fFwd = 0.12, bFwd = 0.1, fUp = -0.4, bUp = -0.42}}, {[0] = 0.61, {hipH = 0.745, hipZ = 0.13, chFwd = 38, hipFwd = 30, hipYaw = -34, chYaw = -22, bpZ = -0.52, bpY = 0.15, bpDown = 38, bpX = -0.19, fFwd = -0.16, fOut = 0.25, fUp = -0.34, bFwd = 0.33, bUp = -0.27, bOut = 0.16}}, {[0] = 0.74, {hipH = 0.785, hipZ = 0.11, chFwd = 34, bpX = -0.13, bpY = 0.33, bpZ = -0.6, bpDown = 48, bpYaw = -28, bFwd = 0.27, ffYaw = -16}}, {[0] = 0.88, {hipH = 0.8, hipZ = 0.05, hipYaw = -60, chYaw = -42, chFwd = 28, hipFwd = 20, hipX = -0.01, ffYaw = -46, bpX = 0.03, bpY = 0.27, bpZ = -0.3, bpYaw = -74, bpDown = 10, fFwd = 0.04, fUp = -0.33, bFwd = 0.14, bUp = -0.33}}, {[0] = 1, J.assign({}, FORWARD, {bfOn = 1})}})
local Q = {}
local SWING = ((PUSH(0.295, {}).bpZ - PUSH(0.285, {}).bpZ) / 0.01)
local function landing(land) if (not (land and land ~= 0 and land ~= "") or (land.t > 1.4)) then return 0
end
local v = _clamp(math.abs((if J_T(land.v) then land.v else 0)), 0.3, 8)
local depth = math.min(0.4, (0.035 + (0.075 * v)))
local t1 = ((2.67 * depth) / v)
return (depth * (if (land.t < t1) then _smooth(0, t1, land.t) else (1 - _smooth(0, (0.3 + depth), (land.t - t1))))) end
local function carve(P, K) local b = K.bank
local k = (math.abs(b) / 24)
if (k < 0.005) then return
end
P.hipX = (P.hipX + ((math.sin((b * 0.01745)) * (P.hipH + 0.05)) * 0.85))
nudge(P, (if (b > 0) then HEEL else TOE), math.min(1.2, k))
P.hipFwd = (P.hipFwd - (b * 0.35))
P.chFwd = (P.chFwd - (b * 0.3))
P.bdRoll = (P.bdRoll - _clamp((b * 0.13), -2.6, 2.6))
P.chYaw = (P.chYaw + _clamp((K.turn * 7), -16, 16))
P.lkYaw = (P.lkYaw + _clamp((K.turn * 12), -28, 28)) end
local function wobble(P, k, t) local f = ((k * math.exp((-2.6 * t))) * _smooth(0, 0.08, t))
local a = math.sin((t * 15))
local b = math.cos((t * 13))
P.chSide = (P.chSide + ((13 * a) * f))
P.hipX = (P.hipX + ((0.045 * b) * f))
P.hipZ = (P.hipZ + ((0.035 * a) * f))
P.chFwd = (P.chFwd + ((9 * b) * f))
P.bdYaw = (P.bdYaw + ((6 * math.sin((t * 19))) * f))
P.fUp = (P.fUp + ((0.42 + (0.2 * a)) * f))
P.bUp = (P.bUp + ((0.42 - (0.22 * a)) * f))
P.fOut = (P.fOut + (0.16 * f))
P.bOut = (P.bOut + (0.18 * f))
P.fFwd = (P.fFwd + ((0.2 * b) * f))
P.bFwd = (P.bFwd - ((0.2 * b) * f)) end
local function rolling(P, K) local S = K.S
local back = K.back
mix(FORWARD, BACKWARD, back, P)
local still = (1 - _smooth(0.15, 1.2, K.speed))
local c0 = (1 - math.pow((1 - _clamp((if J_T(S.crouch) then S.crouch else 0))), 1.7))
local tuck = _clamp((if J_T(S.tuck) then S.tuck else 0))
if (still ~= 0) then toward(P, STILL, still)
end
P.lkYaw = _lerp(K.look, P.lkYaw, still)
nudge(P, FAST, _smooth(4, 10, K.speed))
local press = _clamp(((if S.load ~= nil then S.load else 1) - 1), -0.7, 3)
P.hipH = (P.hipH - (0.05 * press))
P.chFwd = (P.chFwd + (6 * press))
P.hipFwd = (P.hipFwd + (4 * press))
P.fOut = (P.fOut + (0.03 * press))
P.bOut = (P.bOut + (0.03 * press))
if (tuck and tuck ~= 0 and tuck ~= "") then toward(P, TUCK, _smooth(0, 1, tuck))
end
if (c0 ~= 0) then toward(P, CROUCH, c0)
P.chYaw = (P.chYaw + ((_clamp(-(K.lean), -1, 1) * 24) * c0))
P.chYaw = (P.chYaw - ((44 * c0) * back))
P.hipYaw = (P.hipYaw - ((14 * c0) * back))
end
local kick = (function() K.M.kick = _damp((if J_T(K.M.kick) then K.M.kick else 0), ((_smooth(1, 2.6, math.abs(K.spin)) * (1 - _smooth(1.6, 2.6, K.speed))) * (1 - c0)), 13, K.dt); return K.M.kick end)()
if (kick > 0.002) then toward(P, {bfZ = -0.325, hipH = 0.7, chFwd = 26, fUp = -0.16, bUp = -0.14, fOut = 0.36, bOut = 0.36}, kick)
P.bdNose = (P.bdNose + (11 * kick))
P.bdY = (P.bdY + (0.034 * kick))
P.hipZ = (P.hipZ - (0.07 * kick))
P.chYaw = (P.chYaw + (_clamp((K.spin * 9), -34, 34) * kick))
P.lkYaw = (P.lkYaw + (_clamp((K.spin * 14), -50, 50) * kick))
end
carve(P, K)
local d = landing(S.land)
if (d and d ~= 0 and d ~= "") then local k = (d / 0.4)
P.hipH = (P.hipH - ((d * (P.hipH - 0.33)) / 0.47))
nudge(P, LANDED, k)
if (S.land.quality ~= "clean") then wobble(P, (if (S.land.quality == "sketchy") then 1 else 0.4), S.land.t)
end
end
return P end
local function pushing(P, K) local _t3 = K.S.push
local t = _t3.t
local dur = _t3.dur
local s = _clamp((t / (if (dur and dur ~= 0 and dur ~= "") then dur else 0.9)))
PUSH(s, Q)
local wait = ((0.295 - s) * (if (dur and dur ~= 0 and dur ~= "") then dur else 0.9))
local T = 0.13
if ((wait > 0) and (wait < T)) then Q.bpZ = (Q.bpZ + (((((0.8 * K.speed) + (SWING / (if (dur and dur ~= 0 and dur ~= "") then dur else 0.9))) * wait) * ((1 - (wait / T)) ^ 2)) * K.ct))
end
local in0 = (_smooth(0, 0.1, s) * (1 - _smooth(0.93, 1, s)))
local v = K.speed
mix(P, Q, in0, P)
P.bfOn = (if ((s > 0.075) and (s < 0.9)) then 0 else 1)
P.ffOn = 1
local down = math.min(0.31, ((0.8 / math.max(0.5, v)) / (if (dur and dur ~= 0 and dur ~= "") then dur else 0.9)))
K.pin(1, ((s > 0.295) and (s < (0.3 + down))), (_smooth(0.45, 1, ((s - 0.3) / down)) * 42))
K.part = (if (s < 0.295) then "push1" else (if (s < (0.3 + down)) then "push2" else "push3"))
if (v < 1) then P.hipZ = (P.hipZ - 0.02)
end end
local function braking(P, K, w) toward(P, {hipH = 0.7, hipYaw = -46, chYaw = -30, hipFwd = 14, chFwd = 16, hipX = -0.03, hipZ = 0.02, ffYaw = -28, ffZ = 0.15, fOut = 0.34, fUp = -0.22, bOut = 0.36, bUp = -0.2, bFwd = 0.02, fFwd = 0.14, lkDown = 12, bpX = -0.2, bpY = 0.1, bpZ = -0.02, bpYaw = -14, bpDown = -5}, w)
if (w > 0.35) then P.bfOn = 0
end
P.bpY = (P.bpY + ((0.004 * math.sin((K.time * 60))) * w))
P.hipH = (P.hipH + ((0.006 * math.sin((K.time * 23))) * w)) end
local function powerslide(P, K, yaw) local k = _clamp((math.abs(yaw) / 80))
local s = J_either(math.sign(yaw), 1)
P.bdYaw = (P.bdYaw + yaw)
P.hipYaw = (P.hipYaw + (yaw * 0.85))
P.chYaw = (P.chYaw + (yaw * 0.45))
toward(P, {hipH = 0.6, fOut = 0.4, bOut = 0.42, fUp = -0.08, bUp = -0.06, fFwd = 0.12, bFwd = 0.1}, k)
P.hipZ = (P.hipZ - (((if ((s * K.ct) > 0) then 0.16 else 0.36) * k) * K.ct))
P.hipFwd = (P.hipFwd + ((if (s > 0) then 18 else 6) * k))
P.chFwd = (P.chFwd + ((if (s > 0) then 14 else 4) * k))
P.lkDown = (P.lkDown + (4 * k))
P.bdRoll = (P.bdRoll + (((-s * 3) * k) * K.ct))
P.bdYaw = (P.bdYaw + ((2 * math.sin((K.time * 41))) * k)) end
local function dropping(P, K, drop) local s = _clamp((drop.t / drop.dur))
local on = (_smooth(0, 0.25, s) * (1 - _smooth(0.75, 1, s)))
local way = (if (K.back > 0.5) then -1 else 1)
toward(P, {hipH = 0.56, hipFwd = 28, chFwd = 36, fOut = 0.38, bOut = 0.38, fUp = -0.06, bUp = 0, fFwd = 0.14}, on)
if (drop.kind == "stairs") then P.bdNose = (P.bdNose + 9)
P.bdY = (P.bdY + 0.03)
P.hipZ = (P.hipZ - 0.1)
P.bfZ = -0.31
return
end
P.hipZ = (P.hipZ + ((0.1 * on) * way))
P.chSide = (P.chSide - ((9 * on) * way))
P.lkDown = (P.lkDown + (14 * on))
if J_T(drop.wait) then local w = (1 - _smooth(0, 0.3, s))
toward(P, {hipH = 0.8, bfZ = -0.345, ffZ = 0.15, chFwd = 18, hipFwd = 10, ffKnee = 10, lkDown = 34}, w)
P.bdNose = (P.bdNose + (17 * w))
P.bdY = (P.bdY + (0.055 * w))
P.hipZ = (P.hipZ - (0.24 * w))
end end
local function walling(P, K) toward(P, {hipH = 0.55, hipFwd = 28, chFwd = 32, fOut = 0.42, bOut = 0.42, fUp = 0, bUp = 0.04}, 0.9) end
return {FORWARD = FORWARD, BACKWARD = BACKWARD, CROUCH = CROUCH, landing = landing, rolling = rolling, carve = carve, wobble = wobble, pushing = pushing, braking = braking, powerslide = powerslide, dropping = dropping, walling = walling}
