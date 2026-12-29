--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/footplants.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local clamp = _t1.clamp
local smooth = _t1.smooth
local lerp = _t1.lerp
local _t2 = require(script.Parent.Parent.anim.figure)
local toward = _t2.toward
local _t3 = require(script.Parent.Parent.anim.grabs)
local hold = _t3.hold
local _t4 = require(script.Parent.Parent.anim.air)
local flipping = _t4.flipping
local plantKind, stepOff, flyOff
plantKind = function(def) local id = def.id
if J.m_test(J.regex("no-comply", ""), id) then return {off = 0}
end
if J.m_test(J.regex("bean", ""), id) then return {off = 0, hand = 0, edge = "nose", where = 0}
end
if J.m_test(J.regex("fast", ""), id) then return {off = 1, hand = 1, edge = "toe", where = 0.1}
end
return {off = 0, hand = 1, edge = "toe", where = 0} end
stepOff = function(P, K, k) local _t5 = plantKind(K.def)
local off = _t5.off
local hand = _t5.hand
local edge = _t5.edge
local where = _t5.where
local go = smooth(0, 0.7, k)
local front = (off == 0)
toward(P, {hipH = (if (hand == nil) then 0.64 else 0.52), hipFwd = (if (hand == nil) then 22 else 36), chFwd = (if (hand == nil) then 26 else 52), hipX = -0.05, hipZ = (if (front and front ~= 0 and front ~= "") then 0.08 else -0.08), fUp = -0.1, bUp = -0.1, fOut = 0.38, bOut = 0.36, bfZ = (if (front and front ~= 0 and front ~= "") then -0.335 else -0.22), chYaw = -58}, go)
if (front and front ~= 0 and front ~= "") then P.ffOn = 0
J.assign(P, J.all({fpX = lerp(0.05, -0.2, go), fpY = (lerp(0.197, 0.09, smooth(0.3, 0.9, k)) + (0.08 * math.sin((math.pi * math.min(1, (k / 0.8)))))), fpZ = lerp(0.15, 0.34, go), fpYaw = lerp(-64, -46, go), fpDown = 0}, {"fpX", "fpY", "fpZ", "fpYaw"}))
else P.bfOn = 0
J.assign(P, J.all({bpX = lerp(0.05, -0.18, go), bpY = (lerp(0.197, 0.09, smooth(0.3, 0.9, k)) + (0.08 * math.sin((math.pi * math.min(1, (k / 0.8)))))), bpZ = lerp(-0.25, -0.26, go), bpYaw = -78, bpDown = 0}, {"bpX", "bpY", "bpZ"}))
end
if ((hand ~= nil) and (k > 0.25)) then hold(K, hand, edge, where)
end
if (hand == nil) then P.bdNose = (16 * smooth(0.6, 1, k))
end
K.pin(off, (k > 0.8), 0) end
flyOff = function(P, K, mv, u) local _t6 = plantKind(K.def)
local off = _t6.off
local hand = _t6.hand
local edge = _t6.edge
local where = _t6.where
local front = (off == 0)
local turns = J.either((if J.T(mv.roll) then mv.roll else mv.pitch), ((if J.T(mv.shuv) then mv.shuv else 0) ~= (if J.T(mv.body) then mv.body else 0)))
local back = (u > 0.56)
local leg = (smooth(0.02, 0.3, u) * (1 - smooth(0.42, 0.64, u)))
P.bdNose = ((if (hand == nil) then 34 else 14) * math.sin((math.pi * clamp((u / 0.62)))))
P.bdY = (P.bdY + (0.1 * math.sin((math.pi * clamp((u / 0.8))))))
P.hipH = math.max(P.hipH, 0.6)
P.ffRoll = 0
if (turns and turns ~= 0 and turns ~= "") then local p = clamp((u / 0.66))
if (p < 1) then flipping(P, K, J.assign({}, mv, {foot = "back"}), p)
end
elseif (front and front ~= 0 and front ~= "") then P.ffOn = (if (back and back ~= 0 and back ~= "") then 1 else 0)
P.bfOn = 1
P.bfZ = -0.3
else P.bfOn = (if (back and back ~= 0 and back ~= "") then 1 else 0)
P.ffOn = 1
end
if (u < 0.66) then local down = (1 - smooth(0, 0.34, u))
if (front and front ~= 0 and front ~= "") then P.ffOn = (if ((back and back ~= 0 and back ~= "") and not (turns and turns ~= 0 and turns ~= "")) then 1 else 0)
J.assign(P, J.all({fpX = lerp(0.05, -0.24, math.max(leg, down)), fpY = (lerp(0.3, -0.06, (down * 0.9)) + (0.1 * leg)), fpZ = lerp(0.2, 0.36, math.max(leg, down)), fpYaw = -52, fpDown = ((30 * down) + 8)}, {"fpX", "fpY", "fpZ"}))
else P.bfOn = (if ((back and back ~= 0 and back ~= "") and not (turns and turns ~= 0 and turns ~= "")) then 1 else 0)
J.assign(P, J.all({bpX = lerp(0.05, -0.22, math.max(leg, down)), bpY = (lerp(0.3, -0.06, (down * 0.9)) + (0.08 * leg)), bpZ = lerp(-0.24, -0.34, math.max(leg, down)), bpYaw = -76, bpDown = ((30 * down) + 8)}, {"bpX", "bpY", "bpZ"}))
end
end
if (hand ~= nil) then toward(P, {chFwd = 42, hipFwd = 32, chYaw = -62}, (0.8 * (1 - smooth(0.6, 0.75, u))))
if (u < 0.62) then hold(K, hand, edge, where)
end
end end
return {plantKind = plantKind, stepOff = stepOff, flyOff = flyOff}
