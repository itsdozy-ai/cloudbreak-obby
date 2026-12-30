--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/core/bus.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function createBus() local heard = J.Map()
return {on = function(name, fn) if not J.m_has(heard, name) then J.m_set(heard, name, J.Set())
end
J.m_add(J.m_get(heard, name), fn)
return function() return J.m_delete(J.m_get(heard, name), fn) end end, emit = function(name, data) if data == nil then data = {} end
local heard = heard
for _, n in J_next, {[0] = name, "*", n = 2}, -1 do for _, fn in J_each((function() local _t1 = J.m_get(heard, n); return if J_T(_t1) then _t1 else {} end)()) do local _t2, _t2e = pcall(function() fn(data, name) end)
if not _t2 then local e = _t2e J.log("[bus]", name, e) end
end
end end} end
return {createBus = createBus}
