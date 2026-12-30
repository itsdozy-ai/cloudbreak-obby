--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/play/intro.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_under(v) return math.ceil(v) - 1 end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function _wrapAngle(a) a = math.fmod((a + 3.141592653589793), 6.283185307179586)
return (if (a < 0) then (a + 3.141592653589793) else (a - 3.141592653589793)) end
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function J_hypot4(a, b, c, d) return math.sqrt(a * a + b * b + c * c + d * d) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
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
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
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
local function v3_normTo(o, a) local l = J_hypot3(a[0], a[1], a[2])
if (l > 1e-9) then o[0], o[1], o[2] = (a[0] / l), (a[1] / l), (a[2] / l); return o else o[0], o[1], o[2] = 0, 0, 0; return o end end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local _k1 = {[0] = 0, 1, 0}
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_mulTo(o, a, b) o[0], o[1], o[2], o[3] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2])); return o end
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local function quat_zTo(o, r) o[0], o[1], o[2], o[3] = 0, 0, math.sin((r / 2)), math.cos((r / 2)); return o end
local function quat_normTo(o, q) local l = J_either(J_hypot4(q[0], q[1], q[2], q[3]), 1)
o[0], o[1], o[2], o[3] = (q[0] / l), (q[1] / l), (q[2] / l), (q[3] / l); return o end
local _quat_slerpTo1 = {[0] = 0, 0, 0, 0}
local function quat_slerpTo(o, a, b, t) local d = ((((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) + (a[3] * b[3]))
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
return quat_normTo(o, J_set4(_quat_slerpTo1, ((a[0] * p) + (b[0] * q)), ((a[1] * p) + (b[1] * q)), ((a[2] * p) + (b[2] * q)), ((a[3] * p) + (b[3] * q)))) end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _s3 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.core.rig)
local newPose = _t2.newPose
local COUNT = _t2.COUNT
local B = _t2.B
local STEP = (1 / 60)
local LANE = 24.7
local STOP = 27
local NAMES = {[0] = "ollie", "flip", "grab", "grind", "board", "stanceKey", "special"}
local LONGEST = {roll = 5, air = 4, down = 3, snake = 6, brake = 3, kick = 3, smile = 1.9}
local function copy(a, b) for i = 0, J_under(COUNT) do b.p[i] = J_copy(a.p[i])
b.q[i] = J_copy(a.q[i])
end
b.board.p = J_copy(a.board.p)
b.board.q = J_copy(a.board.q) end
local function createIntro(G) local S = G.S
local sim = G.sim
local rules = G.rules
local m = sim.m
local old = newPose()
local now = newPose()
local pose = newPose()
local pick = rules.pick
local stance = S.stance
local I = {x = 0, y = 0, cx = 0, cy = 0, dir = 0, taps = 0, pressed = {}, released = {}}
local held = {}
local it = {pose = pose, wheel = 0, view = nil, smile = 0, over = false, fell = false, stage = "roll", t = 0, all = 0, shot = "chase", slow = 1, aspect = 1.78}
local left = 0
local wheel0 = 0
local wheel1 = 0
local shotT = 0
local look = 0
local body = {[0] = 0, 0, 0}
local best = rules.byId.mctwist
local trick = J.assign({}, best, {move = J.assign({}, best.move, {dur = 1.02})})
local function straight() return LANE end
local function snake(x) return ((LANE + 0.35) - (((0.95 * math.sin(((((41.8 - x) / 8) * math.pi) * 2))) * _smooth(43.5, 41.5, x)) * _smooth((STOP + 1.5), (STOP + 4.5), x))) end
local SHOTS = {chase = function(b) return {eye = {[0] = ((b[0] - 1.9) - (0.25 * shotT)), 0.34, (b[2] + 0.72)}, at = {[0] = (b[0] + 1.6), 0.92, (b[2] - 0.12)}, fov = 1.12} end, ramp = function(b) return {eye = {[0] = 44.3, 0.4, 22.3}, at = {[0] = b[0], (b[1] + 0.9), b[2]}, fov = _lerp(0.9, 0.56, _smooth(0.6, 4.2, b[1]))} end, sky = function(b) local a = (2.35 + (0.42 * shotT))
return {eye = {[0] = (b[0] - (2.9 * math.sin(a))), (b[1] + 0.4), (b[2] + (2.9 * math.cos(a)))}, at = {[0] = b[0], (b[1] + 0.85), b[2]}, fov = 0.76} end, snake = function(b) return {eye = {[0] = (b[0] - 3.5), 0.62, ((LANE + 0.1) + ((b[2] - LANE) * 0.2))}, at = {[0] = b[0], 0.88, (LANE + ((b[2] - LANE) * 0.8))}, fov = 0.78} end, stop = function(b) return {eye = {[0] = (STOP - 1.7), 0.26, (LANE - 0.3)}, at = {[0] = b[0], 0.98, b[2]}, fov = 0.96} end, kick = function(b) return {eye = {[0] = ((b[0] - 3) + (0.55 * _smooth(0, 1.4, shotT))), 0.85, (b[2] - 0.85)}, at = {[0] = b[0], 0.95, b[2]}, fov = 0.88} end, title = function(b) local up = (it.aspect < 1)
local a = (0.1 * math.sin((shotT * 0.23)))
local k = (if up then 0 else 0.62)
return {eye = {[0] = (b[0] - 2.75), (1.1 + (0.05 * math.sin((shotT * 0.31)))), ((b[2] - 0.75) + a)}, at = {[0] = b[0], (if up then 0.62 else 0.98), (b[2] - k)}, fov = 0.72} end, face = function(b) local h = pose.p[B.head]
return {eye = {[0] = ((h[0] - 0.92) + (0.1 * _smooth(0, 2, shotT))), (h[1] + 0.05), (h[2] - 0.26)}, at = {[0] = h[0], (h[1] + 0.045), h[2]}, fov = 0.42} end}
local function hold(x, y, on) local I = I
local NAMES = NAMES
local held = held
I.x = x
I.y = y
for _, n in J_each(NAMES) do local is = (on == n)
local was = (not not J_T(held[n]))
I[n] = is
I.pressed[n] = (is and (not was))
I.released[n] = (was and (not is))
held[n] = is
end end
local function steer(way, line, ahead, k) local want = math.atan2((way * ahead), (line((S.pos[0] + (way * ahead))) - S.pos[2]))
local have = math.atan2(m.dir[0], m.dir[2])
return _clamp((-(_wrapAngle((want - have))) * k), -1, 1) end
local function stage(s) it.stage = s
it.t = 0 end
local function drive() local it = it
local S = S
local m = m
it.t = (it.t + STEP)
local s = it.stage
local x = S.pos[0]
local y = S.pos[1]
if (s == "roll") then m.v = math.min(9.15, (m.v + ((if (x > 33) then 5.2 else 1) * STEP)))
local flat = (y < 0.12)
hold((if flat then steer(1, straight, 3, 2.2) else 0), (if flat then 1 else 0), (if ((y > 1.2) and (y < 2.75)) then "ollie" else ""))
if (S.mode == "air") then stage("air")
end
elseif (s == "air") then hold(0, 0, (if (it.t < 0.07) then "special" else ""))
if (S.mode ~= "air") then stage("down")
end
elseif (s == "down") then hold(0, 0, "")
m.v = math.max(6.2, (m.v - (7 * STEP)))
if ((x < 44) and (y < 0.1)) then stage("snake")
end
elseif (s == "snake") then m.v = math.max(5.1, (m.v - (2.4 * STEP)))
hold(steer(-1, snake, 1.5, (if (x < (STOP + 3.5)) then 2.5 else 4)), 0, "")
if ((x < (STOP + 1.5)) or ((x < (STOP + 5)) and (math.atan2(m.dir[0], m.dir[2]) > -1.62))) then stage("brake")
end
elseif (s == "brake") then hold(-0.7, -1, "")
if (m.v < 0.1) then stage("kick")
end
elseif (s == "kick") then hold(0, 0, (if ((it.t > 0.3) and (it.t < 0.38)) then "board" else ""))
if ((S.board == "hand") and (S.boardT > 0.85)) then stage("smile")
end
else hold(0, 0, "")
if (s == "title") then return
end
end
if (S.mode == "bail") then it.fell = true
it.over = true
end
if (it.t > LONGEST[s]) then it.over = true
end end
local function step() copy(now, old)
wheel0 = wheel1
drive()
G.frame(STEP, I, false)
copy(G.pose, now)
wheel1 = G.wheel
it.all = (it.all + STEP) end
local function between(k) local pose = pose
local old = old
local now = now
for i = 0, J_under(COUNT) do pose.p[i] = v3_lerp(old.p[i], now.p[i], k)
pose.q[i] = quat_slerp(old.q[i], now.q[i], k)
end
pose.board.p = v3_lerp(old.board.p, now.board.p, k)
pose.board.q = quat_slerp(old.board.q, now.board.q, k) end
local function shoot(real) local it = it
local s = it.stage
local want = (if (s == "roll") then (if (body[0] > 41.5) then "ramp" else "chase") else (if (s == "air") then (if ((it.t > 0.3) and (it.t < 1)) then "sky" else "ramp") else (if (s == "down") then "ramp" else (if (s == "snake") then "snake" else (if (s == "brake") then "stop" else (if (s == "kick") then (if (it.t > 0.22) then "kick" else "stop") else (if (s == "title") then "title" else "face")))))))
if (want ~= it.shot) then it.shot = want
shotT = 0
else shotT = (shotT + real)
end
local c = SHOTS[it.shot](body)
local wide = _clamp((1.45 / math.max(0.3, it.aspect)), 1, 2.1)
it.view = {eye = c.eye, at = c.at, up = {[0] = 0, 1, 0}, fovY = (2 * math.atan2((math.tan((c.fov / 2)) * wide), 1)), focus = J_copy(body)} end
local function face(real) local it = it
local pose = pose
local last = ((it.stage == "smile") or (it.stage == "title"))
local on = (last or ((it.stage == "kick") and (it.t > 1)))
look = _clamp((look + (if on then (real / 0.45) else (-real / 0.3))), 0, 1)
it.smile = (if (it.stage == "smile") then _smooth(0.2, 0.7, it.t) else (if (it.stage == "title") then 1 else 0))
if ((look <= 0) or not J_T(it.view)) then return
end
local h = pose.p[B.head]
local e = it.view.eye
local to = quat_look(v3_normTo(_s1, J_set3(_s2, (e[0] - h[0]), (((e[1] - h[1]) - 0.05) * 0.8), (e[2] - h[2]))), _k1)
local k = _smooth(0, 1, look)
local tilt = quat_mul(to, quat_mulTo(_s1, quat_xTo(_s2, (-0.05 * it.smile)), quat_zTo(_s3, (0.09 * it.smile))))
local turn = quat_slerp(pose.q[B.head], tilt, (k * 0.94))
pose.q[B.neck] = quat_slerp(pose.q[B.neck], quat_slerpTo(_s1, pose.q[B.neck], to, 0.4), k)
pose.q[B.head] = turn end
it.frame = function(dt) local it = it
if (it.stage == "air") then it.slow = _lerp(1, 0.38, (_smooth(0.28, 0.42, it.t) * _smooth(1.05, 0.85, it.t)))
else it.slow = 1
end
left = (left + (math.min(dt, 0.1) * it.slow))
while ((left >= STEP) and not J_T(it.over)) do left = (left - STEP)
step()
end
local k = (if J_T(it.over) then 1 else (left / STEP))
between(k)
it.wheel = _lerp(wheel0, wheel1, k)
body = {[0] = pose.p[0][0], (pose.p[0][1] - 0.92), pose.p[0][2]}
if ((S.mode == "ride") or (S.mode == "walk")) then body[1] = _lerp(S.pos[1], body[1], 0.3)
end
shoot(dt)
face(dt)
return it end
it.title = function() local G = G
local I = I
if (it.stage == "title") then return
end
it.over = false
if (it.stage ~= "smile") then sim.place({[0] = (STOP + 0.5), 0, LANE}, -0.92)
for i = 0, 44 do hold(0, 0, (if (i == 3) then "board" else ""))
G.frame((1 / 30), I, false)
end
copy(G.pose, now)
copy(now, old)
wheel1 = G.wheel; wheel0 = wheel1
left = 0
end
stage("title") end
it.finish = function() rules.pick = pick
J.m_set(sim, {stance = stance}) end
J.m_set(sim, {stance = "regular"})
rules.pick = function(q) return (if (q.context == "special") then trick else pick(q)) end
sim.place({[0] = 28.4, 0, LANE}, (math.pi / 2))
m.v = 4.4
for i = 0, 11 do step()
end
it.all = 0
it.t = 0
return it end
return {createIntro = createIntro}
