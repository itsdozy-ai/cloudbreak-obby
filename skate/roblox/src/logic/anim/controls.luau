--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/controls.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local REST = _t2.REST
local B = _t2.B
local function spot(p) return {p = J_copy(p), q = {[0] = 0, 0, 0, 1}} end
local function limb(p) return {free = spot(p), held = spot({[0] = 0, 0.2, 0}), on = 0, w = 0, grip = 0} end
local function set(q, a, b, c, d) q[0] = a
q[1] = b
q[2] = c
q[3] = d end
local function newControls() return {hips = spot(REST[0]), chest = {[0] = 0, 0, 0, 1}, head = {[0] = 0, 0, 0, 1}, board = spot({[0] = 0, 0, 0}), whole = spot({[0] = 0, 0, 0}), foot = J.m_map({[0] = B.footL, B.footR, n = 2}, function(i) return J.assign({}, limb(REST[i]), {knee = 0, toe = 0, hang = 0, way = {}}) end), hand = J.m_map({[0] = B.handL, B.handR, n = 2}, function(i) return J.assign({}, limb(REST[i]), {elbow = 0, twist = 30, flex = 0, curl = 25, turn = 0, plant = 0, way = {keep = true}}) end)} end
local function flip(s, x, z) if J_T(s.p) then s.p[0] = (s.p[0] * x)
s.p[2] = (s.p[2] * z)
end
local q = (if J_T(s.q) then s.q else s)
local a, b, c, w = q[0], q[1], q[2], q[3]
if ((x < 0) and (z < 0)) then set(q, c, w, -a, -b)
elseif (x < 0) then set(q, a, -b, -c, w)
elseif (z < 0) then set(q, -c, w, -a, b)
end end
local function mirror(C, x, z) if ((x > 0) and (z > 0)) then return C
end
flip(C.hips, x, z)
flip(C.chest, x, z)
flip(C.head, x, z)
local q = C.board.q
C.board.p[0] = (C.board.p[0] * x)
C.board.p[2] = (C.board.p[2] * z)
set(q, (q[0] * z), ((q[1] * x) * z), (q[2] * x), q[3])
local w = C.whole.q
C.whole.p[0] = (C.whole.p[0] * x)
C.whole.p[2] = (C.whole.p[2] * z)
set(w, (w[0] * z), ((w[1] * x) * z), (w[2] * x), w[3])
for _, s in J_next, {[0] = C.foot, C.hand, n = 2}, -1 do for _, l in J_each(s) do flip(l.free, x, z)
flip(l.held, x, z)
end
if ((x * z) < 0) then J.m_reverse(s)
local w = s[0].way
s[0].way = s[1].way
s[1].way = w
end
end
return C end
return {newControls = newControls, mirror = mirror}
