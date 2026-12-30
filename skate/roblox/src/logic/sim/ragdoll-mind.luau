--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll-mind.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function quat_toVec(q) if (q[3] < 0) then q = {[0] = -(q[0]), -(q[1]), -(q[2]), -(q[3])}
end
local s = J_hypot3(q[0], q[1], q[2])
if (s < 1e-9) then return {[0] = 0, 0, 0}
end
local a = ((2 * math.atan2(s, q[3])) / s)
return {[0] = (q[0] * a), (q[1] * a), (q[2] * a)} end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_invTo(o, q) o[0], o[1], o[2], o[3] = -(q[0]), -(q[1]), -(q[2]), q[3]; return o end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function v3_cross(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local _quat_fromVecTo1 = {[0] = 0, 0, 0, 0}
local function quat_fromVecTo(o, v) local a = v3_len(v)
if (a < 1e-9) then o[0], o[1], o[2], o[3] = 0, 0, 0, 1; return o else return quat_axisTo(o, J_set3(_quat_fromVecTo1, (v[0] / a), (v[1] / a), (v[2] / a)), a) end end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function J_under(v) return math.ceil(v) - 1 end
local function v3_flat(a, n) local d = v3_dot(a, n)
return {[0] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d))} end
local function v3_addTo(o, a, b) o[0], o[1], o[2] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2]); return o end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local function v3_madTo(o, a, b, s) o[0], o[1], o[2] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s)); return o end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local function quat_basis(x, y, z) local t = ((x[0] + y[1]) + z[2])
if (t > 0) then local s = (math.sqrt((t + 1)) * 2)
return {[0] = ((y[2] - z[1]) / s), ((z[0] - x[2]) / s), ((x[1] - y[0]) / s), (s / 4)}
end
if ((x[0] > y[1]) and (x[0] > z[2])) then local s = (math.sqrt((((1 + x[0]) - y[1]) - z[2])) * 2)
return {[0] = (s / 4), ((y[0] + x[1]) / s), ((z[0] + x[2]) / s), ((y[2] - z[1]) / s)}
end
if (y[1] > z[2]) then local s = (math.sqrt((((1 + y[1]) - x[0]) - z[2])) * 2)
return {[0] = ((y[0] + x[1]) / s), (s / 4), ((z[1] + y[2]) / s), ((z[0] - x[2]) / s)}
end
local s = (math.sqrt((((1 + z[2]) - x[0]) - y[1])) * 2)
return {[0] = ((z[0] + x[2]) / s), ((z[1] + y[2]) / s), (s / 4), ((x[1] - y[0]) / s)} end
local _quat_look1 = {[0] = 0, 0, 0, 0}
local function quat_look(fwd, up) local y = v3_norm(up)
local x = v3_norm(v3_crossTo(_quat_look1, y, fwd))
return quat_basis(x, y, v3_crossTo(_quat_look1, x, y)) end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _s4 = {[0] = 0, 0, 0, 0}
local _s5 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local rng = _t1.rng
local _t2 = require(script.Parent.Parent.sim["ragdoll-body"])
local P = _t2.P
local J_ = _t2.J
local joints = _t2.joints
local DEG = (3.141592653589793 / 180)
local THICK = 0.035
local SHAPE = {flail = {back = 8, neck = 5, hip = {[0] = 48, 18}, spread = 14, knee = {[0] = 62, 40}, foot = 12, elbow = 38}, front = {back = -4, neck = -34, hip = {[0] = 22, 8}, spread = 9, knee = {[0] = 38, 20}, foot = 20, elbow = 26}, behind = {back = 42, neck = 40, hip = {[0] = 58, 42}, spread = 12, knee = {[0] = 66, 48}, foot = 0, elbow = 24}, side = {back = 24, neck = 10, hip = {[0] = 55, 34}, spread = 8, knee = {[0] = 72, 48}, foot = 8, elbow = 40}, feet = {back = 22, neck = 8, hip = {[0] = 46, 34}, spread = 11, knee = {[0] = 50, 38}, foot = -8, elbow = 34}, curl = {back = 52, neck = 42, hip = {[0] = 96, 78}, spread = 6, knee = {[0] = 104, 88}, foot = 12, elbow = 112}, slide = {back = 26, neck = 26, hip = {[0] = 48, 26}, spread = 12, knee = {[0] = 58, 34}, foot = 12, elbow = 62}, loose = {back = 10, neck = 6, hip = {[0] = 24, 12}, spread = 12, knee = {[0] = 32, 18}, foot = 22, elbow = 34}, sit = {back = 22, neck = 20, hip = {[0] = 62, 58}, spread = 14, knee = {[0] = 138, 136}, foot = 42, elbow = 40}, kneel = {back = 2, neck = 10, hip = {[0] = 6, 2}, spread = 13, knee = {[0] = 114, 110}, foot = 40, elbow = 48}}
local KEYS = J.keys(SHAPE.loose)
local CAUSES = {slam = {tone = 0.8, trip = 1, legs = 0}, slide = {tone = 0.9, trip = -1.8, legs = 1}, hang = {tone = 0.75, trip = 3, legs = -0.6}, shoot = {tone = 0.85, trip = -3, legs = 1.2}, air = {tone = 1, trip = 0, legs = 0}, knees = {tone = 1, trip = 0, legs = 0, knees = true}, out = {tone = 0.12, trip = 1, legs = 0}}
J.assign(CAUSES, J.all({stairs = CAUSES.hang, rail = CAUSES.hang, uncaught = CAUSES.shoot, sideways = CAUSES.hang, tilt = CAUSES.slam, grab = CAUSES.slam, balance = CAUSES.slam, wall = {tone = 0.7, trip = -0.8, legs = 0}, manual = CAUSES.shoot, fall = CAUSES.slam, asked = CAUSES.air}, {"stairs", "rail", "uncaught", "sideways", "tilt", "grab", "balance", "manual", "fall", "asked"}))
local function createMind(_t3) local S = _t3.S
local world = _t3.world
local M = {t = 0, tone = 1, stage = "brace", knees = false, hitT = -1, base = 1, relax = 0, still = 0, aim = nil}
local now = J.assign({}, SHAPE.loose, {hip = {[0] = 0, 0}, knee = {[0] = 0, 0}})
local nj = J_len(joints)
local want = J.zeros((nj * 3))
local force = J.zeros(nj)
local from = J.m_map(joints, function(j) return j.parent end)
local to = J.m_map(joints, function(j) return j.child end)
local thick = J.m_map(joints, function(j) return (j.most * (if ((j.child == P.neck) or (j.child == P.head)) then 0.12 else THICK)) end)
local a = {[0] = 0, 0, 0}
local rand = rng(1)
local swap = 0
local reach = 0
local whirl = 0
local wild = {[0] = 0, 0, 0, 0}
local look = 0
local uprightWant = nil
local steadyMost = 0
local away = 0
local lost = 0
local stopped = 0
local high = 9
local onFeet = 0
local read
M.start = function(o) local S = S
local M = M
local now = now
local seed = J.int(math.floor(((((((S.X[0] * 73) + (S.X[2] * 131)) + (S.V[0] * 977)) + (S.V[2] * 577)) + (S.V[1] * 311)) * 100) + 0.5))
rand = rng(seed)
swap = (if (rand() < 0.5) then 0 else 1)
wild = {[0] = rand(), rand(), rand(), (rand())}
M.t = 0
stopped = 0
onFeet = 0
high = 9
M.hitT = -1
M.tone = o.tone; M.base = M.tone
M.knees = (not not J_T(o.knees))
M.relax = 0
M.still = 0
M.stage = "brace"
M.aim = nil
reach = 0
whirl = (wild[0] * 6)
look = 0
steadyMost = 0
away = 0
lost = 0
now.back = (read("spine")[0] + (S.bend(J_.chest)[0] / DEG))
now.neck = (read("neck")[0] + (S.bend(J_.head)[0] / DEG))
now.hip = {[0] = read("thighL")[0], read("thighR")[0]}
now.knee = {[0] = read("shinL")[0], read("shinR")[0]}
if (swap and swap ~= 0 and swap ~= "") then J.m_reverse(now.hip)
J.m_reverse(now.knee)
end
now.foot = read("footL")[0]
now.elbow = ((read("foreL")[0] + (S.bend(J_.foreR)[0] / DEG)) / 2)
now.spread = 10 end
read = function(n) local v = S.bend(J_[n])
return {[0] = (v[0] / DEG), (v[1] / DEG), (v[2] / DEG)} end
local function q4(i) return {[0] = S.Q[(i * 4)], S.Q[((i * 4) + 1)], S.Q[((i * 4) + 2)], S.Q[((i * 4) + 3)]} end
local set
local function turnTo(j, to, quick, share) local e = quat_toVec(quat_mulTo(_s1, to, quat_invTo(_s2, q4(joints[j].child))))
set(j, e, quick, share) end
set = function(j, e, quick, share) local k = quick
local l = (v3_len(e) * k)
if (l > 14) then k = (k * (14 / l))
end
want[(j * 3)] = (e[0] * k)
want[((j * 3) + 1)] = (e[1] * k)
want[((j * 3) + 2)] = (e[2] * k)
force[j] = (joints[j].most * share) end
local function pointTo(j, d, quick, share) local n = joints[j]
S.axis(n.child, n.axis, a)
local x = v3_cross(a, d)
local s = v3_len(x)
local an = math.atan2(s, v3_dot(a, d))
set(j, (if (s > 0.000001) then v3_mul(x, (an / s)) else {[0] = 0, 0, 0}), quick, share) end
local function bent(j, f, s, t) if s == nil then s = 0 end
if t == nil then t = 0 end
local n = joints[j]
local v = {[0] = (((n.u[0] * f) * DEG) + ((n.w[0] * s) * DEG)), (((n.u[1] * f) * DEG) + ((n.w[1] * s) * DEG)), (((n.u[2] * f) * DEG) + ((n.w[2] * s) * DEG))}
return quat_mul(q4(n.parent), quat_mulTo(_s1, quat_mulTo(_s2, quat_fromVecTo(_s3, v), quat_axisTo(_s4, n.centre, (t * DEG))), n.ref)) end
M.think = function(info, dt) local M = M
local S = S
local SHAPE = SHAPE
local KEYS = KEYS
local now = now
local nj = nj
local want = want
local force = force
M.t = (M.t + dt)
local t = M.t
local mid = info.mid
local vel = info.vel
local speed = info.speed
local up = S.axis(P.chest, {[0] = 0, 1, 0}, {[0] = 0, 0, 0})
local front = S.axis(P.chest, {[0] = 0, 0, 1}, {[0] = 0, 0, 0})
if ((function() local _t4 = look; look = _t4 - 1; return _t4 end)() <= 0) then look = 3
local g = nil
local d
if (speed > 0.6) then local ahead = _clamp((0.12 + (0.02 * speed)), 0.12, 0.3)
d = v3_norm(J_set3(_s1, vel[0], (vel[1] - (9.81 * ahead)), vel[2]))
g = world.ray(mid, d, math.max(2.2, (speed * 0.7)))
end
local straight = world.ray(mid, {[0] = 0, -1, 0}, 30)
high = (if (straight and straight ~= 0 and straight ~= "") then straight.t else 9)
if ((straight and straight ~= 0 and straight ~= "") and (not (g and g ~= 0 and g ~= "") or (((g.n[1] > 0.5) and (straight.t < 1.3)) and (g.t > (straight.t * 2.2))))) then g = straight
d = {[0] = 0, -1, 0}
end
M.aim = (if (g and g ~= 0 and g ~= "") then {p = g.p, n = g.n, d = d, far = g.t, t = (g.t / math.max(1, (-((((vel[0] * d[0]) + (vel[1] * d[1])) + (vel[2] * d[2]))) * -1)))} else nil)
end
local A = M.aim
local n = (if (A and A ~= 0 and A ~= "") then A.n else {[0] = 0, 1, 0})
local soon = (if (A and A ~= 0 and A ~= "") then A.t else 9)
if ((M.hitT < 0) and (info.bodyT < 0.03)) then M.hitT = t
end
local since = (if (M.hitT < 0) then -1 else (t - M.hitT))
local grounded = (info.anyT < 0.12)
if (since >= 0) then local calm = (1 - _smooth(0.7, 3.2, speed))
M.relax = _clamp((M.relax + (dt * (0.35 + (2.2 * calm)))), 0, 1.6)
M.tone = (M.base * math.exp((-2.1 * math.max(0, (M.relax - 0.15)))))
else M.tone = M.base
end
local s
local arms
local quick = 9
local down = (if (A and A ~= 0 and A ~= "") then v3_mul(n, -1) else {[0] = 0, -1, 0})
local f = v3_dot(front, down)
local feetFirst = -(v3_dot(up, down))
if J_T(M.knees) then s = (if (away > 0.5) then SHAPE.sit else SHAPE.kneel)
arms = (if (away > 0.5) then "none" else "balance")
M.stage = "knees"
elseif (since < 0) then if ((soon > 0.5) and not grounded) then s = SHAPE.flail
arms = "whirl"
M.stage = "flail"
else s = (if ((feetFirst > 0.72) and not grounded) then SHAPE.feet else (if (f > 0.35) then SHAPE.front else (if (f < -0.35) then SHAPE.behind else SHAPE.side)))
arms = "reach"
M.stage = "brace"
end
elseif ((since < 0.16) and (f > 0.2)) then s = SHAPE.front
arms = "reach"
M.stage = "brace"
elseif ((M.tone > (0.28 * M.base)) and (speed > 1.2)) then local rolling = ((J_hypot3(S.W[(P.chest * 3)], S.W[((P.chest * 3) + 1)], S.W[((P.chest * 3) + 2)]) > 2.6) or (not grounded))
s = (if rolling then SHAPE.curl else SHAPE.slide)
arms = (if rolling then "cover" else "spread")
M.stage = (if rolling then "curl" else "slide")
quick = 7
else s = SHAPE.loose
arms = "none"
M.stage = "loose"
quick = 4
end
for _, k in J_each(KEYS) do if (J.typeof(s[k]) == "number") then now[k] = _damp(now[k], s[k], quick, dt)
else for i = 0, 1 do now[k][i] = _damp(now[k][i], s[k][i], quick, dt)
end
end
end
if (M.stage == "flail") then whirl = (whirl + (dt * (7 + (3 * wild[1]))))
end
onFeet = (if (((grounded and (high > 0.5)) and not J_T(M.knees)) and (arms ~= "whirl")) then (onFeet + dt) else math.max(0, (onFeet - (dt * 3))))
local legs = math.max(0.012, math.exp((-5 * math.max(0, (onFeet - 0.22)))))
local T = M.tone
local go = (if (arms == "none") then 3.5 else 11)
local core = (0.1 + (0.9 * T))
local soft = (0.035 + (0.965 * T))
local lean = ((wild[1] - 0.5) * 16)
turnTo(J_.spine, bent(J_.spine, (now.back * 0.52), (lean * 0.4)), go, core)
turnTo(J_.chest, bent(J_.chest, (now.back * 0.48), (lean * 0.6)), go, core)
local side = ((wild[2] - 0.5) * (if ((M.stage == "brace") and (f > 0)) then 70 else 20))
turnTo(J_.neck, bent(J_.neck, (now.neck * 0.55), 0, (side * 0.5)), go, (0.12 + (0.88 * T)))
turnTo(J_.head, bent(J_.head, (now.neck * 0.45), 0, (side * 0.5)), go, (0.12 + (0.88 * T)))
local cyc = (if (M.stage == "flail") then (math.sin((whirl * 0.8)) * 22) else 0)
for i = 0, 1 do local l = (if (i and i ~= 0 and i ~= "") then "R" else "L")
local k = J.bxor(i, swap)
local o = (if (i and i ~= 0 and i ~= "") then 1 else -1)
turnTo(J_[("thigh" .. l)], bent(J_[("thigh" .. l)], (now.hip[k] + (if (k ~= 0) then -cyc else cyc)), (now.spread * o)), go, (soft * legs))
turnTo(J_[("shin" .. l)], bent(J_[("shin" .. l)], math.max(4, (now.knee[k] + ((if (k ~= 0) then cyc else -cyc) * 0.7)))), go, (soft * legs))
turnTo(J_[("foot" .. l)], bent(J_[("foot" .. l)], now.foot), go, (0.06 + (0.9 * T)))
end
reach = _damp(reach, (if (arms == "reach") then 1 else 0), 14, dt)
local right = S.axis(P.chest, {[0] = -1, 0, 0}, {[0] = 0, 0, 0})
for i = 0, 1 do local l = (if (i and i ~= 0 and i ~= "") then "R" else "L")
local o = (if (i and i ~= 0 and i ~= "") then 1 else -1)
local ja = J_[("arm" .. l)]
local jf = J_[("fore" .. l)]
local out = v3_mul(right, o)
local d
local bend = now.elbow
local share = soft
local function local_(x, y, z) return v3_norm(S.axis(P.chest, {[0] = (x * -o), y, z}, {[0] = 0, 0, 0})) end
if (arms == "reach") then local way = v3_flat(vel, n)
local w = v3_len(way)
d = v3_norm(v3_addTo(_s1, v3_addTo(_s2, down, v3_mulTo(_s3, out, (if (f > -0.2) then 0.34 else 0.62))), v3_addTo(_s3, v3_mulTo(_s4, way, (0.45 / math.max(2, w))), v3_mulTo(_s5, up, (0.16 * (if (f > 0) then 1 else -0.6))))))
elseif (arms == "whirl") then local g = (whirl + (if (i and i ~= 0 and i ~= "") then (3.141592653589793 * 0.8) else 0))
d = local_(0.8, (0.25 + (0.55 * math.sin(g))), (0.25 + (0.5 * math.cos(g))))
elseif (arms == "cover") then d = local_(0.22, -0.42, 0.88)
elseif (arms == "spread") then d = v3_norm(v3_addTo(_s1, (if (f > 0) then local_(0.62, 0.15, 0.55) else local_(0.85, -0.25, 0.15)), v3_mulTo(_s2, down, (if (f > 0) then 0.35 else 0.7))))
elseif (arms == "balance") then d = local_(0.8, (-0.38 + (0.08 * math.sin(((t * 5) + (i * 2))))), (0.3 - (0.1 * i)))
else d = v3_norm(v3_addTo(_s1, local_(0.62, -0.72, 0.3), v3_mulTo(_s2, down, 0.4)))
share = (share * 0.35)
end
pointTo(ja, d, (go * 1.1), share)
turnTo(jf, bent(jf, bend, 0, (if (arms == "reach") then ((25 * o) * -1) else 0)), (go * 1.1), share)
turnTo(J_[("hand" .. l)], bent(J_[("hand" .. l)], ((if (arms == "reach") then -50 else 12) * o)), go, (0.15 + (0.85 * T)))
end
M.still = (if ((((if J_T(M.knees) then (away > 0.8) else (since >= 0)) and (high < 0.5)) and (speed < 0.35)) and (info.anyT < 0.05)) then math.min(1, (M.still + (dt * 2.2))) else math.max(0, (M.still - (dt * 6))))
if (M.still > 0) then for j = 0, J_under(nj) do for k = 0, 2 do want[((j * 3) + k)] = (want[((j * 3) + k)] * (1 - M.still))
end
force[j] = math.max(force[j], ((joints[j].most * (if J_T(M.knees) then 0.5 else 0.16)) * M.still))
end
end
stopped = (if (M.still >= 1) then (stopped + dt) else 0)
M.done = (stopped > 0.7)
uprightWant = nil
if J_T(M.knees) then away = _damp(away, _smooth(1.3, 0.4, speed), 4, dt)
if (grounded or (soon < 0.25)) then local flat = v3_flat(vel, n)
local way = (if (v3_len(flat) > 0.5) then v3_norm(flat) else v3_norm(v3_flatTo(_s1, front, n)))
local back = v3_norm(v3_madTo(_s1, n, way, (((-0.3 - (0.03 * speed)) * (1 - away)) + (0.3 * away))))
uprightWant = quat_look(way, back)
steadyMost = (420 - (260 * away))
lost = (if (grounded and (v3_dot(S.axis(P.hips, {[0] = 0, 1, 0}, {[0] = 0, 0, 0}), back) < 0.45)) then (lost + dt) else 0)
if (((lost > 0.35) or (info.headT < 0.05)) or ((grounded and (A and A ~= 0 and A ~= "")) and (v3_dot(v3_subTo(_s1, J_set3(_s2, S.X[0], S.X[1], S.X[2]), A.p), n) < 0.13))) then M.knees = false
M.hitT = t
uprightWant = nil
end
end
end end
M.pull = function(h) local nj = nj
local S = S
local from = from
local to = to
local want = want
local force = force
local thick = thick
for j = 0, J_under(nj) do local k = (j * 3)
S.muscle(from[j], to[j], want[k], want[(k + 1)], want[(k + 2)], force[j], thick[j], h)
end
if (uprightWant and uprightWant ~= 0 and uprightWant ~= "") then for _, _t5 in J_next, {[0] = {[0] = P.hips, 1}, {[0] = P.chest, 0.6}}, -1 do local i, share = _t5[0], _t5[1]
local e = quat_toVec(quat_mulTo(_s1, uprightWant, quat_invTo(_s2, q4(i))))
S.steady(i, (e[0] * 8), (e[1] * 8), (e[2] * 8), (steadyMost * share), h)
end
end end
return M end
return {CAUSES = CAUSES, createMind = createMind}
