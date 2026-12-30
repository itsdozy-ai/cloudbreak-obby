--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/grinds.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local _s1 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.anim.figure)
local fig = _t2.fig
local mix = _t2.mix
local toward = _t2.toward
local nudge = _t2.nudge
local _t3 = require(script.Parent.Parent.anim.seat)
local seat = _t3.seat
local twistWith = _t3.twistWith
local balancing = _t3.balancing
local feetUnder = _t3.feetUnder
local onBoard = _t3.onBoard
local REST_ON = _t3.REST_ON
local _t4 = require(script.Parent.Parent.anim.grabs)
local hold = _t4.hold
local _t5 = require(script.Parent.Parent.links)("anim/holds")
local _t6 = require(script.Parent.Parent.anim.deck)
local handTurn = _t6.handTurn
local BASE = fig({hipH = 0.7, hipFwd = 18, chFwd = 21, chYaw = -50, fOut = 0.41, fUp = -0.14, fFwd = 0.1, bOut = 0.41, bUp = -0.12, bFwd = 0.02, fElb = 0.1, bElb = 0.1, lkDown = 20, ffZ = 0.17, bfZ = -0.25})
local BACK = {bfZ = -0.325, ffZ = 0.16, hipZ = -0.02}
local NOSE = {ffZ = 0.315, bfZ = -0.2, ffYaw = -58}
local GRINDS = {["50-50-grind"] = {}, ["5-0-grind"] = J.assign({}, BACK, {hipH = 0.68, chFwd = 16, fUp = -0.02, bUp = -0.1, w = 0.12}), nosegrind = J.assign({}, NOSE, {hipH = 0.66, chFwd = 27, chSide = -5, bUp = 0.02, w = 0.88}), ["smith-grind"] = {bfZ = -0.27, ffZ = 0.215, hipH = 0.62, hipFwd = 22, chFwd = 27, chSide = -2, hipSide = 4, fUp = -0.2, bUp = 0.02, bOut = 0.44, bfKnee = 14, w = 0.18}, ["feeble-grind"] = {bfZ = -0.28, ffZ = 0.21, hipH = 0.64, chFwd = 24, fUp = -0.1, bUp = 0, bfKnee = 12, w = 0.2}, ["crooked-grind"] = J.assign({}, NOSE, {hipH = 0.61, chFwd = 31, hipFwd = 24, chSide = -6, bUp = 0.08, bOut = 0.44, fUp = -0.18, ffKnee = 14, w = 0.86}), ["overcrook-grind"] = J.assign({}, NOSE, {hipH = 0.61, chFwd = 26, hipFwd = 20, chSide = -5, bUp = 0.08, bOut = 0.44, ffKnee = 14, w = 0.86}), ["salad-grind"] = J.assign({}, BACK, {hipH = 0.66, chFwd = 15, fUp = 0.04, w = 0.12}), ["suski-grind"] = J.assign({}, BACK, {hipH = 0.65, chFwd = 20, fUp = 0, w = 0.12}), ["losi-grind"] = {ffZ = 0.24, bfZ = -0.24, hipH = 0.62, chFwd = 22, chSide = 4, fUp = 0, ffKnee = 16, w = 0.8}, ["willy-grind"] = {ffZ = 0.24, bfZ = -0.24, hipH = 0.62, chFwd = 27, chSide = 4, fUp = 0, ffKnee = 16, w = 0.8}, ["layback-grind"] = J.assign({}, BACK, {hipH = 0.4, hipFwd = -10, chFwd = -26, chYaw = -40, chSide = 22, hipZ = -0.1, fUp = 0.1, fOut = 0.4, w = 0.1}), ["one-foot-nosegrind"] = J.assign({}, NOSE, {hipH = 0.72, chFwd = 26, w = 0.92, bUp = 0.05, bfOn = 0}), boardslide = {hipH = 0.6, hipFwd = 24, chFwd = 24, fOut = 0.44, bOut = 0.44, fUp = -0.06, bUp = -0.04, ffZ = 0.2, bfZ = -0.24, w = 0.5}, noseslide = J.assign({}, NOSE, {hipH = 0.62, hipFwd = 24, chFwd = 26, bUp = 0, w = 0.74}), tailslide = J.assign({}, BACK, {ffZ = 0.17, hipH = 0.6, hipFwd = 24, chFwd = 26, fUp = -0.02, w = 0.26}), bluntslide = {bfZ = -0.325, ffZ = 0.14, hipH = 0.6, hipFwd = 28, chFwd = 30, fUp = -0.02, bUp = 0.02, w = 0.22}, ["noseblunt-slide"] = {ffZ = 0.325, bfZ = -0.14, hipH = 0.6, hipFwd = 28, chFwd = 32, fUp = -0.06, bUp = 0.06, w = 0.78}, darkslide = {hipH = 0.62, hipFwd = 22, chFwd = 24, fOut = 0.46, bOut = 0.46, fUp = 0.02, bUp = 0.04, w = 0.5}, ["primo-slide"] = {hipH = 0.68, hipFwd = 16, chFwd = 20, fOut = 0.46, bOut = 0.46, fUp = 0, bUp = 0.02, ffZ = 0.17, bfZ = -0.17, w = 0.5}, ["coco-slide"] = {hipH = 0.62, hipFwd = 18, chFwd = 22, fOut = 0.46, bOut = 0.46, fUp = 0.04, bUp = 0.02, ffZ = 0.17, bfZ = -0.17, w = 0.5}, ["casper-slide"] = {hipH = 0.72, hipFwd = 14, chFwd = 20, fOut = 0.44, bOut = 0.44, fUp = -0.02, bUp = 0}, ["crail-slide"] = J.assign({}, BACK, {ffZ = 0.2, hipH = 0.5, hipFwd = 36, chFwd = 60, fUp = 0.16, fFwd = -0.1, w = 0.35}), bertslide = {hipH = 0.34, hipFwd = 40, chFwd = 48, chSide = 0, ffZ = 0.2, bfZ = -0.24, fUp = 0.02, w = 0.45}, ["layback-slide"] = {hipX = 0.24, hipZ = -0.12, hipH = 0.52, hipFwd = 0, ffKnee = 30, bfKnee = -50, chFwd = -8, chSide = 24, fUp = 0.1, w = 0.3}}
local SAME = {hurricane = "feeble-grind", sugarcane = "smith-grind", barley = "willy-grind", bennett = "willy-grind"}
local function flatHand(C, i, p) local d = v3_sub(p, C.hips.p)
return handTurn(v3_norm(J_set3(_s1, d[0], 0, d[2])), {[0] = 0, -1, 0}, (not (i and i ~= 0 and i ~= ""))) end
local function grindPose(def) local SAME = SAME
local id = (if (J_T(def.move.pose) and (def.move.pose ~= def.id)) then def.move.pose else def.id)
local m = def.move
if J_T(GRINDS[id]) then return id
end
for _, k in J.each(J.keys(SAME)) do if J.m_startsWith(id, k) then return SAME[k]
end
end
if J.m_test(J.regex("50-50", ""), id) then return "50-50-grind"
end
if J.m_test(J.regex("boardslide|lipslide|natas", ""), id) then return "boardslide"
end
if J.m_test(J.regex("tailslide", ""), id) then return "tailslide"
end
return (if (m.contact == "nose") then "noseslide" else (if (m.contact == "tail") then "tailslide" else (if (m.contact == "middle") then "boardslide" else (if (m.contact == "front-truck") then "nosegrind" else (if (m.contact == "back-truck") then "5-0-grind" else "50-50-grind"))))) end
local function casperFeet(P, K) feetUnder(K, nil, {z = -0.3, yaw = -84})
P.ffOn = 0
K.post(function(C) local a = onBoard(C, {[0] = 0, 0.105, 0.1})
local f = C.foot[0]
f.free.p = {[0] = (a[0] + 0.03), (a[1] - 0.015), a[2]}
f.plant = 0.5 end)
P.fpYaw = -84
P.fpDown = -8 end
local function edgeFeet(P, K) P.ffOn = 0
P.bfOn = 0
P.fpYaw = (P.bdYaw - 74)
P.bpYaw = (P.bdYaw - 88)
P.bpDown = 0; P.fpDown = P.bpDown
P.bpRoll = 0; P.fpRoll = P.bpRoll
K.post(function(C) local P = P
for _, _t7 in J_next, {[0] = {[0] = 0, P.ffZ}, {[0] = 1, P.bfZ}}, -1 do local i, z = _t7[0], _t7[1]
local a = onBoard(C, {[0] = (math.sign(math.sin(((P.bdRoll * math.pi) / 180))) * 0.105), 0.085, z})
local y = (((if (i and i ~= 0 and i ~= "") then P.bpYaw else P.fpYaw) * math.pi) / 180)
local f = C.foot[i]
f.free.p = {[0] = (a[0] - (math.sin(y) * 0.05)), (a[1] + 0.094), (a[2] - (math.cos(y) * 0.05))}
end end) end
local function press(K, i, p, q) K.post(function(C) local p = p
local h = C.hand[i]
h.on = 0
h.plant = 1
h.turn = 1
h.free.p = {[0] = p[0], (p[1] + 0.035), p[2]}
h.free.q = (if (q and q ~= 0 and q ~= "") then q else flatHand(C, i, p))
h.curl = 4
h.flex = 0 end) end
local function grinding(P, K) local S = K.S
local g = S.grind
if (S.modeT < 0.25) then K.rate = 21
end
mix(BASE, BASE, 1, P)
if not J_T((if g then g.def else nil)) then return
end
local m = g.def.move
local id = grindPose(g.def)
local side = ((if J_T(g.side) then g.side else 1) * K.mx)
local t = (if g.t ~= nil then g.t else S.modeT)
if ((id == "coffin-50-50") or J.m_test(J.regex("coffin", ""), g.def.id)) then seat(P, REST_ON["both-trucks"], 0, 0, 0, {})
_t5.lie(P, K)
return
end
local _t8 = GRINDS[id]
local _t9 = _t8.w; if _t9 == nil then _t9 = 0.5 end
local w = _t9
local body = J.without(_t8, {["w"] = true})
toward(P, body, 1)
local yaw = ((if m.yaw ~= nil then m.yaw else ((if J_T(m.angle) then m.angle else 0) * (if (m.over == "near") then -1 else 1))) * side)
local over = (if (m.over == "near") then 1 else -1)
local nose = ((if J_T(m.pitch) then m.pitch else 0) + (math.sin((K.time * 2.3)) * 0.8))
local tilt = (if ((if J_T(m.tilt) then m.tilt else 0) >= 60) then m.tilt else (((if J_T(m.tilt) then m.tilt else 0) * over) * side))
local blunt = (math.abs((if J_T(m.pitch) then m.pitch else 0)) > 35)
local c = (if (m.contact == "edge") then {[0] = -0.105, 0.09, 0} else (if blunt then REST_ON[(if (m.contact == "nose") then "noseblunt" else "blunt")] else (if J_T(REST_ON[m.contact]) then REST_ON[m.contact] else REST_ON["both-trucks"])))
twistWith(P, yaw, (if (math.abs(yaw) > 60) then 0.84 else 0.55), (if (math.abs(yaw) > 60) then (if (yaw > 0) then 0.5 else 0.4) else 0.2))
if (id == "casper-slide") then seat(P, REST_ON.tailtip, yaw, nose, 180, {w = 0.2, pull = 0.2})
casperFeet(P, K)
elseif (id == "darkslide") then P.ffZ = 0.29
P.bfZ = -0.29
seat(P, c, yaw, nose, 180, {w = 0.5})
feetUnder(K, {z = 0.29, yaw = -70}, {z = -0.29, yaw = -88})
elseif ((id == "primo-slide") or (id == "coco-slide")) then seat(P, c, yaw, (if (id == "coco-slide") then 12 else 0), (if J_T(m.tilt) then m.tilt else 90), {w = 0.5, pull = 0.2})
edgeFeet(P, K)
else seat(P, c, yaw, nose, tilt, {w = w, pull = 0.55})
end
P.lkYaw = _clamp(-4, (P.chYaw - 76), (P.chYaw + 76))
if (K.ct < 0) then P.lkYaw = _clamp(-172, (P.chYaw - 76), (P.chYaw + 76))
end
nudge(P, {hipH = -0.13, chFwd = 8, fUp = 0.08, bUp = 0.08}, (_smooth(0, 0.07, t) * (1 - _smooth(0.1, 0.45, t))))
if (id == "one-foot-nosegrind") then J.assign(P, {bpX = 0.02, bpY = ((P.hipH + 0.105) - 0.42), bpZ = (P.hipZ - 0.66), bpYaw = -70, bpDown = 30})
end
if (id == "crail-slide") then hold(K, 1, "nose", 0, {open = 0.6})
end
if ((id == "layback-grind") or (id == "layback-slide")) then press(K, 1, {[0] = 0.3, (if (id == "layback-grind") then 0.02 else 0), -0.62})
end
if (id == "bertslide") then press(K, 1, {[0] = -0.46, 0, (-0.08 + ((if (yaw > 0) then 0.5 else -0.5) * 0.2))})
end
balancing(P, K, "x") end
local out = require(script.Parent.Parent.links)("anim/grinds")
out.GRINDS = GRINDS
out.grindPose = grindPose
out.grinding = grinding
out.press = press
out.casperFeet = casperFeet
out.edgeFeet = edgeFeet
return out
