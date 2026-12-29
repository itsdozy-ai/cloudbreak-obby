--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/ragdoll-body.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local PI = _t1.PI
local _t2 = require(script.Parent.Parent.core.rig)
local B = _t2.B
local REST = _t2.REST
local mass, list
local DEG = (PI / 180)
local at = function(a, b, t) return v3.lerp(REST[B[a]], REST[B[b]], t) end
local PARTS = {[0] = "hips", "spine", "chest", "neck", "head", "armL", "foreL", "handL", "armR", "foreR", "handR", "thighL", "shinL", "footL", "thighR", "shinR", "footR"}
local P = J.fromEntries(J.m_map(PARTS, function(n, i) return {[0] = n, i} end))
local KIND = J.m_map(PARTS, function(n) return ({hips = "hips", spine = "back", chest = "chest", neck = "head", head = "head", arm = "arm", fore = "arm", hand = "hand", thigh = "leg", shin = "leg", foot = "foot"})[J.m_replace(n, J.regex("[LR]$", ""), "")] end)
local mir = function(p) return {[0] = -(p[0]), p[1], p[2]} end
local both = function(list, name) return J.m_flatMap(list, function(e) return {[0] = J.join({[0] = (J.str(name) .. "L")}, J.list(e)), {[0] = (J.str(name) .. "R"), mir(e[0]), e[1], e[2]}} end) end
local HAND = v3.norm(v3.sub(REST[B.fingersL], REST[B.handL]))
local alongHand = function(d) return v3.mad(REST[B.handL], HAND, d) end
local FOOT = REST[B.footL]
local underFoot = function(x, y, z) return {[0] = (FOOT[0] + x), y, (FOOT[2] + z)} end
local SHOE = 0.75
local CLOTH = 0.5
local SKIN = 0.6
local cover = J.join({[0] = {[0] = "hips", {[0] = 0.085, 0.96, -0.005}, 0.105, CLOTH}}, {[0] = {[0] = "hips", {[0] = -0.085, 0.96, -0.005}, 0.105, CLOTH}}, {[0] = {[0] = "hips", {[0] = 0.06, 0.905, -0.035}, 0.095, CLOTH}}, {[0] = {[0] = "hips", {[0] = -0.06, 0.905, -0.035}, 0.095, CLOTH}}, {[0] = {[0] = "spine", {[0] = 0.055, 1.1, -0.005}, 0.108, CLOTH}}, {[0] = {[0] = "spine", {[0] = -0.055, 1.1, -0.005}, 0.108, CLOTH}}, {[0] = {[0] = "spine", {[0] = 0.06, 1.19, -0.01}, 0.108, CLOTH}}, {[0] = {[0] = "spine", {[0] = -0.06, 1.19, -0.01}, 0.108, CLOTH}}, {[0] = {[0] = "chest", {[0] = 0.075, 1.29, -0.015}, 0.112, CLOTH}}, {[0] = {[0] = "chest", {[0] = -0.075, 1.29, -0.015}, 0.112, CLOTH}}, {[0] = {[0] = "chest", {[0] = 0.085, 1.38, -0.015}, 0.108, CLOTH}}, {[0] = {[0] = "chest", {[0] = -0.085, 1.38, -0.015}, 0.108, CLOTH}}, {[0] = {[0] = "chest", {[0] = 0.165, 1.435, -0.018}, 0.062, CLOTH}}, {[0] = {[0] = "chest", {[0] = -0.165, 1.435, -0.018}, 0.062, CLOTH}}, {[0] = {[0] = "neck", {[0] = 0, 1.55, -0.015}, 0.056, SKIN}}, {[0] = {[0] = "head", {[0] = 0, 1.7, 0}, 0.1, SKIN}}, {[0] = {[0] = "head", {[0] = 0, 1.64, 0.045}, 0.068, SKIN}}, {[0] = {[0] = "head", {[0] = 0.07, 1.675, 0}, 0.05, SKIN}}, {[0] = {[0] = "head", {[0] = -0.07, 1.675, 0}, 0.05, SKIN}}, J.list(both({[0] = {[0] = at("armL", "foreL", 0.3), 0.052, CLOTH}, {[0] = at("armL", "foreL", 0.65), 0.047, CLOTH}, {[0] = at("armL", "foreL", 1), 0.042, CLOTH}}, "arm")), J.list(both({[0] = {[0] = at("foreL", "handL", 0.3), 0.042, SKIN}, {[0] = at("foreL", "handL", 0.62), 0.037, SKIN}, {[0] = at("foreL", "handL", 0.93), 0.032, SKIN}}, "fore")), J.list(both({[0] = {[0] = alongHand(0.055), 0.03, SKIN}, {[0] = alongHand(0.105), 0.024, SKIN}, {[0] = alongHand(0.145), 0.02, SKIN}}, "hand")), J.list(both({[0] = {[0] = at("thighL", "shinL", 0.14), 0.086, CLOTH}, {[0] = at("thighL", "shinL", 0.4), 0.08, CLOTH}, {[0] = at("thighL", "shinL", 0.64), 0.072, CLOTH}, {[0] = at("thighL", "shinL", 0.85), 0.064, CLOTH}}, "thigh")), J.list(both({[0] = {[0] = at("shinL", "footL", 0.01), 0.058, CLOTH}, {[0] = at("shinL", "footL", 0.2), 0.057, CLOTH}, {[0] = at("shinL", "footL", 0.4), 0.055, CLOTH}, {[0] = at("shinL", "footL", 0.6), 0.049, CLOTH}, {[0] = at("shinL", "footL", 0.8), 0.044, CLOTH}}, "shin")), J.list(both({[0] = {[0] = underFoot(0, 0.043, -0.042), 0.043, SHOE}, {[0] = underFoot(0.004, 0.048, 0.03), 0.047, SHOE}, {[0] = underFoot(0.022, 0.037, 0.105), 0.037, SHOE}, {[0] = underFoot(-0.012, 0.037, 0.11), 0.037, SHOE}, {[0] = underFoot(0.008, 0.034, 0.16), 0.034, SHOE}}, "foot")))
local make = function(mid, mass, axis, len, thick) return {mid = mid, mass = mass, axis = axis, along = (((mass * thick) * thick) * 0.5), across = (mass * (((len * len) / 12) + ((thick * thick) * 0.25)))} end
local limb = function(a, b, t, mass, len, thick) return make(at(a, b, t), mass, v3.norm(v3.sub(REST[B[b]], REST[B[a]])), len, thick) end
mass = {hips = make({[0] = 0, 0.945, -0.01}, 9.5, {[0] = 0, 1, 0}, 0.22, 0.17), spine = make({[0] = 0, 1.15, -0.01}, 11, {[0] = 0, 1, 0}, 0.22, 0.15), chest = make({[0] = 0, 1.36, -0.012}, 12.5, {[0] = 0, 1, 0}, 0.28, 0.17), neck = make({[0] = 0, 1.545, -0.015}, 1.4, {[0] = 0, 1, 0}, 0.22, 0.13), head = make({[0] = 0, 1.69, 0.008}, 4.6, {[0] = 0, 1, 0}, 0.24, 0.1), armL = limb("armL", "foreL", 0.45, 2.1, 0.3, 0.075), foreL = limb("foreL", "handL", 0.45, 1.3, 0.27, 0.07), handL = make(alongHand(0.075), 0.55, HAND, 0.22, 0.1), thighL = limb("thighL", "shinL", 0.43, 9, 0.44, 0.1), shinL = limb("shinL", "footL", 0.43, 3.3, 0.43, 0.08), footL = make(underFoot(0.008, 0.045, 0.045), 1.15, {[0] = 0, 0, 1}, 0.3, 0.1)}
local MID = J.m_map(PARTS, function(n) local o = (if J.T(mass[n]) then mass[n] else mass[(J.str(J.m_slice(n, 0, -1)) .. "L")])
local r = J.m_endsWith(n, "R")
return (if (r and r ~= 0 and r ~= "") then mir(o.mid) else o.mid) end)
local MASS = J.m_map(PARTS, function(n) return ((if J.T(mass[n]) then mass[n] else mass[(J.str(J.m_slice(n, 0, -1)) .. "L")])).mass end)
local balls = J.m_map(cover, function(_t3) local part, p, r, grip = _t3[0], _t3[1], _t3[2], _t3[3]
return {body = P[part], at = v3.sub(p, MID[P[part]]), r = r, grip = grip} end)
local bodies = J.m_map(PARTS, function(n, i) local o = (if J.T(mass[n]) then mass[n] else mass[(J.str(J.m_slice(n, 0, -1)) .. "L")])
return {mass = o.mass, along = o.along, across = o.across, axis = (if J.m_endsWith(n, "R") then mir(o.axis) else o.axis), reach = math.max(J.unpack(J.join(J.list(J.m_map(J.m_filter(balls, function(b) return (b.body == i) end), function(b) return (v3.len(b.at) + b.r) end)))))} end)
local joint = function(child, parent, pivot, axis, o) axis = v3.norm(axis)
local centre = v3.norm((if J.T(o.centre) then o.centre else axis))
local u = v3.norm(v3.flat(o.u, centre))
local w = v3.cross(centre, u)
local ref = quat.mul(quat.axis(centre, ((if J.T(o.turn) then o.turn else 0) * DEG)), quat.between(axis, centre))
return {name = child, child = P[child], parent = P[parent], anchor = v3.sub(pivot, MID[P[parent]]), out = v3.sub(pivot, MID[P[child]]), axis = axis, centre = centre, u = u, w = w, ref = ref, lim = J.m_map(o.lim, function(d) return (d * DEG) end), box = (not not J.T(o.box)), most = o.most} end
local up = {[0] = 0, 1, 0}
list = {[0] = joint("spine", "hips", REST[B.spine], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -18, 42, -20, 20, -18, 18}, most = 160}), joint("chest", "spine", REST[B.chest], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -16, 34, -18, 18, -24, 24}, most = 150}), joint("neck", "chest", REST[B.neck], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -28, 32, -22, 22, -38, 38}, most = 32}), (joint("head", "neck", REST[B.head], up, {u = {[0] = 1, 0, 0}, lim = {[0] = -26, 24, -18, 18, -34, 34}, most = 28}))}
for _, s in J.each({[0] = "L", "R"}) do local arm, fore, hand, thigh, shin, foot
local k = (if (s == "L") then 1 else -1)
local m = function(p) return {[0] = (p[0] * k), p[1], p[2]} end
local b = function(n) return REST[B[(J.str(n) .. J.str(s))]] end
local way = function(a, c) return v3.sub(b(c), b(a)) end
local lim = function(l) return (if (k > 0) then l else {[0] = l[0], l[1], -(l[3]), -(l[2]), -(l[5]), -(l[4])}) end
arm = way("arm", "fore")
fore = way("fore", "hand")
hand = way("hand", "fingers")
thigh = way("thigh", "shin")
shin = way("shin", "foot")
foot = way("foot", "toe")
J.m_push(list, joint(("arm" .. J.str(s)), "chest", b("arm"), arm, {centre = m({[0] = 0.8, -0.12, 0.58}), u = J.m_map(m({[0] = -0.58, 0, 0.8}), function(x, i) return (if (i == 1) then x else (x * k)) end), lim = lim({[0] = -88, 88, -104, 82, -75, 85}), most = 62}))
J.m_push(list, joint(("fore" .. J.str(s)), ("arm" .. J.str(s)), b("fore"), fore, {u = v3.cross(fore, {[0] = 0, 0, 1}), lim = lim({[0] = -7, 138, -3, 3, -56, 56}), box = true, most = 46}))
J.m_push(list, joint(("hand" .. J.str(s)), ("fore" .. J.str(s)), b("hand"), hand, {u = {[0] = 0, 0, 1}, lim = lim({[0] = -68, 68, -28, 28, -56, 56}), most = 9}))
J.m_push(list, joint(("thigh" .. J.str(s)), "hips", b("thigh"), thigh, {centre = thigh, u = {[0] = -1, 0, 0}, lim = lim({[0] = -18, 118, -48, 20, -38, 32}), most = 190}))
J.m_push(list, joint(("shin" .. J.str(s)), ("thigh" .. J.str(s)), b("shin"), shin, {u = v3.cross(shin, {[0] = 0, 0, -1}), lim = lim({[0] = -3, 142, -3, 3, -10, 10}), box = true, most = 150}))
J.m_push(list, joint(("foot" .. J.str(s)), ("shin" .. J.str(s)), b("foot"), foot, {u = {[0] = 1, 0, 0}, lim = lim({[0] = -24, 44, -16, 16, -16, 16}), most = 60}))
end
local joints = list
local J_ = J.fromEntries(J.m_map(joints, function(j, i) return {[0] = j.name, i} end))
local cap = function(part, from, to, r) return {body = P[part], from = v3.sub(from, MID[P[part]]), to = v3.sub(to, MID[P[part]]), r = r} end
local caps = {hips = cap("hips", {[0] = -0.07, 0.945, -0.01}, {[0] = 0.07, 0.945, -0.01}, 0.105), spine = cap("spine", {[0] = -0.05, 1.15, -0.01}, {[0] = 0.05, 1.15, -0.01}, 0.11), chest = cap("chest", {[0] = -0.075, 1.34, -0.014}, {[0] = 0.075, 1.34, -0.014}, 0.115), head = cap("head", {[0] = 0, 1.66, 0.01}, {[0] = 0, 1.7, 0}, 0.098)}
for _, s in J.each({[0] = "L", "R"}) do local f = (if (s == "L") then function(x) return x end else mir)
caps[("arm" .. J.str(s))] = cap(("arm" .. J.str(s)), f(at("armL", "foreL", 0.6)), f(REST[B.foreL]), 0.04)
caps[("fore" .. J.str(s))] = cap(("fore" .. J.str(s)), f(REST[B.foreL]), f(at("foreL", "handL", 0.95)), 0.036)
caps[("hand" .. J.str(s))] = cap(("hand" .. J.str(s)), f(alongHand(0.03)), f(alongHand(0.14)), 0.024)
caps[("thigh" .. J.str(s))] = cap(("thigh" .. J.str(s)), f(at("thighL", "shinL", 0.35)), f(at("thighL", "shinL", 0.95)), 0.064)
caps[("shin" .. J.str(s))] = cap(("shin" .. J.str(s)), f(at("shinL", "footL", 0.03)), f(at("shinL", "footL", 0.95)), 0.046)
caps[("foot" .. J.str(s))] = cap(("foot" .. J.str(s)), f(underFoot(0, 0.045, -0.04)), f(underFoot(0.006, 0.04, 0.15)), 0.04)
end
local no = {}
for _, s in J.each({[0] = "L", "R"}) do local o = (if (s == "L") then "R" else "L")
for _, t in J.each({[0] = "chest", "spine", "hips", "head"}) do J.m_push(no, {[0] = ("fore" .. J.str(s)), t}, {[0] = ("hand" .. J.str(s)), t})
end
J.m_push(no, {[0] = ("arm" .. J.str(s)), "spine"}, {[0] = ("arm" .. J.str(s)), "chest"}, {[0] = ("arm" .. J.str(s)), "head"}, {[0] = ("thigh" .. J.str(s)), "chest"}, {[0] = ("thigh" .. J.str(s)), "head"}, {[0] = ("shin" .. J.str(s)), "head"}, {[0] = ("shin" .. J.str(s)), "chest"}, {[0] = ("foot" .. J.str(s)), "hips"})
for _, t in J.each({[0] = s, o, n = 2}) do J.m_push(no, {[0] = ("fore" .. J.str(s)), ("thigh" .. J.str(t))}, {[0] = ("hand" .. J.str(s)), ("thigh" .. J.str(t))}, {[0] = ("fore" .. J.str(s)), ("shin" .. J.str(t))}, {[0] = ("hand" .. J.str(s)), ("shin" .. J.str(t))})
end
J.m_push(no, {[0] = ("shin" .. J.str(s)), ("thigh" .. J.str(o))}, {[0] = ("foot" .. J.str(s)), ("shin" .. J.str(o))})
end
J.m_push(no, {[0] = "thighL", "thighR"}, {[0] = "shinL", "shinR"}, {[0] = "footL", "footR"}, {[0] = "foreL", "foreR"}, {[0] = "handL", "handR"}, {[0] = "handL", "foreR"}, {[0] = "handR", "foreL"})
local pairs_ = J.m_map(no, function(_t4) local a, b = _t4[0], _t4[1]
return {a = caps[a], b = caps[b]} end)
local capsules = caps
return {PARTS = PARTS, P = P, KIND = KIND, MID = MID, MASS = MASS, balls = balls, bodies = bodies, joints = joints, J = J_, pairs = pairs_, capsules = capsules}
