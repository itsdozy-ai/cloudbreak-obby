--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/blend.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local fade
fade = function(o, v, w, dt, max) local e = math.exp((-w * dt))
for i = 0, 2 do local j = (v[i] + (w * o[i]))
o[i] = ((o[i] + (j * dt)) * e)
v[i] = ((v[i] - ((j * w) * dt)) * e)
end
local l = J.hypot(o[0], o[1], o[2])
if (l > max) then for i = 0, 2 do o[i] = (o[i] * (max / l))
end
end end
local add = v3.add
local sub = v3.sub
local mul = v3.mul
local len = v3.len
local rot = quat.rot
local qm = quat.mul
local PUSH = 95
local SPIN = 260
local gentle = function(most, o) return math.sqrt((most / math.max(0.0001, len(o)))) end
local Place = {}
Place.new = function(...) local self = {}
self.step = function(...) return Place.step(self, ...) end
self.move = function(...) return Place.move(self, ...) end
self.from = function(...) return Place.from(self, ...) end
Place.make(self, ...)
return self end
Place.make = function(self) self.raw = nil
self.v = {[0] = 0, 0, 0}
self.o = {[0] = 0, 0, 0}
self.ov = {[0] = 0, 0, 0}
self.fresh = false
self.w = 99 end
Place.step = function(self, p, dt, cut, limit, w, kick) if not J.T(self.raw) then self.raw = J.m_slice(p)
return p
end
if (kick and kick ~= 0 and kick ~= "") then self.ov = add(self.ov, add(kick.v, v3.cross(kick.w, add(p, self.o))))
end
local guess = add(self.raw, mul(self.v, dt))
local gap = sub(guess, p)
if ((cut and cut ~= 0 and cut ~= "") or (not J.T(self.fresh) and (len(gap) > limit))) then fade(self.o, self.ov, math.min(w, self.w), dt, 3)
self.o = add(self.o, gap)
self.w = gentle(PUSH, self.o)
self.ov = add(self.ov, self.v)
self.v = {[0] = 0, 0, 0}
self.fresh = true
self.raw = J.m_slice(p)
return add(p, self.o)
else local v = mul(sub(p, self.raw), (1 / dt))
local l = len(v)
if (l > 9) then v = mul(v, (9 / l))
end
if J.T(self.fresh) then self.ov = sub(self.ov, v)
self.fresh = false
end
self.v = v
end
self.raw = J.m_slice(p)
fade(self.o, self.ov, math.min(w, self.w), dt, 3)
return (if (len(self.o) < 0.000001) then p else add(p, self.o)) end
Place.move = function(self, r, m) if not J.T(self.raw) then return
end
self.raw = add(rot(r, self.raw), m)
self.v = rot(r, self.v)
self.o = rot(r, self.o)
self.ov = rot(r, self.ov) end
Place.from = function(self, p, v) if v == nil then v = {[0] = 0, 0, 0} end
if J.T(self.raw) then self.o = sub(p, self.raw)
self.ov = J.m_slice(v)
end end
local Turn = {}
Turn.new = function(...) local self = {}
self.step = function(...) return Turn.step(self, ...) end
self.move = function(...) return Turn.move(self, ...) end
self.from = function(...) return Turn.from(self, ...) end
Turn.make(self, ...)
return self end
Turn.make = function(self) self.raw = nil
self.v = {[0] = 0, 0, 0}
self.o = {[0] = 0, 0, 0}
self.ov = {[0] = 0, 0, 0}
self.fresh = false
self.w = 99 end
Turn.step = function(self, q, dt, cut, limit, w, kick) if not J.T(self.raw) then self.raw = J.m_slice(q)
return q
end
if (kick and kick ~= 0 and kick ~= "") then self.ov = add(self.ov, kick.w)
end
local guess = qm(quat.fromVec(mul(self.v, dt)), self.raw)
local gap = quat.toVec(qm(guess, quat.inv(q)))
if ((cut and cut ~= 0 and cut ~= "") or (not J.T(self.fresh) and (len(gap) > limit))) then fade(self.o, self.ov, math.min(w, self.w), dt, 3.1)
self.o = quat.toVec(qm(qm(quat.fromVec(self.o), guess), quat.inv(q)))
self.w = gentle(SPIN, self.o)
self.ov = add(self.ov, self.v)
self.v = {[0] = 0, 0, 0}
self.fresh = true
self.raw = J.m_slice(q)
return quat.norm(qm(quat.fromVec(self.o), q))
else local v = mul(quat.toVec(qm(q, quat.inv(self.raw))), (1 / dt))
local l = len(v)
if (l > 40) then v = mul(v, (40 / l))
end
if J.T(self.fresh) then self.ov = sub(self.ov, v)
self.fresh = false
end
self.v = v
end
self.raw = J.m_slice(q)
fade(self.o, self.ov, math.min(w, self.w), dt, 3.1)
return (if (len(self.o) < 0.00001) then q else quat.norm(qm(quat.fromVec(self.o), q))) end
Turn.move = function(self, r) if not J.T(self.raw) then return
end
self.raw = qm(r, self.raw)
self.v = rot(r, self.v)
self.o = rot(r, self.o)
self.ov = rot(r, self.ov) end
Turn.from = function(self, q) if J.T(self.raw) then self.o = quat.toVec(qm(q, quat.inv(self.raw)))
self.ov = {[0] = 0, 0, 0}
end end
local ease = function(x) return (if (x <= 0) then 0 else (if (x >= 1) then 1 else ((x * x) * (3 - (2 * x))))) end
local limb = function() return {fp = Place.new(), bp = Place.new(), fq = Turn.new(), hp = Place.new(), hq = Turn.new(), w = 0, on = false, at = nil, aq = nil, av = nil, cq = nil, nums = nil, go = nil} end
local Blend = {}
Blend.new = function(...) local self = {}
self.reset = function(...) return Blend.reset(self, ...) end
self.step = function(...) return Blend.step(self, ...) end
self.letGo = function(...) return Blend.letGo(self, ...) end
Blend.make(self, ...)
return self end
Blend.make = function(self) self.reset() end
Blend.reset = function(self) self.whole = Place.new()
self.wholeQ = Turn.new()
self.hips = Place.new()
self.hipsQ = Turn.new()
self.chest = Turn.new()
self.head = Turn.new()
self.board = Place.new()
self.boardQ = Turn.new()
self.foot = {[0] = limb(), (limb())}
self.hand = {[0] = limb(), (limb())}
self.first = true end
Blend.step = function(self, C, dt, _t2) local _t3 = _t2.cut; if _t3 == nil then _t3 = false end
local cut = _t3
local _t4 = _t2.rate; if _t4 == nil then _t4 = 16 end
local rate = _t4
local _t5 = _t2.jump; if _t5 == nil then _t5 = nil end
local jump = _t5
local _t6 = _t2.kick; if _t6 == nil then _t6 = nil end
local kick = _t6
local q, p
local a = (0.045 + ((150 * dt) * dt))
local b = (0.22 + ((500 * dt) * dt))
local w = rate
if (jump and jump ~= 0 and jump ~= "") then cut = true
local r = jump.r
local m = jump.m
self.whole.move(r, m)
self.wholeQ.move(r)
end
C.whole.p = self.whole.step(C.whole.p, dt, cut, a, w)
C.whole.q = self.wholeQ.step(C.whole.q, dt, cut, b, w)
local h0 = C.hips.p
local c0 = quat.inv(C.chest)
C.hips.p = self.hips.step(C.hips.p, dt, cut, a, w, kick)
local un = quat.inv(C.chest)
local face = qm(un, C.head)
local low = qm(un, C.hips.q)
C.chest = self.chest.step(C.chest, dt, cut, (b * 0.28), w, kick)
C.head = qm(C.chest, self.head.step(face, dt, cut, (b * 0.5), (w * 0.8)))
C.hips.q = qm(C.chest, self.hipsQ.step(low, dt, cut, b, w))
C.board.p = self.board.step(C.board.p, dt, cut, a, w)
C.board.q = self.boardQ.step(C.board.q, dt, cut, (0.4 + ((900 * dt) * dt)), w)
for i = 0, 1 do for _, _t7 in J.each({[0] = {[0] = C.foot[i], self.foot[i], true}, {[0] = C.hand[i], self.hand[i], false}}) do local l, s, foot = _t7[0], _t7[1], _t7[2]
local on
local lw = (if (foot and foot ~= 0 and foot ~= "") then (w * 1.2) else (w * 0.85))
if (s.w <= 0) then s.hp.raw = nil
s.hq.raw = nil
s.hp.o = {[0] = 0, 0, 0}
s.hp.ov = {[0] = 0, 0, 0}
s.hp.v = {[0] = 0, 0, 0}
s.hq.o = {[0] = 0, 0, 0}
s.hq.ov = {[0] = 0, 0, 0}
s.hq.v = {[0] = 0, 0, 0}
end
l.held.p = s.hp.step(l.held.p, dt, cut, a, lw)
l.held.q = s.hq.step(l.held.q, dt, cut, b, lw)
local go = (dt * (if J.T(l.quick) then l.quick else (if (foot and foot ~= 0 and foot ~= "") then 8 else 6.5)))
on = (l.on > 0.5)
local near
local change = cut
local turned = false
if (foot and foot ~= 0 and foot ~= "") then if (on and on ~= 0 and on ~= "") then l.free.p = add(C.board.p, rot(C.board.q, l.held.p))
l.free.q = qm(C.board.q, l.held.q)
end
turned = ((on ~= s.on) and (not J.T(self.first)))
if (on ~= s.on) then change = true
s.on = on
end
near = s.bp.step(rot(quat.inv(C.hips.q), sub(l.free.p, C.hips.p)), dt, change, (a * 0.5), lw)
else near = s.bp.step(rot(c0, sub(l.free.p, h0)), dt, cut, (a * 0.5), lw)
end
l.free.p = s.fp.step(l.free.p, dt, change, a, lw, (if (foot and foot ~= 0 and foot ~= "") then nil else kick))
l.free.q = s.fq.step(l.free.q, dt, change, b, lw)
if not (foot and foot ~= 0 and foot ~= "") then local at = s.at
local q = s.aq
s.at = nil
if (((s.w > 0) and (on and on ~= 0 and on ~= "")) and not (l.plant > 0)) then local k = ease(s.w)
s.at = v3.lerp(l.free.p, add(C.board.p, rot(C.board.q, l.held.p)), k)
s.aq = quat.slerp(l.free.q, qm(C.board.q, l.held.q), k)
s.av = (if (at and at ~= 0 and at ~= "") then mul(sub(s.at, at), (1 / dt)) else {[0] = 0, 0, 0})
elseif ((not (on and on ~= 0 and on ~= "") and J.T(s.on)) and (at and at ~= 0 and at ~= "")) then local un = quat.inv(C.chest)
local p = add(at, mul(s.av, dt))
local to = rot(un, sub(p, C.hips.p))
s.fp.from(p, s.av)
s.fq.from(q)
s.bp.from(to, rot(un, s.av))
l.free.p = p
l.free.q = q
near = to
s.cq = qm(un, q)
end
if (not (on and on ~= 0 and on ~= "") and J.T(s.cq)) then if ((s.w > 0) and not (l.turn > 0)) then l.free.q = qm(C.chest, s.cq)
else s.cq = nil
end
end
s.on = on
end
if ((turned and turned ~= 0 and turned ~= "") and (on and on ~= 0 and on ~= "")) then local back = quat.inv(C.board.q)
local at = rot(back, sub(l.free.p, C.board.p))
local k = clamp(((0.05 - at[1]) / 0.15))
if ((k > 0) and (rot(C.board.q, {[0] = 0, 1, 0})[1] > 0.15)) then local out = (if ((at[0] + (0.2 * rot(back, rot(l.free.q, {[0] = 0, 0, 1}))[0])) < 0) then -5.5 else 5.5)
local v = rot(C.board.q, {[0] = (out * k), k, 0})
s.fp.ov = add(s.fp.ov, v)
s.bp.ov = add(s.bp.ov, rot(quat.inv(C.hips.q), v))
end
end
if ((foot and foot ~= 0 and foot ~= "") and (on and on ~= 0 and on ~= "")) then go = (go * clamp((1.8 - len(s.fq.o)), 0.1, 1))
end
if J.T(self.first) then s.w = l.on
end
s.w = clamp((if (l.on > s.w) then math.min(l.on, (s.w + go)) else math.max(l.on, (s.w - go))))
l.grip = s.w
l.w = (if not (on and on ~= 0 and on ~= "") then 0 else s.w)
local N = (if (foot and foot ~= 0 and foot ~= "") then {[0] = "knee", "toe"} else {[0] = "elbow", "twist", "flex", "curl", "turn", "plant"})
if (not J.T(s.nums) or J.T(self.first)) then s.nums = J.m_map(N, function(n) return l[n] end)
s.go = J.m_map(N, function() return 0 end)
else for n = 0, J.under(J.len(N)) do local g = (if (N[n] == "plant") then 13 else 24)
local e = math.exp((-g * dt))
local to = l[N[n]]
local x = (s.nums[n] - to)
local u = (s.go[n] + (g * x))
s.nums[n] = (to + ((x + (u * dt)) * e))
s.go[n] = ((s.go[n] - ((u * g) * dt)) * e)
l[N[n]] = s.nums[n]
end
end
do local k = (if (foot and foot ~= 0 and foot ~= "") then (1 - ease(clamp(l.hang))) else ease(clamp(l.plant)))
if (k < 1) then local p = add(C.hips.p, rot((if (foot and foot ~= 0 and foot ~= "") then C.hips.q else C.chest), near))
l.free.p = (if (k > 0) then v3.lerp(p, l.free.p, k) else p)
end end
end
end
self.first = false
self.turned = C.whole
q = C.whole.q
p = C.whole.p
if ((math.abs(q[3]) > 0.9999999) and (len(p) < 0.000001)) then return
end
for _, s in J.each({[0] = C.hips, C.board, C.foot[0].free, C.foot[1].free, C.hand[0].free, C.hand[1].free, n = 6}) do s.p = add(rot(q, s.p), p)
s.q = qm(q, s.q)
end
C.chest = qm(q, C.chest)
C.head = qm(q, C.head) end
Blend.letGo = function(self, i, p, v, q) local s = self.foot[i]
local b = quat.inv(self.turned.q)
s.fp.from(rot(b, sub(p, self.turned.p)), rot(b, v))
s.fq.from(qm(b, q)) end
return {Blend = Blend}
