-- Does every converted script load?  lune run tests/first.luau [name ...]
local process = require("@lune/process")
local L = require("./load")
local names = if #process.args > 0 then process.args else { "core/math", "core/rig", "core/bus", "sim/main", "sim/ragdoll", "anim/main", "rules/main" }
for _, n in names do local a = L.src.logic; for _, p in string.split(n, "/") do a = a[p] end local ok, e = pcall(L.need, a); print(n, ok, if ok then "" else e) end
