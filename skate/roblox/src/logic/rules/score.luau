--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/rules/score.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function _clamp(x, a, b) if a == nil then a = 0 end
if b == nil then b = 1 end
return (if (x < a) then a else (if (x > b) then b else x)) end
local _t1 = require(script.Parent.Parent.core.math)
local _t2 = require(script.Parent.Parent.rules.naming)
local turns = _t2.turns
local BASE = {[0] = 0, 40, 80, 130, 200, 280, 380, 500, 650, 850, 1100}
local function base(def) return (if J_T(def.signature) then 2500 else (if J_T(BASE[def.difficulty]) then BASE[def.difficulty] else 100)) end
local STANCE = {normal = 1, fakie = 1.1, nollie = 1.2, switch = 1.35}
local QUALITY = {clean = 1.15, ok = 1, sketchy = 0.75}
local function multiplier(names) return math.min(20, math.max(1, J.size(J.Set(names)))) end
local function airPoints(a) local p = (if J_T(a.foot) then base(a.foot) else 0)
local n = math.abs(turns((if J_T(a.body) then a.body else 0)))
local seen = J.Set()
for _, t in J_each(a.tricks) do p = (p + ((base(t.def) * (if (t.kind == "late") then 1.25 else 1)) * (if J.m_has(seen, t.def.id) then 0.5 else 1)))
J.m_add(seen, t.def.id)
if J_T(t.hold) then p = (p + (math.min(t.hold, 2.5) * 120))
end
end
if not (p and p ~= 0 and p ~= "") then p = (if (a.popped == false) then 0 else 50)
end
if J_T(a.vert) then p = (p + (((math.max(0, (n - 180)) / 180) * 220) * (1 + (n / 900))))
else p = (p + (((n / 180) * 100) * (1 + (n / 540))))
end
local up = math.max(0, ((if J_T(a.peak) then a.peak else 0) - (if J_T(a.vert) then 0 else 0.5)))
p = (p + (up * 140))
if (not J_T(a.vert) and (a.drop > 0.6)) then p = (p + (a.drop * 160))
end
if J_T(a.stairs) then p = (p + (a.stairs * 40))
end
return (p * (if J_T(STANCE[a.stance]) then STANCE[a.stance] else 1)) end
local function itemPoints(it) if (it.kind == "plain") then return (if J_T(it.points) then it.points else 0)
end
if (it.kind == "air") then return (airPoints(it.air) * (if J_T(QUALITY[it.air.quality]) then QUALITY[it.air.quality] else 1))
end
local p = base(it.def)
if (it.kind == "grind") then p = (p + (math.min(it.t, 8) * 160))
elseif (it.kind == "manual") then p = ((p * 0.7) + (math.min(it.t, 10) * 110))
else p = (p + (math.min(it.t, 4) * 90))
end
local function plain(a) return (((not J_T(J_len(a.tricks))) and (not J_T(turns((if J_T(a.body) then a.body else 0))))) and (not J_T(a.foot))) end
for _, a in J_next, {[0] = it["in"], it.out, n = 2}, -1 do if ((a and a ~= 0 and a ~= "") and not J_T(plain(a))) then p = (p + (airPoints(a) * 0.9))
end
end
return (p * (if J_T(it["in"]) then 1 else (if J_T(STANCE[it.stance]) then STANCE[it.stance] else 1))) end
local function createMemory(size) if size == nil then size = 24 end
local list = {}
return {worth = function(name) local n = 0
for _, x in J_each(list) do if (x == name) then n = n + 1
end
end
return _clamp((1 - (n * 0.22)), 0.1, 1) end, add = function(name) J.m_push(list, name)
if (J_len(list) > size) then J.m_shift(list)
end end, clear = function() list = {} end} end
local function weigh(line) local names = {}
local share = {}
local poses = 0
local row = 0
local before = ""
for _, it in J_each(line) do local n = 1
if (it.kind == "stance") then n = (function() poses = poses + 1; return poses end)()
elseif (it.kind == "manual") then row = (if ((before == "manual") and not J_T(it["in"])) then (row + 1) else 1)
n = row
end
J.m_push(share, (if (n > 2) then (1 / (n - 1)) else 1))
if (n <= 3) then J.m_push(names, it.name)
end
before = it.kind
end
return {share = share, mult = multiplier(names)} end
return {base = base, QUALITY = QUALITY, airPoints = airPoints, itemPoints = itemPoints, createMemory = createMemory, multiplier = multiplier, weigh = weigh}
