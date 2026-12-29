--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/rules/score.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.core.math)
local clamp = _t1.clamp
local _t2 = require(script.Parent.Parent.rules.naming)
local turns = _t2.turns
local airPoints, itemPoints, createMemory, base, STANCE, QUALITY
airPoints = function(a) local p = (if J.T(a.foot) then base(a.foot) else 0)
local n = math.abs(turns((if J.T(a.body) then a.body else 0)))
local seen = J.Set()
for _, t in J.each(a.tricks) do p = (p + ((base(t.def) * (if (t.kind == "late") then 1.25 else 1)) * (if J.m_has(seen, t.def.id) then 0.5 else 1)))
J.m_add(seen, t.def.id)
if J.T(t.hold) then p = (p + (math.min(t.hold, 2.5) * 120))
end
end
if not (p and p ~= 0 and p ~= "") then p = (if (a.popped == false) then 0 else 50)
end
if J.T(a.vert) then p = (p + (((math.max(0, (n - 180)) / 180) * 220) * (1 + (n / 900))))
else p = (p + (((n / 180) * 100) * (1 + (n / 540))))
end
local up = math.max(0, ((if J.T(a.peak) then a.peak else 0) - (if J.T(a.vert) then 0 else 0.5)))
p = (p + (up * 140))
if (not J.T(a.vert) and (a.drop > 0.6)) then p = (p + (a.drop * 160))
end
if J.T(a.stairs) then p = (p + (a.stairs * 40))
end
return (p * (if J.T(STANCE[a.stance]) then STANCE[a.stance] else 1)) end
itemPoints = function(it) local plain
if (it.kind == "plain") then return (if J.T(it.points) then it.points else 0)
end
if (it.kind == "air") then return (airPoints(it.air) * (if J.T(QUALITY[it.air.quality]) then QUALITY[it.air.quality] else 1))
end
local p = base(it.def)
if (it.kind == "grind") then p = (p + (math.min(it.t, 8) * 160))
elseif (it.kind == "manual") then p = ((p * 0.7) + (math.min(it.t, 10) * 110))
else p = (p + (math.min(it.t, 4) * 90))
end
plain = function(a) return (((not J.T(J.len(a.tricks))) and (not J.T(turns((if J.T(a.body) then a.body else 0))))) and (not J.T(a.foot))) end
for _, a in J.each({[0] = it["in"], it.out, n = 2}) do if ((a and a ~= 0 and a ~= "") and not J.T(plain(a))) then p = (p + (airPoints(a) * 0.9))
end
end
return (p * (if J.T(it["in"]) then 1 else (if J.T(STANCE[it.stance]) then STANCE[it.stance] else 1))) end
createMemory = function(size) if size == nil then size = 24 end
local list = {}
return {worth = function(name) local n = 0
for _, x in J.each(list) do if (x == name) then n = n + 1
end
end
return clamp((1 - (n * 0.22)), 0.1, 1) end, add = function(name) J.m_push(list, name)
if (J.len(list) > size) then J.m_shift(list)
end end, clear = function() list = {} end} end
local BASE = {[0] = 0, 40, 80, 130, 200, 280, 380, 500, 650, 850, 1100}
base = function(def) return (if J.T(def.signature) then 2500 else (if J.T(BASE[def.difficulty]) then BASE[def.difficulty] else 100)) end
STANCE = {normal = 1, fakie = 1.1, nollie = 1.2, switch = 1.35}
QUALITY = {clean = 1.15, ok = 1, sketchy = 0.75}
local multiplier = function(names) return math.min(20, math.max(1, J.size(J.Set(names)))) end
return {base = base, QUALITY = QUALITY, airPoints = airPoints, itemPoints = itemPoints, createMemory = createMemory, multiplier = multiplier}
