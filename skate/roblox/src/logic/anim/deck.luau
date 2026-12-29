--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/deck.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local PI = _t1.PI
local _t2 = require(script.Parent.Parent.core.rig)
local ANKLE = _t2.ANKLE
local REST = _t2.REST
local B = _t2.B
local footOnDeck, handTurn, handOnEdge, RAD, DECK, deckTop, MID, BALL, HIGH, restL, restR
footOnDeck = function(p, q, x, z, yaw, lift, heel, roll, side) if lift == nil then lift = 0 end
if heel == nil then heel = 0 end
if roll == nil then roll = 0 end
if side == nil then side = 1 end
local foot
local s = math.sin((yaw * RAD))
local c = math.cos((yaw * RAD))
local a = 0.09
local b = 0.04
local f1 = HIGH((z + (c * a)), side)
local f0 = HIGH((z - (c * a)), side)
local l1 = HIGH((z - (s * b)), side)
local l0 = HIGH((z + (s * b)), side)
local m = HIGH(z, side)
local sf = ((f1 - f0) / (2 * a))
local sl = ((l1 - l0) / (2 * b))
local y = math.max(m, ((f1 + f0) / 2), ((l1 + l0) / 2))
local up = v3.norm({[0] = -(((sf * s) + (sl * c))), 1, -(((sf * c) - (sl * s)))})
foot = quat.look({[0] = s, 0, c}, up)
if (side < 0) then foot = quat.look({[0] = s, (sf * -1), c}, {[0] = up[0], -(up[1]), up[2]})
end
if (roll and roll ~= 0 and roll ~= "") then foot = quat.mul(foot, quat.z((roll * RAD)))
end
local flat = J.m_add(v3, {[0] = x, (y * side), z}, quat.rot(foot, {[0] = 0, lift, (BALL - MID)}))
if (heel and heel ~= 0 and heel ~= "") then foot = quat.mul(foot, quat.x((heel * RAD)))
end
local an = J.m_add(v3, flat, quat.rot(foot, {[0] = 0, ANKLE, -BALL}))
p[0] = an[0]
p[1] = an[1]
p[2] = an[2]
q[0] = foot[0]
q[1] = foot[1]
q[2] = foot[2]
q[3] = foot[3] end
handTurn = function(f, n, left) f = v3.norm(f)
n = v3.norm(J.m_flat(v3, n, f))
return quat.mul(quat.basis(f, n, v3.cross(f, n)), (if (left and left ~= 0 and left ~= "") then restL else restR)) end
handOnEdge = function(h, edge, at, left, _t3) if _t3 == nil then _t3 = {} end
local _t4 = _t3.open; if _t4 == nil then _t4 = 0.35 end
local open = _t4
local _t5 = _t3.inside; if _t5 == nil then _t5 = false end
local inside = _t5
local out
local y
local e
if ((edge == "nose") or (edge == "tail")) then local s = (if (edge == "nose") then 1 else -1)
out = {[0] = 0, 0, s}
y = deckTop(DECK.tip)
e = {[0] = at, y, (s * DECK.tip)}
else local s = (if (edge == "heel") then 1 else -1)
out = {[0] = s, 0, 0}
y = deckTop(at)
e = {[0] = (s * DECK.half), y, at}
end
local o = (if (inside and inside ~= 0 and inside ~= "") then -0.055 else (0.035 + (0.05 * open)))
local f = (if (inside and inside ~= 0 and inside ~= "") then 0.75 else -((0.12 + open)))
local n = (if (inside and inside ~= 0 and inside ~= "") then -0.4 else -1)
h.p = {[0] = (e[0] + (out[0] * o)), (e[1] + (if (inside and inside ~= 0 and inside ~= "") then 0.045 else (0.075 - (0.05 * open)))), (e[2] + (out[2] * o))}
h.q = handTurn({[0] = (out[0] * f), (if (inside and inside ~= 0 and inside ~= "") then -0.6 else (-1 + (0.6 * open))), (out[2] * f)}, {[0] = (out[0] * n), (if (inside and inside ~= 0 and inside ~= "") then -1 else (-0.5 * open)), (out[2] * n)}, left) end
RAD = (PI / 180)
DECK = {top = 0.105, under = 0.093, half = 0.105, kick = 0.255, tip = 0.405, slope = math.tan((20 * RAD)), truck = 0.18, wheel = 0.027, axle = 0.027, hanger = 0.045}
deckTop = function(z) return (DECK.top + (math.max(0, (math.abs(z) - DECK.kick)) * DECK.slope)) end
local deckUnder = function(z) return (DECK.under + (math.max(0, (math.abs(z) - DECK.kick)) * DECK.slope)) end
MID = 0.055
BALL = 0.115
HIGH = function(z, side) return (if (side > 0) then deckTop(z) else -(deckUnder(z))) end
local FINGERS = v3.norm(v3.sub(REST[B.fingersL], REST[B.handL]))
local PALM = v3.norm(J.m_flat(v3, {[0] = -0.79, -0.61, 0}, FINGERS))
restL = quat.inv(quat.basis(FINGERS, PALM, v3.cross(FINGERS, PALM)))
local mx = function(v) return {[0] = -(v[0]), v[1], v[2]} end
restR = quat.inv(quat.basis(mx(FINGERS), mx(PALM), v3.cross(mx(FINGERS), mx(PALM))))
return {RAD = RAD, DECK = DECK, deckTop = deckTop, deckUnder = deckUnder, footOnDeck = footOnDeck, handTurn = handTurn, handOnEdge = handOnEdge}
