-- The opening scene in Luau, step by step: lune run tests/intro.luau [frames a second]     compare with node tests/intro.mjs
local process = require("@lune/process"); local L = require("./load"); local info = L.need(L.src.data.park.Park)
local park = { solid = L.need(L.src.logic.unpack).solid(info.solid, function(n) return L.need(L.src.data.park[n]) end), edges = info.edges, spawns = info.spawns, zones = info.zones, bounds = info.bounds }
local G = L.need(L.src.logic.play.main).createPlay({ park = park }); local t0 = os.clock(); local it = L.need(L.src.logic.play.intro).createIntro(G)
local fps, time_, last, most = tonumber(process.args[1]) or 60, 0, "", 0
while not it.over and time_ < 25 do local a = os.clock(); it.frame(1 / fps); most = math.max(most, os.clock() - a); time_ += 1 / fps; local now = it.stage .. " " .. it.shot; if now ~= last then last = now; local p = G.S.pos; print(string.format("%s %.2f  %.2f %.2f %.2f", now, time_, p[0], p[1], p[2])) end end
print(string.format("over after %.2f s, fell: %s, %s with the board in the %s", time_, tostring(it.fell), G.S.mode, G.S.board))
-- Skipped at once: he must stand there all the same.
local a = os.clock(); local two = L.need(L.src.logic.play.intro).createIntro(G); two.frame(1 / 60); two.title(); two.frame(1 / 60); print(string.format("skipped: %s with the board in the %s at %.1f %.1f", G.S.mode, G.S.board, G.S.pos[0], G.S.pos[2]))
print(string.format("# %.0f ms in all, longest frame %.1f ms, skipping %.0f ms", (a - t0) * 1000, most * 1000, (os.clock() - a) * 1000))
