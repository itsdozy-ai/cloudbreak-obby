--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/camera.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function quat_rotTo(o, q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
o[0], o[1], o[2] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a)); return o end
local _k1 = {[0] = 0, 0, 1}
local function J_under(v) return math.ceil(v) - 1 end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function _damp(a, b, rate, dt) return (b + ((a - b) * math.exp((-rate * dt)))) end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local _k2 = {[0] = 0, 1, 0}
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function v3_lerpTo(o, a, b, t) o[0], o[1], o[2] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t)); return o end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function v3_lerp(a, b, t) return {[0] = (a[0] + ((b[0] - a[0]) * t)), (a[1] + ((b[1] - a[1]) * t)), (a[2] + ((b[2] - a[2]) * t))} end
local function v3_madTo(o, a, b, s) o[0], o[1], o[2] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s)); return o end
local function v3_dist(a, b) return J_hypot3((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function _wrapAngle(a) a = math.fmod((a + 3.141592653589793), 6.283185307179586)
return (if (a < 0) then (a + 3.141592653589793) else (a - 3.141592653589793)) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function _lerp(a, b, t) return (a + ((b - a) * t)) end
local _k3 = {[0] = 0, 0.24, (-0.24)}
local function v3_add(a, b) return {[0] = (a[0] + b[0]), (a[1] + b[1]), (a[2] + b[2])} end
local _s1 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local D = (math.pi / 180)
local function yawOf(d) return math.atan2(d[0], d[2]) end
local VIEWS = {normal = {dist = 3.15, perSpeed = 0.12, pitch = -0.2, fov = 58, wide = 1, lift = 0.95, least = 0.45}, close = {dist = 2.25, perSpeed = 0.08, pitch = -0.13, fov = 60, wide = 1, lift = 1.05, least = 0.4}, far = {dist = 4.9, perSpeed = 0.15, pitch = -0.3, fov = 56, wide = 0.8, lift = 0.85, least = 0.6}, filmer = {dist = 1.75, perSpeed = 0.03, pitch = 0.06, fov = 84, wide = 0.7, lift = 0.62, least = 0.16}}
local ORDER = J.keys(VIEWS)
local PARTS = J.keys(VIEWS.normal)
local function tracker(rate) local x = 0
local v = 0
return J.getters({set = function(q) x = q
v = 0 end, step = function(q, dt) local e = math.exp((-rate * dt))
local p = (x + (v * dt))
local r = (q - p)
x = (p + (r * (1 - (e * e))))
v = (v + (((r * (1 - e)) * (1 - e)) / dt))
return x end}, {v = function() return v end}) end
local function createCamera(_t2) local W = _t2.world
local T = {[0] = tracker(13), tracker(10), (tracker(13))}
local out = {eye = {[0] = 0, 2, -4}, at = {[0] = 0, 1, 0}, up = {[0] = 0, 1, 0}, fovY = 1, near = 0.08, far = 600}
local fresh = true
local base = 0
local turnV = 0
local pitch = -0.2
local dist = 3.2
local pull = 9
local pullV = 0
local side = 0
local lookY = 0
local lookP = 0
local lookT = 9
local fov = 58
local roll = 0
local shake = 0
local shakeT = 9
local landed = 9
local climb = 0
local lead = {[0] = 0, 0, 0}
local n = {[0] = 0, 1, 0}
local lift = 0.95
local low = 0.45
local spot = 0
local time = 0
local view = J.assign({}, VIEWS.normal)
local back = 1
local eyeY = nil
local aim = -0.2
local started = true
local function behind(S) return (if (J_hypot2(S.vel[0], S.vel[2]) > 1) then yawOf(S.vel) else yawOf(v3_mul(quat_rotTo(_s1, S.rot, _k1), S.travel))) end
local last
local cam
local function start(S, A) local T = T
for i = 0, 2 do J.m_set(T[i], A[i])
end
last = A
fresh = false
started = true
base = behind(S)
turnV = 0
lookY = 0
lookP = 0
aim = VIEWS[cam.mode].pitch; pitch = aim
dist = view.dist
pull = dist
pullV = 0
climb = 0
lead = {[0] = 0, 0, 0}
eyeY = nil
n = {[0] = 0, 1, 0}
side = 0 end
local focus
local function update(S, I, dt, pose) if I == nil then I = {} end
if dt == nil then dt = (1 / 60) end
if pose == nil then pose = nil end
local cam = cam
local PARTS = PARTS
local view = view
local T = T
local W = W
local out = out
dt = _clamp(dt, 0.0001, 0.1)
time = (time + dt)
if (J_T(I.pressed) and J_T(I.pressed.camera)) then cam.mode = ORDER[math.fmod((J.m_indexOf(ORDER, cam.mode) + 1), J_len(ORDER))]
end
local V = VIEWS[cam.mode]
for _, k in J_each(PARTS) do view[k] = _damp(view[k], V[k], 6, dt)
end
local m = S.mode
local vel = S.vel
local flat = J_hypot2(vel[0], vel[2])
local speed = J_hypot2(flat, vel[1])
local foot = ((m == "walk") or (m == "getup"))
local fall = (m == "bail")
local plan = (if J_T(S.air) then S.plan else S.air)
local up = quat_rot(S.rot, _k2)
local goal = (if (foot or fall) then {[0] = 0, 1, 0} else v3_norm(J_set3(_s1, (up[0] * 0.6), ((up[1] * 0.6) + 0.4), (up[2] * 0.6))))
n = v3_norm(v3_lerpTo(_s1, n, goal, (1 - math.exp((-6 * dt)))))
lift = _damp(lift, (if fall then 0.35 else (if foot then 1.2 else view.lift)), 5, dt)
local A = v3_mad(S.pos, n, lift)
if (((fall and (pose and pose ~= 0 and pose ~= "")) and J_T(pose.p)) and J_T(pose.p[0])) then A = {[0] = pose.p[0][0], (pose.p[0][1] + 0.15), pose.p[0][2]}
end
spot = _damp(spot, (if ((plan and plan ~= 0 and plan ~= "") and (plan.tf > 0.5)) then (0.3 * _smooth(0.25, 0.8, (plan.t / plan.tf))) else 0), 4, dt)
if ((plan and plan ~= 0 and plan ~= "") and (spot > 0)) then A = v3_lerp(A, v3_madTo(_s1, plan.p1, plan.n1, lift), spot)
end
if ((fresh and fresh ~= 0 and fresh ~= "") or (v3_dist(A, focus()) > 5)) then start(S, A)
end
local f = {[0] = T[0].step(A[0], dt), T[1].step(A[1], dt), (T[2].step(A[2], dt))}
last = f
local want = nil
local rate = 0
if fall then want = nil
base = (base + (0.1 * dt))
turnV = _damp(turnV, 0, 4, dt)
elseif ((plan and plan ~= 0 and plan ~= "") and (plan.kind == "vert")) then want = yawOf(v3_mad(v3_mulTo(_s1, plan.v1, 0.5), plan.out, 2))
rate = _clamp((4.6 / plan.tf), 2.6, 6)
elseif foot then if (flat > 0.5) then local d = _wrapAngle((yawOf(vel) - base))
want = (base + d)
rate = ((1.9 * (0.5 + (0.5 * math.cos(d)))) * _smooth(0.4, 2.5, flat))
end
elseif (flat > 0.35) then want = yawOf(vel)
rate = ((4.4 * _smooth(0.5, 2.6, flat)) * _smooth(0.1, 0.45, (flat / (speed + 0.01))))
end
if J_T(S.lip) then want = (yawOf(quat_rot(S.rot, _k1)) + (0.9 * back))
rate = 1.2
end
if ((want ~= nil) and (rate > 0)) then local d = _wrapAngle((want - base))
if (math.abs(d) > 2.2) then if not (side and side ~= 0 and side ~= "") then side = J_either(math.sign((if ((plan and plan ~= 0 and plan ~= "") and (math.abs(plan.vT) > 0.4)) then _wrapAngle((yawOf(v3_mul(plan.tan, plan.vT)) - base)) else d)), 1)
end
if (math.sign(d) ~= side) then d = (d + ((side * math.pi) * 2))
end
else side = 0
end
turnV = (turnV + ((((d * rate) * rate) - ((2 * rate) * turnV)) * dt))
turnV = _clamp(turnV, -4.2, 4.2)
else turnV = _damp(turnV, 0, 5, dt)
side = 0
end
base = _wrapAngle((base + (turnV * dt)))
back = J_either(math.sign(turnV), back)
local cx = (if J_T(I.cx) then I.cx else 0)
local cy = (if J_T(I.cy) then I.cy else 0)
if ((cx and cx ~= 0 and cx ~= "") or (cy and cy ~= 0 and cy ~= "")) then lookT = 0
if foot then base = _wrapAngle((base - cx))
else lookY = _clamp((lookY - cx), -2.9, 2.9)
end
lookP = _clamp((lookP + cy), -0.9, 0.7)
else lookT = (lookT + dt)
end
if ((lookT > 1.1) and (speed > 0.8)) then local k = (2.4 * _smooth(1.1, 2, lookT))
lookY = _damp(lookY, 0, k, dt)
lookP = _damp(lookP, 0, k, dt)
end
if (foot and (lookY and lookY ~= 0 and lookY ~= "")) then base = _wrapAngle((base + lookY))
lookY = 0
end
local angle = (math.atan2(vel[1], (flat + 0.4)) * _smooth(1, 3.5, speed))
climb = _damp(climb, (if ((m == "ride") or (m == "manual")) then angle else (if (m == "grind") then (angle * 0.6) else (if (plan and plan ~= 0 and plan ~= "") then (angle * _smooth(0.4, 0.9, (plan.t / plan.tf))) else (if J_T(S.air) then (angle * 0.35) else 0)))), 5, dt)
local tilt = (view.pitch + (if (climb > 0) then math.min(0.38, (climb * 0.42)) else (climb * 0.74)))
if ((plan and plan ~= 0 and plan ~= "") and (plan.kind ~= "deck")) then local s = (plan.t / plan.tf)
local down = (-0.55 - (0.78 * (1 - _clamp(plan.n1[1], 0, 1))))
tilt = _lerp((view.pitch + 0.25), down, (_smooth(0.05, 0.72, s) * _smooth(0.2, 0.55, plan.tf)))
elseif J_T(S.air) then tilt = ((view.pitch - (0.1 * _smooth(0.4, 2.5, (S.air.height + 0.5)))) - (0.12 * _smooth(1, 4, S.air.peak)))
end
if fall then tilt = -0.42
end
if foot then tilt = -0.17
end
aim = _damp(aim, _clamp(tilt, -1.3, 0.42), 11, dt)
pitch = _damp(pitch, aim, (if (plan and plan ~= 0 and plan ~= "") then 4.5 else 5.5), dt)
local tall = (if (cam.aspect < 1) then 1.22 else 1)
local high = (if J_T(S.air) then math.max(0, S.air.height) else 0)
local far = ((if fall then 4.2 else (if foot then (3.1 * (view.dist / 3.15)) else ((view.dist + (view.perSpeed * math.min(speed, 14))) + math.min(1.8, (high * 0.3))))) * tall)
dist = _damp(dist, far, 3.2, dt)
fov = _damp(fov, ((view.fov + (if (cam.aspect < 1) then 7 else 0)) + ((10 * view.wide) * _smooth(3, 11, speed))), 3, dt)
local y = (base + lookY)
local p = _clamp((pitch + lookP), -1.4, 0.75)
local look = {[0] = (math.sin(y) * math.cos(p)), math.sin(p), (math.cos(y) * math.cos(p))}
local away = v3_mul(look, -1)
local room = dist
local R = 0.24
local sideV = {[0] = math.cos(y), 0, -(math.sin(y))}
for _, s in J_next, _k3, -1 do local d = v3_norm(J_set3(_s1, ((away[0] * dist) + (sideV[0] * s)), (away[1] * dist), ((away[2] * dist) + (sideV[2] * s))))
if J_T(W.cast((f[0] + ((sideV[0] * s) * 0.3)), f[1], (f[2] + ((sideV[2] * s) * 0.3)), d[0], d[1], d[2], (dist + R))) then room = math.min(room, math.max(0.55, (W.hit.t - R)))
end
end
if (started and started ~= 0 and started ~= "") then pull = room
pullV = 0
started = false
end
do local w = (if (room < pull) then 17 else 3.2)
local j = (pullV + (w * (pull - room)))
local e = math.exp((-w * dt))
pull = (room + (((pull - room) + (j * dt)) * e))
pullV = ((pullV - ((w * j) * dt)) * e) end
if (pull > dist) then pull = dist
pullV = 0
end
local eye = v3_mad(f, away, pull)
low = _damp(low, (if foot then 0.6 else view.least), 5, dt)
local need = 0
if J_T(W.cast(eye[0], (f[1] + 0.4), eye[2], 0, -1, 0, 8)) then local g = (W.hit.y + low)
if (eye[1] < g) then need = (g - eye[1])
end
end
eyeY = (if (eyeY == nil) then need else (if (need > eyeY) then _damp(eyeY, need, 16, dt) else _damp(eyeY, need, 5, dt)))
eye[1] = (eye[1] + eyeY)
local go = (if ((J_T(S.air) or foot) or fall) then 0.06 else 0.14)
local l = {[0] = _clamp((T[0].v * go), -1.1, 1.1), _clamp(((T[1].v * go) * 0.5), -0.4, 0.4), (_clamp((T[2].v * go), -1.1, 1.1))}
lead = v3_lerp(lead, l, (1 - math.exp((-3.5 * dt))))
local at = v3_add(f, lead)
if (((S.land.t < landed) and (S.land.v > 5)) and not fall) then shake = _clamp(((S.land.v - 4.5) * 0.012), 0, 0.055)
shakeT = 0
end
landed = S.land.t
if (((fall and J_T(S.bail)) and (S.bail.t < 0.05)) and (shakeT > 0.3)) then shake = 0.05
shakeT = 0
end
shakeT = (shakeT + dt)
local k = (shake * math.exp((-shakeT * 9)))
if (k > 0.0001) then local dy = ((-k * math.sin((shakeT * 34))) * 1.2)
local dx = ((k * 0.5) * math.sin((shakeT * 41)))
eye[1] = (eye[1] + dy)
at[1] = (at[1] + (dy * 0.8))
eye[0] = (eye[0] + (sideV[0] * dx))
eye[2] = (eye[2] + (sideV[2] * dx))
end
roll = _damp(roll, (if (m == "ride") then ((_clamp((S.lean * S.travel), -1, 1) * 0.045) * _smooth(3, 7, speed)) else 0), 3.5, dt)
out.eye = eye
out.at = at
out.up = v3_norm(J_set3(_s1, (sideV[0] * roll), 1, (sideV[2] * roll)))
out.fovY = (fov * D)
cam.yaw = _wrapAngle(y)
return out end
cam = {yaw = 0, mode = "normal", aspect = 1.6, modes = ORDER, set = function(name) if J_T(VIEWS[name]) then cam.mode = name
end end, reset = function(S) fresh = true
if (S and S ~= 0 and S ~= "") then cam.yaw = behind(S)
end end, update = update}
last = {[0] = 0, 0, 0}
focus = function() return last end
return cam end
return {VIEWS = VIEWS, createCamera = createCamera}
