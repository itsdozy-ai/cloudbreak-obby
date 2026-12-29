--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/air.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local smooth = _t1.smooth
local lerp = _t1.lerp
local PI = _t1.PI
local _t2 = require(script.Parent.Parent.anim.figure)
local fig = _t2.fig
local mix = _t2.mix
local toward = _t2.toward
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local RAD = _t3.RAD
local flying, spinning, special, along, amount, flipping, impossible, AIR, bump, near, PATH, spinCurve
flying = function(P, K) local S = K.S
local t = J.nn(J.nn((if S.air then S.air.t else nil), S.modeT), 0)
local left = math.max(0, J.nn((if S.air then S.air.left else nil), 0.3))
local T = math.max(0.24, (t + left))
local u = clamp((t / T))
local peak = J.nn((if S.air then S.air.peak else nil), ((T * T) * 1.23))
local big = smooth(0.12, 0.75, peak)
local pop = K.popped
mix(AIR, AIR, 1, P)
local tuck = lerp(0.68, (if (pop and pop ~= 0 and pop ~= "") then 0.49 else 0.56), big)
local t1 = math.min((0.42 * T), 0.3)
local start = (if (pop and pop ~= 0 and pop ~= "") then (0.6 + (0.16 * smooth(0, 0.07, t))) else 0.66)
P.hipH = lerp(lerp(start, tuck, smooth((if (pop and pop ~= 0 and pop ~= "") then 0.05 else 0), t1, t)), 0.74, smooth(math.max(0.5, (1 - (0.42 / T))), 0.985, u))
local k = smooth(0.74, 0.46, P.hipH)
P.hipFwd = (14 + (22 * k))
P.chFwd = (16 + (24 * k))
if (pop and pop ~= 0 and pop ~= "") then local h = math.max(0, J.nn((if S.air then S.air.height else nil), 0))
local max = lerp(24, 44, smooth(0.1, 0.8, peak))
local flat = smooth(0.06, math.min(0.27, (0.46 * T)), t)
P.bdNose = (((math.min((math.asin(clamp(((h + 0.12) / 0.405), 0, 0.8)) / RAD), max) * smooth(-0.012, 0.03, t)) * (1 - flat)) - ((6 * bump(((u - 0.4) / 0.5))) * big))
local drag = smooth(0.015, 0.13, t)
local done = smooth(0.62, 0.95, u)
P.ffZ = lerp(lerp(0.105, 0.265, drag), 0.18, done)
P.ffRoll = (-30 * bump(((t + 0.01) / 0.24)))
P.ffYaw = lerp(-68, -60, drag)
P.bfZ = lerp(-0.335, -0.27, smooth(0.1, (0.9 * T), t))
P.bfHeel = ((30 * (1 - smooth(0.03, 0.14, t))) + (6 * (1 - done)))
P.ffKnee = (10 * k)
P.bfKnee = (6 * k)
local arms = (smooth(0, 0.14, t) * (1 - (smooth(0.6, 1, u) * 0.6)))
P.fUp = lerp(-0.34, 0.04, arms)
P.bUp = lerp(-0.36, 0.08, arms)
P.fOut = lerp(0.3, 0.41, arms)
P.bOut = lerp(0.28, 0.43, arms)
P.bFwd = lerp(0.1, -0.03, arms)
P.hipZ = (-0.02 + ((0.05 * smooth(0.05, 0.2, t)) * (1 - done)))
else P.ffZ = lerp(0.165, 0.18, u)
P.bfZ = -0.25
P.fUp = -0.1
P.bUp = -0.12
P.bdNose = (5 * bump(u))
end
spinning(P, K, u, T)
special(P, K, u)
return P end
spinning = function(P, K, u, T) local lead
local sp = K.spin
local open = (1 - smooth(math.max(0.55, (1 - (0.34 / T))), 0.97, u))
local tight = smooth(5, 11, math.abs(sp))
if (math.abs(sp) > 0.2) then P.chYaw = (P.chYaw + (clamp((sp * 5.5), -34, 34) * (open - (0.35 * (1 - open)))))
P.hipYaw = (P.hipYaw + (clamp((sp * 2.2), -13, 13) * open))
local s = (tight * open)
if (s and s ~= 0 and s ~= "") then local left = (sp > 0)
toward(P, (if (left and left ~= 0 and left ~= "") then {fOut = 0.2, fUp = -0.16, fFwd = 0.22, bOut = 0.1, bUp = -0.2, bFwd = 0.3} else {bOut = 0.2, bUp = -0.16, bFwd = 0.2, fOut = 0.1, fUp = -0.2, fFwd = 0.3}), (s * 0.75))
P.hipH = (P.hipH - (0.03 * s))
end
end
lead = clamp((sp * 11), -78, 78)
local spot = smooth(0.55, 0.8, u)
P.lkYaw = lerp(clamp(((P.chYaw + 40) + lead), (P.chYaw - 74), (P.chYaw + 74)), clamp(near(K.look, P.chYaw), (P.chYaw - 76), (P.chYaw + 76)), math.max(spot, (1 - smooth(0.5, 2, math.abs(sp)))))
P.lkDown = lerp(P.lkDown, 34, (spot * smooth(0.3, 1.2, J.nn((if K.S.air then K.S.air.peak else nil), 0)))) end
special = function(P, K, u) local id = J.either((function() local _t4 = (if K.S.trick then K.S.trick.def else nil); return if _t4 then _t4.id else nil end)(), "")
if (id == "ollie-nosebone") then toward(P, {bdNose = -14, hipZ = -0.1, ffZ = 0.22, hipH = 0.6, chFwd = 34, bdZ = 0.1, bdY = 0.05}, bump(((u - 0.18) / 0.7)))
end
if (id == "one-foot-ollie") then local w = (smooth(0.24, 0.42, u) * (1 - smooth(0.62, 0.8, u)))
if ((u > 0.26) and (u < 0.72)) then P.ffOn = 0
end
J.assign(P, J.all({fpX = lerp(0.05, -0.04, w), fpY = lerp(0.24, 0.33, w), fpZ = lerp(0.2, 0.56, w), fpYaw = lerp(-62, -30, w), fpDown = (18 * w)}, {"fpX", "fpY", "fpZ", "fpYaw"}))
P.bdNose = (P.bdNose + (5 * w))
end end
along = function(path, p) local i = 0
while ((i < (J.len(path) - 2)) and (p > path[(i + 1)][0])) do i = i + 1
end
local at = function(j) return path[clamp(j, 0, (J.len(path) - 1))] end
local a = at(i)
local b = at((i + 1))
local h = (b[0] - a[0])
local u = clamp(((p - a[0]) / h))
local o = {}
local sl = function(j, n) return (if ((j <= 0) or (j >= (J.len(path) - 1))) then 0 else ((path[(j + 1)][n] - path[(j - 1)][n]) / (path[(j + 1)][0] - path[(j - 1)][0]))) end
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
amount = function(mv, p, name) if not J.T(mv.phases) then return ((if J.T(mv[name]) then mv[name] else 0) * spinCurve(p))
end
local n = J.len(mv.phases)
local s = 0
J.m_forEach(mv.phases, function(f, i) s = (s + ((if J.T(f[name]) then f[name] else 0) * spinCurve(clamp(((p * n) - i))))) end)
return s end
flipping = function(P, K, mv, p) local up, f, on
local roll = (if J.T(mv.roll) then mv.roll else 0)
local shuv = (K.signY * (if J.T(mv.shuv) then mv.shuv else 0))
local pitch = (if J.T(mv.pitch) then mv.pitch else 0)
local anyRoll = (if (roll and roll ~= 0 and roll ~= "") then roll else (function() local _t6 = mv.phases; return if _t6 then J.m_some(_t6, function(f) return f.roll end) else nil end)())
local anyPitch = (if (pitch and pitch ~= 0 and pitch ~= "") then pitch else (function() local _t7 = mv.phases; return if _t7 then J.m_some(_t7, function(f) return f.pitch end) else nil end)())
local rel = (-((amount(mv, p, "shuv") - amount(mv, p, "body"))) * K.signY)
local wait = bump(p)
local hold = math.pow(wait, 0.6)
local clear = (if ((anyRoll and anyRoll ~= 0 and anyRoll ~= "") or (anyPitch and anyPitch ~= 0 and anyPitch ~= "")) then 0.175 else (if ((math.abs(rel) > 0) or (shuv and shuv ~= 0 and shuv ~= "")) then 0.1 else 0.1))
P.hipH = math.max(P.hipH, lerp(P.hipH, (if ((anyRoll and anyRoll ~= 0 and anyRoll ~= "") or (anyPitch and anyPitch ~= 0 and anyPitch ~= "")) then 0.7 else 0.64), hold))
P.bdY = (P.bdY - (0.045 * hold))
P.bdYaw = (P.bdYaw + rel)
K.spun = (rel + (if (J.T(mv.phases) and J.T(mv.pitch)) then (360 * amount(mv, p, "pitch")) else 0))
P.bdRoll = (P.bdRoll + (-360 * amount(mv, p, "roll")))
P.bdNose = (P.bdNose + (360 * amount(mv, p, "pitch")))
local wrap = ((math.abs(pitch) >= 1) and (not J.T(mv.phases)))
local steep = (if ((((roll and roll ~= 0 and roll ~= "") and (math.sign(roll) == -(math.sign(shuv)))) and (math.abs(shuv) == 180)) and not J.T(mv.body)) then 1 else 0)
P.bdNose = (P.bdNose + ((steep * 48) * bump(clamp((p * 1.25)))))
toward(P, {lkDown = 48, lkYaw = (P.chYaw + 14)}, ((0.8 * smooth(0.02, 0.2, p)) * (1 - smooth(0.7, 1, p))))
local front = ((mv.foot ~= "back") and (mv.foot ~= "none"))
up = ((((DECK.top + 0.092) + (clear * hold)) + P.bdY) + (if (steep and steep ~= 0 and steep ~= "") then (0.05 * hold) else 0))
f = along(PATH[(if (not (front and front ~= 0 and front ~= "") or not (anyRoll and anyRoll ~= 0 and anyRoll ~= "")) then "away" else (if (roll < 0) then "heel" else "kick"))], p)
local dir = (shuv - ((K.signY * (if J.T(mv.body) then mv.body else 0)) * 0.5))
local b = along(PATH[(if ((mv.foot == "back") and (roll and roll ~= 0 and roll ~= "")) then (if (roll > 0) then "kick" else "heel") else (if (dir > 0) then "scoopBack" else (if (dir < 0) then "scoopFront" else "away")))], p)
local spread = ((0.05 * hold) * (if (steep and steep ~= 0 and steep ~= "") then 1.8 else 1))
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
on = ((p < 0.05) or (p > 0.93))
P.ffOn = (if ((p < 0.075) or (p > 0.955)) then 1 else 0)
P.bfOn = (if (on and on ~= 0 and on ~= "") then 1 else 0)
if (wrap and wrap ~= 0 and wrap ~= "") then impossible(P, K, pitch, p)
end end
impossible = function(P, K, pitch, p) local back = (pitch > 0)
local a = ((360 * spinCurve(p)) * pitch)
local w = (smooth(0, 0.12, p) * (1 - smooth(0.86, 0.97, p)))
local z0 = (if (back and back ~= 0 and back ~= "") then -0.27 else 0.23)
local F = {x = 0.045, y = P.bpY, z = z0}
local fx = (if (back and back ~= 0 and back ~= "") then {bpX = 0.135, bpZ = (z0 - 0.05), bpYaw = -58, bpDown = 34} else {fpX = 0.135, fpZ = (z0 - 0.02), fpYaw = -62, fpDown = 28})
P.bdNose = a
toward(P, fx, w)
if (back and back ~= 0 and back ~= "") then P.bfOn = (if ((p > 0.93) or (p < 0.04)) then 1 else 0)
else P.ffOn = (if ((p > 0.93) or (p < 0.04)) then 1 else 0)
end
local q = quat.x((-a * RAD))
local touch = ((lerp(z0, (if (back and back ~= 0 and back ~= "") then -0.08 else 0.08), smooth(0.05, 0.5, p)) * (1 - smooth(0.5, 0.95, p))) + (z0 * smooth(0.5, 0.95, p)))
local o = v3.sub({[0] = 0, (F.y - 0.075), (F.z + 0.02)}, quat.rot(q, {[0] = 0, (DECK.top + 0.045), touch}))
local c = v3.add(o, quat.rot(q, {[0] = 0, P.bdPiv, 0}))
P.bdX = lerp(P.bdX, -0.03, w)
P.bdY = lerp(P.bdY, (c[1] - P.bdPiv), w)
P.bdZ = lerp(P.bdZ, c[2], w)
if (back and back ~= 0 and back ~= "") then toward(P, {fpY = (P.fpY + 0.1), fpZ = 0.34, fpX = 0.1, hipH = 0.74}, w)
else toward(P, {bpY = (P.bpY + 0.1), bpZ = -0.4, bpX = 0.1, hipH = 0.74}, w)
end end
AIR = fig({hipH = 0.62, hipYaw = -80, hipFwd = 26, chFwd = 27, chYaw = -56, chSide = 2, fOut = 0.4, fUp = -0.1, fFwd = 0.1, fElb = 0.15, bOut = 0.4, bUp = -0.08, bFwd = 0.02, bElb = 0.15, lkDown = 26, lkYaw = -10, ffZ = 0.19, bfZ = -0.28, ffYaw = -66, bfYaw = -86, bal = 0.42})
bump = function(x) return (if ((x <= 0) or (x >= 1)) then 0 else math.sin((PI * x))) end
near = function(a, b) return (a - (math.floor(((a - b) / 360) + 0.5) * 360)) end
PATH = {kick = {[0] = {[0] = 0, 0, 0, 0.02, 0, 0}, {[0] = 0.13, 0.035, 0, 0.1, 6, -8}, {[0] = 0.27, 0.17, 0, 0.17, 26, 30}, {[0] = 0.44, 0.12, 0.05, 0.1, 16, 22}, {[0] = 0.7, 0.02, 0.03, 0.02, 0, 6}, {[0] = 1, 0, 0, 0, 0, 0}}, heel = {[0] = {[0] = 0, 0, 0, 0.02, 0, 0}, {[0] = 0.13, -0.05, 0, 0.09, 0, -10}, {[0] = 0.27, -0.2, 0.02, 0.15, -10, -26}, {[0] = 0.44, -0.12, 0.06, 0.09, -6, -14}, {[0] = 0.7, -0.02, 0.03, 0.02, 0, 0}, {[0] = 1, 0, 0, 0, 0, 0}}, away = {[0] = {[0] = 0, 0, 0, 0, 0, 0}, {[0] = 0.2, 0.05, 0.05, 0.05, 4, 6}, {[0] = 0.5, 0.05, 0.08, 0.05, 4, 10}, {[0] = 1, 0, 0, 0, 0, 0}}, scoopBack = {[0] = {[0] = 0, 0, 0, 0, 0, 14}, {[0] = 0.12, 0.1, -0.04, -0.02, 10, 24}, {[0] = 0.28, 0.19, 0, 0, 16, 26}, {[0] = 0.5, 0.09, 0.04, 0, 8, 14}, {[0] = 0.75, 0.02, 0.02, 0, 0, 5}, {[0] = 1, 0, 0, 0, 0, 0}}, scoopFront = {[0] = {[0] = 0, 0, 0, 0, 0, 14}, {[0] = 0.12, -0.1, -0.04, -0.02, -8, 20}, {[0] = 0.28, -0.17, 0, 0.02, -10, 16}, {[0] = 0.5, -0.08, 0.04, 0.01, -4, 10}, {[0] = 0.75, -0.02, 0.02, 0, 0, 5}, {[0] = 1, 0, 0, 0, 0, 0}}}
spinCurve = function(p) local x = clamp(((p - 0.02) / 0.93))
local v = (1 / ((1 - 0.1) - 0.05))
local a = 0.2
local b = 0.9
return (if (x < a) then (((v * x) * x) / (2 * a)) else (if (x < b) then (v * (x - (a / 2))) else (1 - (((v * (1 - x)) * (1 - x)) / (2 * (1 - b)))))) end
return {flying = flying, spinning = spinning, near = near, flipping = flipping}
