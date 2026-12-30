--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/play/script.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_hypot2(a, b) return math.sqrt(a * a + b * b) end
local _t1 = require(script.Parent.Parent.play.main)
local createPlay = _t1.createPlay
local function held(t, a, b) return ((t >= a) and (t < b)) end
local KEYS = {[0] = "ollie", "flip", "grab", "grind", "board", "stanceKey", "special", "camera", "respawn"}
local RUNS = {[0] = {[0] = "push", 9, 6, function() return {y = 1} end}, {[0] = "ollie and flips", 14, 9, function(t) return {y = (if (t < 3) then 1 else 0), ollie = held(math.fmod(t, 2), 0.6, 1), flip = held(math.fmod(t, 2), 1.2, 1.25), x = (if J_T(held(math.fmod(t, 2), 1.15, 1.3)) then -1 else 0)} end}, {[0] = "vert", 6, 14, function(t, S) return {y = 1, x = (if (S.mode == "air") then 1 else 0), grab = (((S.mode == "air") and (S.air.t > 0.1)) and (S.air.left > 0.3))} end}, {[0] = "mega", 0, 9, function(t, S) return {y = 1, grab = (((S.mode == "air") and (S.air.t > 0.2)) and (S.air.left > 0.4))} end}, {[0] = "pool", 2, 12, function(t) return {y = 1, x = 0.4} end}, {[0] = "mini and lips", 7, 12, function(t) return {y = 0.7, grind = held(math.fmod(t, 4), 1.5, 3)} end}, {[0] = "stairs", 13, 7, function(t) return {y = 1, ollie = held(t, 1.2, 1.8), grind = (t > 1.9)} end}, {[0] = "board button", 11, 8, function(t) return {y = 1, board = (function() local _t4 = (function() local _t3 = (function() local _t2 = held(t, 0.5, 0.6); return if J_T(_t2) then _t2 else held(t, 2, 2.1) end)(); return if J_T(_t3) then _t3 else held(t, 4, 4.1) end)(); return if J_T(_t4) then _t4 else held(t, 5.4, 5.5) end)(), ollie = held(t, 5, 5.1)} end}, {[0] = "fall", 10, 7, function(t) return {y = 1, ollie = held(t, 0.6, 1), x = (if J_T(held(t, 0.9, 3)) then 0.3 else 0), flip = held(t, 1.05, 3.6)} end}}
local function buttons(now, was) local KEYS = KEYS
local I = J.assign({x = 0, y = 0, cx = 0, cy = 0, pressed = {}, released = {}}, now)
for _, k in J_each(KEYS) do I[k] = (not not J_T(I[k]))
I.pressed[k] = (if J_T(I[k]) then (not J_T(was[k])) else I[k])
I.released[k] = ((not J_T(I[k])) and (not not J_T(was[k])))
was[k] = I[k]
end
I.dir = (if (J_hypot2(I.x, I.y) < 0.4) then 0 else (math.fmod((math.floor((math.atan2(I.x, I.y) / (math.pi / 4)) + 0.5) + 8), 8) + 1))
return I end
local function record(park, which) local _t5 = RUNS[which]
local at = _t5[1]
local T = _t5[2]
local script_ = _t5[3]
local G = createPlay({park = park})
local rows = {}
local says = {}
local was = {}
G.bus.on("*", function(d, n) if (n ~= "*") then J.m_push(says, (if (n == "newTrick") then ("newTrick:" .. J.str(d.def.id)) else n))
end end)
J.m_set(G.sim, {assists = "normal"})
G.sim.respawn(at)
do local i = 0
local _t6 = false
while true do
if _t6 then i = i + 1 end
_t6 = true
if not (i < (T * 60)) then break end
do local I = buttons(script_(G.S.time, G.S), was)
G.frame((1 / 60), I)
local p = G.pose
if (math.fmod(i, 3) == 0) then J.m_push(rows, J.join({[0] = G.S.mode}, J.list(G.S.pos), J.list(p.p[0]), J.list(p.p[5]), J.list(p.q[5]), J.list(p.board.p), J.list(p.board.q), J.list(G.view.eye)))
end end
end end
return {rows = rows, says = J.m_join(says, " "), mode = "", score = (if J_T(G.rules.state) then (if J_T(G.rules.state.score) then G.rules.state.score else 0) else 0)} end
return {RUNS = RUNS, buttons = buttons, record = record}
