--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/anim/stage.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local function _smooth(a, b, x) local t = _clamp(((x - a) / (b - a)))
return ((t * t) * (3 - (2 * t))) end
local function quat_y(r) return {[0] = 0, math.sin((r / 2)), 0, (math.cos((r / 2)))} end
local function quat_mul(a, b) return {[0] = ((((a[3] * b[0]) + (a[0] * b[3])) + (a[1] * b[2])) - (a[2] * b[1])), ((((a[3] * b[1]) - (a[0] * b[2])) + (a[1] * b[3])) + (a[2] * b[0])), ((((a[3] * b[2]) + (a[0] * b[1])) - (a[1] * b[0])) + (a[2] * b[3])), ((((a[3] * b[3]) - (a[0] * b[0])) - (a[1] * b[1])) - (a[2] * b[2]))} end
local function quat_yTo(o, r) o[0], o[1], o[2], o[3] = 0, math.sin((r / 2)), 0, math.cos((r / 2)); return o end
local function quat_xTo(o, r) o[0], o[1], o[2], o[3] = math.sin((r / 2)), 0, 0, math.cos((r / 2)); return o end
local function quat_z(r) return {[0] = 0, 0, math.sin((r / 2)), (math.cos((r / 2)))} end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_nn(a, b) if a ~= nil then return a end return b end
local _s1 = {[0] = 0, 0, 0, 0}
local _s2 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local G = 9.81
local function blankState() return {time = 0, mode = "ride", modeT = 0, pos = {[0] = 0, 0, 0}, rot = {[0] = 0, 0, 0, 1}, vel = {[0] = 0, 0, 0}, spin = 0, speed = 0, stance = "regular", travel = 1, pop = -1, ground = {n = {[0] = 0, 1, 0}, mat = "concrete", slope = 0, vert = false, wall = false}, crouch = 0, lean = 0, brake = 0, tuck = 0, push = nil, load = 1, land = {t = 9, v = 0, quality = "clean"}, popT = 9, air = nil, trick = nil, grind = nil, balance = 0, balanceV = 0, hold = nil, walk = nil, board = "feet", boardT = 9, bail = nil, special = 0} end
local G2 = (G / 2)
local function jumpOn(run, ledge) return function(def, _t2) local base = _t2.base
local start = _t2.start
local a = 1
local up = 0.1
local d = 0.24
local vy = 2.4
local F = ((vy + math.sqrt(((vy * vy) + ((2 * G) * ledge)))) / G)
local end_ = (a + F)
return {dur = (end_ + 1.1), start = start, ledge = ledge, at = function(t) local ledge = ledge
local run = run
local end_ = end_
local q = (t - a)
local y = ((ledge + (vy * q)) - ((G2 * q) * q))
local walk = {speed = run, yaw = 0, air = false, run = (run > 2.5)}
if (t < a) then return base({time = t, mode = "walk", modeT = (t + 2), pos = {[0] = 0, ledge, 0}, speed = run, vel = {[0] = 0, 0, run}, walk = walk, board = "hand", boardT = 9})
end
if (t < end_) then local S = base({time = t, pos = {[0] = 0, math.max(0, y), 0}, vel = {[0] = 0, (vy - (G * q)), run}, speed = run, load = 0, ground = nil})
if (q < (up + d)) then return J.assign(S, {mode = "walk", modeT = q, walk = J.assign({}, walk, {air = true}), board = (if (q < up) then "hand" else "drop"), boardT = (if (q < up) then 9 else (q - up))})
end
return J.assign(S, {mode = "air", modeT = ((q - up) - d), air = {t = ((q - up) - d), height = (y - ledge), peak = 0.2, body = 0, left = (end_ - t)}})
end
return base({time = t, modeT = (t - end_), speed = math.max(1, run), land = {t = (t - end_), v = (3 + (ledge * 1.5)), quality = "clean"}, load = (1 + (1.6 * math.exp((-((t - end_)) * 9))))}) end} end end
local SCENES = {powerslide = function(def, _t3) local base = _t3.base
local start = _t3.start
local sx = _t3.sx
return {dur = 2.8, start = start, at = function(t) local k = (_smooth(0.6, 0.85, t) * (1 - _smooth(1.6, 1.95, t)))
return base({time = t, modeT = t, vel = {[0] = 0, 0, (3.4 - (t * 0.5))}, speed = (3.4 - (t * 0.5)), brake = k, slide = (-k * sx)}) end} end, revert = function(def, _t4) local base = _t4.base
local start = _t4.start
local sx = _t4.sx
return {dur = 2.4, start = start, at = function(t) local r = _clamp(((t - 0.8) / 0.46))
local a = ((((-sx * math.pi) * r) * r) * (3 - (2 * r)))
return base({time = t, modeT = t, vel = {[0] = 0, 0, 3}, rot = quat_y(a), travel = (if (r >= 1) then -1 else 1), slip = (if (r >= 1) then 0 else a), revert = (if ((r > 0) and (r < 1)) then {t = (t - 0.8), dur = 0.46, dir = -sx} else nil)}) end} end, kickturn = function(def, _t5) local base = _t5.base
local start = _t5.start
local sx = _t5.sx
return {dur = 2.6, start = start, at = function(t) local r = _clamp(((t - 0.7) / 0.75))
local e = ((r * r) * (3 - (2 * r)))
local w = (if ((r > 0) and (r < 1)) then ((((math.pi / 0.75) * 6) * r) * (1 - r)) else 0)
return base({time = t, modeT = t, speed = 0.7, vel = {[0] = 0, 0, 0}, rot = quat_y(((-sx * math.pi) * e)), spin = (-sx * w)}) end} end, ["drop-in"] = function(def, _t6) local base = _t6.base
local start = _t6.start
local a = 1.1
local d = 0.5
local k = ((64 * 3.141592653589793) / 180)
return {dur = ((a + d) + 0.9), start = start, lip = true, at = function(t) local s = _clamp(((t - a) / d))
local e = ((s * s) * (3 - (2 * s)))
local after = math.max(0, ((t - a) - d))
local run = ((0.62 * e) + (after * 0.5))
local y = ((-(math.sin((k * e))) * run) - 0.02)
local z = ((math.cos((k * e)) * run) * 0.6)
return base({time = t, modeT = t, pos = {[0] = 0, y, (-0.3 - z)}, rot = quat_mul(quat_yTo(_s1, 3.141592653589793), quat_xTo(_s2, (k * e))), speed = (s * 3), vel = {[0] = 0, (-2 * s), (-1 * s)}, load = 1, drop = (if (s < 1) then {t = (s * d), dur = d, kind = "drop-in", wait = true} else nil), land = (if (s >= 1) then {t = after, v = 1.5, quality = "clean"} else {t = 9, v = 0, quality = "clean"})}) end} end, wallride = function(def, _t7) local base = _t7.base
local start = _t7.start
local a = 0.6
local up = 0.26
local w = 1
local dn = 0.3
local function turned(f) return quat_z(((f * 3.141592653589793) / 2)) end
return {dur = ((((a + up) + w) + dn) + 0.9), start = start, at = function(t) local q = (t - a)
local y = (0.25 + (0.55 * math.sin((3.141592653589793 * _clamp(((q - (up * 0.5)) / (w + up)))))))
if (q < 0) then return base({time = t, modeT = t, crouch = _clamp(((t - 0.2) / 0.35))})
end
if (q < up) then return base({time = t, mode = "air", modeT = q, popT = q, pos = {[0] = 0, ((y * q) / up), 0}, rot = turned(_smooth(0, up, q)), vel = {[0] = 0, 1.5, 3}, load = 0, ground = nil, air = {t = q, height = ((y * q) / up), peak = 0.3, body = 0, left = (up - q)}})
end
if (q < (up + w)) then return base({time = t, mode = "wall", modeT = (q - up), pos = {[0] = 0, y, 0}, rot = turned(1), vel = {[0] = 0, 0, 3}, load = 0.8, wall = {t = (q - up), side = 1}})
end
local k = ((q - up) - w)
if (k < dn) then return base({time = t, mode = "air", modeT = k, popT = 9, pos = {[0] = 0, (0.3 * (1 - ((k / dn) ^ 2))), 0}, rot = turned((1 - _smooth(0, dn, k))), vel = {[0] = 0, -1.5, 3}, load = 0, ground = nil, air = {t = k, height = 0, peak = 0, body = 0, left = (dn - k)}})
end
return base({time = t, modeT = (k - dn), land = {t = (k - dn), v = 2.4, quality = "clean"}}) end} end, ["acid-drop"] = function(def, _t8) local base = _t8.base
local start = _t8.start
local a = 0.6
local h = 0.9
local F = math.sqrt(((2 * h) / G))
return {dur = ((a + F) + 1.1), start = start, ledge = h, at = function(t) local F = F
local q = (t - a)
if (q < 0) then return base({time = t, modeT = t, pos = {[0] = 0, h, 0}})
end
if (q < F) then return base({time = t, mode = "air", modeT = q, pos = {[0] = 0, (h - ((G2 * q) * q)), 0}, vel = {[0] = 0, (-G * q), 3}, load = 0, ground = nil, air = {t = q, height = ((-G2 * q) * q), peak = 0, body = 0, left = (F - q)}})
end
return base({time = t, modeT = (q - F), land = {t = (q - F), v = (G * F), quality = "clean"}}) end} end, firecracker = function(def, _t9) local base = _t9.base
local start = _t9.start
return {dur = 2.4, start = start, at = function(t) local n = _clamp(((t - 0.6) / 0.16), 0, 5)
local i = math.floor(n)
local f = (n - i)
local y = ((0.17 * 5) - (0.17 * (i + (f * f))))
return base({time = t, modeT = t, pos = {[0] = 0, y, 0}, load = (if ((n > 0) and (n < 5)) then (1.6 * f) else 1), drop = (if ((n > 0) and (n < 5)) then {t = 0.4, dur = 1, kind = "stairs"} else nil), land = (if (n >= 5) then {t = (t - 1.4), v = 1.6, quality = "clean"} else {t = 9, v = 0, quality = "clean"})}) end} end, ["bomb-drop"] = jumpOn(0, 0.9), caveman = jumpOn(3.2, 0)}
local function startOf(def) local id = def.id
if J.m_test(J.regex("^nollie|^gingersnap|^helipop|^ghetto-bird", ""), id) then return {travel = 1, pop = 1}
end
if J.m_test(J.regex("^fakie|cab|^caballerial", ""), id) then return {travel = -1, pop = -1}
end
if J.m_test(J.regex("^switch", ""), id) then return {travel = -1, pop = 1}
end
return {travel = 1, pop = -1} end
local function stage(def, opt) if opt == nil then opt = {} end
local mv = (if J_T(def.move) then def.move else {})
local start = startOf(def)
local stance = (if J_T(opt.stance) then opt.stance else "regular")
local sx = (if (stance == "goofy") then -1 else 1)
local v = (if opt.speed ~= nil then opt.speed else 3.2)
local fam = def.family
local grind = ((fam == "grind") or (fam == "slide"))
local lip = ((fam == "lip") or (fam == "plant"))
local foot = (fam == "footplant")
local still = ((fam == "manual") or (fam == "freestyle"))
local long = (((fam == "grab") or (fam == "air")) and (def.id ~= "ollie-airwalk"))
local T = (if J_T(opt.air) then opt.air else (if long then 1.35 else (if J.m_test(J.regex("triple", ""), def.id) then 0.84 else (if J.m_test(J.regex("double|360|540|gazelle|big", ""), def.id) then 0.72 else 0.62))))
local rideT = 0.45
local pop = (rideT + 0.45)
local body = (((-((if mv.body ~= nil then mv.body else 0)) * sx) * 3.141592653589793) / 180)
local function base(o) return J.assign(blankState(), J.assign({}, {stance = stance}, start, J.all({speed = v, vel = {[0] = 0, 0, 0}}, {"speed"})), o) end
local function spinOf(u) local x = _clamp(((u - 0.04) / 0.86))
return ((((x * x) * (3 - (2 * x))) * 0.35) + (x * 0.65)) end
local shown = (if opt.height ~= nil then opt.height else (if long then 0.42 else 1))
local function jump(t, H) local T = T
local long = long
local mv = mv
local vy = ((G * T) / 2)
local y = (((vy * t) - (((G * t) * t) / 2)) * shown)
local u = (t / T)
local S = base({time = H, mode = "air", modeT = t, popT = (if (long and not J_T(opt.popped)) then 9 else t), load = 0, ground = nil})
S.pos = {[0] = 0, y, 0}
S.rot = quat_y((body * spinOf(u)))
S.vel = {[0] = 0, ((vy - (G * t)) * shown), 0}
S.spin = ((body * (spinOf((u + 0.01)) - spinOf((u - 0.01)))) / (0.02 * T))
S.air = {t = t, height = y, peak = (((vy * vy) / 2) / G), body = ((if J_T(mv.body) then mv.body else 0) * spinOf(u)), left = (T - t)}
if (fam == "grab") then if ((t > 0.16) and (t < (T - 0.24))) then S.trick = {def = def, t = (t - 0.16), dur = 0.22, p = _clamp(((t - 0.16) / 0.22)), caught = (t > 0.38), hold = true, kind = "grab"}
end
elseif ((mv.roll ~= nil) or long) then local s = (if J_T(mv.late) then (0.4 * T) else (if long then 0.06 else 0))
local d = (if J_T(mv.dur) then mv.dur else (if J_T(mv.late) then (0.4 * T) else (if long then (T * 0.86) else (T * 0.68))))
local p = ((t - s) / d)
if (p < 1) then S.trick = {def = def, t = math.max(0, (t - s)), dur = d, p = _clamp(p), caught = false, hold = false, kind = (if J_T(mv.late) then "late" else "flip")}
end
end
return S end
local function landed(t, H) local half = (math.fmod(math.floor((math.abs((if J_T(mv.body) then mv.body else 0)) / 180) + 0.5), 2) == 1)
local S = base({time = H, modeT = t, popT = (t + T), land = {t = t, v = (((G * T) / 2) * (if long then 0.7 else 1)), quality = (if J_T(opt.quality) then opt.quality else "clean")}})
S.rot = quat_y(body)
if half then S.travel = -(S.travel)
end
S.load = (1 + ((1.6 * math.exp((-t * 9))) * _smooth(0, 0.05, t)))
return S end
if J_T(SCENES[def.id]) then return SCENES[def.id](def, {base = base, start = start, sx = sx, v = v})
end
if grind then local side = (if J_T(opt.side) then opt.side else ((if (mv.approach == "frontside") then -1 else 1) * sx))
local hold = 1.7
local y0 = 0.42
local up = 0.44
local g0 = (pop + up)
local end_ = (g0 + hold)
local off = 0.36
local function fly(t, q, vy, y, left, peak) local S = base({time = t, mode = "air", modeT = q, popT = q, load = 0, ground = nil})
local h = ((vy * q) - (((G * q) * q) / 2))
S.pos = {[0] = 0, math.max(0, (y + h)), 0}
S.vel = {[0] = 0, (vy - (G * q)), 0}
S.air = {t = q, height = h, peak = peak, body = 0, left = left}
return S end
return {dur = (end_ + 1.2), rail = {y = y0}, start = start, at = function(t) if (t < pop) then return base({time = t, crouch = _clamp(((t - rideT) / 0.42))})
end
if (t < g0) then return fly(t, (t - pop), ((y0 + (((G * up) * up) / 2)) / up), 0, (g0 - t), (y0 + 0.08))
end
if (t < end_) then local q = (t - g0)
local S = base({time = t, mode = "grind", modeT = q, popT = (t - pop)})
S.pos = {[0] = 0, y0, 0}
S.balance = J_nn((function() local _t10 = opt.balance; return if _t10 then _t10(q) else nil end)(), ((0.35 * math.sin((q * 3.1))) * _smooth(0.1, 0.6, q)))
S.grind = {def = def, edge = nil, u = 0, side = side, entry = 0, balance = S.balance, t = q}
return S
end
if (t < (end_ + off)) then return fly(t, (t - end_), (((G * off) / 2) - (y0 / off)), y0, ((end_ + off) - t), 0.03)
end
local q = ((t - end_) - off)
return base({time = t, modeT = q, popT = (q + off), land = {t = q, v = 2.7, quality = "clean"}}) end}
end
if (foot and J.m_includes(mv.balance, "ground")) then local a = 0.7
local off = 0.2
local F = 0.72
local function tr(t, p) return {def = def, t = t, dur = 0.75, p = p, caught = false, hold = false, kind = "foot"} end
return {dur = (((a + off) + F) + 0.95), start = start, at = function(t) if (t < a) then return base({time = t})
end
if (t < (a + off)) then return base({time = t, crouch = (_smooth(0, off, (t - a)) * 0.8), trick = tr((t - a), ((0.25 * (t - a)) / off))})
end
local q = ((t - a) - off)
if (q < F) then local S = jump(((q * T) / F), t)
S.trick = tr((q + off), _clamp((0.25 + ((0.75 * q) / 0.5))))
return S
end
return landed((q - F), t) end}
end
if ((lip or foot) or still) then local mode0 = (if (fam == "freestyle") then "stance" else "")
local timed = ((mode0 == "stance") and (((mv.holds == false) or (mv.roll ~= nil)) or (mv.shuv ~= nil)))
local hold = (if timed then 0.95 else (if (fam == "plant") then 2 else (if foot then 1.4 else 2.6)))
local a = 0.6
local mode = (if ((fam == "plant") or foot) then "plant" else (if (fam == "lip") then "lip" else (if (fam == "manual") then "manual" else "stance")))
return {dur = ((a + hold) + 0.9), start = start, lip = lip, at = function(t) local S = base({time = t, speed = (if ((lip or foot) or (mode == "stance")) then 0.6 else v)})
if ((t > a) and (t < (a + hold))) then local q = (t - a)
S.mode = mode
S.modeT = q
S.hold = {def = def, t = q, dur = (if timed then 0.95 else 0)}
S.balance = J_nn((function() local _t11 = opt.balance; return if _t11 then _t11(q) else nil end)(), ((0.3 * math.sin((q * 2.7))) * _smooth(0.2, 0.8, q)))
elseif (t >= (a + hold)) then S.modeT = ((t - a) - hold)
S.land = {t = S.modeT, v = 1.2, quality = "clean"}
end
return S end}
end
return {dur = ((pop + T) + 0.95), start = start, at = function(t) if (t < pop) then return base({time = t, crouch = _clamp(((t - rideT) / 0.42))})
end
return (if (t < (pop + T)) then jump((t - pop), t) else landed(((t - pop) - T), t)) end} end
return {blankState = blankState, startOf = startOf, stage = stage}
