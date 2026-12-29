--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/body.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local clamp = _t1.clamp
local smooth = _t1.smooth
local _t2 = require(script.Parent.Parent.core.rig)
local B = _t2.B
local OFFSET = _t2.OFFSET
local LENGTH = _t2.LENGTH
local ANKLE = _t2.ANKLE
local SOLE = _t2.SOLE
local _t3 = require(script.Parent.Parent.anim.deck)
local DECK = _t3.DECK
local deckTop = _t3.deckTop
local RAD = _t3.RAD
local twoBone, place, clearDeck, keepOff, solve, add, sub, mul, mad, dot, cross, norm, len, rot, qm, X, Y, Z, side, LEG, ARM, up, low, LEGMAX, LEGMIN, arm, fore, ARMMAX, aim, soft, T, nearTurn, ease, SOLES
twoBone = function(out, a, t, l1, l2, bend, sgn, way, frame, most) local d = sub(t, a)
local l = J.either(len(d), 0.000001)
d = mul(d, (1 / l))
local L = clamp(soft(l, (l1 + l2)), (if (l1 > 0.35) then 0.24 else 0.155), (l1 + l2))
local b = sub(bend, mul(d, dot(bend, d)))
b = norm(b)
if J.T(way.b) then local o = rot(frame, way.b)
local w = norm(sub(o, mul(d, dot(o, d))))
local a = math.atan2(dot(cross(w, b), d), dot(w, b))
if ((dot(w, w) > 0.5) and (math.abs(a) > most)) then b = rot(quat.axis(d, (math.sign(a) * most)), w)
end
end
if J.T(way.keep) then way.b = rot(quat.inv(frame), b)
end
local c = clamp(((((l1 * l1) + (L * L)) - (l2 * l2)) / ((2 * l1) * L)), -1, 1)
local s = math.sqrt((1 - (c * c)))
out.mid = add(a, add(mul(d, (l1 * c)), mul(b, (l1 * s))))
out["end"] = mad(a, d, L)
out.h = norm(cross(d, mul(b, sgn)))
out.d1 = mul(sub(out.mid, a), (1 / l1))
out.d2 = mul(sub(out["end"], out.mid), (1 / l2))
out.bend = math.acos(clamp(dot(out.d1, out.d2), -1, 1)) end
place = function(l, board) local p, q
local w = ease(l.w)
if (w <= 0) then return {p = J.m_slice(l.free.p), q = J.m_slice(l.free.q)}
end
p = add(board.p, rot(board.q, l.held.p))
q = qm(board.q, l.held.q)
return (if (w >= 1) then {p = p, q = q} else {p = v3.lerp(l.free.p, p, w), q = quat.slerp(l.free.q, q, w)}) end
clearDeck = function(f, board, inv) local push = 0
for _, s in J.each(SOLES) do local c = rot(inv, sub(add(f.p, rot(f.q, s)), board.p))
if ((math.abs(c[0]) > (DECK.half + 0.01)) or (math.abs(c[2]) > DECK.tip)) then continue
end
local d = (deckTop(c[2]) - c[1])
if ((d > 0) and (d < 0.1)) then push = math.max(push, (d * (1 - smooth(0.06, 0.1, d))))
end
end
if (push and push ~= 0 and push ~= "") then f.p = add(f.p, rot(board.q, {[0] = 0, push, 0}))
end end
keepOff = function(h, C, k) local d
local low = add(C.hips.p, rot(C.hips.q, {[0] = 0, 0.08, 0}))
local high = add(low, add(rot(C.hips.q, {[0] = 0, 0.12, 0}), rot(C.chest, {[0] = 0, 0.26, 0})))
local face = add(high, add(rot(C.chest, {[0] = 0, 0.1, 0}), rot(C.head, {[0] = 0, 0.12, 0.01})))
local out = function(at, r) local d = sub(h.p, at)
local l = J.either(len(d), 0.000001)
if (l < r) then h.p = add(h.p, mul(d, (((r - l) / l) * k)))
end end
d = sub(high, low)
local t = clamp((dot(sub(h.p, low), d) / dot(d, d)))
out(mad(low, d, t), 0.175)
out(face, 0.165) end
solve = function(C, pose, dt) if dt == nil then dt = (1 / 60) end
local P = pose.p
local Q = pose.q
local board = C.board
local inv = quat.inv(board.q)
C.loose = (if J.T(C.air) then C.air else (not not (((C.hand[0].plant + C.hand[1].plant) > 0.5) and ((C.hand[0].w + C.hand[1].w) > 0))))
local feet = J.m_map(C.foot, function(f) return place(f, board) end)
local hands = J.m_map(C.hand, function(h) return place(h, board) end)
local level = rot(board.q, Y)[1]
J.m_forEach(C.foot, function(f, i) if ((f.w < 1) and (level > 0.35)) then clearDeck(feet[i], board, inv)
end end)
J.m_forEach(C.hand, function(h, i) local k = ((1 - ease(h.w)) * (1 - (if J.T(h.plant) then h.plant else 0)))
if (k > 0) then keepOff(hands[i], C, k)
end end)
local hp = J.m_slice(C.hips.p)
local hq = C.hips.q
local cq = C.chest
local reachLegs = function(n) for k = 0, J.under(n) do for i = 0, 1 do local s = add(hp, rot(hq, OFFSET[LEG[i].top]))
local d = sub(feet[i].p, s)
local l = J.either(len(d), 0.000001)
local hold = (if J.T(C.foot[i].plant) then 1 else (0.55 + (0.45 * ease(C.foot[i].w))))
if (l > (LEGMAX * 0.985)) then hp = mad(hp, d, (((l - (LEGMAX * 0.985)) / l) * hold))
elseif (l < LEGMIN) then hp = mad(hp, d, (((l - LEGMIN) / l) * hold))
end
end
end end
reachLegs(4)
for i = 0, 1 do if ((C.hand[i].w > 0) and (C.hand[(1 - i)].plant > 0.02)) then local sq = quat.slerp(hq, cq, 0.5)
local j = add(add(hp, rot(hq, OFFSET[B.spine])), add(rot(sq, OFFSET[B.chest]), rot(cq, add(OFFSET[ARM[i].clav], OFFSET[ARM[i].top]))))
local d = sub(hands[i].p, j)
local l = len(d)
local over = (((l - (ARMMAX * 0.96)) * ease(C.hand[i].w)) * C.hand[(1 - i)].plant)
if (over > 0) then local m = mul(d, (-over / l))
board.p = add(board.p, m)
hands[i].p = add(hands[i].p, m)
J.m_forEach(C.foot, function(f, k) feet[k].p = add(feet[k].p, mul(m, ease(f.w))) end)
end
end
end
local fold = 0
for i = 0, 1 do local d = rot(quat.inv(hq), sub(feet[i].p, add(hp, rot(hq, OFFSET[LEG[i].top]))))
local l = math.max(LEGMIN, len(d))
local knee = math.acos(clamp(((((up * up) + (l * l)) - (low * low)) / ((2 * up) * l)), -1, 1))
local a = (math.atan2(d[2], -(d[1])) + knee)
fold = math.max(fold, (if (a < 2.95) then (a - 2.15) else (3.75 - a)))
end
if (fold > 0) then local q = quat.x(-(math.min(0.75, (fold * 0.8))))
hq = qm(hq, q)
reachLegs(2)
end
local spineAt = function() local sq = quat.slerp(hq, cq, 0.5)
local sp = add(hp, rot(hq, OFFSET[B.spine]))
local cp = add(sp, rot(sq, OFFSET[B.chest]))
return {sq = sq, sp = sp, cp = cp} end
local S = spineAt()
local need = 0
local hp0 = hp
local hq0 = hq
local cq0 = cq
local holds = J.m_map({[0] = 0, 1}, function(i) local w = math.max(ease(C.hand[i].w), (if J.T(C.hand[i].plant) then C.hand[i].plant else 0))
need = math.max(need, (if (w > 0.02) then w else 0))
return (if (w > 0.02) then 1 else 0) end)
do local k = 0
local _t4 = false
while true do
if _t4 then k = k + 1 end
_t4 = true
if not ((k < 8) and (need and need ~= 0 and need ~= "")) then break end
do local moved = false
for i = 0, 1 do if not J.T(holds[i]) then continue
end
local A = ARM[i]
local j = add(S.cp, rot(cq, add(OFFSET[A.clav], OFFSET[A.top])))
local d = sub(hands[i].p, j)
local l = len(d)
local over = (l - (ARMMAX * 0.99))
if (over <= 0.001) then continue
end
moved = true
local dir = mul(d, (1 / l))
local lever = sub(j, hp)
local ax = cross(lever, dir)
local al = len(ax)
if (al > 0.02) then local a = math.min(0.35, (((0.75 * over) * al) / ((al * al) + 0.02)))
local turn = quat.axis(mul(ax, (1 / al)), a)
cq = qm(turn, cq)
hq = qm(quat.slerp({[0] = 0, 0, 0, 1}, turn, 0.45), hq)
end
hp = mad(hp, dir, (over * 0.35))
end
if not (moved and moved ~= 0 and moved ~= "") then break
end
reachLegs(2)
S = spineAt() end
end end
if ((need > 0) and (need < 1)) then hp = v3.lerp(hp0, hp, need)
hq = quat.slerp(hq0, hq, need)
cq = quat.slerp(cq0, cq, need)
reachLegs(2)
S = spineAt()
end
P[B.hips] = hp
Q[B.hips] = hq
P[B.spine] = S.sp
Q[B.spine] = S.sq
P[B.chest] = S.cp
Q[B.chest] = cq
P[B.neck] = add(S.cp, rot(cq, OFFSET[B.neck]))
local rel = quat.toVec(qm(quat.inv(cq), C.head))
local rl = len(rel)
if (rl > 1.35) then rel = mul(rel, (1.35 / rl))
end
Q[B.neck] = qm(cq, quat.fromVec(mul(rel, 0.42)))
Q[B.head] = qm(cq, quat.fromVec(rel))
P[B.head] = add(P[B.neck], rot(Q[B.neck], OFFSET[B.head]))
local off = {[0] = 0, 0, 0}
local own = 0
for i = 0, 1 do local L = LEG[i]
local f = C.foot[i]
local ft = feet[i]
local s = side(i)
local a = add(hp, rot(hq, OFFSET[L.top]))
local hf = rot(hq, Z)
local hl = rot(hq, X)
local fq = ft.q
local fp = ft.p
local toe = f.toe
for k = 0, 1 do local ff = rot(fq, Z)
local o = (f.knee * RAD)
local bend = J.m_map({[0] = 0, 1, 2}, function(n) return (((hf[n] * 0.55) + (ff[n] * 0.65)) + ((hl[n] * s) * math.tan(o))) end)
f.way.keep = (k == 1)
twoBone(T, a, fp, up, low, bend, 1, f.way, hq, (11 * dt))
if (k and k ~= 0 and k ~= "") then break
end
local shin = T.d2
local dors = math.asin(clamp(dot(mul(shin, -1), ff), -1, 1))
local over = (dors - 0.6)
if (over < 0.01) then continue
end
local lift = math.min(0.7, (over * 0.8))
local ball = add(fp, rot(fq, {[0] = 0, -ANKLE, 0.115}))
local nq = qm(fq, quat.x(lift))
fp = add(ball, rot(nq, {[0] = 0, ANKLE, -0.115}))
fq = nq
toe = (toe + (lift / RAD))
end
P[L.top] = a
P[L.mid] = T.mid
P[L["end"]] = T["end"]
if (f.w > 0) then local w = ease(f.w)
own = (own + w)
for n = 0, 2 do off[n] = (off[n] + ((T["end"][n] - fp[n]) * w))
end
end
Q[L.top] = aim(T.d1, T.h, L.rt)
Q[L.mid] = aim(T.d2, T.h, L.rm)
Q[L["end"]] = fq
P[L.tip] = add(T["end"], rot(fq, OFFSET[L.tip]))
Q[L.tip] = qm(fq, quat.x((-(clamp(toe, -25, 60)) * RAD)))
end
if (J.T(C.loose) and (own and own ~= 0 and own ~= "")) then local m = mul(off, (1 / math.max(1, own)))
board.p = add(board.p, m)
J.m_forEach(C.hand, function(h, i) if (h.w > 0) then hands[i].p = add(hands[i].p, mul(m, ease(h.w)))
end end)
end
for i = 0, 1 do local a, back
local A = ARM[i]
local h = C.hand[i]
local t = hands[i]
local s = side(i)
local c0 = add(S.cp, rot(cq, OFFSET[A.clav]))
local out0 = norm(OFFSET[A.top])
local want = rot(quat.inv(cq), norm(sub(t.p, c0)))
local sw = quat.toVec(quat.between(out0, norm(v3.lerp(out0, want, 0.5))))
local sl = len(sw)
sw = mul(sw, (if (sl > 0.000001) then (math.min(0.42, (sl * 0.55)) / sl) else 0))
sw[0] = 0
if (want[1] < 0) then sw[2] = (sw[2] * 0.35)
end
local kq = qm(cq, quat.fromVec(sw))
P[A.clav] = c0
Q[A.clav] = kq
a = add(c0, rot(kq, OFFSET[A.top]))
local d = rot(quat.inv(cq), norm(sub(t.p, a)))
back = math.max(0, -(d[2]))
local high = math.max(0, d[1])
local over = math.max(0, (-(d[0]) * s))
local e = h.elbow
local pole = {[0] = (s * ((((0.45 + (0.9 * back)) + (0.8 * high)) + (0.5 * over)) + (0.9 * e))), ((((-0.55 + (0.35 * back)) + (0.35 * high)) + (0.6 * e)) + (0.2 * over)), ((-0.75 + (1.05 * back)) + (0.35 * high))}
twoBone(T, a, t.p, arm, fore, rot(cq, pole), -1, h.way, cq, (11 * dt))
P[A.top] = a
P[A.mid] = T.mid
P[A["end"]] = T["end"]
Q[A.top] = aim(T.d1, T.h, A.rt)
local fq = aim(T.d2, T.h, A.rm)
local loose = qm(fq, qm(quat.axis(A.axis, ((-s * h.twist) * RAD)), quat.z(((-s * h.flex) * RAD))))
local w = math.max(ease(h.w), h.turn)
local hdq = (if (w <= 0) then loose else (if (w >= 1) then t.q else quat.slerp(loose, t.q, w)))
local r = qm(quat.inv(fq), hdq)
if (r[3] < 0) then r = {[0] = -(r[0]), -(r[1]), -(r[2]), -(r[3])}
end
local tw = nearTurn((2 * math.atan2((((r[0] * A.axis[0]) + (r[1] * A.axis[1])) + (r[2] * A.axis[2])), r[3])), (if J.T(h.way.tw) then h.way.tw else 0))
local roll = clamp(tw, -1.9, 1.9)
local most = (17 * dt)
if (h.way.roll ~= nil) then roll = (h.way.roll + clamp((roll - h.way.roll), -most, most))
end
h.way.roll = roll
h.way.tw = clamp(tw, -3.6, 3.6)
Q[A.mid] = qm(fq, quat.axis(A.axis, (roll * 0.5)))
local bend = quat.toVec(qm(quat.axis(A.axis, -tw), r))
local bl = len(bend)
if (bl > 1.25) then bend = mul(bend, (1.25 / bl))
end
if J.T(h.way.bend) then local d = sub(bend, h.way.bend)
local l = len(d)
if (l > most) then bend = add(h.way.bend, mul(d, (most / l)))
end
end
h.way.bend = bend
hdq = qm(fq, qm(quat.axis(A.axis, roll), quat.fromVec(bend)))
Q[A["end"]] = hdq
P[A.tip] = add(T["end"], rot(hdq, OFFSET[A.tip]))
Q[A.tip] = qm(hdq, quat.z(((-s * h.curl) * RAD)))
P[A.thumb] = add(T["end"], rot(hdq, OFFSET[A.thumb]))
Q[A.thumb] = qm(hdq, quat.axis(A.axis, ((s * math.min(35, (h.curl * 0.5))) * RAD)))
end
pose.board.p = J.m_slice(board.p)
pose.board.q = J.m_slice(board.q)
return pose end
add = v3.add
sub = v3.sub
mul = v3.mul
mad = v3.mad
dot = v3.dot
cross = v3.cross
norm = v3.norm
len = v3.len
rot = quat.rot
qm = quat.mul
X = {[0] = 1, 0, 0}
Y = {[0] = 0, 1, 0}
Z = {[0] = 0, 0, 1}
side = function(i) return (if (i and i ~= 0 and i ~= "") then -1 else 1) end
local N = function(l, i) return B[(J.str(l) .. (if (i and i ~= 0 and i ~= "") then "R" else "L"))] end
LEG = J.m_map({[0] = 0, 1}, function(i) return {top = N("thigh", i), mid = N("shin", i), ["end"] = N("foot", i), tip = N("toe", i)} end)
ARM = J.m_map({[0] = 0, 1}, function(i) return {clav = N("clav", i), top = N("arm", i), mid = N("fore", i), ["end"] = N("hand", i), tip = N("fingers", i), thumb = N("thumb", i)} end)
up = LENGTH[B.shinL]
low = LENGTH[B.footL]
LEGMAX = (up + low)
LEGMIN = 0.225
arm = LENGTH[B.foreL]
fore = LENGTH[B.handL]
ARMMAX = (arm + fore)
local restFrame = function(d, bend) local h = norm(cross(d, bend))
return quat.inv(quat.basis(h, d, cross(h, d))) end
for _, L in J.each(LEG) do L.rt = restFrame(norm(OFFSET[L.mid]), Z)
L.rm = restFrame(norm(OFFSET[L["end"]]), Z)
end
for _, A in J.each(ARM) do A.rt = restFrame(norm(OFFSET[A.mid]), Z)
A.rm = restFrame(norm(OFFSET[A["end"]]), Z)
A.axis = norm(OFFSET[A["end"]])
end
aim = function(d, h, rest) return qm(quat.basis(h, d, cross(h, d)), rest) end
soft = function(l, max) local s = (max * 0.93)
return (if (l <= s) then l else (s + (((max * 0.997) - s) * (1 - math.exp((-((l - s)) / ((max * 0.997) - s))))))) end
T = {mid = nil, ["end"] = nil, h = nil, d1 = nil, d2 = nil, bend = 0}
nearTurn = function(a, was) return (a - ((math.floor(((a - was) / (2 * math.pi)) + 0.5) * 2) * math.pi)) end
ease = function(x) return (if (x <= 0) then 0 else (if (x >= 1) then 1 else ((x * x) * (3 - (2 * x))))) end
SOLES = {[0] = {[0] = 0, -ANKLE, (SOLE.heel + 0.01)}, {[0] = 0.035, -ANKLE, 0.1}, {[0] = -0.035, -ANKLE, 0.1}, {[0] = 0, -ANKLE, (SOLE.toe - 0.03)}}
return {solve = solve}
