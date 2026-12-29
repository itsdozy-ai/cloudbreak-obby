-- How long a frame takes: lune run tests/speed.luau [plain]   (plain: without native code, as on phones)
local process = require("@lune/process"); _G.PLAIN = process.args[1] == "plain"
local L = require("./load"); L.native = process.args[1] ~= "plain"; local info = L.need(L.src.data.park.Park)
local t = os.clock(); local park = { solid = L.need(L.src.logic.unpack).solid(info.solid, function(n) return L.need(L.src.data.park[n]) end), edges = info.edges, spawns = info.spawns, zones = info.zones, bounds = info.bounds }
print(string.format("park read %.0f ms", (os.clock() - t) * 1000)); t = os.clock()
local M, P = L.need(L.src.logic.play.script), L.need(L.src.logic.play.main); print(string.format("scripts %.0f ms", (os.clock() - t) * 1000)); t = os.clock()
P.createPlay({ park = park }); print(string.format("made ready %.0f ms", (os.clock() - t) * 1000))
for i = 0, #M.RUNS do
  local r = M.RUNS[i]; local G = P.createPlay({ park = park }); G.sim.respawn(r[1]); local was, all, modes = {}, {}, {}
  for _ = 1, r[2] * 60 do local I = M.buttons(r[3](G.S.time, G.S), was); local a = os.clock(); G.frame(1 / 60, I); local d = (os.clock() - a) * 1000; table.insert(all, d); local m = modes[G.S.mode] or { 0, 0 }; modes[G.S.mode] = { m[1] + d, m[2] + 1 } end
  table.sort(all); local sum = 0; for _, v in all do sum += v end local s = ""; for k, m in modes do s ..= string.format(" %s %.2f", k, m[1] / m[2]) end
  print(string.format("%-16s mean %.2f  most %.2f  99th %.2f ms |%s", r[0], sum / #all, all[#all], all[math.floor(#all * 0.99)], s))
end
