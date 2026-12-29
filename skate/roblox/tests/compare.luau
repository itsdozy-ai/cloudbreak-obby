-- Skates every script of js/play/script.js in Luau and writes what happened: lune run tests/compare.luau <run> <out file>
local process, fs, serde = require("@lune/process"), require("@lune/fs"), require("@lune/serde")
local L = require("./load"); local info = L.need(L.src.data.park.Park)
local park = { solid = L.need(L.src.logic.unpack).solid(info.solid, function(n) return L.need(L.src.data.park[n]) end), edges = info.edges, spawns = info.spawns, zones = info.zones, bounds = info.bounds }
if process.args[3] then
  local d, lines = L.need(L.src.logic.play.diary).diary(park, tonumber(process.args[1]), tonumber(process.args[3]), tonumber(process.args[4])), {}
  for i = 0, #d do local o = {}; for k = 0, #d[i] do o[k + 1] = d[i][k] end table.sort(o); lines[i + 1] = o end fs.writeFile(process.args[2], serde.encode("json", lines)); return
end
local M = L.need(L.src.logic.play.script); local t0 = os.clock(); local r = M.record(park, tonumber(process.args[1]))
local rows = {}; for i = 0, #r.rows do local a = r.rows[i]; local o = {}; for k = 0, #a do o[k + 1] = a[k] end rows[i + 1] = o end
fs.writeFile(process.args[2], serde.encode("json", { rows = rows, says = r.says, score = r.score, ms = (os.clock() - t0) * 1000 / (#rows * 3) }))
