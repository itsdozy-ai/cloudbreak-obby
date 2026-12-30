--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/grabs.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_nn(a, b) if a ~= nil then return a end return b end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local _k1 = {[0] = 0, 1}
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.anim.figure)
local toward = _t2.toward
local _t3 = require(script.Parent.Parent.anim.deck)
local handOnEdge = _t3.handOnEdge
local FRONT_UP = {fOut = 0.39, fUp = 0.17, fFwd = 0.04, fElb = 0.2}
local BACK_UP = {bOut = 0.39, bUp = 0.2, bFwd = -0.04, bElb = 0.2}
local TUCK = {hipH = 0.485, hipFwd = 36, chFwd = 46, bdY = 0.05, lkDown = 28, ffHeel = 0, bfHeel = 0, ffZ = 0.18, bfZ = -0.245, ffKnee = 14, bfKnee = 14}
local function back(more) return J.assign({}, TUCK, FRONT_UP, more) end
local function front(more) return J.assign({}, TUCK, BACK_UP, more) end
local ARCH = {hipH = 0.62, hipFwd = -18, chFwd = -8, hipX = -0.03, bdX = 0.32, bdY = 0.27, bdRoll = 68, bal = 0.25, ffKnee = 6, bfKnee = 6, lkDown = 12}
local GRABS = {["indy-grab"] = back({chYaw = -62, chSide = 8}), ["mute-grab"] = front({chYaw = -84, chSide = -8, ffKnee = 4}), melon = front({chYaw = -42, chSide = -10, hipZ = -0.05, bdZ = 0.05, bdNose = 4, bfKnee = 18}), ["method-air"] = J.assign({}, ARCH, BACK_UP, {bUp = 0.36, chYaw = -46, hipYaw = -70, chSide = -14, lkYaw = 6}), stalefish = back({chYaw = -92, chSide = 12, hipH = 0.47, bdNose = 5, bdX = -0.03, hipX = 0.03, bfKnee = -6, bElb = 0.3}), tailgrab = back({chYaw = -76, chSide = 20, hipZ = -0.13, hipSide = 8, bdNose = -13, bdZ = 0.06, hipH = 0.5, fUp = 0.26}), nosegrab = front({chYaw = -62, chSide = -18, hipZ = 0.12, hipSide = -8, bdNose = 16, bdZ = -0.05, hipH = 0.5}), ["lien-air"] = front({chYaw = -60, chSide = -14, chFwd = 60, hipFwd = 44, bdRoll = -16, bdNose = 10, bdYaw = 8, hipX = 0.04}), ["roast-beef"] = back({chYaw = -70, chFwd = 62, hipFwd = 46, hipH = 0.5, ffKnee = 30, bfKnee = 26, bdNose = 8, bdZ = 0.03}), ["crail-grab"] = back({chYaw = -34, chSide = -14, chFwd = 56, hipZ = 0.09, bdNose = 18, bdZ = -0.04, fOut = 0.36, fUp = 0.26, fFwd = -0.18}), ["japan-air"] = J.assign({}, ARCH, BACK_UP, {bUp = 0.34, chYaw = -80, hipYaw = -84, chSide = -16, chFwd = 6, hipH = 0.56, bdRoll = 54, bdX = 0.24, bdNose = 6, ffKnee = -8, bfKnee = -8}), ["slob-air"] = front({chYaw = -84, chSide = -8, bdNose = -8, bdZ = 0.1, hipZ = -0.08, hipH = 0.53}), ["backside-air"] = front({chYaw = -40, chSide = -9, bdNose = 6}), ["frontside-air"] = back({chYaw = -52, chSide = 8, bdNose = 5}), airwalk = J.assign({}, {hipH = 0.76, hipFwd = 12, chFwd = 26, chYaw = -40, chSide = -8, hipYaw = -55, hipZ = -0.02}, BACK_UP, {ffOn = 0, bfOn = 0, bdZ = 0.1, bdY = 0.28, bdX = -0.1, bdNose = 28, bdRoll = -12, fpX = 0.16, fpY = 0.3, fpZ = 0.62, fpYaw = -22, fpDown = -4, bpX = 0.12, bpY = 0.34, bpZ = -0.62, bpYaw = -40, bpDown = 46, lkDown = 24}), benihana = back({chYaw = -80, chSide = 22, hipH = 0.56, hipZ = -0.06, bdNose = 10, bdY = 0.12, bdZ = 0.06, bfOn = 0, bpX = 0.1, bpY = -0.02, bpZ = -0.44, bpYaw = -60, bpDown = 40, fUp = 0.28}), madonna = front({chYaw = -52, chSide = -10, hipH = 0.58, bdY = 0.14, bdNose = 14, hipZ = -0.04, ffOn = 0, fpX = 0.26, fpY = -0.06, fpZ = 0.24, fpYaw = -50, fpDown = 42}), ["judo-air"] = front({chYaw = -48, chSide = -4, hipH = 0.56, bdY = 0.1, bdNose = 10, bdRoll = -10, hipZ = -0.05, ffOn = 0, fpX = -0.32, fpY = 0.4, fpZ = 0.62, fpYaw = -40, fpDown = -8, bUp = 0.26}), ["christ-air"] = {hipH = 0.86, hipFwd = -4, chFwd = -2, chSide = 0, chYaw = -72, hipYaw = -76, bal = 0.3, ffOn = 0, bfOn = 0, fpX = 0.02, fpY = 0.08, fpZ = 0.09, fpYaw = -80, fpDown = 42, bpX = 0.02, bpY = 0.08, bpZ = -0.08, bpYaw = -84, bpDown = 42, bdX = 0.08, bdY = 1.36, bdZ = 0.86, bdYaw = 0, bdNose = 6, bdRoll = 78, bOut = 0.53, bUp = 0.08, bFwd = 0, bElb = 0.2, lkDown = 14, ffKnee = 0, bfKnee = 0}, crossbone = front({chYaw = -54, chSide = -16, hipZ = -0.14, hipX = 0.03, hipH = 0.55, bdZ = 0.1, bdYaw = 26, bdNose = -10, bdRoll = -18, bdX = -0.08, ffKnee = 22, bfKnee = -8}), ["seatbelt-grab"] = front({chYaw = -104, chSide = 8, chFwd = 54, hipZ = -0.02, bdNose = -5}), ["rocket-air"] = {hipH = 0.6, hipFwd = 34, hipZ = -0.17, chYaw = -30, hipYaw = -46, chFwd = 40, bal = 0.35, bdNose = 52, bdZ = -0.02, bdY = 0.1, ffZ = -0.175, bfZ = -0.335, ffYaw = -40, bfYaw = -58, ffKnee = 16, bfKnee = 8, lkDown = 20}, ["tuck-knee"] = back({hipH = 0.58, hipFwd = 0, chFwd = 12, chYaw = -72, chSide = 16, bdRoll = 34, bdX = 0.14, bdY = 0.14, bfKnee = -34, ffKnee = 12, bfHeel = 24, fUp = 0.34}), ["del-mar-indy"] = J.assign({}, ARCH, FRONT_UP, {chYaw = -76, hipYaw = -86, chSide = 16, chFwd = 4, fUp = 0.34, bdNose = -4}), stiffy = back({hipH = 0.66, hipFwd = 42, chFwd = 74, hipX = 0.16, bdX = -0.38, bdY = 0.1, bdRoll = -26, ffKnee = 0, bfKnee = 0, fUp = 0.1, fOut = 0.48, bal = 0.2}), ["indy-nosebone"] = back({hipH = 0.57, hipZ = -0.16, bdNose = -20, bdZ = 0.14, chYaw = -58, chSide = 10, ffKnee = 0, bfKnee = 18, fUp = 0.1, fFwd = 0.1}), cannonball = J.assign({}, TUCK, {hipH = 0.43, chFwd = 66, hipFwd = 46, chYaw = -78, chSide = 0, lkDown = 34, ffKnee = 20, bfKnee = 20, ffZ = 0.15, bfZ = -0.2}), ["body-jar"] = front({chYaw = -60, chSide = -16, hipZ = 0.04, bdNose = 20, hipH = 0.52}), mctwist = front({hipH = 0.44, chYaw = -84, chFwd = 58, chSide = -10, hipFwd = 42, bOut = 0.16, bUp = -0.12, bFwd = 0.3, bElb = 0}), ["indy-540"] = back({hipH = 0.45, chFwd = 52, chYaw = -66, fOut = 0.18, fUp = -0.06, fFwd = 0.3, fElb = 0}), ["stalefish-540"] = back({hipH = 0.45, chYaw = -92, chSide = 12, bdX = -0.03, bfKnee = -6, bElb = 0.3, fOut = 0.18, fUp = -0.06, fFwd = 0.3, fElb = 0}), ["varial-540"] = J.assign({}, TUCK, {hipH = 0.6, chFwd = 46, chYaw = -70, chSide = -8, ffOn = 0, bfOn = 0, fpX = 0.1, fpY = 0.42, fpZ = 0.17, fpYaw = -66, fpDown = 14, bpX = 0.1, bpY = 0.42, bpZ = -0.2, bpYaw = -84, bpDown = 14, bdY = 0.06, bdX = -0.1}, BACK_UP, {bUp = 0.05}), ["tailgrab-one-foot-540"] = back({chYaw = -76, chSide = 20, hipZ = -0.1, hipH = 0.5, bdNose = -6, bdY = 0.1, ffOn = 0, fpX = -0.1, fpY = 0.2, fpZ = 0.55, fpYaw = -40, fpDown = 14, fUp = 0.05, fFwd = 0.2}), ["varial-air"] = J.assign({}, TUCK, {hipH = 0.62, chFwd = 48, chYaw = -84, chSide = 10, ffOn = 0, bfOn = 0, fpX = 0.02, fpY = 0.44, fpZ = 0.18, fpYaw = -66, fpDown = 10, bpX = 0.02, bpY = 0.44, bpZ = -0.18, bpYaw = -84, bpDown = 10, bdY = 0.06, bdX = 0.06}, FRONT_UP), ["fingerflip-air"] = J.assign({}, TUCK, {hipH = 0.66, chFwd = 44, chYaw = -46, chSide = -14, ffOn = 0, bfOn = 0, fpX = 0.1, fpY = 0.46, fpZ = 0.14, fpYaw = -60, fpDown = 10, bpX = 0.08, bpY = 0.46, bpZ = -0.24, bpYaw = -84, bpDown = 10, bdY = 0.06}, BACK_UP), ["saran-wrap"] = front({hipH = 0.6, chYaw = -56, chFwd = 40, bdNose = 34, hipZ = -0.1, bdY = 0.1})}
local SAME = {["frontside-540"] = "indy-540", ["rodeo-flip"] = "indy-540", [720] = "mctwist", [900] = "mctwist", [1080] = "mctwist", [1260] = "mctwist", ["kickflip-mctwist"] = "mctwist", ["360-varial-mctwist"] = "varial-540", ["varial-720"] = "varial-540", ["360-varial"] = "varial-air", ["sal-flip"] = "fingerflip-air", ["kickflip-indy"] = "indy-grab", ["heelflip-indy"] = "indy-grab", ["dozy-dream"] = "indy-540", sleepwalker = "stalefish-540", ["heelflip-varial-lien"] = "lien-air", ["ollie-airwalk"] = "airwalk"}
local function byEdge(mv) return (if (mv.edge == "nose") then "nosegrab" else (if (mv.edge == "tail") then "tailgrab" else (if (mv.edge == "heel") then (if (mv.hand == "back") then "stalefish" else "melon") else (if (mv.hand == "back") then "indy-grab" else "mute-grab")))) end
local function grabPose(def) local id = (if J_T(def.move.pose) then def.move.pose else def.id)
return (if J_T(GRABS[id]) then id else (function() local _t4 = (if J_T(SAME[id]) then SAME[id] else SAME[def.id]); return if J_T(_t4) then _t4 else (if J_T(GRABS[def.id]) then def.id else byEdge(def.move)) end)()) end
local function hold(K, hand, edge, where, opt) K.post(function(C) local h = C.hand[hand]
h.on = 1
h.curl = 70
local end_ = ((edge == "nose") or (edge == "tail"))
handOnEdge(h.held, edge, (if end_ then 0 else _clamp((where * 0.3), -0.33, 0.33)), (not (hand and hand ~= 0 and hand ~= "")), opt) end) end
local function wrap(P, K, u) local k = _clamp(((u - 0.22) / 0.5))
local a = ((k * math.pi) * 2)
if ((k > 0) and (k < 1)) then P.ffOn = 0
end
P.fpX = (0.05 - (0.3 * math.sin(a)))
P.fpZ = ((0.22 + ((0.3 * (1 - math.cos(a))) / 2)) + 0.06)
P.fpY = (0.3 + ((0.34 * (1 - math.cos(a))) / 2))
P.fpYaw = (-60 + (30 * math.sin((a / 2))))
P.fpDown = 10
if ((k < 0.35) or (k > 0.75)) then hold(K, 0, "nose", 0)
else hold(K, 1, "nose", 0)
end end
local function grabbing(P, K, tr) local def = tr.def
local mv = def.move
local S = K.S
local name = grabPose(def)
local pose = GRABS[name]
local T = (J_nn((if S.air then S.air.t else nil), 0) + J_nn((if S.air then S.air.left else nil), 0.4))
local u = (if ((tr.p ~= nil) and (tr.hold == nil)) then tr.p else _clamp((J_nn((if S.air then S.air.t else nil), 0) / math.max(0.3, T))))
local w = (((0.74 + (0.26 * _smooth(0.04, 0.55, tr.t))) - (0.16 * _smooth(0.62, 0.86, u))) + (0.02 * math.sin((tr.t * 5))))
local look = P.lkYaw
local down = P.lkDown
toward(P, pose, w)
if (math.abs(K.spin) > 1) then P.lkYaw = _lerp(P.lkYaw, look, 0.9)
P.lkDown = _lerp(P.lkDown, down, 0.5)
else P.lkYaw = (if pose.lkYaw ~= nil then pose.lkYaw else _clamp(K.look, (P.chYaw - 74), (P.chYaw + 74)))
end
local both = (mv.hand == "both")
local inside = (mv.through == "between-legs")
if (name == "saran-wrap") then wrap(P, K, u)
return
end
if (J_T(mv.hands) or (name == "cannonball")) then hold(K, 0, "nose", 0)
hold(K, 1, "tail", 0)
elseif both then K.post(function(C) for _, i in J_next, _k1, -1 do local h = C.hand[i]
h.on = 1
h.curl = 70
handOnEdge(h.held, (if (i and i ~= 0 and i ~= "") then "toe" else "heel"), 0.33, (not (i and i ~= 0 and i ~= "")), {open = 0.6})
end end)
else hold(K, (if (if J_T(mv.hand) then (mv.hand == "back") else (name == "indy-540")) then 1 else 0), (if J_T(mv.edge) then mv.edge else "toe"), (if J_T(mv.where) then mv.where else 0), {inside = inside, open = (if (P.bdRoll > 40) then 0.75 else 0.35)})
end
local rel = (((if J_T(mv.shuv) then mv.shuv else 0) - (if J_T(mv.body) then mv.body else 0)) * K.signY)
if (J_T(mv.boardOff) and (((rel ~= 0) or J_T(mv.phases)) or J_T(mv.roll))) then local k = _smooth(0.24, 0.62, u)
P.bdYaw = (P.bdYaw + (function() K.spun = (-rel * k); return K.spun end)())
if J_T(mv.phases) then local a = _smooth(0, 0.5, k)
local b = _smooth(0.5, 1, k)
P.bdRoll = (P.bdRoll - ((360 * mv.roll) * a))
P.bdNose = (P.bdNose + ((360 * mv.pitch) * b))
K.spun = ((360 * mv.pitch) * b)
elseif J_T(mv.roll) then P.bdRoll = (P.bdRoll - ((360 * mv.roll) * k))
end
if (k > 0.02) then K.post(function(C) C.hand[(if (mv.hand == "back") then 1 else 0)].on = 0 end)
end
end
if (J_T(mv.boardOff) or J.m_test(J.regex("one-foot|beni|madonna|judo", ""), name)) then local give = _smooth(0.62, 0.8, u)
if (give > 0) then P.ffOn = (if (u > 0.78) then 1 else P.ffOn)
P.bfOn = (if (u > 0.78) then 1 else P.bfOn)
P.hipH = _lerp(P.hipH, 0.56, give)
P.chFwd = _lerp(P.chFwd, math.max(P.chFwd, 22), give)
P.bdX = (P.bdX * (1 - give))
P.bdZ = (P.bdZ * (1 - give))
P.bdY = _lerp(P.bdY, 0.05, give)
if not J_T(mv.roll) then P.bdRoll = (P.bdRoll * (1 - give))
end
P.bdNose = (P.bdNose * (1 - give))
end
end end
return {GRABS = GRABS, grabPose = grabPose, hold = hold, grabbing = grabbing}
