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
local twoBone, place, clearDeck, keepOff, solve, add, sub, mul, mad, dot, cross, norm, len, rot, qm, X, Y, Z, DOWN, side, LEG, ARM, up, low, LEGMAX, LEGMIN, arm, fore, ARMMAX, aim, soft, T, nearTurn, ease, SOLES
twoBone = function(out, a, t, l1, l2, bend, sgn, way, frame, most) local d = sub(t, a)
local l = J.either(len(d), 0.000001)
d = mul(d, (1 / l))
local L = clamp(soft(l, (l1 + l2)), (if (l1 > 0.35) then LEGMIN else 0.155), (l1 + l2))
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
clearDeck = function(f, board, inv, way, k, dt) local push = 0
local over = true
local n = rot(board.q, Y)
if (n[1] > 0.35) then for _, s in J.each(SOLES) do local c = rot(inv, sub(add(f.p, rot(f.q, s)), board.p))
local d = (deckTop(c[2]) - c[1])
if (d > 0.02) then over = false
end
if (((d <= 0) or (math.abs(c[0]) > (DECK.half + 0.01))) or (math.abs(c[2]) > DECK.tip)) then continue
end
if (J.T(way.over) and (d < 0.16)) then push = math.max(push, d)
elseif (d < 0.1) then push = math.max(push, (d * (1 - smooth(0.06, 0.1, d))))
end
end
else over = false
end
way.over = (if (over and over ~= 0 and over ~= "") then over else (if J.T(way.over) then (push > 0) else way.over))
local o = mul((if J.T(way.out) then way.out else {[0] = 0, 0, 0}), math.exp((-14 * dt)))
local less = (push - dot(o, n))
way.out = (if ((less > 0) and (push > 0)) then mad(o, n, less) else o)
f.p = add(f.p, v3.lerp(mul(n, push), way.out, k)) end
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
local asks, most
local P = pose.p
local Q = pose.q
local board = C.board
local inv = quat.inv(board.q)
local lean = (if J.T(C.air) then 1 else clamp((3 * math.max((C.hand[0].plant * ease(C.hand[1].grip)), (C.hand[1].plant * ease(C.hand[0].grip))))))
local slack = (if (C.loose == nil) then lean else (C.loose + clamp((lean - C.loose), (-10 * dt), (10 * dt))))
C.loose = slack
local feet = J.m_map(C.foot, function(f) return place(f, board) end)
local hands = J.m_map(C.hand, function(h) return place(h, board) end)
local level = rot(board.q, Y)[1]
J.m_forEach(C.hand, function(h, i) local k = ((1 - ease(h.grip)) * (1 - (if J.T(h.plant) then h.plant else 0)))
if (k > 0) then keepOff(hands[i], C, k)
end end)
local hp = J.m_slice(C.hips.p)
local hq = C.hips.q
local cq = C.chest
local reachLegs = function(n) for k = 0, J.under(n) do for i = 0, 1 do local s = add(hp, rot(hq, OFFSET[LEG[i].top]))
local d = sub(feet[i].p, s)
local l = J.either(len(d), 0.000001)
local hold = (if J.T(C.foot[i].plant) then 1 else (0.55 + (0.45 * ease(C.foot[i].grip))))
if (l > (LEGMAX * 0.985)) then hp = mad(hp, d, (((l - (LEGMAX * 0.985)) / l) * hold))
elseif (l < LEGMIN) then hp = mad(hp, d, (((l - LEGMIN) / l) * hold))
end
end
end end
reachLegs(4)
local shoulder = function(i) local sq = quat.slerp(hq, cq, 0.5)
return add(add(hp, rot(hq, OFFSET[B.spine])), add(rot(sq, OFFSET[B.chest]), rot(cq, add(OFFSET[ARM[i].clav], OFFSET[ARM[i].top])))) end
local shift = function(m) board.p = add(board.p, m)
J.m_forEach(C.hand, function(h, n) if (h.grip > 0) then hands[n].p = add(hands[n].p, mul(m, ease(h.grip)))
end end)
J.m_forEach(C.foot, function(f, n) feet[n].p = add(feet[n].p, mul(m, ease(f.grip))) end) end
local fetch = function(i, most, k) local d = sub(hands[i].p, shoulder(i))
local l = len(d)
local over = ((l - most) * k)
if (over > 0) then shift(mul(d, (-over / l)))
end end
for i = 0, 1 do if ((C.hand[i].grip > 0) and (C.hand[(1 - i)].plant > 0)) then fetch(i, (ARMMAX * 0.96), (ease(C.hand[i].grip) * C.hand[(1 - i)].plant))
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
local hp0 = hp
local hq0 = hq
local cq0 = cq
local bendTo = function(one, two) hp = hp0
hq = hq0
cq = cq0
S = spineAt()
for k = 0, 7 do local moved = false
for i = 0, 1 do if not J.T((if (i and i ~= 0 and i ~= "") then two else one)) then continue
end
local A = ARM[i]
local j = add(S.cp, rot(cq, add(OFFSET[A.clav], OFFSET[A.top])))
local d = sub(hands[i].p, j)
local l = len(d)
local over = (l - (ARMMAX * 0.99))
if (over <= 0) then continue
end
if (over > 0.001) then moved = true
end
local dir = mul(d, (1 / l))
local lever = sub(j, hp)
local ax = cross(lever, dir)
local al = len(ax)
if (al > 0.0001) then local a = math.min(0.35, (((0.75 * over) * al) / ((al * al) + 0.02)))
local turn = quat.axis(mul(ax, (1 / al)), a)
cq = qm(turn, cq)
hq = qm(quat.slerp({[0] = 0, 0, 0, 1}, turn, 0.45), hq)
end
hp = mad(hp, dir, (over * 0.35))
end
if not (moved and moved ~= 0 and moved ~= "") then break
end
reachLegs(2)
S = spineAt()
end end
asks = J.m_map({[0] = 0, 1}, function(i) return math.max((ease(C.hand[i].grip) * (1 - J.either(C.hand[(1 - i)].plant, 0))), (if J.T(C.hand[i].plant) then C.hand[i].plant else 0)) end)
most = math.max(asks[0], asks[1])
local least = math.min(asks[0], asks[1])
if (most > 0) then local i = (if (asks[0] >= asks[1]) then 0 else 1)
local share = (least / most)
if (share < 1) then bendTo((i == 0), (i == 1))
end
local hp1 = hp
local hq1 = hq
local cq1 = cq
if (share > 0) then bendTo(true, true)
if (share < 1) then hp = v3.lerp(hp1, hp, share)
hq = quat.slerp(hq1, hq, share)
cq = quat.slerp(cq1, cq, share)
end
end
if (most < 1) then hp = v3.lerp(hp0, hp, most)
hq = quat.slerp(hq0, hq, most)
cq = quat.slerp(cq0, cq, most)
end
if ((most < 1) or ((share > 0) and (share < 1))) then reachLegs(2)
end
if (slack > 0) then for n = 0, 1 do if (C.hand[n].grip > 0) then fetch(n, (ARMMAX * 0.99), (ease(C.hand[n].grip) * slack))
end
end
for n = 0, 3 do local k = math.fmod(n, 2)
local d = sub(feet[k].p, add(hp, rot(hq, OFFSET[LEG[k].top])))
local l = J.either(len(d), 0.000001)
if (l < LEGMIN) then shift(mul(d, ((((LEGMIN - l) / l) * slack) * ease(C.foot[k].grip))))
end
end
end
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
J.m_forEach(C.foot, function(f, i) if (f.w < 1) then clearDeck(feet[i], board, inv, f.way, (1 - ease(f.w)), dt)
else f.way.over = true
f.way.out = nil
end end)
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
local d = rot(quat.inv(hq), norm(sub(fp, a)))
local kf = (if (d[1] > 0.98) then hf else rot(hq, rot(quat.between(DOWN, d), Z)))
local bend = J.m_map({[0] = 0, 1, 2}, function(n) return ((((hf[n] * 0.55) + (kf[n] * 0.2)) + (ff[n] * 0.65)) + ((hl[n] * s) * math.tan(o))) end)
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
if (f.grip > 0) then local w = ease(f.grip)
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
if ((slack > 0) and (own and own ~= 0 and own ~= "")) then local m = mul(off, (slack / math.max(1, own)))
board.p = add(board.p, m)
J.m_forEach(C.hand, function(h, i) if (h.grip > 0) then hands[i].p = add(hands[i].p, mul(m, ease(h.grip)))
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
local w = math.max(ease(h.grip), h.turn)
local hdq = (if (w <= 0) then loose else (if (w >= 1) then t.q else quat.slerp(loose, t.q, w)))
local r = qm(quat.inv(fq), hdq)
if (r[3] < 0) then r = {[0] = -(r[0]), -(r[1]), -(r[2]), -(r[3])}
end
local tw = nearTurn((2 * math.atan2((((r[0] * A.axis[0]) + (r[1] * A.axis[1])) + (r[2] * A.axis[2])), r[3])), (if J.T(h.way.tw) then h.way.tw else 0))
local roll = clamp(tw, -1.9, 1.9)
local most = (14 * dt)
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
DOWN = {[0] = 0, -1, 0}
side = function(i) return (if (i and i ~= 0 and i ~= "") then -1 else 1) end
local N = function(l, i) return B[(J.str(l) .. (if (i and i ~= 0 and i ~= "") then "R" else "L"))] end
LEG = J.m_map({[0] = 0, 1}, function(i) return {top = N("thigh", i), mid = N("shin", i), ["end"] = N("foot", i), tip = N("toe", i)} end)
ARM = J.m_map({[0] = 0, 1}, function(i) return {clav = N("clav", i), top = N("arm", i), mid = N("fore", i), ["end"] = N("hand", i), tip = N("fingers", i), thumb = N("thumb", i)} end)
up = LENGTH[B.shinL]
low = LENGTH[B.footL]
LEGMAX = (up + low)
LEGMIN = 0.24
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
