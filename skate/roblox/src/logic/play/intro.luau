--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/play/intro.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local quat = _t1.quat
local smooth = _t1.smooth
local lerp = _t1.lerp
local clamp = _t1.clamp
local wrapAngle = _t1.wrapAngle
local _t2 = require(script.Parent.Parent.core.rig)
local newPose = _t2.newPose
local COUNT = _t2.COUNT
local B = _t2.B
local createIntro, STEP, LANE, STOP, NAMES, LONGEST, copy
createIntro = function(G) local hold, stage, steer, drive, step, between, shoot, face, S, m, old, now, pose, I, held, it, wheel0, wheel1, shotT, look, body, straight, snake, SHOTS
hold = function(x, y, on) I.x = x
I.y = y
for _, n in J.each(NAMES) do local is = (on == n)
local was = (not not J.T(held[n]))
I[n] = is
I.pressed[n] = (if (is and is ~= 0 and is ~= "") then (not (was and was ~= 0 and was ~= "")) else is)
I.released[n] = (if (was and was ~= 0 and was ~= "") then (not (is and is ~= 0 and is ~= "")) else was)
held[n] = is
end end
stage = function(s) it.stage = s
it.t = 0 end
steer = function(way, line, ahead, k) local want = math.atan2((way * ahead), (line((S.pos[0] + (way * ahead))) - S.pos[2]))
local have = math.atan2(m.dir[0], m.dir[2])
return clamp((-(wrapAngle((want - have))) * k), -1, 1) end
drive = function() it.t = (it.t + STEP)
local s = it.stage
local x = S.pos[0]
local y = S.pos[1]
if (s == "roll") then m.v = math.min(9.15, (m.v + ((if (x > 33) then 5.2 else 1) * STEP)))
local flat = (y < 0.12)
hold((if (flat and flat ~= 0 and flat ~= "") then steer(1, straight, 3, 2.2) else 0), (if (flat and flat ~= 0 and flat ~= "") then 1 else 0), (if ((y > 1.2) and (y < 2.75)) then "ollie" else ""))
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
step = function() copy(now, old)
wheel0 = wheel1
drive()
G.frame(STEP, I, false)
copy(G.pose, now)
wheel1 = G.wheel
it.all = (it.all + STEP) end
between = function(k) for i = 0, J.under(COUNT) do pose.p[i] = v3.lerp(old.p[i], now.p[i], k)
pose.q[i] = quat.slerp(old.q[i], now.q[i], k)
end
pose.board.p = v3.lerp(old.board.p, now.board.p, k)
pose.board.q = quat.slerp(old.board.q, now.board.q, k) end
shoot = function(real) local s = it.stage
local want = (if (s == "roll") then (if (body[0] > 41.5) then "ramp" else "chase") else (if (s == "air") then (if ((it.t > 0.3) and (it.t < 1)) then "sky" else "ramp") else (if (s == "down") then "ramp" else (if (s == "snake") then "snake" else (if (s == "brake") then "stop" else (if (s == "kick") then (if (it.t > 0.22) then "kick" else "stop") else (if (s == "title") then "title" else "face")))))))
if (want ~= it.shot) then it.shot = want
shotT = 0
else shotT = (shotT + real)
end
local c = SHOTS[it.shot](body)
local wide = clamp((1.45 / math.max(0.3, it.aspect)), 1, 2.1)
it.view = {eye = c.eye, at = c.at, up = {[0] = 0, 1, 0}, fovY = (2 * math.atan2((math.tan((c.fov / 2)) * wide), 1)), focus = J.join(J.list(body))} end
face = function(real) local last = ((it.stage == "smile") or (it.stage == "title"))
local on = (if (last and last ~= 0 and last ~= "") then last else ((it.stage == "kick") and (it.t > 1)))
look = clamp((look + (if (on and on ~= 0 and on ~= "") then (real / 0.45) else (-real / 0.3))), 0, 1)
it.smile = (if (it.stage == "smile") then smooth(0.2, 0.7, it.t) else (if (it.stage == "title") then 1 else 0))
if ((look <= 0) or not J.T(it.view)) then return
end
local h = pose.p[B.head]
local e = it.view.eye
local to = quat.look(v3.norm({[0] = (e[0] - h[0]), (((e[1] - h[1]) - 0.05) * 0.8), (e[2] - h[2])}), {[0] = 0, 1, 0})
local k = smooth(0, 1, look)
local tilt = quat.mul(to, quat.mul(quat.x((-0.05 * it.smile)), quat.z((0.09 * it.smile))))
local turn = quat.slerp(pose.q[B.head], tilt, (k * 0.94))
pose.q[B.neck] = quat.slerp(pose.q[B.neck], quat.slerp(pose.q[B.neck], to, 0.4), k)
pose.q[B.head] = turn end
S = G.S
local sim = G.sim
local rules = G.rules
m = sim.m
old = newPose()
now = newPose()
pose = newPose()
local pick = rules.pick
local stance = S.stance
I = {x = 0, y = 0, cx = 0, cy = 0, dir = 0, taps = 0, pressed = {}, released = {}}
held = {}
it = {pose = pose, wheel = 0, view = nil, smile = 0, over = false, fell = false, stage = "roll", t = 0, all = 0, shot = "chase", slow = 1, aspect = 1.78}
local left = 0
wheel0 = 0
wheel1 = 0
shotT = 0
look = 0
body = {[0] = 0, 0, 0}
local best = rules.byId.mctwist
local trick = J.assign({}, best, {move = J.assign({}, best.move, {dur = 1.02})})
straight = function() return LANE end
snake = function(x) return ((LANE + 0.35) - (((0.95 * math.sin(((((41.8 - x) / 8) * math.pi) * 2))) * smooth(43.5, 41.5, x)) * smooth((STOP + 1.5), (STOP + 4.5), x))) end
SHOTS = {chase = function(b) return {eye = {[0] = ((b[0] - 1.9) - (0.25 * shotT)), 0.34, (b[2] + 0.72)}, at = {[0] = (b[0] + 1.6), 0.92, (b[2] - 0.12)}, fov = 1.12} end, ramp = function(b) return {eye = {[0] = 44.3, 0.4, 22.3}, at = {[0] = b[0], (b[1] + 0.9), b[2]}, fov = lerp(0.9, 0.56, smooth(0.6, 4.2, b[1]))} end, sky = function(b) local a = (2.35 + (0.42 * shotT))
return {eye = {[0] = (b[0] - (2.9 * math.sin(a))), (b[1] + 0.4), (b[2] + (2.9 * math.cos(a)))}, at = {[0] = b[0], (b[1] + 0.85), b[2]}, fov = 0.76} end, snake = function(b) return {eye = {[0] = (b[0] - 3.5), 0.62, ((LANE + 0.1) + ((b[2] - LANE) * 0.2))}, at = {[0] = b[0], 0.88, (LANE + ((b[2] - LANE) * 0.8))}, fov = 0.78} end, stop = function(b) return {eye = {[0] = (STOP - 1.7), 0.26, (LANE - 0.3)}, at = {[0] = b[0], 0.98, b[2]}, fov = 0.96} end, kick = function(b) return {eye = {[0] = ((b[0] - 3) + (0.55 * smooth(0, 1.4, shotT))), 0.85, (b[2] - 0.85)}, at = {[0] = b[0], 0.95, b[2]}, fov = 0.88} end, title = function(b) local up = (it.aspect < 1)
local a = (0.1 * math.sin((shotT * 0.23)))
local k = (if (up and up ~= 0 and up ~= "") then 0 else 0.62)
return {eye = {[0] = (b[0] - 2.75), (1.1 + (0.05 * math.sin((shotT * 0.31)))), ((b[2] - 0.75) + a)}, at = {[0] = b[0], (if (up and up ~= 0 and up ~= "") then 0.62 else 0.98), (b[2] - k)}, fov = 0.72} end, face = function(b) local h = pose.p[B.head]
return {eye = {[0] = ((h[0] - 0.92) + (0.1 * smooth(0, 2, shotT))), (h[1] + 0.05), (h[2] - 0.26)}, at = {[0] = h[0], (h[1] + 0.045), h[2]}, fov = 0.42} end}
it.frame = function(dt) if (it.stage == "air") then it.slow = lerp(1, 0.38, (smooth(0.28, 0.42, it.t) * smooth(1.05, 0.85, it.t)))
else it.slow = 1
end
left = (left + (math.min(dt, 0.1) * it.slow))
while ((left >= STEP) and not J.T(it.over)) do left = (left - STEP)
step()
end
local k = (if J.T(it.over) then 1 else (left / STEP))
between(k)
it.wheel = lerp(wheel0, wheel1, k)
body = {[0] = pose.p[0][0], (pose.p[0][1] - 0.92), pose.p[0][2]}
if ((S.mode == "ride") or (S.mode == "walk")) then body[1] = lerp(S.pos[1], body[1], 0.3)
end
shoot(dt)
face(dt)
return it end
it.title = function() if (it.stage == "title") then return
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
STEP = (1 / 60)
LANE = 24.7
STOP = 27
NAMES = {[0] = "ollie", "flip", "grab", "grind", "board", "stanceKey", "special"}
LONGEST = {roll = 5, air = 4, down = 3, snake = 6, brake = 3, kick = 3, smile = 1.9}
copy = function(a, b) for i = 0, J.under(COUNT) do b.p[i] = J.join(J.list(a.p[i]))
b.q[i] = J.join(J.list(a.q[i]))
end
b.board.p = J.join(J.list(a.board.p))
b.board.q = J.join(J.list(a.board.q)) end
return {createIntro = createIntro}
