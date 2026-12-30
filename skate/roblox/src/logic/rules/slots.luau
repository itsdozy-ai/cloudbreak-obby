--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/rules/slots.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_under(v) return math.ceil(v) - 1 end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function v3_dot(a, b) return (((a[0] * b[0]) + (a[1] * b[1])) + (a[2] * b[2])) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function v3_subTo(o, a, b) o[0], o[1], o[2] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2]); return o end
local function v3_mad(a, b, s) return {[0] = (a[0] + (b[0] * s)), (a[1] + (b[1] * s)), (a[2] + (b[2] * s))} end
local function J_hypot3(a, b, c) return math.sqrt(a * a + b * b + c * c) end
local function v3_dist(a, b) return J_hypot3((a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])) end
local function v3_norm(a) local l = J_hypot3(a[0], a[1], a[2])
return (if (l > 1e-9) then {[0] = (a[0] / l), (a[1] / l), (a[2] / l)} else {[0] = 0, 0, 0}) end
local function J_set3(o, a, b, c) o[0], o[1], o[2] = a, b, c; return o end
local function v3_len(a) return J_hypot3(a[0], a[1], a[2]) end
local function v3_mul(a, s) return {[0] = (a[0] * s), (a[1] * s), (a[2] * s)} end
local function v3_mulTo(o, a, s) o[0], o[1], o[2] = (a[0] * s), (a[1] * s), (a[2] * s); return o end
local function quat_rot(q, v) local x, y, z, w = q[0], q[1], q[2], q[3]
local a = (2 * ((y * v[2]) - (z * v[1])))
local b = (2 * ((z * v[0]) - (x * v[2])))
local c = (2 * ((x * v[1]) - (y * v[0])))
return {[0] = (((v[0] + (w * a)) + (y * c)) - (z * b)), (((v[1] + (w * b)) + (z * a)) - (x * c)), (((v[2] + (w * c)) + (x * b)) - (y * a))} end
local _k1 = {[0] = 1, 0, 0}
local _k2 = {[0] = 0, 0, 1}
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local _s1 = {[0] = 0, 0, 0, 0}
local _t1 = require(script.Parent.Parent.core.math)
local CONTEXTS = {[0] = "flip", "grab", "grind", "manual", "lip", "foot", "stance", "special"}
local DIRS = {[0] = "none", "up", "up-right", "right", "down-right", "down", "down-left", "left", "up-left"}
local DEFAULTS = {flip = {[0] = {[0] = "kickflip", "impossible"}, {[0] = "frontside-pop-shove-it", "frontside-360-shove-it"}, {[0] = "varial-heelflip", "laser-flip"}, {[0] = "heelflip", "double-heelflip"}, {[0] = "inward-heelflip", "360-inward-heelflip"}, {[0] = "pop-shove-it", "360-shove-it"}, {[0] = "varial-kickflip", "360-flip"}, {[0] = "kickflip", "double-kickflip"}, {[0] = "hardflip", "360-hardflip"}}, grab = {[0] = {[0] = "indy-grab", "stiffy"}, {[0] = "nosegrab", "airwalk"}, {[0] = "mute-grab", "japan-air"}, {[0] = "crail-grab", "judo-air"}, {[0] = "indy-nosebone", "tuck-knee"}, {[0] = "tailgrab", "benihana"}, {[0] = "stalefish", "roast-beef"}, {[0] = "melon", "christ-air"}, {[0] = "method-air", "madonna"}}, grind = {[0] = {[0] = "50-50-grind", "darkslide"}, {[0] = "nosegrind", "noseblunt-slide"}, {[0] = "crooked-grind", "willy-grind"}, {[0] = "boardslide", "noseslide"}, {[0] = "feeble-grind", "salad-grind"}, {[0] = "5-0-grind", "bluntslide"}, {[0] = "smith-grind", "suski-grind"}, {[0] = "lipslide", "tailslide"}, {[0] = "overcrook-grind", "losi-grind"}}, manual = {[0] = {[0] = "manual", "one-foot-manual"}, {[0] = "manual", "heelie"}, {[0] = "one-foot-manual", "spacewalk"}, {[0] = "one-foot-manual", "360-spin"}, {[0] = "one-foot-nose-manual", "swedish-nose-wheelie"}, {[0] = "nose-manual", "hang-ten-nose-manual"}, {[0] = "one-foot-nose-manual", "g-turn"}, {[0] = "spacewalk", "nose-spin"}, {[0] = "heelie", "backside-g-turn"}}, lip = {[0] = {[0] = "axle-stall", "invert"}, {[0] = "rock-to-fakie", "disaster"}, {[0] = "rock-and-roll", "eggplant"}, {[0] = "pivot-stall", "frontside-invert"}, {[0] = "smith-stall", "feeble-stall"}, {[0] = "tail-stall", "blunt-to-fakie"}, {[0] = "nosepick", "gymnast-plant"}, {[0] = "nose-stall", "noseblunt-stall"}, {[0] = "frontside-rock-and-roll", "andrecht-invert"}}, foot = {[0] = {[0] = "no-comply", "no-comply-kickflip"}, {[0] = "boneless", "boneless-180"}, {[0] = "bean-plant", "hippie-jump"}, {[0] = "frontside-no-comply-180", "boneless-180"}, {[0] = "no-comply-varial", "no-comply-impossible"}, {[0] = "fastplant", "bean-plant"}, {[0] = "no-comply-impossible", "no-comply-360"}, {[0] = "no-comply-180", "no-comply-360"}, {[0] = "no-comply-varial", "hippie-jump"}}, stance = {[0] = {[0] = "rail-stand", "primo-slide"}, {[0] = "handstand", "one-handed-handstand"}, {[0] = "360-spin", "nose-spin"}, {[0] = "pogo", "50-50-truckstand"}, {[0] = "old-school-kickflip", "fingerflip"}, {[0] = "coffin", "headstand"}, {[0] = "walk-the-dog", "toespin"}, {[0] = "casper", "anti-casper"}, {[0] = "spacewalk", "tic-tac"}}, special = {[0] = {[0] = "mctwist", "night-shift"}, {[0] = "900", "night-shift"}, {[0] = "kickflip-mctwist", "dozy-grind"}, {[0] = "dozy-dream", "dozy-grind"}, {[0] = "varial-540", "lights-out"}, {[0] = "sleepwalker", "night-shift"}, {[0] = "1080", "good-night"}, {[0] = "dozy-dream", "good-night"}, {[0] = "720", "lights-out"}}}
local PAIRS = {[0] = {[0] = "boardslide", "lipslide"}, {[0] = "noseslide", "tailslide"}, {[0] = "feeble-grind", "smith-grind"}, {[0] = "crooked-grind", "overcrook-grind"}, {[0] = "salad-grind", "suski-grind"}, {[0] = "willy-grind", "losi-grind"}, {[0] = "hurricane-grind", "sugarcane-grind"}}
local PARTNER = J.fromEntries(J.m_flatMap(PAIRS, function(_t2) local a, b = _t2[0], _t2[1]
return {[0] = {[0] = a, b}, {[0] = b, a}} end))
local TURNED = 32
local ACROSS = 58
local REVERSED = {["hurricane-grind"] = "feeble-grind", ["sugarcane-grind"] = "smith-grind", ["barley-grind"] = "willy-grind", ["bennett-grind"] = "willy-grind"}
local WHERE = {flip = "street", basic = "street", air = "vert", grind = "grind", slide = "grind", lip = "lip", plant = "lip"}
local function meet(S, edge) local P = (if (edge and edge ~= 0 and edge ~= "") then edge.pts else edge)
if (not (P and P ~= 0 and P ~= "") or (J_len(P) < 2)) then return nil
end
local best = nil
local bd = 1000000000
for i = 0, J_under((J_len(P) - (if J_T(edge.closed) then 0 else 1))) do local a = P[i]
local b = P[math.fmod((i + 1), J_len(P))]
local d = v3_sub(b, a)
local l = J_either(v3_dot(d, d), 1)
local t = math.max(0, math.min(1, (v3_dot(v3_subTo(_s1, S.pos, a), d) / l)))
local p = v3_mad(a, d, t)
local e = v3_dist(p, S.pos)
if (e < bd) then bd = e
best = {p = p, d = d}
end
end
local along = v3_norm(J_set3(_s1, best.d[0], 0, best.d[2]))
if not J_T(v3_len(along)) then return nil
end
if (v3_dot(S.vel, along) < 0) then along = v3_mul(along, -1)
end
local across = {[0] = S.vel[0], 0, S.vel[2]}
across = v3_sub(across, v3_mulTo(_s1, along, v3_dot(across, along)))
if (v3_len(across) < 0.15) then across = v3_sub(best.p, S.pos)
across[1] = 0
across = v3_sub(across, v3_mulTo(_s1, along, v3_dot(across, along)))
end
if (v3_len(across) < 0.0001) then across = {[0] = along[2], 0, -(along[0])}
end
across = v3_norm(across)
local x = quat_rot(S.rot, _k1)
local z = quat_rot(S.rot, _k2)
local left = {[0] = along[2], 0, -(along[0])}
local nose = v3_mul(z, (if ((S.travel < 0) and (S.pop < 0)) then 1 else (if J_T(S.travel) then S.travel else 1)))
local yaw = ((math.atan2(v3_dot(nose, across), (v3_dot(nose, along) * (if ((S.travel < 0) and (S.pop < 0)) then -1 else 1))) * 180) / 3.141592653589793)
return {side = (if (v3_dot(x, across) >= 0) then 1 else -1), left = (if (v3_dot(left, across) >= 0) then 1 else -1), yaw = yaw} end
local function place(S, edge) if (((S.mode == "lip") or (S.mode == "plant")) or ((edge and edge ~= 0 and edge ~= "") and (edge.type == "coping"))) then return "lip"
end
if ((edge and edge ~= 0 and edge ~= "") or (S.mode == "grind")) then return "grind"
end
local vert = (if J_T(S.ground) then (if J_T(S.ground.vert) then S.ground.vert else ((S.mode ~= "air") and (S.ground.slope > 0.85))) else S.ground)
return (if ((vert and vert ~= 0 and vert ~= "") or (J_T(S.air) and (S.air.left > 0.95))) then "vert" else "street") end
local function createSlots(byId) local function fresh() return J.fromEntries(J.m_map(CONTEXTS, function(c) return {[0] = c, (J.m_map(DEFAULTS[c], function(b) return J_copy(b) end))} end)) end
local slots = fresh()
local function fits(c, id) local t = byId[id]
return ((not not (t and t ~= 0 and t ~= "")) and (J.m_includes(t.ctx, c) or ((c == "special") and (t.where ~= nil)))) end
local function at(c, dir, bank) return (if J_T(byId[slots[c][dir][bank]]) then byId[slots[c][dir][bank]] else nil) end
local function grind(dir, bank, S, edge, angle) local m = (if ((S and S ~= 0 and S ~= "") and (edge and edge ~= 0 and edge ~= "")) then meet(S, edge) else nil)
local yaw = (if (m and m ~= 0 and m ~= "") then m.yaw else (((if (angle and angle ~= 0 and angle ~= "") then angle else 0) * 180) / 3.141592653589793))
local back = (math.abs(yaw) > 115)
if ((((m and m ~= 0 and m ~= "") and (m.left > 0)) and (dir > 1)) and (dir ~= 5)) then dir = (10 - dir)
end
local d = at("grind", dir, bank)
if not (d and d ~= 0 and d ~= "") then return nil
end
if ((J_T(REVERSED[d.id]) and not back) and not (((S and S ~= 0 and S ~= "") and J_T(S.air)) and (math.abs(S.air.body) > 120))) then d = byId[REVERSED[d.id]]
end
if back then return d
end
if (((math.abs(yaw) > ACROSS) and (((dir == 0) or ((dir == 1) and (yaw > 0))) or ((dir == 5) and (yaw < 0)))) and not (bank and bank ~= 0 and bank ~= "")) then local id = (if (dir == 1) then "noseslide" else (if (dir == 5) then "tailslide" else (if (yaw > 0) then "boardslide" else "lipslide")))
return byId[id]
end
if (((math.abs(yaw) > TURNED) and ((d.move.yaw * yaw) < 0)) and J_T(PARTNER[d.id])) then d = byId[PARTNER[d.id]]
end
return d end
local function special(dir, bank, S, edge) local w = (if (S and S ~= 0 and S ~= "") then place(S, edge) else (if (bank and bank ~= 0 and bank ~= "") then "street" else "vert"))
local function ok(t) return (if (t and t ~= 0 and t ~= "") then ((if J_T(t.where) then t.where else WHERE[t.family]) == w) else t) end
local order = {[0] = at("special", dir, (if (w == "vert") then 0 else 1)), at("special", dir, bank), (at("special", dir, (1 - bank)))}
do local i = 0
local _t3 = false
while true do
if _t3 then i = i + 1 end
_t3 = true
if not (i < 9) then break end
do J.m_push(order, at("special", i, 0), at("special", i, 1)) end
end end
return J_either(J.m_find(order, ok), nil) end
return J.getters({pick = function(_t4) local context = _t4.context
local _t5 = _t4.dir; if _t5 == nil then _t5 = 0 end
local dir = _t5
local _t6 = _t4.taps; if _t6 == nil then _t6 = 1 end
local taps = _t6
local _t7 = _t4.S; if _t7 == nil then _t7 = nil end
local S = _t7
local _t8 = _t4.edge; if _t8 == nil then _t8 = nil end
local edge = _t8
local _t9 = _t4.angle; if _t9 == nil then _t9 = 0 end
local angle = _t9
local bank = (if (taps > 1) then 1 else 0)
if (not J_T(slots[context]) or not ((dir >= 0) and (dir <= 8))) then return nil
end
if (context == "grind") then return grind(dir, bank, S, edge, angle)
end
if (context == "special") then return special(dir, bank, S, edge)
end
return at(context, dir, bank) end, fits = fits, set = function(context, dir, bank, id) if (((not J_T(slots[context]) or not J_T(slots[context][dir])) or ((bank ~= 0) and (bank ~= 1))) or not J_T(fits(context, id))) then return false
end
slots[context][dir][bank] = id
return true end, reset = function(context) local f = fresh()
if (context and context ~= 0 and context ~= "") then slots[context] = f[context]
else slots = f
end end, changes = function() local CONTEXTS = CONTEXTS
local o = {}
for _, c in J_each(CONTEXTS) do J.m_forEach(slots[c], function(b, d) return J.m_forEach(b, function(id, k) if (id ~= DEFAULTS[c][d][k]) then J.m_push(o, {[0] = c, d, k, id})
end end) end)
end
return o end, where = function(id) local CONTEXTS = CONTEXTS
local o = {}
for _, c in J_each(CONTEXTS) do J.m_forEach(slots[c], function(b, d) return J.m_forEach(b, function(x, k) if (x == id) then J.m_push(o, {context = c, dir = d, bank = k})
end end) end)
end
return o end}, {all = function() return slots end}) end
return {CONTEXTS = CONTEXTS, DIRS = DIRS, DEFAULTS = DEFAULTS, PARTNER = PARTNER, meet = meet, createSlots = createSlots}
