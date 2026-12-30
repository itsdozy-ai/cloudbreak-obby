--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/seat.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local _k1 = {[0] = 0, 1, 0}
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.anim.figure)
local boardTurn = _t2.boardTurn
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local deckTop = _t3.deckTop
local deckUnder = _t3.deckUnder
local footOnDeck = _t3.footOnDeck
local REST_ON = {["both-trucks"] = {[0] = 0, 0.036, 0}, ["back-truck"] = {[0] = 0, 0.036, -(DECK.truck)}, ["front-truck"] = {[0] = 0, 0.036, DECK.truck}, middle = {[0] = 0, DECK.under, 0}, nose = {[0] = 0, deckUnder(0.325), 0.325}, tail = {[0] = 0, deckUnder(-0.325), -0.325}, blunt = {[0] = 0, 0.07, -0.262}, noseblunt = {[0] = 0, 0.07, 0.262}, ["upside-down"] = {[0] = 0, DECK.top, 0}, wheels = {[0] = 0, 0, 0}, ["back-wheels"] = {[0] = 0, 0, -(DECK.truck)}, ["front-wheels"] = {[0] = 0, 0, DECK.truck}, tailtip = {[0] = 0, deckTop(-0.405), -0.405}}
local function onBoard(C, p) return v3_add(C.board.p, quat_rotTo(_s1, C.board.q, p)) end
local function seat(P, c, yaw, nose, roll, _t4) if _t4 == nil then _t4 = {} end
local _t5 = _t4.at; if _t5 == nil then _t5 = {[0] = 0, 0, 0} end
local at = _t5
local _t6 = _t4.w; if _t6 == nil then _t6 = 0.5 end
local w = _t6
local _t7 = _t4.pull; if _t7 == nil then _t7 = 0.5 end
local pull = _t7
local q = boardTurn(yaw, nose, roll)
local piv = {[0] = 0, P.bdPiv, 0}
local r = v3_add(at, v3_subTo(_s1, quat_rotTo(_s2, q, v3_subTo(_s3, piv, c)), piv))
P.bdYaw = yaw
P.bdNose = nose
P.bdRoll = roll
P.bdX = r[0]
P.bdY = r[1]
P.bdZ = r[2]
local o = v3_sub(at, quat_rotTo(_s1, q, c))
local up = quat_rotTo(_s1, q, _k1)[1]
local function point(z) return v3_add(o, quat_rotTo(_s1, q, J_set3(_s2, 0, (if (up >= 0) then deckTop(z) else deckUnder(z)), z))) end
local b = v3_lerp(point(P.bfZ), point(P.ffZ), w)
P.hipH = (P.hipH + (b[1] - DECK.top))
P.hipX = (P.hipX + _lerp(b[0], at[0], pull))
P.hipZ = (P.hipZ + _lerp(b[2], at[2], pull)) end
local function twistWith(P, yaw, hips, chest) if hips == nil then hips = 0.86 end
if chest == nil then chest = 0.42 end
P.hipYaw = (P.hipYaw + (yaw * hips))
P.chYaw = (P.chYaw + (yaw * chest)) end
local function feetUnder(K, front, back) K.post(function(C) local front = front
local back = back
for _, _t8 in J_next, {[0] = {[0] = 0, front}, {[0] = 1, back}}, -1 do local i, f = _t8[0], _t8[1]
if (f and f ~= 0 and f ~= "") then local l = C.foot[i]
footOnDeck(l.held.p, l.held.q, (if J_T(f.x) then f.x else 0), f.z, -(f.yaw), 0, 0, 0, -1)
l.on = 1
end
end end) end
local function balancing(P, K, axis, b) if axis == nil then axis = "x" end
if b == nil then b = (_clamp((if J_T(K.S.balance) then K.S.balance else 0), -1.1, 1.1) * (if (axis == "x") then K.mx else K.mz)) end
local a = math.abs(b)
local wild = _smooth(0.4, 0.95, a)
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
return {REST_ON = REST_ON, seat = seat, twistWith = twistWith, feetUnder = feetUnder, onBoard = onBoard, balancing = balancing}
