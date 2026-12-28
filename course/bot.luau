-- Sends a simulated player through every stage with everything moving, and
-- fails if no route survives. It plays with perfect timing, so it proves a
-- stage can be beaten, not that it is easy. Boss fights are left out here:
-- it only runs across the arena. tests/fight.luau plays the fights.
-- Give a first and last stage to check only those: bot.luau 6 10
-- It arrives at four different moments. Two more numbers pick which: bot.luau 17 17 1 2

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Motion = require("../src/shared/Motion")

local SPEED, GRAVITY = 16, 196.2
local JUMP = math.sqrt(2 * GRAVITY * 7.2)
local STEP, SUBSTEPS = 0.1, 6
local EDGE = 0.4 -- how far past an edge the feet may be and still stand

local map = serde.decode("json", fs.readFile("build/map.json"))
local pads, byStage = {}, {}
for _, p in map.parts do
	p.has = {}
	for _, tag in p.tags do p.has[tag] = true end
	if p.has.Checkpoint then pads[p.attributes.Stage] = p end
	local number = tonumber(string.match(p.parent, "^(%d%d) "))
	if number then
		byStage[number] = byStage[number] or {}
		table.insert(byStage[number], p)
	end
end

local function prepare(index)
	local c = pads[index].cframe
	-- Right and forward of the checkpoint, on the ground plane.
	local rx, rz, fx, fz = c[4], c[10], -c[6], -c[12]
	local function flat(x, z) return x * rx + z * rz, x * fx + z * fz end
	local function place(p)
		local x, z = flat(p.cframe[1] - c[1], p.cframe[3] - c[3])
		return x, p.cframe[2] - (c[2] - 0.1), z
	end
	local floors, hazards, ladders = {}, {}, {}
	for _, p in byStage[index] do
		local x, y, z = place(p)
		local a = p.attributes
		local item = { x = x, y = y, z = z, hx = p.size[1] / 2, hy = p.size[2] / 2, hz = p.size[3] / 2, kind = p.name }
		if p.has.Mover then
			item.dx, item.dz = flat(a.Offset[1], a.Offset[3])
			item.dy, item.period, item.phase = a.Offset[2], a.Period, a.Phase
		end
		if p.has.Hazard then
			local ax, az = flat(p.cframe[4], p.cframe[10])
			item.angle, item.spin = math.atan2(az, ax), p.has.Spinner and a.Speed or nil
			-- Seen in this flipped frame, turning about Y runs the other way round.
			if p.has.Swinger then
				item.swing, item.degrees, item.period, item.phase = a.Length, a.Degrees, a.Period, a.Phase
			elseif p.has.Roller then
				item.dx, item.dz = flat(a.Travel[1], a.Travel[3])
				item.roll, item.speed, item.phase = math.sqrt(item.dx ^ 2 + item.dz ^ 2), a.Speed, a.Phase
			elseif p.has.Jet then
				item.hx, item.hy, item.hz, item.angle = p.size[2] / 2, p.size[1] / 2, p.size[2] / 2, 0
				item.jet, item.period, item.onTime, item.phase = true, a.Period, a.OnTime, a.Phase
			end
			table.insert(hazards, item)
		elseif p.class == "TrussPart" then
			table.insert(ladders, item)
		elseif p.name == "Bouncer" then
			item.hx, item.hy, item.hz, item.round, item.launch = a.Radius, 0.5, a.Radius, a.Radius, math.sqrt(2 * GRAVITY * a.Height)
			table.insert(floors, item)
		elseif p.name == "Turntable" then
			item.hx, item.hy, item.hz, item.round, item.turn = a.Radius, 0.5, a.Radius, a.Radius, math.rad(a.Speed)
			table.insert(floors, item)
		elseif p.name == "Hub" then
			item.hx, item.hy, item.hz, item.wall = p.size[2] / 2, p.size[1] / 2, p.size[2] / 2, true
			table.insert(floors, item)
		elseif p.name == "Arena" then
			item.hx, item.hy, item.hz, item.round = a.Radius, p.size[1] / 2, a.Radius, a.Radius
			table.insert(floors, item)
		elseif p.name == "Cover" then
			item.wall = true
			table.insert(floors, item)
		elseif p.name == "Bridge" then -- as it is once the boss is beaten
			table.insert(floors, item)
		elseif p.collide and (p.name == "Platform" or p.has.Mover or p.has.Blink or p.has.Crumble or p.has.Conveyor) then
			if p.has.Conveyor then item.vx, item.vz = flat(a.Velocity[1], a.Velocity[3]) end
			if p.has.Blink then item.blink, item.period, item.onTime, item.phase = true, a.Period, a.OnTime, a.Phase end
			if p.has.Crumble then item.crumble = a.Delay end
			table.insert(floors, item)
		end
	end
	local nx, ny, nz = place(pads[index + 1])
	table.insert(floors, { x = 0, y = -0.8, z = 0, hx = 9, hy = 0.8, hz = 9, round = 9, kind = "Pad" })
	local goal = { x = nx, y = ny - 0.1 - 0.8, z = nz, hx = 9, hy = 0.8, hz = 9, round = 9, kind = "Goal" }
	table.insert(floors, goal)
	return floors, hazards, ladders, goal
end

local function at(item, t)
	if item.swing then
		local angle = Motion.swing(t, item.period, item.degrees, item.phase)
		return item.x + math.sin(angle) * item.swing, item.y + (1 - math.cos(angle)) * item.swing, item.z, 0, 0, 0
	elseif item.roll then
		local along, height = Motion.roll(t, item.roll, item.speed, item.phase)
		return item.x + item.dx * along, item.y + height, item.z + item.dz * along, 0, 0, 0
	elseif item.jet then
		return item.x, Motion.blink(t, item.period, item.onTime, item.phase) and item.y or -1000, item.z, 0, 0, 0
	end
	if not item.period or item.blink then return item.x, item.y, item.z, item.vx or 0, 0, item.vz or 0 end
	local progress, rate = Motion.slide(t, item.period, item.phase)
	return item.x + item.dx * progress, item.y + item.dy * progress, item.z + item.dz * progress, item.dx * rate, item.dy * rate, item.dz * rate
end

local function inside(item, x, z, ix, iz, margin)
	if item.round then return (x - ix) ^ 2 + (z - iz) ^ 2 <= (item.round + margin) ^ 2 end
	return math.abs(x - ix) <= item.hx + margin and math.abs(z - iz) <= item.hz + margin
end

local function struck(hazards, x, y, z, t)
	for _, h in hazards do
		local hx, hy, hz = at(h, t)
		if y - 0.2 < hy + h.hy and y + 4.5 > hy - h.hy then
			local angle = h.angle - (h.spin and Motion.spin(t, h.spin) or 0)
			local c, s = math.cos(angle), math.sin(angle)
			local dx, dz = x - hx, z - hz
			local reach = 0.7 * (math.abs(c) + math.abs(s))
			if math.abs(dx * c + dz * s) < h.hx + reach and math.abs(-dx * s + dz * c) < h.hz + reach
				and math.abs(dx) < 0.7 + h.hx * math.abs(c) + h.hz * math.abs(s) and math.abs(dz) < 0.7 + h.hx * math.abs(s) + h.hz * math.abs(c) then
				return true
			end
		end
	end
	return false
end

local moves = { { 0, 0 } }
for i = 0, 7 do table.insert(moves, { math.sin(i * math.pi / 4), math.cos(i * math.pi / 4) }) end

local function solve(index, startTime)
	local floors, hazards, ladders, goal = prepare(index)
	local low = math.huge
	for _, f in floors do low = math.min(low, f.y) end

	local heap, size = {}, 0
	local function push(node)
		size += 1
		local i = size
		while i > 1 and heap[i // 2].cost > node.cost do heap[i] = heap[i // 2]; i //= 2 end
		heap[i] = node
	end
	local function pop()
		local top, last = heap[1], heap[size]
		heap[size] = nil
		size -= 1
		if size > 0 then
			local i = 1
			while true do
				local child = i * 2
				if child > size then break end
				if child < size and heap[child + 1].cost < heap[child].cost then child += 1 end
				if heap[child].cost >= last.cost then break end
				heap[i] = heap[child]
				i = child
			end
			heap[i] = last
		end
		return top
	end

	local seen, expanded = {}, 0
	push({ x = 0, y = 0, z = 0, vy = 0, floor = floors[#floors - 1], t = startTime, cost = 0, broken = {} })
	while size > 0 and expanded < 600000 do
		local node = pop()
		expanded += 1
		for _, move in moves do
			for jump = 0, node.floor and 1 or 0 do
				local x, y, z, vy, floor, t, broken = node.x, node.y, node.z, node.vy, node.floor, node.t, node.broken
				local alive = true
				if jump == 1 then floor, vy = nil, JUMP end
				for _ = 1, SUBSTEPS do
					local dt = STEP / SUBSTEPS
					t += dt
					local wasY = y
					x += move[1] * SPEED * dt
					z += move[2] * SPEED * dt
					if floor then
						local _, _, _, vx, _, vz = at(floor, t)
						if floor.turn then vx, vz = -floor.turn * (z - floor.z), floor.turn * (x - floor.x) end
						x += vx * dt
						z += vz * dt
						local fx, fy, fz = at(floor, t)
						local holds = inside(floor, x, z, fx, fz, EDGE)
							and (not floor.blink or Motion.blink(t, floor.period, floor.onTime, floor.phase))
							and (not floor.crumble or t - broken[floor] < floor.crumble)
						if holds then y = fy + floor.hy else floor, vy = nil, 0 end
					else
						y += vy * dt - GRAVITY * dt * dt / 2
						vy -= GRAVITY * dt
					end
					for _, f in floors do
						if f ~= floor and (not f.blink or Motion.blink(t, f.period, f.onTime, f.phase)) and not (f.crumble and broken[f] and t - broken[f] >= f.crumble) then
							local fx, fy, fz = at(f, t)
							local top = fy + f.hy
							if inside(f, x, z, fx, fz, EDGE) then
								if not f.wall and y <= top + 0.02 and wasY >= top - 0.35 and vy <= 0 then
									floor, y = f, top
									if f.launch then floor, vy = nil, f.launch end
									if f.crumble and not broken[f] then
										broken = table.clone(broken)
										broken[f] = t
									end
								elseif y < top - 0.35 and y + 5 > fy - f.hy and inside(f, x, z, fx, fz, 0) then
									alive = false -- bumped into the side or underside
								end
							end
						end
					end
					if alive and struck(hazards, x, y, z, t) then alive = false end
					if y < low - 6 then alive = false end
					if not alive then break end
				end
				if alive and floor then
					for _, l in ladders do
						if math.abs(x - l.x) < 1.2 and z > l.z - 2.6 and z < l.z and move[2] > 0.9 and y < l.y + l.hy - 1 then
							t += l.hy * 2 / 8
							y, z = l.y + l.hy, l.z + 1.8
							for _, f in floors do
								if math.abs(f.y + f.hy - y) < 0.1 and inside(f, x, z, f.x, f.z, EDGE) then floor = f end
							end
						end
					end
				end
				if alive then
					if floor == goal then return t - startTime, expanded end
					local key = string.format("%d,%d,%d,%d,%s", x + 0.5, y + 0.5, z + 0.5, t * 5, floor and "g" or tostring(math.floor(vy / 20)))
					if not seen[key] then
						seen[key] = true
						local left = math.sqrt((goal.x - x) ^ 2 + (goal.z - z) ^ 2)
						push({ x = x, y = y, z = z, vy = vy, floor = floor, t = t, broken = broken, cost = (t - startTime) + left / SPEED * 1.6 })
					end
				end
			end
		end
	end
	return nil, expanded
end

local total, failed = 0, false
local first = tonumber(process.args[1]) or 1
local last = tonumber(process.args[2]) or #map.stages
local firstTry, lastTry = tonumber(process.args[3]) or 1, tonumber(process.args[4]) or 4
local tries = lastTry - firstTry + 1
for index = first, last do
	local times = {}
	for try = firstTry, lastTry do
		local time, looked = solve(index, 100 + try * 1.37)
		if time then table.insert(times, time) else print("  no route, looked at " .. looked .. " moments") end
	end
	if #times < tries then
		failed = true
		print(string.format("Stage %d %s: FAILED (%d of %d)", index, map.stages[index].name, #times, tries))
	else
		table.sort(times)
		local typical = times[math.ceil(tries / 2)]
		total += typical
		print(string.format("Stage %2d %-18s %5.1f s", index, map.stages[index].name, typical))
	end
end
print(failed and "Some stages could not be beaten." or string.format("Stages %d to %d can be beaten, in about %d seconds with perfect play.", first, last, total))
if failed then process.exit(1) end
