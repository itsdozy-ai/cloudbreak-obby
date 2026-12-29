--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/play/diary.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local _t1 = require(script.Parent.Parent.play.main)
local createPlay = _t1.createPlay
local _t2 = require(script.Parent.Parent.play.script)
local RUNS = _t2.RUNS
local buttons = _t2.buttons
local diary, walk
diary = function(park, which, from, to) local _t3 = RUNS[which]
local at = _t3[1]
local T = _t3[2]
local script_ = _t3[3]
local G = createPlay({park = park})
local was = {}
local out = {}
J.m_set(G.sim, {assists = "normal"})
G.sim.respawn(at)
do local i = 0
local _t4 = false
while true do
if _t4 then i = i + 1 end
_t4 = true
if not ((i < (T * 60)) and (i <= to)) then break end
do G.frame((1 / 60), buttons(script_(G.S.time, G.S), was))
if (i >= from) then local l = {}
walk(G.S, "S", l, 0)
walk(G.view, "view", l, 0)
walk(G.pose, "pose", l, 0)
walk(G.LB.p, "LB", l, 0)
walk(G.sim.m, "m", l, 0)
J.m_push(out, l)
end end
end end
return out end
walk = function(v, path, out, deep) if (J.typeof(v) == "number") then J.m_push(out, ((J.str(path) .. "=") .. J.str(J.either((math.floor((v * 1000000) + 0.5) / 1000000), 0))))
return
end
if ((J.typeof(v) == "boolean") or (J.typeof(v) == "string")) then J.m_push(out, ((J.str(path) .. "=") .. J.str(v)))
return
end
if ((not (v and v ~= 0 and v ~= "") or (J.typeof(v) ~= "object")) or (deep > 5)) then return
end
if J.T(J.isArray(v)) then J.m_forEach(v, function(x, i) return walk(x, ((J.str(path) .. ".") .. J.str(i)), out, (deep + 1)) end)
return
end
for _, k in J.each(J.keys(v)) do if not J.m_includes({[0] = "def", "edge", "W", "S", "bus", "rules"}, k) then walk(v[k], ((J.str(path) .. ".") .. J.str(k)), out, (deep + 1))
end
end end
return {diary = diary}
