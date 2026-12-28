-- Checks that every jump on the course is possible with Roblox's default
-- character (speed 16, jump height 7.2). Fails loudly if one is not.
-- It proves reach and timing, not how the stage feels. Playtest for that.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Motion = require("../src/shared/Motion")

local SPEED, GRAVITY, JUMP_HEIGHT = 16, 196.2, 7.2
local BODY = 5.2 -- standing height
local COMFORT = 0.85 -- use at most this much of the theoretical reach

local course = serde.decode("json", fs.readFile("build/map.json"))
local failures, tightest, moving = {}, {}, 0

local function reach(launchHeight, rise)
	if rise >= launchHeight then return 0 end
	local v = math.sqrt(2 * GRAVITY * launchHeight)
	return SPEED * (v + math.sqrt(v * v - 2 * GRAVITY * rise)) / GRAVITY
end

local function boxAt(n, t)
	local a = n.kind == "mover" and Motion.slide(t, n.period, n.phase) or 0
	return n.x + (n.dx or 0) * a, n.y + (n.dy or 0) * a, n.z + (n.dz or 0) * a
end
local function solid(n, t)
	return n.kind ~= "blink" or Motion.blink(t, n.period, n.onTime, n.phase)
end

-- Fraction of comfortable reach a hop needs at time t (nil when impossible).
local function effort(a, b, t)
	local ax, ay, az = boxAt(a, t)
	local bx, by, bz = boxAt(b, t)
	local gap = math.sqrt(math.max(0, math.abs(bx - ax) - (a.sx + b.sx) / 2) ^ 2 + math.max(0, math.abs(bz - az) - (a.sz + b.sz) / 2) ^ 2)
	if a.kind == "truss" then
		return math.abs(by - (ay + a.height)) < 0.5 and gap <= 1 and 0 or nil
	end
	if b.kind == "truss" then
		return gap <= 1 and math.abs(by - ay) < 1 and 0 or nil
	end
	local rise = by - ay
	local far = reach(a.kind == "bouncer" and a.height or JUMP_HEIGHT, rise)
	if a.kind == "bouncer" then gap += a.sz / 2 end -- launched from the middle
	if a.kind == "conveyor" and a.push < 0 then far *= (SPEED + a.push * 0.5) / SPEED end
	if rise > (a.kind == "bouncer" and a.height or JUMP_HEIGHT) - 1 or far == 0 then return nil end
	return gap / (far * COMFORT)
end

for index, stage in course.stages do
	local nodes = table.clone(stage.nodes)
	table.insert(nodes, 1, { kind = "pad", x = 0, y = 0, z = 0, sx = 12, sz = 18 })
	table.insert(nodes, { kind = "pad", x = 0, y = stage.height, z = stage.length, sx = 12, sz = 18 })
	for i = 1, #nodes - 1 do
		local a, b = nodes[i], nodes[i + 1]
		local name = string.format("Stage %d (%s), hop %d %s to %s", index, stage.name, i, a.kind, b.kind)
		local still = a.kind ~= "mover" and b.kind ~= "mover" and a.kind ~= "blink" and b.kind ~= "blink"
		if still then
			local e = effort(a, b, 0)
			if not e or e > 1 then
				table.insert(failures, name .. ": out of reach")
			else
				table.insert(tightest, { e, name })
			end
		else
			-- Find the longest moment when the hop is on, and how often it comes round.
			local span = (a.period or 1) * (b.period or 1) * 4
			local best, run, bestEffort = 0, 0, math.huge
			for step = 0, math.floor(span / 0.02) do
				local t = step * 0.02
				local e = solid(a, t) and solid(b, t + 0.55) and effort(a, b, t) or nil
				if e and e <= 1 then
					run += 0.02
					best = math.max(best, run)
					bestEffort = math.min(bestEffort, e)
				else
					run = 0
				end
			end
			if best < 0.45 then
				table.insert(failures, string.format("%s: only open for %.2f s", name, best))
			else
				table.insert(tightest, { bestEffort, string.format("%s (open %.1f s)", name, best) })
			end
		end
		if b.kind == "blink" then
			-- After landing there has to be time to cross and leave.
			local cross = b.sz / SPEED + 0.35
			if b.onTime < cross + 0.55 then table.insert(failures, name .. ": blinks off too fast") end
		end
	end
	for _, h in stage.hazards do
		if h.piston then
			-- Time per cycle a player can walk underneath.
			local open = 0
			for step = 0, 999 do
				local a = Motion.slide(step / 1000 * h.period, h.period, 0)
				if a * h.lift + 0.2 > BODY + 0.3 then open += h.period / 1000 end
			end
			local need = (h.sz + 2) / SPEED
			if open < need * 1.6 then
				table.insert(failures, string.format("Stage %d piston at z=%d: open %.2f s, needs %.2f s", index, h.z, open, need * 1.6))
			end
		elseif h.swing or h.roller or h.jet then
			-- Timed with the bot instead (course/bot.luau).
			moving += 1
		elseif h.sy then
			-- Low bars you jump over: time spent above the bar, against its depth.
			local top = 0
			for _, n in stage.nodes do
				if math.abs(n.z - h.z) <= n.sz / 2 then top = n.y end
			end
			local clear = h.y + h.sy / 2 - top + 0.2
			local v = math.sqrt(2 * GRAVITY * JUMP_HEIGHT)
			local air = 2 * math.sqrt(v * v - 2 * GRAVITY * clear) / GRAVITY
			if air * SPEED * COMFORT < h.sz + 1.8 then
				table.insert(failures, string.format("Stage %d bar at z=%d is too deep to jump", index, h.z))
			end
		end
	end
end

table.sort(tightest, function(a, b) return a[1] > b[1] end)
print("Tightest hops (share of comfortable reach):")
for i = 1, 8 do print(string.format("  %3d%%  %s", tightest[i][1] * 100, tightest[i][2])) end
if #failures > 0 then
	print("\nFAILED")
	for _, f in failures do print("  " .. f) end
	process.exit(1)
end
print(string.format("\nAll %d hops across %d stages are reachable. %d swinging, rolling and blasting things are left to the bot.", #tightest, #course.stages, moving))
