--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll-body.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function v3_flatTo(o, a, n) local d = v3_dot(a, n)
o[0], o[1], o[2] = (a[0] - (n[0] * d)), (a[1] - (n[1] * d)), (a[2] - (n[2] * d)); return o end
local function v3_cross(a, b) return {[0] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0]))} end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_axisTo(o, a, r) local s = math.sin((r / 2))
o[0], o[1], o[2], o[3] = (a[0] * s), (a[1] * s), (a[2] * s), math.cos((r / 2)); return o end
local function v3_crossTo(o, a, b) o[0], o[1], o[2] = ((a[1] * b[2]) - (a[2] * b[1])), ((a[2] * b[0]) - (a[0] * b[2])), ((a[0] * b[1]) - (a[1] * b[0])); return o end
local _k1 = {[0] = 1, 0, 0}
local _k2 = {[0] = 0, 1, 0}
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function quat_normTo(o, q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
o[0], o[1], o[2], o[3] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l); return o end
local function J_set4(o, a, b, c, d) o[0], o[1], o[2], o[3] = a, b, c, d; return o end
local _quat_betweenTo1 = {[0] = 0, 0, 0, 0}
local function quat_betweenTo(o, a, b) local d = v3_dot(a, b)
if (d < -0.999999) then local n = v3_norm((if (math.abs(a[0]) < 0.9) then v3_crossTo(_quat_betweenTo1, a, _k1) else v3_crossTo(_quat_betweenTo1, a, _k2)))
o[0], o[1], o[2], o[3] = n[0], n[1], n[2], 0; return o
end
local c = v3_cross(a, b)
return quat_normTo(o, J_set4(_quat_betweenTo1, c[0], c[1], c[2], (1 + d))) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local _k3 = {[0] = 0, 0, 1}
local _k4 = {[0] = 0, 0, (-1)}
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local B = _t2.B
local REST = _t2.REST
local DEG = (3.141592653589793 / 180)
local function at(a, b, t) return v3_lerp(REST[B[a]], REST[B[b]], t) end
local PARTS = {[0] = "hips", "spine", "chest", "neck", "head", "armL", "foreL", "handL", "armR", "foreR", "handR", "thighL", "shinL", "footL", "thighR", "shinR", "footR"}
local P = J.fromEntries(J.m_map(PARTS, function(n, i) return {[0] = n, i} end))
local KIND = J.m_map(PARTS, function(n) return ({hips = "hips", spine = "back", chest = "chest", neck = "head", head = "head", arm = "arm", fore = "arm", hand = "hand", thigh = "leg", shin = "leg", foot = "foot"})[J.m_replace(n, J.regex("[LR]$", ""), "")] end)
local function mir(p) return {[0] = -(p[0]), p[1], p[2]} end
local function both(list, name) return J.m_flatMap(list, function(e) return {[0] = J.join({[0] = (J.str(name) .. "L")}, J.list(e)), {[0] = (J.str(name) .. "R"), mir(e[0]), e[1], e[2]}} end) end
local HAND = v3_norm(v3_subTo(_s1, REST[B.fingersL], REST[B.handL]))
local function alongHand(d) return v3_mad(REST[B.handL], HAND, d) end
local FOOT = REST[B.footL]
local function underFoot(x, y, z) return {[0] = (FOOT[0] + x), y, (FOOT[2] + z)} end
local SHOE = 0.75
local CLOTH = 0.5
local SKIN = 0.6
local cover = J.join({[0] = {[0] = "hips", {[0] = 0.085, 0.96, -0.005}, 0.105, CLOTH}}, {[0] = {[0] = "hips", {[0] = -0.085, 0.96, -0.005}, 0.105, CLOTH}}, {[0] = {[0] = "hips", {[0] = 0.06, 0.905, -0.035}, 0.095, CLOTH}}, {[0] = {[0] = "hips", {[0] = -0.06, 0.905, -0.035}, 0.095, CLOTH}}, {[0] = {[0] = "spine", {[0] = 0.055, 1.1, -0.005}, 0.108, CLOTH}}, {[0] = {[0] = "spine", {[0] = -0.055, 1.1, -0.005}, 0.108, CLOTH}}, {[0] = {[0] = "spine", {[0] = 0.06, 1.19, -0.01}, 0.108, CLOTH}}, {[0] = {[0] = "spine", {[0] = -0.06, 1.19, -0.01}, 0.108, CLOTH}}, {[0] = {[0] = "chest", {[0] = 0.075, 1.29, -0.015}, 0.112, CLOTH}}, {[0] = {[0] = "chest", {[0] = -0.075, 1.29, -0.015}, 0.112, CLOTH}}, {[0] = {[0] = "chest", {[0] = 0.085, 1.38, -0.015}, 0.108, CLOTH}}, {[0] = {[0] = "chest", {[0] = -0.085, 1.38, -0.015}, 0.108, CLOTH}}, {[0] = {[0] = "chest", {[0] = 0.165, 1.435, -0.018}, 0.062, CLOTH}}, {[0] = {[0] = "chest", {[0] = -0.165, 1.435, -0.018}, 0.062, CLOTH}}, {[0] = {[0] = "neck", {[0] = 0, 1.55, -0.015}, 0.056, SKIN}}, {[0] = {[0] = "head", {[0] = 0, 1.7, 0}, 0.1, SKIN}}, {[0] = {[0] = "head", {[0] = 0, 1.64, 0.045}, 0.068, SKIN}}, {[0] = {[0] = "head", {[0] = 0.07, 1.675, 0}, 0.05, SKIN}}, {[0] = {[0] = "head", {[0] = -0.07, 1.675, 0}, 0.05, SKIN}}, J.list(both({[0] = {[0] = at("armL", "foreL", 0.3), 0.052, CLOTH}, {[0] = at("armL", "foreL", 0.65), 0.047, CLOTH}, {[0] = at("armL", "foreL", 1), 0.042, CLOTH}}, "arm")), J.list(both({[0] = {[0] = at("foreL", "handL", 0.3), 0.042, SKIN}, {[0] = at("foreL", "handL", 0.62), 0.037, SKIN}, {[0] = at("foreL", "handL", 0.93), 0.032, SKIN}}, "fore")), J.list(both({[0] = {[0] = alongHand(0.055), 0.03, SKIN}, {[0] = alongHand(0.105), 0.024, SKIN}, {[0] = alongHand(0.145), 0.02, SKIN}}, "hand")), J.list(both({[0] = {[0] = at("thighL", "shinL", 0.14), 0.086, CLOTH}, {[0] = at("thighL", "shinL", 0.4), 0.08, CLOTH}, {[0] = at("thighL", "shinL", 0.64), 0.072, CLOTH}, {[0] = at("thighL", "shinL", 0.85), 0.064, CLOTH}}, "thigh")), J.list(both({[0] = {[0] = at("shinL", "footL", 0.01), 0.058, CLOTH}, {[0] = at("shinL", "footL", 0.2), 0.057, CLOTH}, {[0] = at("shinL", "footL", 0.4), 0.055, CLOTH}, {[0] = at("shinL", "footL", 0.6), 0.049, CLOTH}, {[0] = at("shinL", "footL", 0.8), 0.044, CLOTH}}, "shin")), J.list(both({[0] = {[0] = underFoot(0, 0.043, -0.042), 0.043, SHOE}, {[0] = underFoot(0.004, 0.048, 0.03), 0.047, SHOE}, {[0] = underFoot(0.022, 0.037, 0.105), 0.037, SHOE}, {[0] = underFoot(-0.012, 0.037, 0.11), 0.037, SHOE}, {[0] = underFoot(0.008, 0.034, 0.16), 0.034, SHOE}}, "foot")))
local function make(mid, mass, axis, len, thick) return {mid = mid, mass = mass, axis = axis, along = (((mass * thick) * thick) * 0.5), across = (mass * (((len * len) / 12) + ((thick * thick) * 0.25)))} end
local function limb(a, b, t, mass, len, thick) return make(at(a, b, t), mass, v3_norm(v3_subTo(_s1, REST[B[b]], REST[B[a]])), len, thick) end
local mass = {hips = make({[0] = 0, 0.945, -0.01}, 9.5, {[0] = 0, 1, 0}, 0.22, 0.17), spine = make({[0] = 0, 1.15, -0.01}, 11, {[0] = 0, 1, 0}, 0.22, 0.15), chest = make({[0] = 0, 1.36, -0.012}, 12.5, {[0] = 0, 1, 0}, 0.28, 0.17), neck = make({[0] = 0, 1.545, -0.015}, 1.4, {[0] = 0, 1, 0}, 0.22, 0.13), head = make({[0] = 0, 1.69, 0.008}, 4.6, {[0] = 0, 1, 0}, 0.24, 0.1), armL = limb("armL", "foreL", 0.45, 2.1, 0.3, 0.075), foreL = limb("foreL", "handL", 0.45, 1.3, 0.27, 0.07), handL = make(alongHand(0.075), 0.55, HAND, 0.22, 0.1), thighL = limb("thighL", "shinL", 0.43, 9, 0.44, 0.1), shinL = limb("shinL", "footL", 0.43, 3.3, 0.43, 0.08), footL = make(underFoot(0.008, 0.045, 0.045), 1.15, {[0] = 0, 0, 1}, 0.3, 0.1)}
local MID = J.m_map(PARTS, function(n) local o = (if J_T(mass[n]) then mass[n] else mass[(J.str(J.m_slice(n, 0, -1)) .. "L")])
local r = J.m_endsWith(n, "R")
return (if r then mir(o.mid) else o.mid) end)
local MASS = J.m_map(PARTS, function(n) return ((if J_T(mass[n]) then mass[n] else mass[(J.str(J.m_slice(n, 0, -1)) .. "L")])).mass end)
local balls = J.m_map(cover, function(_t3) local part, p, r, grip = _t3[0], _t3[1], _t3[2], _t3[3]
return {body = P[part], at = v3_sub(p, MID[P[part]]), r = r, grip = grip} end)
local bodies = J.m_map(PARTS, function(n, i) local o = (if J_T(mass[n]) then mass[n] else mass[(J.str(J.m_slice(n, 0, -1)) .. "L")])
return {mass = o.mass, along = o.along, across = o.across, axis = (if J.m_endsWith(n, "R") then mir(o.axis) else o.axis), reach = math.max(J.unpack(J_copy(J.m_map(J.m_filter(balls, function(b) return (b.body == i) end), function(b) return (v3_len(b.at) + b.r) end))))} end)
local function joint(child, parent, pivot, axis, o) local P = P
axis = v3_norm(axis)
local centre = v3_norm((if J_T(o.centre) then o.centre else axis))
local u = v3_norm(v3_flatTo(_s1, o.u, centre))
local w = v3_cross(centre, u)
local ref = quat_mul(quat_axisTo(_s1, centre, ((if J_T(o.turn) then o.turn else 0) * DEG)), quat_betweenTo(_s2, axis, centre))
return {name = child, child = P[child], parent = P[parent], anchor = v3_sub(pivot, MID[P[parent]]), out = v3_sub(pivot, MID[P[child]]), axis = axis, centre = centre, u = u, w = w, ref = ref, lim = J.m_map(o.lim, function(d) return (d * DEG) end), box = (not not J_T(o.box)), most = o.most} end
local up = {[0] = 0, 1, 0}
local list = {[0] = joint("spine", "hips", REST[B.spine], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -18, 42, -20, 20, -18, 18}, most = 160}), joint("chest", "spine", REST[B.chest], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -16, 34, -18, 18, -24, 24}, most = 150}), joint("neck", "chest", REST[B.neck], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -28, 32, -22, 22, -38, 38}, most = 32}), (joint("head", "neck", REST[B.head], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -26, 24, -18, 18, -34, 34}, most = 28}))}
for _, s in J_next, {[0] = "L", "R"}, -1 do local k = (if (s == "L") then 1 else -1)
local function m(p) return {[0] = (p[0] * k), p[1], p[2]} end
local function b(n) return REST[B[(J.str(n) .. J.str(s))]] end
local function way(a, c) return v3_sub(b(c), b(a)) end
local function lim(l) return (if (k > 0) then l else {[0] = l[0], l[1], -(l[3]), -(l[2]), -(l[5]), -(l[4])}) end
local arm = way("arm", "fore")
local fore = way("fore", "hand")
local hand = way("hand", "fingers")
local thigh = way("thigh", "shin")
local shin = way("shin", "foot")
local foot = way("foot", "toe")
J.m_push(list, joint(("arm" .. J.str(s)), "chest", b("arm"), arm, {centre = m({[0] = 0.8, -0.12, 0.58}), u = J.m_map(m({[0] = -0.58, 0, 0.8}), function(x, i) return (if (i == 1) then x else (x * k)) end), lim = lim({[0] = -88, 88, -104, 82, -75, 85}), most = 62}))
J.m_push(list, joint(("fore" .. J.str(s)), ("arm" .. J.str(s)), b("fore"), fore, {u = v3_cross(fore, _k3), lim = lim({[0] = -7, 138, -3, 3, -56, 56}), box = true, most = 46}))
J.m_push(list, joint(("hand" .. J.str(s)), ("fore" .. J.str(s)), b("hand"), hand, {u = {[0] = 0, 0, 1}, lim = lim({[0] = -68, 68, -28, 28, -56, 56}), most = 9}))
J.m_push(list, joint(("thigh" .. J.str(s)), "hips", b("thigh"), thigh, {centre = thigh, u = {[0] = -1, 0, 0}, lim = lim({[0] = -18, 118, -48, 20, -38, 32}), most = 190}))
J.m_push(list, joint(("shin" .. J.str(s)), ("thigh" .. J.str(s)), b("shin"), shin, {u = v3_cross(shin, _k4), lim = lim({[0] = -3, 142, -3, 3, -10, 10}), box = true, most = 150}))
J.m_push(list, joint(("foot" .. J.str(s)), ("shin" .. J.str(s)), b("foot"), foot, {u = {[0] = 1, 0, 0}, lim = lim({[0] = -24, 44, -16, 16, -16, 16}), most = 60}))
end
local joints = list
local J_ = J.fromEntries(J.m_map(joints, function(j, i) return {[0] = j.name, i} end))
local function cap(part, from, to, r) return {body = P[part], from = v3_sub(from, MID[P[part]]), to = v3_sub(to, MID[P[part]]), r = r} end
local caps = {hips = cap("hips", {[0] = -0.07, 0.945, -0.01}, {[0] = 0.07, 0.945, -0.01}, 0.105), spine = cap("spine", {[0] = -0.05, 1.15, -0.01}, {[0] = 0.05, 1.15, -0.01}, 0.11), chest = cap("chest", {[0] = -0.075, 1.34, -0.014}, {[0] = 0.075, 1.34, -0.014}, 0.115), head = cap("head", {[0] = 0, 1.66, 0.01}, {[0] = 0, 1.7, 0}, 0.098)}
for _, s in J_next, {[0] = "L", "R"}, -1 do local f = (if (s == "L") then function(x) return x end else mir)
caps[("arm" .. J.str(s))] = cap(("arm" .. J.str(s)), f(at("armL", "foreL", 0.6)), f(REST[B.foreL]), 0.04)
caps[("fore" .. J.str(s))] = cap(("fore" .. J.str(s)), f(REST[B.foreL]), f(at("foreL", "handL", 0.95)), 0.036)
caps[("hand" .. J.str(s))] = cap(("hand" .. J.str(s)), f(alongHand(0.03)), f(alongHand(0.14)), 0.024)
caps[("thigh" .. J.str(s))] = cap(("thigh" .. J.str(s)), f(at("thighL", "shinL", 0.35)), f(at("thighL", "shinL", 0.95)), 0.064)
caps[("shin" .. J.str(s))] = cap(("shin" .. J.str(s)), f(at("shinL", "footL", 0.03)), f(at("shinL", "footL", 0.95)), 0.046)
caps[("foot" .. J.str(s))] = cap(("foot" .. J.str(s)), f(underFoot(0, 0.045, -0.04)), f(underFoot(0.006, 0.04, 0.15)), 0.04)
end
local no = {}
for _, s in J_next, {[0] = "L", "R"}, -1 do local o = (if (s == "L") then "R" else "L")
for _, t in J_next, {[0] = "chest", "spine", "hips", "head"}, -1 do J.m_push(no, {[0] = ("fore" .. J.str(s)), t}, {[0] = ("hand" .. J.str(s)), t})
end
J.m_push(no, {[0] = ("arm" .. J.str(s)), "spine"}, {[0] = ("arm" .. J.str(s)), "chest"}, {[0] = ("arm" .. J.str(s)), "head"}, {[0] = ("thigh" .. J.str(s)), "chest"}, {[0] = ("thigh" .. J.str(s)), "head"}, {[0] = ("shin" .. J.str(s)), "head"}, {[0] = ("shin" .. J.str(s)), "chest"}, {[0] = ("foot" .. J.str(s)), "hips"})
for _, t in J_next, {[0] = s, o, n = 2}, -1 do J.m_push(no, {[0] = ("fore" .. J.str(s)), ("thigh" .. J.str(t))}, {[0] = ("hand" .. J.str(s)), ("thigh" .. J.str(t))}, {[0] = ("fore" .. J.str(s)), ("shin" .. J.str(t))}, {[0] = ("hand" .. J.str(s)), ("shin" .. J.str(t))})
end
J.m_push(no, {[0] = ("shin" .. J.str(s)), ("thigh" .. o)}, {[0] = ("foot" .. J.str(s)), ("shin" .. o)})
end
J.m_push(no, {[0] = "thighL", "thighR"}, {[0] = "shinL", "shinR"}, {[0] = "footL", "footR"}, {[0] = "foreL", "foreR"}, {[0] = "handL", "handR"}, {[0] = "handL", "foreR"}, {[0] = "handR", "foreL"})
local pairs_ = J.m_map(no, function(_t4) local a, b = _t4[0], _t4[1]
return {a = caps[a], b = caps[b]} end)
local capsules = caps
return {PARTS = PARTS, P = P, KIND = KIND, MID = MID, MASS = MASS, balls = balls, bodies = bodies, joints = joints, J = J_, pairs = pairs_, capsules = capsules}
