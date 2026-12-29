--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/sim/camera.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local clamp = _t1.clamp
local lerp = _t1.lerp
local smooth = _t1.smooth
local damp = _t1.damp
local wrapAngle = _t1.wrapAngle
local quat = _t1.quat
local tracker, createCamera, mad, norm, D, yawOf, VIEWS, ORDER
tracker = function(rate) local x = 0
local v = 0
return J.getters({set = function(q) x = q
v = 0 end, step = function(q, dt) local e = math.exp((-rate * dt))
local p = (x + (v * dt))
local r = (q - p)
x = (p + (r * (1 - (e * e))))
v = (v + (((r * (1 - e)) * (1 - e)) / dt))
return x end}, {v = function() return v end}) end
createCamera = function(_t2) local W = _t2.world
local update, behind, start, T, out, fresh, base, turnV, pitch, dist, pull, pullV, side, lookY, lookP, lookT, fov, roll, shake, shakeT, landed, climb, lead, n, lift, low, spot, time, view, back, eyeY, aim, started, cam, last, focus
update = function(S, I, dt, pose) if I == nil then I = {} end
if dt == nil then dt = (1 / 60) end
if pose == nil then pose = nil end
local far, look, away, go, at, k
dt = clamp(dt, 0.0001, 0.1)
time = (time + dt)
if (J.T(I.pressed) and J.T(I.pressed.camera)) then cam.mode = ORDER[math.fmod((J.m_indexOf(ORDER, cam.mode) + 1), J.len(ORDER))]
end
local V = VIEWS[cam.mode]
for _, k in J.each(J.keys(V)) do view[k] = damp(view[k], V[k], 6, dt)
end
local m = S.mode
local vel = S.vel
local flat = J.hypot(vel[0], vel[2])
local speed = J.hypot(flat, vel[1])
local foot = ((m == "walk") or (m == "getup"))
local fall = (m == "bail")
local plan = (if J.T(S.air) then S.plan else S.air)
local up = quat.rot(S.rot, {[0] = 0, 1, 0})
local goal = (if ((foot and foot ~= 0 and foot ~= "") or (fall and fall ~= 0 and fall ~= "")) then {[0] = 0, 1, 0} else norm({[0] = (up[0] * 0.6), ((up[1] * 0.6) + 0.4), (up[2] * 0.6)}))
n = norm(v3.lerp(n, goal, (1 - math.exp((-6 * dt)))))
lift = damp(lift, (if (fall and fall ~= 0 and fall ~= "") then 0.35 else (if (foot and foot ~= 0 and foot ~= "") then 1.2 else view.lift)), 5, dt)
local A = mad(S.pos, n, lift)
if ((((fall and fall ~= 0 and fall ~= "") and (pose and pose ~= 0 and pose ~= "")) and J.T(pose.p)) and J.T(pose.p[0])) then A = {[0] = pose.p[0][0], (pose.p[0][1] + 0.15), pose.p[0][2]}
end
spot = damp(spot, (if ((plan and plan ~= 0 and plan ~= "") and (plan.tf > 0.5)) then (0.3 * smooth(0.25, 0.8, (plan.t / plan.tf))) else 0), 4, dt)
if ((plan and plan ~= 0 and plan ~= "") and (spot > 0)) then A = v3.lerp(A, mad(plan.p1, plan.n1, lift), spot)
end
if ((fresh and fresh ~= 0 and fresh ~= "") or (v3.dist(A, focus()) > 5)) then start(S, A)
end
local f = {[0] = T[0].step(A[0], dt), T[1].step(A[1], dt), (T[2].step(A[2], dt))}
last = f
local want = nil
local rate = 0
if (fall and fall ~= 0 and fall ~= "") then want = nil
base = (base + (0.1 * dt))
turnV = damp(turnV, 0, 4, dt)
elseif ((plan and plan ~= 0 and plan ~= "") and (plan.kind == "vert")) then want = yawOf(mad(v3.mul(plan.v1, 0.5), plan.out, 2))
rate = clamp((4.6 / plan.tf), 2.6, 6)
elseif (foot and foot ~= 0 and foot ~= "") then if (flat > 0.5) then local d = wrapAngle((yawOf(vel) - base))
want = (base + d)
rate = ((1.9 * (0.5 + (0.5 * math.cos(d)))) * smooth(0.4, 2.5, flat))
end
elseif (flat > 0.35) then want = yawOf(vel)
rate = ((4.4 * smooth(0.5, 2.6, flat)) * smooth(0.1, 0.45, (flat / (speed + 0.01))))
end
if J.T(S.lip) then want = (yawOf(quat.rot(S.rot, {[0] = 0, 0, 1})) + (0.9 * back))
rate = 1.2
end
if ((want ~= nil) and (rate > 0)) then local d = wrapAngle((want - base))
if (math.abs(d) > 2.2) then if not (side and side ~= 0 and side ~= "") then side = J.either(math.sign((if ((plan and plan ~= 0 and plan ~= "") and (math.abs(plan.vT) > 0.4)) then wrapAngle((yawOf(v3.mul(plan.tan, plan.vT)) - base)) else d)), 1)
end
if (math.sign(d) ~= side) then d = (d + ((side * math.pi) * 2))
end
else side = 0
end
turnV = (turnV + ((((d * rate) * rate) - ((2 * rate) * turnV)) * dt))
turnV = clamp(turnV, -4.2, 4.2)
else turnV = damp(turnV, 0, 5, dt)
side = 0
end
base = wrapAngle((base + (turnV * dt)))
back = J.either(math.sign(turnV), back)
local cx = (if J.T(I.cx) then I.cx else 0)
local cy = (if J.T(I.cy) then I.cy else 0)
if ((cx and cx ~= 0 and cx ~= "") or (cy and cy ~= 0 and cy ~= "")) then lookT = 0
if (foot and foot ~= 0 and foot ~= "") then base = wrapAngle((base - cx))
else lookY = clamp((lookY - cx), -2.9, 2.9)
end
lookP = clamp((lookP + cy), -0.9, 0.7)
else lookT = (lookT + dt)
end
if ((lookT > 1.1) and (speed > 0.8)) then local k = (2.4 * smooth(1.1, 2, lookT))
lookY = damp(lookY, 0, k, dt)
lookP = damp(lookP, 0, k, dt)
end
if ((foot and foot ~= 0 and foot ~= "") and (lookY and lookY ~= 0 and lookY ~= "")) then base = wrapAngle((base + lookY))
lookY = 0
end
local angle = (math.atan2(vel[1], (flat + 0.4)) * smooth(1, 3.5, speed))
climb = damp(climb, (if ((m == "ride") or (m == "manual")) then angle else (if (m == "grind") then (angle * 0.6) else (if (plan and plan ~= 0 and plan ~= "") then (angle * smooth(0.4, 0.9, (plan.t / plan.tf))) else (if J.T(S.air) then (angle * 0.35) else 0)))), 5, dt)
local tilt = (view.pitch + (if (climb > 0) then math.min(0.38, (climb * 0.42)) else (climb * 0.74)))
if ((plan and plan ~= 0 and plan ~= "") and (plan.kind ~= "deck")) then local s = (plan.t / plan.tf)
local down = (-0.55 - (0.78 * (1 - clamp(plan.n1[1], 0, 1))))
tilt = lerp((view.pitch + 0.25), down, (smooth(0.05, 0.72, s) * smooth(0.2, 0.55, plan.tf)))
elseif J.T(S.air) then tilt = ((view.pitch - (0.1 * smooth(0.4, 2.5, (S.air.height + 0.5)))) - (0.12 * smooth(1, 4, S.air.peak)))
end
if (fall and fall ~= 0 and fall ~= "") then tilt = -0.42
end
if (foot and foot ~= 0 and foot ~= "") then tilt = -0.17
end
aim = damp(aim, clamp(tilt, -1.3, 0.42), 11, dt)
pitch = damp(pitch, aim, (if (plan and plan ~= 0 and plan ~= "") then 4.5 else 5.5), dt)
local tall = (if (cam.aspect < 1) then 1.22 else 1)
local high = (if J.T(S.air) then math.max(0, S.air.height) else 0)
far = ((if (fall and fall ~= 0 and fall ~= "") then 4.2 else (if (foot and foot ~= 0 and foot ~= "") then (3.1 * (view.dist / 3.15)) else ((view.dist + (view.perSpeed * math.min(speed, 14))) + math.min(1.8, (high * 0.3))))) * tall)
dist = damp(dist, far, 3.2, dt)
fov = damp(fov, ((view.fov + (if (cam.aspect < 1) then 7 else 0)) + ((10 * view.wide) * smooth(3, 11, speed))), 3, dt)
local y = (base + lookY)
local p = clamp((pitch + lookP), -1.4, 0.75)
look = {[0] = (math.sin(y) * math.cos(p)), math.sin(p), (math.cos(y) * math.cos(p))}
away = v3.mul(look, -1)
local room = dist
local R = 0.24
local sideV = {[0] = math.cos(y), 0, -(math.sin(y))}
for _, s in J.each({[0] = 0, R, -R, n = 3}) do if J.T(W.cast(J.unpack(J.join({[0] = (f[0] + ((sideV[0] * s) * 0.3))}, {[0] = f[1]}, {[0] = (f[2] + ((sideV[2] * s) * 0.3))}, J.list(norm({[0] = ((away[0] * dist) + (sideV[0] * s)), (away[1] * dist), ((away[2] * dist) + (sideV[2] * s))})), {[0] = (dist + R)})))) then room = math.min(room, math.max(0.55, (W.hit.t - R)))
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
local eye = mad(f, away, pull)
low = damp(low, (if (foot and foot ~= 0 and foot ~= "") then 0.6 else view.least), 5, dt)
local need = 0
if J.T(W.cast(eye[0], (f[1] + 0.4), eye[2], 0, -1, 0, 8)) then local g = (W.hit.y + low)
if (eye[1] < g) then need = (g - eye[1])
end
end
eyeY = (if (eyeY == nil) then need else (if (need > eyeY) then damp(eyeY, need, 16, dt) else damp(eyeY, need, 5, dt)))
eye[1] = (eye[1] + eyeY)
go = (if ((J.T(S.air) or (foot and foot ~= 0 and foot ~= "")) or (fall and fall ~= 0 and fall ~= "")) then 0.06 else 0.14)
local l = {[0] = clamp((T[0].v * go), -1.1, 1.1), clamp(((T[1].v * go) * 0.5), -0.4, 0.4), (clamp((T[2].v * go), -1.1, 1.1))}
lead = v3.lerp(lead, l, (1 - math.exp((-3.5 * dt))))
at = v3.add(f, lead)
if (((S.land.t < landed) and (S.land.v > 5)) and not (fall and fall ~= 0 and fall ~= "")) then shake = clamp(((S.land.v - 4.5) * 0.012), 0, 0.055)
shakeT = 0
end
landed = S.land.t
if ((((fall and fall ~= 0 and fall ~= "") and J.T(S.bail)) and (S.bail.t < 0.05)) and (shakeT > 0.3)) then shake = 0.05
shakeT = 0
end
shakeT = (shakeT + dt)
k = (shake * math.exp((-shakeT * 9)))
if (k > 0.0001) then local dy = ((-k * math.sin((shakeT * 34))) * 1.2)
local dx = ((k * 0.5) * math.sin((shakeT * 41)))
eye[1] = (eye[1] + dy)
at[1] = (at[1] + (dy * 0.8))
eye[0] = (eye[0] + (sideV[0] * dx))
eye[2] = (eye[2] + (sideV[2] * dx))
end
roll = damp(roll, (if (m == "ride") then ((clamp((S.lean * S.travel), -1, 1) * 0.045) * smooth(3, 7, speed)) else 0), 3.5, dt)
out.eye = eye
out.at = at
out.up = norm({[0] = (sideV[0] * roll), 1, (sideV[2] * roll)})
out.fovY = (fov * D)
cam.yaw = wrapAngle(y)
return out end
behind = function(S) return (if (J.hypot(S.vel[0], S.vel[2]) > 1) then yawOf(S.vel) else yawOf(v3.mul(quat.rot(S.rot, {[0] = 0, 0, 1}), S.travel))) end
start = function(S, A) for i = 0, 2 do J.m_set(T[i], A[i])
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
T = {[0] = tracker(13), tracker(10), (tracker(13))}
out = {eye = {[0] = 0, 2, -4}, at = {[0] = 0, 1, 0}, up = {[0] = 0, 1, 0}, fovY = 1, near = 0.08, far = 600}
fresh = true
base = 0
turnV = 0
pitch = -0.2
dist = 3.2
pull = 9
pullV = 0
side = 0
lookY = 0
lookP = 0
lookT = 9
fov = 58
roll = 0
shake = 0
shakeT = 9
landed = 9
climb = 0
lead = {[0] = 0, 0, 0}
n = {[0] = 0, 1, 0}
lift = 0.95
low = 0.45
spot = 0
time = 0
view = J.assign({}, VIEWS.normal)
back = 1
eyeY = nil
aim = -0.2
started = true
cam = {yaw = 0, mode = "normal", aspect = 1.6, modes = ORDER, set = function(name) if J.T(VIEWS[name]) then cam.mode = name
end end, reset = function(S) fresh = true
if (S and S ~= 0 and S ~= "") then cam.yaw = behind(S)
end end, update = update}
last = {[0] = 0, 0, 0}
focus = function() return last end
return cam end
mad = v3.mad
norm = v3.norm
D = (math.pi / 180)
yawOf = function(d) return math.atan2(d[0], d[2]) end
VIEWS = {normal = {dist = 3.15, perSpeed = 0.12, pitch = -0.2, fov = 58, wide = 1, lift = 0.95, least = 0.45}, close = {dist = 2.25, perSpeed = 0.08, pitch = -0.13, fov = 60, wide = 1, lift = 1.05, least = 0.4}, far = {dist = 4.9, perSpeed = 0.15, pitch = -0.3, fov = 56, wide = 0.8, lift = 0.85, least = 0.6}, filmer = {dist = 1.75, perSpeed = 0.03, pitch = 0.06, fov = 84, wide = 0.7, lift = 0.62, least = 0.16}}
ORDER = J.keys(VIEWS)
return {VIEWS = VIEWS, createCamera = createCamera}
