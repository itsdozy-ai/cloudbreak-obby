--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/seat.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local smooth = _t1.smooth
local lerp = _t1.lerp
local _t2 = require(script.Parent.Parent.anim.figure)
local boardTurn = _t2.boardTurn
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local deckTop = _t3.deckTop
local deckUnder = _t3.deckUnder
local footOnDeck = _t3.footOnDeck
local seat, twistWith, feetUnder, balancing
seat = function(P, c, yaw, nose, roll, _t4) if _t4 == nil then _t4 = {} end
local _t5 = _t4.at; if _t5 == nil then _t5 = {[0] = 0, 0, 0} end
local at = _t5
local _t6 = _t4.w; if _t6 == nil then _t6 = 0.5 end
local w = _t6
local _t7 = _t4.pull; if _t7 == nil then _t7 = 0.5 end
local pull = _t7
local q = boardTurn(yaw, nose, roll)
local piv = {[0] = 0, P.bdPiv, 0}
local r = J.m_add(v3, at, v3.sub(quat.rot(q, v3.sub(piv, c)), piv))
P.bdYaw = yaw
P.bdNose = nose
P.bdRoll = roll
P.bdX = r[0]
P.bdY = r[1]
P.bdZ = r[2]
local o = v3.sub(at, quat.rot(q, c))
local up = quat.rot(q, {[0] = 0, 1, 0})[1]
local point = function(z) return J.m_add(v3, o, quat.rot(q, {[0] = 0, (if (up >= 0) then deckTop(z) else deckUnder(z)), z})) end
local b = v3.lerp(point(P.bfZ), point(P.ffZ), w)
P.hipH = (P.hipH + (b[1] - DECK.top))
P.hipX = (P.hipX + lerp(b[0], at[0], pull))
P.hipZ = (P.hipZ + lerp(b[2], at[2], pull)) end
twistWith = function(P, yaw, hips, chest) if hips == nil then hips = 0.86 end
if chest == nil then chest = 0.42 end
P.hipYaw = (P.hipYaw + (yaw * hips))
P.chYaw = (P.chYaw + (yaw * chest)) end
feetUnder = function(K, front, back) K.post(function(C) for _, _t8 in J.each({[0] = {[0] = 0, front}, {[0] = 1, back}}) do local i, f = _t8[0], _t8[1]
if (f and f ~= 0 and f ~= "") then local l = C.foot[i]
footOnDeck(l.held.p, l.held.q, (if J.T(f.x) then f.x else 0), f.z, -(f.yaw), 0, 0, 0, -1)
l.on = 1
end
end end) end
balancing = function(P, K, axis, b) if axis == nil then axis = "x" end
if b == nil then b = (clamp((if J.T(K.S.balance) then K.S.balance else 0), -1.1, 1.1) * (if (axis == "x") then K.mx else K.mz)) end
local a = math.abs(b)
local wild = smooth(0.4, 0.95, a)
local t = K.time
local s = math.sign(b)
if (axis == "x") then P.hipX = (P.hipX + (0.085 * b))
P.chFwd = (P.chFwd - (11 * b))
P.hipFwd = (P.hipFwd - (4 * b))
else P.hipZ = (P.hipZ + (0.085 * b))
P.chSide = (P.chSide - (13 * b))
P.hipSide = (P.hipSide - (4 * b))
P.bdNose = (P.bdNose - (5 * b))
end
P.lkTilt = (P.lkTilt + (5 * b))
P.fUp = (P.fUp + ((0.14 * s) * a))
P.bUp = (P.bUp - ((0.14 * s) * a))
P.fOut = (P.fOut + (0.05 * a))
P.bOut = (P.bOut + (0.05 * a))
if (wild and wild ~= 0 and wild ~= "") then local w = 12.5
P.fUp = (P.fUp + (wild * (0.12 + (0.24 * math.sin((t * w))))))
P.fFwd = (P.fFwd + ((wild * 0.22) * math.cos((t * w))))
P.bUp = (P.bUp + (wild * (0.12 + (0.24 * math.sin(((t * w) + 2.4))))))
P.bFwd = (P.bFwd + ((wild * 0.22) * math.cos(((t * w) + 2.4))))
P.hipH = (P.hipH - (0.05 * wild))
P.chSide = (P.chSide + ((5 * wild) * math.sin((t * 9))))
P.hipZ = (P.hipZ + ((0.02 * wild) * math.sin((t * 8.1))))
end end
local REST_ON = {["both-trucks"] = {[0] = 0, 0.036, 0}, ["back-truck"] = {[0] = 0, 0.036, -(DECK.truck)}, ["front-truck"] = {[0] = 0, 0.036, DECK.truck}, middle = {[0] = 0, DECK.under, 0}, nose = {[0] = 0, deckUnder(0.325), 0.325}, tail = {[0] = 0, deckUnder(-0.325), -0.325}, blunt = {[0] = 0, 0.07, -0.262}, noseblunt = {[0] = 0, 0.07, 0.262}, ["upside-down"] = {[0] = 0, DECK.top, 0}, wheels = {[0] = 0, 0, 0}, ["back-wheels"] = {[0] = 0, 0, -(DECK.truck)}, ["front-wheels"] = {[0] = 0, 0, DECK.truck}, tailtip = {[0] = 0, deckTop(-0.405), -0.405}}
local onBoard = function(C, p) return J.m_add(v3, C.board.p, quat.rot(C.board.q, p)) end
return {REST_ON = REST_ON, seat = seat, twistWith = twistWith, feetUnder = feetUnder, onBoard = onBoard, balancing = balancing}
