--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/blend.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function J_under(v) return math.ceil(v) - 1 end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local _quat_fromVecTo1 = {[0] = 0, 0, 0, 0}
local function quat_fromVecTo(o, v) local a = v3_len(v)
if (a < 1e-9) then o[0], o[1], o[2], o[3] = 0, 0, 0, 1; return o else return quat_axisTo(o, J_set3(_quat_fromVecTo1, (v[0] / a), (v[1] / a), (v[2] / a)), a) end end
local function quat_toVec(q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then return {[0] = 0, 0, 0}
end
local a = ((2 * math.atan2(s, q[3])) / s)
return {[0] = (q[0] * a), (q[1] * a), (q[2] * a)} end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
local function quat_toVecTo(o, q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then o[0], o[1], o[2] = 0, 0, 0; return o
end
local a = ((2 * math.atan2(s, q[3])) / s)
o[0], o[1], o[2] = (q[0] * a), (q[1] * a), (q[2] * a); return o end
local function quat_inv(q) return {[0] = -(q[0]), -(q[1]), -(q[2]), q[3]} end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function J_set4(o, a, b, c, d) o[0], o[1], o[2], o[3] = a, b, c, d; return o end
local _quat_slerp1 = {[0] = 0, 0, 0, 0}
local function quat_slerp(a, b, t) local d = ((((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) + (a[3] * b[3]))
local s = 1
if (d < 0) then d = -d
s = -1
end
local p = (1 - t)
local q = (t * s)
if (d < 0.9995) then local o = math.acos(d)
local n = math.sin(o)
p = (math.sin(((1 - t) * o)) / n)
q = ((math.sin((t * o)) / n) * s)
end
return quat_norm(J_set4(_quat_slerp1, ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q)), ((a[3] * p) + (b[3] * q)))) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local _k1 = {[0] = 0, 1, 0}
local _k2 = {[0] = 0, 0, 1}
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local PUSH = 95
local SPIN = 260
local function gentle(most, o) return math.sqrt((most / math.max(0.0001, v3_len(o)))) end
local function fade(o, v, w, dt, max) local e = math.exp((-w * dt))
for i = 0, 2 do local j = (v[i] + (w * o[i]))
o[i] = ((o[i] + (j * dt)) * e)
v[i] = ((v[i] - ((j * w) * dt)) * e)
end
local l = J_hypot3(o[0], o[1], o[2])
if (l > max) then for i = 0, 2 do o[i] = (o[i] * (max / l))
end
end end
local Place = {}
Place.new = function(...) local self = {}
self.step = function(a0, a1, a2, a3, a4, a5) return Place.step(self, a0, a1, a2, a3, a4, a5) end
self.move = function(a0, a1) return Place.move(self, a0, a1) end
self.from = function(a0, a1) return Place.from(self, a0, a1) end
Place.make(self, ...)
return self end
Place.make = function(self) self.raw = nil
self.v = {[0] = 0, 0, 0}
self.o = {[0] = 0, 0, 0}
self.ov = {[0] = 0, 0, 0}
self.fresh = false
self.w = 99 end
Place.step = function(self, p, dt, cut, limit, w, kick) if not J_T(self.raw) then self.raw = J_copy(p)
return p
end
if (kick and kick ~= 0 and kick ~= "") then self.ov = v3_add(self.ov, v3_addTo(_s1, kick.v, v3_crossTo(_s2, kick.w, v3_addTo(_s3, p, self.o))))
end
local guess = v3_add(self.raw, v3_mulTo(_s1, self.v, dt))
local gap = v3_sub(guess, p)
if ((cut and cut ~= 0 and cut ~= "") or (not J_T(self.fresh) and (v3_len(gap) > limit))) then fade(self.o, self.ov, math.min(w, self.w), dt, 3)
self.o = v3_add(self.o, gap)
self.w = gentle(PUSH, self.o)
self.ov = v3_add(self.ov, self.v)
self.v = {[0] = 0, 0, 0}
self.fresh = true
self.raw = J_copy(p)
return v3_add(p, self.o)
else local v = v3_mul(v3_subTo(_s1, p, self.raw), (1 / dt))
local l = v3_len(v)
if (l > 9) then v = v3_mul(v, (9 / l))
end
if J_T(self.fresh) then self.ov = v3_sub(self.ov, v)
self.fresh = false
end
self.v = v
end
self.raw = J_copy(p)
fade(self.o, self.ov, math.min(w, self.w), dt, 3)
return (if (v3_len(self.o) < 0.000001) then p else v3_add(p, self.o)) end
Place.move = function(self, r, m) if not J_T(self.raw) then return
end
self.raw = v3_add(quat_rotTo(_s1, r, self.raw), m)
self.v = quat_rot(r, self.v)
self.o = quat_rot(r, self.o)
self.ov = quat_rot(r, self.ov) end
Place.from = function(self, p, v) if v == nil then v = {[0] = 0, 0, 0} end
if J_T(self.raw) then self.o = v3_sub(p, self.raw)
self.ov = v3_sub(v, self.v)
self.w = gentle(PUSH, self.o)
end end
local Turn = {}
Turn.new = function(...) local self = {}
self.step = function(a0, a1, a2, a3, a4, a5) return Turn.step(self, a0, a1, a2, a3, a4, a5) end
self.move = function(a0) return Turn.move(self, a0) end
self.from = function(a0) return Turn.from(self, a0) end
Turn.make(self, ...)
return self end
Turn.make = function(self) self.raw = nil
self.v = {[0] = 0, 0, 0}
self.o = {[0] = 0, 0, 0}
self.ov = {[0] = 0, 0, 0}
self.fresh = false
self.w = 99 end
Turn.step = function(self, q, dt, cut, limit, w, kick) if not J_T(self.raw) then self.raw = J_copy(q)
return q
end
if (kick and kick ~= 0 and kick ~= "") then self.ov = v3_add(self.ov, kick.w)
end
local guess = quat_mul(quat_fromVecTo(_s1, v3_mulTo(_s2, self.v, dt)), self.raw)
local gap = quat_toVec(quat_mulTo(_s1, guess, quat_invTo(_s2, q)))
if ((cut and cut ~= 0 and cut ~= "") or (not J_T(self.fresh) and (v3_len(gap) > limit))) then fade(self.o, self.ov, math.min(w, self.w), dt, 3.1)
self.o = quat_toVec(quat_mulTo(_s1, quat_mulTo(_s2, quat_fromVecTo(_s3, self.o), guess), quat_invTo(_s3, q)))
self.w = gentle(SPIN, self.o)
self.ov = v3_add(self.ov, self.v)
self.v = {[0] = 0, 0, 0}
self.fresh = true
self.raw = J_copy(q)
return quat_norm(quat_mulTo(_s1, quat_fromVecTo(_s2, self.o), q))
else local v = v3_mul(quat_toVecTo(_s1, quat_mulTo(_s2, q, quat_invTo(_s3, self.raw))), (1 / dt))
local l = v3_len(v)
if (l > 40) then v = v3_mul(v, (40 / l))
end
if J_T(self.fresh) then self.ov = v3_sub(self.ov, v)
self.fresh = false
end
self.v = v
end
self.raw = J_copy(q)
fade(self.o, self.ov, math.min(w, self.w), dt, 3.1)
return (if (v3_len(self.o) < 0.00001) then q else quat_norm(quat_mulTo(_s1, quat_fromVecTo(_s2, self.o), q))) end
Turn.move = function(self, r) if not J_T(self.raw) then return
end
self.raw = quat_mul(r, self.raw)
self.v = quat_rot(r, self.v)
self.o = quat_rot(r, self.o)
self.ov = quat_rot(r, self.ov) end
Turn.from = function(self, q) if J_T(self.raw) then self.o = quat_toVec(quat_mulTo(_s1, q, quat_invTo(_s2, self.raw)))
self.ov = {[0] = 0, 0, 0}
end end
local function ease(x) return (if (x <= 0) then 0 else (if (x >= 1) then 1 else ((x * x) * (3 - (2 * x))))) end
local function limb() return {fp = Place.new(), bp = Place.new(), fq = Turn.new(), hp = Place.new(), hq = Turn.new(), w = 0, on = false, at = nil, aq = nil, av = nil, cq = nil, nums = nil, go = nil} end
local Blend = {}
Blend.new = function(...) local self = {}
self.reset = function() return Blend.reset(self) end
self.step = function(a0, a1, a2) return Blend.step(self, a0, a1, a2) end
self.letGo = function(a0, a1, a2, a3) return Blend.letGo(self, a0, a1, a2, a3) end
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
local c0 = quat_inv(C.chest)
C.hips.p = self.hips.step(C.hips.p, dt, cut, a, w, kick)
local un = quat_inv(C.chest)
local face = quat_mul(un, C.head)
local low = quat_mul(un, C.hips.q)
C.chest = self.chest.step(C.chest, dt, cut, (b * 0.28), w, kick)
C.head = quat_mul(C.chest, self.head.step(face, dt, cut, (b * 0.5), (w * 0.8)))
C.hips.q = quat_mul(C.chest, self.hipsQ.step(low, dt, cut, b, w))
C.board.p = self.board.step(C.board.p, dt, cut, a, w)
C.board.q = self.boardQ.step(C.board.q, dt, cut, (0.4 + ((900 * dt) * dt)), w)
for i = 0, 1 do for _, _t7 in J_next, {[0] = {[0] = C.foot[i], self.foot[i], true}, {[0] = C.hand[i], self.hand[i], false}}, -1 do local l, s, foot = _t7[0], _t7[1], _t7[2]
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
local go = (dt * (if J_T(l.quick) then l.quick else (if (foot and foot ~= 0 and foot ~= "") then 8 else 6.5)))
local on = (l.on > 0.5)
local near
local change = cut
local turned = false
if (foot and foot ~= 0 and foot ~= "") then if on then l.free.p = v3_add(C.board.p, quat_rotTo(_s1, C.board.q, l.held.p))
l.free.q = quat_mul(C.board.q, l.held.q)
end
turned = ((on ~= s.on) and (not J_T(self.first)))
if (on ~= s.on) then change = true
s.on = on
end
near = s.bp.step(quat_rot(quat_invTo(_s1, C.hips.q), v3_subTo(_s2, l.free.p, C.hips.p)), dt, change, (a * 0.5), lw)
else near = s.bp.step(quat_rot(c0, v3_subTo(_s1, l.free.p, h0)), dt, cut, (a * 0.5), lw)
end
l.free.p = s.fp.step(l.free.p, dt, change, a, lw, (if (foot and foot ~= 0 and foot ~= "") then nil else kick))
l.free.q = s.fq.step(l.free.q, dt, change, b, lw)
if not (foot and foot ~= 0 and foot ~= "") then local at = s.at
local q = s.aq
s.at = nil
if (((s.w > 0) and on) and not (l.plant > 0)) then local k = ease(s.w)
s.at = v3_lerp(l.free.p, v3_addTo(_s1, C.board.p, quat_rotTo(_s2, C.board.q, l.held.p)), k)
s.aq = quat_slerp(l.free.q, quat_mulTo(_s1, C.board.q, l.held.q), k)
s.av = (if (at and at ~= 0 and at ~= "") then v3_mul(v3_subTo(_s1, s.at, at), (1 / dt)) else {[0] = 0, 0, 0})
elseif ((not on and J_T(s.on)) and (at and at ~= 0 and at ~= "")) then local un = quat_inv(C.chest)
local p = v3_add(at, v3_mulTo(_s1, s.av, dt))
local to = quat_rot(un, v3_subTo(_s1, p, C.hips.p))
s.fp.from(p, s.av)
s.fq.from(q)
s.bp.from(to, quat_rot(un, s.av))
l.free.p = p
l.free.q = q
near = to
s.cq = quat_mul(un, q)
end
if (not on and J_T(s.cq)) then if ((s.w > 0) and not (l.turn > 0)) then l.free.q = quat_mul(C.chest, s.cq)
else s.cq = nil
end
end
s.on = on
end
if ((turned and turned ~= 0 and turned ~= "") and on) then local back = quat_inv(C.board.q)
local at = quat_rot(back, v3_subTo(_s1, l.free.p, C.board.p))
local k = _clamp(((0.05 - at[1]) / 0.15))
if ((k > 0) and (quat_rotTo(_s1, C.board.q, _k1)[1] > 0.15)) then local out = (if ((at[0] + (0.2 * quat_rotTo(_s1, back, quat_rotTo(_s2, l.free.q, _k2))[0])) < 0) then -5.5 else 5.5)
local v = quat_rot(C.board.q, J_set3(_s1, (out * k), k, 0))
s.fp.ov = v3_add(s.fp.ov, v)
s.bp.ov = v3_add(s.bp.ov, quat_rotTo(_s1, quat_invTo(_s2, C.hips.q), v))
end
end
if ((foot and foot ~= 0 and foot ~= "") and on) then go = (go * _clamp((1.8 - v3_len(s.fq.o)), 0.1, 1))
end
if J_T(self.first) then s.w = l.on
end
s.w = _clamp((if (l.on > s.w) then math.min(l.on, (s.w + go)) else math.max(l.on, (s.w - go))))
l.grip = s.w
l.w = (if not on then 0 else s.w)
local N = (if (foot and foot ~= 0 and foot ~= "") then {[0] = "knee", "toe"} else {[0] = "elbow", "twist", "flex", "curl", "turn", "plant"})
if (not J_T(s.nums) or J_T(self.first)) then s.nums = J.m_map(N, function(n) return l[n] end)
s.go = J.m_map(N, function() return 0 end)
else for n = 0, J_len(N) - 1 do local g = (if (N[n] == "plant") then 13 else 24)
local e = math.exp((-g * dt))
local to = l[N[n]]
local x = (s.nums[n] - to)
local u = (s.go[n] + (g * x))
s.nums[n] = (to + ((x + (u * dt)) * e))
s.go[n] = ((s.go[n] - ((u * g) * dt)) * e)
l[N[n]] = s.nums[n]
end
end
do local k = (if (foot and foot ~= 0 and foot ~= "") then (1 - ease(_clamp(l.hang))) else ease(_clamp(l.plant)))
if (k < 1) then local p = v3_add(C.hips.p, quat_rotTo(_s1, (if (foot and foot ~= 0 and foot ~= "") then C.hips.q else C.chest), near))
l.free.p = (if (k > 0) then v3_lerp(p, l.free.p, k) else p)
end end
end
end
self.first = false
self.turned = C.whole
local q = C.whole.q
local p = C.whole.p
if ((math.abs(q[3]) > 0.9999999) and (v3_len(p) < 0.000001)) then return
end
for _, s in J_next, {[0] = C.hips, C.board, C.foot[0].free, C.foot[1].free, C.hand[0].free, C.hand[1].free, n = 6}, -1 do s.p = v3_add(quat_rotTo(_s1, q, s.p), p)
s.q = quat_mul(q, s.q)
end
C.chest = quat_mul(q, C.chest)
C.head = quat_mul(q, C.head) end
Blend.letGo = function(self, i, p, v, q) local s = self.foot[i]
local b = quat_inv(self.turned.q)
s.fp.from(quat_rot(b, v3_subTo(_s1, p, self.turned.p)), quat_rot(b, v))
s.fq.from(quat_mul(b, q)) end
return {Blend = Blend}
