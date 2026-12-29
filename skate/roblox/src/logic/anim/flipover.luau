--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/flipover.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local smooth = _t1.smooth
local clamp = _t1.clamp
local _t2 = require(script.Parent.Parent.anim.deck)
local RAD = _t2.RAD
local _t3 = require(script.Parent.Parent.anim.figure)
local over = _t3.over
local tipOver
tipOver = function(P, K, mv, p) local at
local S = K.S
local M = K.M
local k = clamp(p)
if ((not J.T(mv.invert) or (k <= 0)) or (k >= 1)) then M.tip = nil
return
end
if not J.T(M.tip) then local n = quat.rot(S.rot, {[0] = 0, 1, 0})
local h = {[0] = n[0], 0, n[2]}
local l = v3.len(h)
local z = quat.rot(S.rot, {[0] = 0, 0, 1})
M.tip = {out = (if (l > 0.35) then v3.mul(h, (1 / l)) else v3.norm({[0] = z[0], 0, z[2]})), flip = quat.rot(S.rot, {[0] = K.mx, 0, 0})}
end
local now = quat.rot(S.rot, {[0] = 0, 1, 0})
local q
if (mv.flipAxis == "backward") then q = quat.axis(M.tip.flip, ((((-2 * math.pi) * smooth(0, 1, k)) * K.mx) * K.mz))
else local o = M.tip.out
local line = v3.norm(v3.cross({[0] = 0, 1, 0}, o))
local up = math.atan2(now[1], v3.dot(now, o))
local bell = (smooth(0.02, 0.46, k) * (1 - smooth(0.54, 0.98, k)))
q = quat.axis(line, ((up + (58 * RAD)) * bell))
end
q = quat.mul(quat.inv(S.rot), quat.mul(q, S.rot))
if (K.mx < 0) then q = {[0] = q[0], -(q[1]), -(q[2]), q[3]}
end
if (K.mz < 0) then q = {[0] = -(q[0]), -(q[1]), q[2], q[3]}
end
at = {[0] = 0, 0.55, 0}
K.post(function(C) return over(C, q, at) end) end
return {tipOver = tipOver}
