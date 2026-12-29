--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/core/bus.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local createBus
createBus = function() local heard = J.Map()
return {on = function(name, fn) if not J.m_has(heard, name) then J.m_set(heard, name, J.Set())
end
J.m_add(J.m_get(heard, name), fn)
return function() return J.m_delete(J.m_get(heard, name), fn) end end, emit = function(name, data) if data == nil then data = {} end
for _, n in J.each({[0] = name, "*", n = 2}) do for _, fn in J.each((function() local _t1 = J.m_get(heard, n); return if J.T(_t1) then _t1 else {} end)()) do local _t2, _t2e = pcall(function() fn(data, name) end)
if not _t2 then local e = _t2e J.log("[bus]", name, e) end
end
end end} end
return {createBus = createBus}
