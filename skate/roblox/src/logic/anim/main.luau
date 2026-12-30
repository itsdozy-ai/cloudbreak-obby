--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/index.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function quat_toVecTo(o, q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then o[0], o[1], o[2] = 0, 0, 0; return o
end
local a = ((2 * math.atan2(s, q[3])) / s)
o[0], o[1], o[2] = (q[0] * a), (q[1] * a), (q[2] * a); return o end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local _k1 = {[0] = 0, 1, 0}
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function J_under(v) return math.ceil(v) - 1 end
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local _quat_fromVecTo1 = {[0] = 0, 0, 0, 0}
local function quat_fromVecTo(o, v) local a = v3_len(v)
if (a < 1e-9) then o[0], o[1], o[2], o[3] = 0, 0, 0, 1; return o else return quat_axisTo(o, J_set3(_quat_fromVecTo1, (v[0] / a), (v[1] / a), (v[2] / a)), a) end end
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local function quat_inv(q) return {[0] = -(q[0]), -(q[1]), -(q[2]), q[3]} end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local _k2 = {[0] = 0, (-0.09), 0.115}
local _k3 = {[0] = 0, 0, 1}
local function quat_yTo(o, r) o[0], o[1], o[2], o[3] = 0, math.sin((r / 2)), 0, math.cos((r / 2)); return o end
local _k4 = {[0] = 0, 2}
local _k5 = {[0] = 0, 0.09, (-0.115)}
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function quat_norm(q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
return {[0] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l)} end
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
local _k6 = {[0] = 0, 3, 0}
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local newPose = _t2.newPose
local COUNT = _t2.COUNT
local B = _t2.B
local OFFSET = _t2.OFFSET
local LENGTH = _t2.LENGTH
local _t3 = require(script.Parent.Parent.anim.deck)
local _t4 = require(script.Parent.Parent.anim.controls)
local newControls = _t4.newControls
local mirror = _t4.mirror
local _t5 = require(script.Parent.Parent.anim.figure)
local NEUTRAL = _t5.NEUTRAL
local build = _t5.build
local _t6 = require(script.Parent.Parent.anim.blend)
local Blend = _t6.Blend
local _t7 = require(script.Parent.Parent.anim.body)
local solve = _t7.solve
local _t8 = require(script.Parent.Parent.anim.ride)
local rolling = _t8.rolling
local pushing = _t8.pushing
local braking = _t8.braking
local powerslide = _t8.powerslide
local dropping = _t8.dropping
local walling = _t8.walling
local _t9 = require(script.Parent.Parent.anim.air)
local flying = _t9.flying
local flipping = _t9.flipping
local near = _t9.near
local _t10 = require(script.Parent.Parent.anim.grabs)
local grabbing = _t10.grabbing
local GRABS = _t10.GRABS
require(script.Parent.Parent.anim.holds)
local _t11 = require(script.Parent.Parent.anim.grinds)
local grinding = _t11.grinding
local GRINDS = _t11.GRINDS
require(script.Parent.Parent.anim.grinds)
local _t12 = require(script.Parent.Parent.anim.holds)
local holding = _t12.holding
local HOLDS = _t12.HOLDS
local _t13 = require(script.Parent.Parent.anim.flipover)
local tipOver = _t13.tipOver
local _t14 = require(script.Parent.Parent.anim.walk)
local onFoot = _t14.onFoot
local cheer = _t14.cheer
local WALKS = _t14.WALKS
local _t15 = require(script.Parent.Parent.anim.footplants)
local stepOff = _t15.stepOff
local flyOff = _t15.flyOff
local _t16 = require(script.Parent.Parent.anim.stage)
local stage = _t16.stage
local LEG = (LENGTH[B.shinL] + LENGTH[B.footL])
local BALL = 0.115
local HALF = {[0] = 0, 1, 0, 0}
local function createAnimator() local C = newControls()
local blend = Blend.new()
local pose = newPose()
local P = J.assign({}, NEUTRAL)
local M = {F = nil, key = "", time = 0, half = false, pins = {[0] = nil, nil, n = 2}, turn = 0, bank = 0, look = 0, arms = J.m_map({[0] = 0, 1}, function() return {p = {[0] = 0, 0, 0}, v = {[0] = 0, 0, 0}} end), nod = 0, toes = {[0] = 0, 0}, swapped = false, walk = {phase = 0}, old = nil}
local K = {S = nil, dt = 0, time = 0, posts = {}, pins = {[0] = nil, nil, n = 2}, M = M}
K.pin = function(i, on, heel) if heel == nil then heel = 0 end
K.pins[i] = (if (on and on ~= 0 and on ~= "") then heel else nil) end
K.post = function(fn) return J.m_push(K.posts, fn) end
local book = {def = nil, run = nil, A = nil, last = -1, pose = nil}
local function read(S, dt) local K = K
local M = M
K.S = S
K.dt = dt
K.time = M.time
J.cut(K.posts, 0)
K.part = ""
K.rate = 16
K.cut = false
K.spun = nil
K.pins[1] = nil; K.pins[0] = K.pins[1]
local foot = (((S.mode == "walk") or (S.mode == "getup")) or (S.mode == "bail"))
K.mx = (if (S.stance == "goofy") then -1 else 1)
K.mz = (if foot then 1 else (if (S.pop > 0) then -1 else 1))
if ((S.mode == "ride") and J_T(S.push)) then K.mz = (if (S.travel < 0) then -1 else 1)
end
local def = (function() local _t18 = (function() local _t17 = (if S.trick then S.trick.def else nil); return if J_T(_t17) then _t17 else (if S.grind then S.grind.def else nil) end)(); return if J_T(_t18) then _t18 else (if S.hold then S.hold.def else nil) end)()
K.def = def
if ((if def then def.id else nil) == "anti-casper") then K.mz = -(K.mz)
end
if ((S.mode == "lip") or ((S.mode == "plant") and ((if def then def.family else nil) ~= "footplant"))) then K.mz = 1
if (S.travel < 0) then K.mx = -(K.mx)
end
end
local my = (function() K.my = (K.mx * K.mz); return K.my end)()
K.ct = (S.travel * K.mz)
K.signY = (if (((K.mz < 0) and (def and def ~= 0 and def ~= "")) and J.m_test(J.regex("^nollie|^gingersnap|^helipop|^ghetto-bird", ""), def.id)) then -1 else 1)
K.speed = math.abs((if S.speed ~= nil then S.speed else v3_len(S.vel)))
local w = (if J_T(S.spin) then S.spin else 0)
if (J_T(M.F) and foot) then local m = (quat_toVecTo(_s1, quat_mulTo(_s2, quat_invTo(_s3, M.F.q), S.rot))[1] / dt)
if (math.abs(m) < 25) then w = m
end
end
K.spin = (w * my)
M.turn = _damp(M.turn, (if (S.mode == "air") then 0 else _clamp(w, -4, 4)), (if foot then 14 else 9), dt)
K.turn = (M.turn * my)
K.lean = ((if J_T(S.lean) then S.lean else 0) * K.mx)
local b = 0
if ((S.mode == "ride") or (S.mode == "manual")) then local up = quat_rot(quat_invTo(_s1, S.rot), _k1)
b = (math.atan2(((up[0] * 0.8) + _clamp((((M.turn * K.speed) * S.travel) / 9.81), -0.7, 0.7)), math.max(0.7, (if S.load ~= nil then S.load else 1))) / 0.017453292519943295)
b = (_clamp((b + ((if J_T(S.lean) then S.lean else 0) * 5)), -32, 32) * _smooth(0.2, 1.5, K.speed))
elseif (S.mode == "wall") then b = (24 * J_either((if S.wall then S.wall.side else nil), 0))
end
M.bank = _damp(M.bank, b, 9, dt)
K.bank = (M.bank * K.mx)
local look = (if (K.ct > 0) then 0 else 180)
if ((S.mode == "air") or (((((S.mode == "ride") or (S.mode == "manual")) or (S.mode == "wall")) and (K.speed > 0.6)) and J_T(S.vel))) then local v = quat_rot(quat_invTo(_s1, S.rot), (if J_T(S.vel) then S.vel else {[0] = 0, 0, 0}))
look = (if (J_hypot2(v[0], v[2]) > 0.8) then (math.atan2((v[0] * K.mx), (v[2] * K.mz)) / 0.017453292519943295) else (if (S.mode == "air") then M.look else look))
end
K.back = (0.5 - (0.5 * math.cos((look * 0.017453292519943295))))
M.look = look
K.look = (near(look, -75) + (if (math.abs(look) < 1) then -6 else (if (math.abs(look) > 179) then 15 else 0)))
K.popped = (if J_T(S.air) then (S.popT <= (S.air.t + 0.09)) else false) end
local function move(S) local P = P
local K = K
local M = M
local key = S.mode
if (((S.mode == "bail") or (S.mode == "getup")) or (S.mode == "walk")) then return onFoot(P, K)
end
if ((S.mode == "ride") or (S.mode == "wall")) then rolling(P, K)
if (S.mode == "wall") then walling(P, K)
end
if J_T(S.drop) then dropping(P, K, S.drop)
key = (J.str(key) .. "drop")
end
if J_T(S.push) then pushing(P, K)
key = (J.str(key) .. J.str(K.part))
else if (((S.brake > 0.03) and not J_T(S.slide)) and (K.speed > 0.3)) then braking(P, K, _smooth(0, 1, S.brake))
end
if J_T(S.slide) then powerslide(P, K, ((S.slide * 82) * K.my))
end
end
if ((if S.trick then S.trick.kind else nil) == "foot") then stepOff(P, K, _clamp((S.trick.t / 0.2)))
key = (J.str(key) .. "foot")
end
key = (J.str(key) .. J.str(K.mz))
elseif (S.mode == "air") then flying(P, K)
local tr = S.trick
local mv = (function() local _t19 = (if tr then tr.def else nil); return if _t19 then _t19.move else nil end)()
if (((tr and tr ~= 0 and tr ~= "") and (mv and mv ~= 0 and mv ~= "")) and (tr.kind == "foot")) then local u = _clamp((S.air.t / math.max(0.35, (S.air.t + S.air.left))))
if (u < 0.75) then flyOff(P, K, mv, u)
end
key = (J.str(key) .. ("foot" .. J.str((u < 0.66))))
elseif ((tr and tr ~= 0 and tr ~= "") and (mv and mv ~= 0 and mv ~= "")) then local hand = (if (tr.kind == "grab") then tr.hold else ((not not (J_T(mv.hand) or J_T(mv.hands))) or ((math.abs((if J_T(mv.body) then mv.body else 0)) >= 540) and (tr.def.id ~= "ollie-540"))))
local first = (if ((((hand and hand ~= 0 and hand ~= "") and (tr.kind ~= "grab")) and J_T(mv.roll)) and not J_T(mv.boardOff)) then 0.4 else 0)
if ((((tr.kind ~= "grab") and not J_T(tr.caught)) and (not (hand and hand ~= 0 and hand ~= "") or (tr.p < first))) and (((J_T(mv.roll) or J_T(mv.pitch)) or J_T(mv.phases)) or ((if J_T(mv.shuv) then mv.shuv else 0) ~= (if J_T(mv.body) then mv.body else 0)))) then flipping(P, K, mv, _clamp((if (first ~= 0) then (tr.p / first) else tr.p)))
key = (J.str(key) .. "flip")
elseif ((tr.kind == "grab") and (hand and hand ~= 0 and hand ~= "")) then grabbing(P, K, tr)
key = (J.str(key) .. J.str(tr.def.id))
elseif (((hand and hand ~= 0 and hand ~= "") and (tr.p > (first + 0.04))) and (tr.p < 0.86)) then grabbing(P, K, {def = tr.def, t = ((tr.p - first) * tr.dur), p = tr.p})
key = (J.str(key) .. J.str(tr.def.id))
end
if J_T(mv.invert) then tipOver(P, K, mv, tr.p)
end
end
if (not (tr and tr ~= 0 and tr ~= "") or not J_T((if mv then mv.invert else nil))) then M.tip = nil
end
if (S.modeT < 0.2) then K.rate = 24
end
elseif (S.mode == "grind") then grinding(P, K)
key = (J.str(key) .. J.str((function() local _t20 = (if S.grind then S.grind.def else nil); return if _t20 then _t20.id else nil end)()))
else holding(P, K)
key = (J.str(key) .. (J.str(J_either((function() local _t21 = (if S.hold then S.hold.def else nil); return if _t21 then _t21.id else nil end)(), "")) .. J.str(K.part)))
end
if ((M.cheer ~= nil) and (S.mode == "ride")) then M.cheer = (M.cheer + K.dt)
if ((M.cheer > 1.5) or (S.crouch > 0.1)) then M.cheer = nil
else cheer(P, M.cheer)
end
end
return key end
local function boardWay() local M = M
local P = P
if (K.spun == nil) then if J_T(M.swapped) then M.half = (not J_T(M.half))
M.swapped = false
end
return
end
M.swapped = (math.fmod(math.abs(math.floor((K.spun / 180) + 0.5)), 2) == 1)
if J_T(M.swapped) then P.bdYaw = (P.bdYaw - (180 * math.sign(K.spun)))
P.bdNose = -(P.bdNose)
P.bdRoll = -(P.bdRoll)
end end
local function turnHead(dt) local P = P
local M = M
local my = K.my
local want = (_clamp((near(P.lkYaw, P.chYaw) - P.chYaw), -80, 80) * my)
local d = (want - (if M.neck ~= nil then M.neck else want))
local top = (620 * dt)
M.neck = ((if M.neck ~= nil then M.neck else want) + _clamp((d * (1 - math.exp((-22 * dt)))), -top, top))
P.lkYaw = (P.chYaw + (M.neck * my)) end
local function life(S, dt, F, kicked) local M = M
local C = C
local t = M.time
local vel = (if J_T(S.vel) then S.vel else {[0] = 0, 0, 0})
if (J_T(M.vel) and not (kicked and kicked ~= 0 and kicked ~= "")) then local dv = quat_rot(quat_invTo(_s1, F.q), v3_subTo(_s2, vel, M.vel))
local l = v3_len(dv)
if (l > 6) then dv = v3_mul(dv, (6 / l))
end
for _, a in J_each(M.arms) do a.v = v3_sub(a.v, v3_mulTo(_s1, dv, 0.34))
end
end
M.vel = J_copy(vel)
for i = 0, 1 do local a = M.arms[i]
local h = C.hand[i]
local w = (13 + i)
local z = 0.55
local n = math.ceil((dt / 0.012))
local e = (dt / n)
for k = 0, J_under(n) do a.v = v3_add(a.v, v3_mulTo(_s1, v3_addTo(_s2, v3_mul(a.p, (-w * w)), v3_mulTo(_s3, a.v, ((-2 * z) * w))), e))
a.p = v3_add(a.p, v3_mulTo(_s1, a.v, e))
end
local l = v3_len(a.p)
if (l > 0.13) then a.p = v3_mul(a.p, (0.13 / l))
end
local free = (1 - math.max(h.w, (if J_T(h.plant) then h.plant else 0), h.turn))
local s = (i * 1.7)
h.free.p = v3_add(h.free.p, v3_mulTo(_s1, v3_addTo(_s2, a.p, J_set3(_s3, (0.0075 * (math.sin(((t * 1.31) + s)) + (0.6 * math.sin(((t * 2.17) + (2 * s)))))), (0.0075 * (math.sin((((t * 1.07) + 1) + s)) + (0.5 * math.sin(((t * 2.63) + s))))), (0.0075 * math.sin((((t * 0.93) + 2) + s))))), free))
end
local ok = (if (S.mode == "plant") then 0.4 else 1)
local breath = math.sin((t * 1.9))
C.hips.p = v3_add(C.hips.p, J_set3(_s1, (((0.006 * ok) * math.sin(((t * 3.4) + 0.4))) * math.sin((t * 0.7))), ((0.003 * ok) * breath), ((0.006 * ok) * math.sin((t * 2.3)))))
C.chest = quat_mul(quat_fromVecTo(_s1, J_set3(_s2, ((0.01 * math.sin((t * 1.23))) * ok), ((0.014 * math.sin(((t * 0.91) + 1))) * ok), ((0.01 * math.sin(((t * 1.57) + 2))) * ok))), quat_mulTo(_s2, C.chest, quat_xTo(_s3, (-0.012 * breath))))
C.head = quat_mul(quat_fromVecTo(_s1, J_set3(_s2, (0.012 * math.sin((t * 0.83))), ((0.03 * math.sin(((t * 0.47) + 1))) + (0.012 * math.sin((t * 1.9)))), 0)), C.head)
local idle = (((((S.mode == "ride") and (not J_T(S.push))) and (K.speed < 0.3)) and (not (S.crouch > 0.05))) or (((S.mode == "walk") and (J_either((if S.walk then S.walk.speed else nil), 0) < 0.2)) and (not J_T((if S.walk then S.walk.air else nil)))))
M.nod = _damp(M.nod, (if (idle and (S.modeT > 1.2)) then 1 else 0), 2, dt)
if (M.nod > 0.01) then local beat = (((t * 6.283185307179586) * 92) / 60)
local n = (math.pow((0.5 + (0.5 * math.cos(beat))), 2) - 0.35)
C.head = quat_mul(C.head, quat_xTo(_s1, ((0.16 * n) * M.nod)))
C.chest = quat_mul(C.chest, quat_xTo(_s1, ((0.022 * n) * M.nod)))
C.hips.p[1] = (C.hips.p[1] - ((0.006 * (0.5 + (0.5 * math.cos(beat)))) * M.nod))
end end
local function pin(dt, F) local K = K
local M = M
local C = C
local blend = blend
local LEG = LEG
local inv = quat_inv(F.q)
local swap = ((K.mx * K.mz) < 0)
local tread = nil
M.step = (if J_T(M.next) then M.next else {[0] = nil, nil, n = 2})
M.next = {[0] = nil, nil, n = 2}
if J_T(M.F) then local go = v3_mul((if J_T(K.S.vel) then K.S.vel else {[0] = 0, 0, 0}), dt)
if ((v3_len(go) > (0.5 * dt)) and (v3_len(v3_subTo(_s1, F.p, M.F.p)) < (0.2 * v3_len(go)))) then tread = {[0] = go[0], 0, go[2]}
end
end
for i = 0, 1 do local f = C.foot[i]
local heel = K.pins[(if swap then (1 - i) else i)]
local n = M.pins[i]
if (heel == nil) then M.next[i] = (if (f.w > 0) then nil else v3_add(F.p, quat_rotTo(_s1, F.q, v3_addTo(_s2, f.free.p, quat_rotTo(_s3, f.free.q, _k2)))))
end
if (heel == nil) then if (n and n ~= 0 and n ~= "") then M.pins[i] = nil
blend.letGo(i, n.p, n.v, n.q)
f.free.p = J_copy(n.p)
f.free.q = J_copy(n.q)
end
continue
end
if ((n and n ~= 0 and n ~= "") and (tread and tread ~= 0 and tread ~= "")) then n.at = v3_sub(n.at, tread)
end
if (f.w > 0) then continue
end
local q0 = f.free.q
local z = quat_rot(q0, _k3)
if not (n and n ~= 0 and n ~= "") then local ball = v3_add(f.free.p, quat_rotTo(_s1, q0, _k2))
ball[1] = 0
M.pins[i] = {at = v3_add(F.p, quat_rotTo(_s1, F.q, ball)), face = quat_mul(F.q, quat_yTo(_s1, math.atan2(z[0], z[2]))), t = 0, y0 = f.free.p[1], tilt = math.asin(_clamp(-(z[1]), -1, 1)), v = {[0] = 0, 0, 0}, p = f.free.p, q = q0, o = {[0] = 0, 0, 0}, ov = {[0] = 0, 0, 0}}; n = M.pins[i]
if (J_T(M.step) and J_T(M.step[i])) then local v = v3_mul(v3_subTo(_s1, n.at, M.step[i]), (1 / dt))
local l = J_hypot2(v[0], v[2])
local c = (if (l > 7) then (7 / l) else 1)
if (l < 20) then n.ov = {[0] = (v[0] * c), 0, (v[2] * c)}
end
end
end
if (n.t > 0) then local w = 30
local e = math.exp((-w * dt))
for _, j in J_next, _k4, -1 do local u = (n.ov[j] + (w * n.o[j]))
n.o[j] = ((n.o[j] + (u * dt)) * e)
n.ov[j] = ((n.ov[j] - ((u * w) * dt)) * e)
end
end
n.t = (n.t + dt)
local ball = quat_rot(inv, v3_subTo(_s1, v3_addTo(_s2, n.at, n.o), F.p))
local k = _smooth(0, 0.06, n.t)
local q = quat_mul(quat_mulTo(_s1, inv, n.face), quat_xTo(_s2, (((heel * 0.017453292519943295) * k) + (n.tilt * (1 - k)))))
local p = v3_add(ball, quat_rotTo(_s1, q, _k5))
p[1] = (p[1] + ((1 - k) * math.max(0, (n.y0 - p[1]))))
local top = v3_add(C.hips.p, quat_rotTo(_s1, C.hips.q, OFFSET[(if (i and i ~= 0 and i ~= "") then B.thighR else B.thighL)]))
local d = v3_sub(p, top)
local l = v3_len(d)
local far = (LEG * 0.95)
if (l > far) then local m = v3_mul(d, (-((l - far)) / l))
m[1] = 0
p = v3_add(p, m)
n.at = v3_add(n.at, quat_rotTo(_s1, F.q, m))
end
n.v = v3_mul(v3_subTo(_s1, p, n.p), (1 / dt))
n.p = p
n.q = q
f.free.p = J_copy(p)
f.free.q = q
f.plant = 1
f.toe = (heel * k)
end
for i = 0, 1 do M.toes[i] = (M.toes[i] + ((C.foot[i].toe - M.toes[i]) * (1 - math.exp((-32 * dt))))); C.foot[i].toe = M.toes[i]
end end
local function leave(dt) local pose = pose
local O = M.old
O.t = (O.t + dt)
local k = _smooth(0, O.dur, O.t)
if (k >= 1) then M.old = nil
return pose
end
for i = 0, J_under(COUNT) do pose.p[i] = v3_lerp(O.pose.p[i], pose.p[i], k)
pose.q[i] = quat_slerp(O.pose.q[i], pose.q[i], k)
end
return pose end
local function update(S, dt) local M = M
local blend = blend
local C = C
local K = K
local HALF = HALF
local pose = pose
dt = _clamp((if (dt and dt ~= 0 and dt ~= "") then dt else (1 / 60)), (1 / 480), 0.1)
M.time = (M.time + dt)
read(S, dt)
local F = {p = S.pos, q = S.rot}
local key = move(S)
local vel = (if J_T(S.vel) then S.vel else {[0] = 0, 0, 0})
boardWay()
turnHead(dt)
if (J_T(M.off) and ((M.time - M.off) > 0.05)) then M.off = 0
end
if ((M.was ~= S.mode) and J.m_test(J.regex("layback", ""), M.key)) then blend.hips.ov = v3_add(blend.hips.ov, _k6)
end
if (M.was ~= S.mode) then M.slow = (if (((M.was == "plant") or (M.was == "stance")) or J.m_test(J.regex("layback", ""), M.key)) then 0.6 else 0)
M.was = S.mode
M.over = (quat_rotTo(_s1, C.hips.q, _k1)[1] < -0.3)
end
if (M.slow > 0) then M.slow = (M.slow - dt)
K.rate = math.min(K.rate, 9)
end
M.hang = math.max((if ((M.slow > 0) and J_T(M.over)) then (M.slow / 0.3) else 0), ((if J_T(M.hang) then M.hang else 0) - (dt / 0.3)))
for _, l in J_each(C.foot) do l.quick = (if (M.slow > 0) then (if J_T(M.over) then 2.7 else 3.4) else 0)
l.hang = M.hang
end
for _, h in J_each(C.hand) do h.quick = (if ((S.mode == "plant") or (M.slow > 0)) then 3.2 else 0)
end
build(P, C)
for _, f in J_each(K.posts) do f(C)
end
mirror(C, K.mx, K.mz)
if (M.half ~= M.swapped) then C.board.q = quat_mul(C.board.q, HALF)
for _, l in J_next, J.join(J.list(C.foot), J.list(C.hand)), -1 do l.held.p[0] = (l.held.p[0] * -1)
l.held.p[2] = (l.held.p[2] * -1)
l.held.q = quat_mul(HALF, l.held.q)
end
end
local jump = nil
local kick = nil
local cut = ((key ~= M.key) or K.cut)
if J_T(M.F) then local inv = quat_inv(F.q)
local g = {p = v3_add(M.F.p, v3_mulTo(_s1, M.F.v, dt)), q = quat_mul(quat_fromVecTo(_s1, v3_mulTo(_s2, M.F.w, dt)), M.F.q)}
local d = v3_sub(g.p, F.p)
local a = v3_len(quat_toVecTo(_s1, quat_mulTo(_s2, g.q, inv)))
if (v3_len(v3_subTo(_s1, M.F.p, F.p)) > (1.5 + ((v3_len(M.F.v) * dt) * 2))) then blend.reset()
M.pins = {[0] = nil, nil, n = 2}
M.F = nil
else if (if (cut and cut ~= 0 and cut ~= "") then ((v3_len(d) > 0.004) or (a > 0.01)) else ((v3_len(d) > (0.03 + ((60 * dt) * dt))) or (a > (0.12 + ((120 * dt) * dt))))) then jump = {r = quat_mul(inv, g.q), m = quat_rot(inv, d)}
end
local now = {v = v3_mul(v3_subTo(_s1, F.p, M.F.p), (1 / dt)), w = v3_mul(quat_toVecTo(_s1, quat_mulTo(_s2, F.q, quat_invTo(_s3, M.F.q))), (1 / dt))}
local function cap(v, m) local l = v3_len(v)
return (if (l > m) then v3_mul(v, (m / l)) else v) end
if (((cut and cut ~= 0 and cut ~= "") and not J_T(M.fresh)) and J_T(M.F.now)) then M.held = M.F.now
kick = {v = {[0] = 0, 0, 0}, w = {[0] = 0, 0, 0}}
elseif ((J_T(M.fresh) and J_T(M.held)) and not (jump and jump ~= 0 and jump ~= "")) then kick = {v = quat_rot(inv, v3_mulTo(_s1, cap(v3_sub(M.held.v, now.v), 7), (if J_T(K.popped) then 0.5 else 1))), w = quat_rot(inv, cap(v3_sub(M.held.w, now.w), 16))}
M.held = nil
end
M.fresh = cut
F.now = (if (jump and jump ~= 0 and jump ~= "") then M.F.now else now)
end
end
M.key = key
blend.step(C, dt, {cut = cut, rate = K.rate, jump = jump, kick = kick})
for _, l in J_each(C.foot) do if ((l.hang > 0) and (l.free.p[1] < 0.12)) then l.free.p[1] = 0.12
end
end
if ((S.board == "drop") and (C.board.p[1] < 0)) then local b = blend.board
b.o[1] = -(b.raw[1])
b.ov[1] = -(b.v[1])
C.board.p[1] = 0
end
life(S, dt, F, (not not (kick and kick ~= 0 and kick ~= "")))
pin(dt, F)
C.air = (S.mode == "air")
solve(C, pose, dt)
for i = 0, J_under(COUNT) do pose.p[i] = v3_add(F.p, quat_rotTo(_s1, F.q, pose.p[i]))
pose.q[i] = quat_norm(quat_mulTo(_s1, F.q, pose.q[i]))
end
pose.board.p = v3_add(F.p, quat_rotTo(_s1, F.q, pose.board.p))
pose.board.q = quat_norm(quat_mulTo(_s1, F.q, pose.board.q))
M.F = {p = J_copy(F.p), q = J_copy(F.q), v = J_copy(vel), w = quat_rot(F.q, J_set3(_s1, 0, (if J_T(S.spin) then S.spin else 0), 0)), now = (if J_T(F.now) then F.now else nil)}
return (if J_T(M.old) then leave(dt) else pose) end
return {update = update, elsewhere = function() M.old = nil end, from = function(old, dur) if dur == nil then dur = 0.45 end
M.lay = v3_sub((if J_T(old.p[2]) then old.p[2] else old.p[1]), old.p[0])
M.old = {pose = {p = J.m_map(old.p, function(v) return J_copy(v) end), q = J.m_map(old.q, function(v) return J_copy(v) end)}, t = 0, dur = dur} end, celebrate = function() M.cheer = 0 end, preview = function(def, t) local book = book
if (book.def ~= def) then book.def = def
book.run = stage(def)
book.last = -1
end
local R = book.run
local x = math.fmod((math.fmod(t, R.dur) + R.dur), R.dur)
if ((x < book.last) or (book.last < 0)) then book.A = createAnimator()
book.last = 0
book.pose = book.A.update(J.m_at(R, 0), (1 / 60))
end
while (book.last < (x - 0.000001)) do local d = math.min((1 / 60), (x - book.last))
book.last = (book.last + d)
book.pose = book.A.update(J.m_at(R, book.last), d)
end
return book.pose end, poses = {grabs = J.keys(GRABS), grinds = J.keys(GRINDS), holds = J.keys(HOLDS), walk = WALKS}, debug = {C = C, P = P, K = K, M = M, blend = blend}} end
return {createAnimator = createAnimator}
