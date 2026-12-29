-- The edges of the streets: curbs, gutters, sidewalks, ramps, drains, parking lines and
-- painted markings. The survey only knows the roads as squares four studs wide, so the
-- line round them is traced and smoothed first, and the land is told where it really runs.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local rgb, shade, M, part, strip = Kit.rgb, Kit.shade, Kit.M, Kit.part, Kit.strip
local function V(x, y, z) return Vector3.new(x, y, z) end

local CURB, GUTTER, WALK = rgb(178, 175, 166), rgb(150, 148, 141), rgb(170, 166, 156)
local WHITE, YELLOW = rgb(214, 214, 208), rgb(214, 172, 52)

-- place: left, top (the map's corner), covers, floor, scenery, world, ground, cover, room
-- (how near something is to where people run and drive) and island (see below).
return function(place)
	local covers, floor, scenery, world, ground, room = place.covers, place.floor, place.scenery, place.world, place.ground, place.room
	local LEFT, TOP = place.left, place.top
	local rng = Kit.random(1989)
	local home = Kit.group("Curbs", scenery, "Folder")
	local Curbs = { stalls = {}, edges = {} }
	local function flat(o) o.solid, o.shadow = false, false; return part(home, o) end

	local rows, columns = #covers, #covers[1]
	local function road(c, r) local row = covers[r]; return row ~= nil and row[c] == "b" end
	local function under(x, z, more) -- inside a building, or this close to it
		for _, b in world.buildings do
			local a = math.rad(b[4])
			local dx, dz = x - b[2], z - b[3]
			local px, pz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
			if math.abs(px) < b[5] / 2 + more and math.abs(pz) < b[6] / 2 + more then return b end
		end
		return nil
	end

	------------------------------------------------------------ tracing the edge
	-- Every side of a road square that has no road beyond it, with the road on its left.
	local from = {}
	local function key(c, r) return r * 1000 + c end
	local function side(c1, r1, c2, r2) local k = key(c1, r1); from[k] = from[k] or {}; table.insert(from[k], { c2, r2 }) end
	for r = 1, rows do
		for c = 1, columns do
			if covers[r][c] == "b" then
				if not road(c, r - 1) then side(c + 1, r, c, r) end
				if not road(c, r + 1) then side(c, r + 1, c + 1, r + 1) end
				if not road(c - 1, r) then side(c, r, c, r + 1) end
				if not road(c + 1, r) then side(c + 1, r + 1, c + 1, r) end
			end
		end
	end
	local loops = {}
	for r = 1, rows + 1 do
		for c = 1, columns + 1 do
			while from[key(c, r)] and #from[key(c, r)] > 0 do
				local loop, at = {}, { c, r }
				while true do
					local out = from[key(at[1], at[2])]
					if not out or #out == 0 then break end
					table.insert(loop, V(LEFT + (at[1] - 1) * 4, 0, TOP + (at[2] - 1) * 4))
					at = table.remove(out)
				end
				if #loop >= 16 then table.insert(loops, loop) end
			end
		end
	end
	-- Rounds off the steps, more on long edges than round small islands.
	local function smooth(loop)
		local n = #loop
		local reach = if n < 30 then 2 elseif n < 60 then 3 else 5
		local xs, zs = {}, {}
		for i, p in loop do xs[i], zs[i] = p.X, p.Z end
		for _ = 1, 2 do
			local nx, nz = {}, {}
			for i = 1, n do
				local x, z, weight = 0, 0, 0
				for k = -reach, reach do
					local w, j = reach + 1 - math.abs(k), (i + k - 1) % n + 1
					x += xs[j] * w
					z += zs[j] * w
					weight += w
				end
				nx[i], nz[i] = x / weight, z / weight
			end
			xs, zs = nx, nz
		end
		loop = {}
		for i = 1, n do loop[i] = V(xs[i], 0, zs[i]) end
		-- Points evenly 4.2 studs apart, half a parking space.
		local out, along = {}, 0
		local whole = 0
		for i, p in loop do whole += (loop[i % n + 1] - p).Magnitude end
		local step = whole / math.max(6, math.floor(whole / 4.2 + 0.5))
		for i, p in loop do
			local long = (loop[i % n + 1] - p).Magnitude
			while along <= long and long > 0 do
				table.insert(out, p:Lerp(loop[i % n + 1], along / long))
				along += step
			end
			along -= long
		end
		return out
	end

	------------------------------------------------------------ laying it
	-- How far along the lane between the lakes this is; that already has its own walks.
	local bricks = {}
	for _, p in floor:GetChildren() do if p.Name == "Walk" then table.insert(bricks, { p.CFrame.X, p.CFrame.Z }) end end
	local function lane(x, z)
		if z < 72 or z > 400 or x < -30 or room.route(x, z) > 26 then return false end
		for _, p in bricks do if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < 30 then return true end end
		return false
	end
	local function wanted(x, z)
		if x < -190 and x > -410 and z > 130 and z < 330 then return true end -- where the crew park at the start
		return room.route(x, z) < 84 or room.drive(x, z) < 52 or room.stroll(x, z) < 46
	end
	local lines, paved = {}, 0
	for _, raw in loops do
		local any = false
		for i = 1, #raw, 6 do if not any and wanted(raw[i].X, raw[i].Z) then any = true end end
		if not any then continue end
		local loop = smooth(raw)
		local n, area = #loop, 0
		for i, p in loop do local q = loop[i % n + 1]; area += (p.X * q.Z - q.X * p.Z) / 2 end
		local middle = Vector3.zero
		for _, p in loop do middle += p / n end
		-- An island in the road is a small piece of ground with nothing built on it.
		local island = area > 0 and area < 11000 and not under(middle.X, middle.Z, 0)
		local points = {}
		for i, p in loop do
			local along = (loop[i % n + 1] - loop[(i - 2) % n + 1])
			along = along.Magnitude > 0.01 and along.Unit or Vector3.xAxis
			table.insert(points, { at = p, out = V(-along.Z, 0, along.X) })
		end
		-- The road is on the left, so out is to the right. Check once, against the survey.
		local score = 0
		for i = 1, n, 3 do
			local p = points[i]
			local q = p.at + p.out * 4
			score += place.cover(q.X, q.Z) == "b" and -1 or 1
		end
		if score < 0 then for _, p in points do p.out = -p.out end end
		table.insert(lines, { points = points, island = island })
	end

	-- Tells the land where the edge is now: road inside it, short grass outside.
	local near = {}
	for _, line in lines do
		for _, p in line.points do
			if wanted(p.at.X, p.at.Z) then
				local k = key(math.floor((p.at.X - LEFT) / 16), math.floor((p.at.Z - TOP) / 16))
				near[k] = near[k] or {}
				table.insert(near[k], { p.at.X, p.at.Z, p })
			end
		end
	end
	local known = {}
	local function around(gx, gz) -- all of them in and next to this square
		local k = key(gx, gz)
		if not known[k] then
			local list = {}
			for i = -1, 1 do for j = -1, 1 do for _, p in near[key(gx + i, gz + j)] or {} do table.insert(list, p) end end end
			known[k] = list
		end
		return known[k]
	end
	local changed = {}
	for r = 1, rows do
		for c = 1, columns do
			local kind = covers[r][c]
			if kind == "b" or kind == "c" or kind == "a" or kind == "h" then
				local x, z = LEFT + (c - 0.5) * 4, TOP + (r - 0.5) * 4
				if lane(x, z) then
					local far = room.route(x, z)
					local new = if far < 13 then "b" elseif kind == "c" or (kind == "b" and far > 14.5) then "h" else kind
					if new ~= kind then table.insert(changed, { r, c, new }) end
				else
					local best, far = nil, 100
					for _, p in around(math.floor((x - LEFT) / 16), math.floor((z - TOP) / 16)) do
						local d = (p[1] - x) ^ 2 + (p[2] - z) ^ 2
						if d < far then best, far = p[3], d end
					end
					if kind == "c" and not best and room.route(x, z) < 84 then table.insert(changed, { r, c, "h" }) end
					if best and (far < 49 or kind == "c") then
						local new = if (V(x, 0, z) - best.at):Dot(best.out) > 0 then "h" else "b"
						if new ~= kind and not (new == "h" and kind == "a" and far > 36) then table.insert(changed, { r, c, new }) end
					end
				end
			end
		end
	end
	Curbs.changed = changed

	-- Which way things are in the way of a curb or a walk here.
	local trees = {}
	for _, t in world.trees do table.insert(trees, V(t[1], 0, t[2])) end
	local function stands(x, z, far)
		for _, t in trees do if (t.X - x) ^ 2 + (t.Z - z) ^ 2 < far * far then return true end end
		return false
	end
	local hydrants = {}
	for _, item in scenery:GetDescendants() do
		if item.Name == "Hydrant" and item:GetAttribute("Base") then table.insert(hydrants, item:GetAttribute("Base").Position) end
	end
	local function red(x, z) -- no parking by a hydrant
		for _, h in hydrants do if (h.X - x) ^ 2 + (h.Z - z) ^ 2 < 14 ^ 2 then return true end end
		return false
	end
	local function lay(a, b, line)
		local mid = (a.at + b.at) / 2
		local out = (a.out + b.out).Unit
		if lane(mid.X, mid.Z) then return end
		local shed = under(mid.X + out.X * 5, mid.Z + out.Z * 5, 2)
		if under(mid.X, mid.Z, 1) or (shed and shed[1] == "shed") then return end
		local close = math.min(room.route(mid.X, mid.Z), room.drive(mid.X, mid.Z) + 6, room.stroll(mid.X, mid.Z) + 4)
		-- Low where people run over it, full height everywhere else.
		local function up(p) return 0.09 + 0.36 * math.clamp((room.route(p.at.X, p.at.Z) - 7) / 5, 0, 1) end
		local function spot(p, off, high) local q = p.at + p.out * off; return V(q.X, ground(p.at.X, p.at.Z) + high, q.Z) end
		local bend = math.acos(math.clamp(a.out:Dot(b.out), -1, 1))
		local over = 0.1 + bend * 1.2
		strip(floor, spot(a, 0.35, up(a)), spot(b, 0.35, up(b)), 0.8, 1.4, red(mid.X, mid.Z) and YELLOW or CURB, { name = "Curb", material = M.Concrete, over = over, shadow = false })
		if close < 50 then
			strip(floor, spot(a, -1.05, 0.05), spot(b, -1.05, 0.05), 2.1, 1, GUTTER, { name = "Gutter", material = M.Concrete, over = over, shadow = false })
		end
		paved += (b.at - a.at).Magnitude
		table.insert(Curbs.edges, { a = a, b = b, out = out, island = line.island })
		if line.island then return end
		-- The sidewalk behind it, unless a path runs along the street already.
		local kind, past = place.cover(mid.X + out.X * 3, mid.Z + out.Z * 3), place.cover(mid.X + out.X * 6, mid.Z + out.Z * 6)
		for _, on in { "e", "f", "g", "i" } do if kind == on or past == on then return end end
		local wide = 5
		if stands(mid.X + out.X * 3.2, mid.Z + out.Z * 3.2, 4.4) then wide = math.min(wide, 2) end
		if under(mid.X + out.X * 4, mid.Z + out.Z * 4, 0.5) then return end
		local function edge(p)
			local q = p.at + p.out * (0.7 + wide / 2)
			return V(q.X, math.max(ground(q.X, q.Z) + 0.16, ground(p.at.X, p.at.Z) + up(p) - 0.02), q.Z)
		end
		strip(floor, edge(a), edge(b), wide, 1.6, WALK, { name = "Walk", material = M.Concrete, over = 0.1 + math.min(bend, 0.2) * 2.5, shadow = false })
		-- A round piece fills the corner where it turns.
		local face = (edge(b) - edge(a)).Unit:Cross(Vector3.yAxis)
		if close < 60 and math.abs(face:Dot(a.out)) < 0.994 then
			local q = edge(a)
			part(floor, { name = "Walk", shape = "Cylinder", size = V(1.6, wide, wide), at = CFrame.lookAt(q, edge(b)) * CFrame.new(0, -0.815, 0) * CFrame.Angles(0, 0, math.pi / 2), color = WALK, material = M.Concrete, shadow = false })
		end
		if close < 28 and wide > 4 then
			-- The joint between two slabs.
			local at = CFrame.lookAt(edge(a), edge(b))
			flat({ name = "Joint", size = V(wide, 0.02, 0.09), at = at * CFrame.new(0, 0.012, 0), color = shade(WALK, 0.55), material = M.Concrete })
		end
	end
	for _, line in lines do
		local points = line.points
		local n = #points
		-- Long pieces where it runs straight and level, short ones round corners.
		local i = 1
		while i <= n do
			local reach = 1
			for k = 2, 5 do
				local a, b = points[i], points[(i + k - 1) % n + 1]
				if i + k > n + 1 then break end
				local good = a.out:Dot(b.out) > 0.985
				for j = 1, k - 1 do
					local p, t = points[(i + j - 1) % n + 1], j / k
					local on = a.at:Lerp(b.at, t)
					if (on - p.at).Magnitude > 0.35 or math.abs(ground(on.X, on.Z) - (ground(a.at.X, a.at.Z) * (1 - t) + ground(b.at.X, b.at.Z) * t)) > 0.14 then good = false end
				end
				if not good then break end
				reach = k
			end
			local a, b = points[i], points[(i + reach - 1) % n + 1]
			local mid = (a.at + b.at) / 2
			if wanted(mid.X, mid.Z) and (b.at - a.at).Magnitude > 0.3 then lay(a, b, line) end
			i += reach
		end
	end

	------------------------------------------------------------ garage aprons
	for _, b in world.buildings do
		if b[1] == "shed" and wanted(b[2], b[3]) then
			local frame = CFrame.new(b[2], 0, b[3]) * CFrame.Angles(0, math.rad(b[4]), 0)
			for _, face in { -1, 1 } do
				local q = frame * CFrame.new(0, 0, face * (b[6] / 2 + 14))
				if place.cover(q.X, q.Z) == "b" then
					local l, r = frame * CFrame.new(-b[5] / 2, 0, face * (b[6] / 2 + 2.8)), frame * CFrame.new(b[5] / 2, 0, face * (b[6] / 2 + 2.8))
					strip(floor, V(l.X, ground(l.X, l.Z) + 0.1, l.Z), V(r.X, ground(r.X, r.Z) + 0.1, r.Z), 6, 1.4, GUTTER, { name = "Apron", material = M.Concrete, shadow = false })
				end
			end
		end
	end

	------------------------------------------------------------ paint and iron
	-- A spot on the road: x to the right and z behind, seen along `ahead`.
	local function mark(x, z, ahead)
		local function on(p) return V(p.X, ground(p.X, p.Z) + 0.06, p.Z) end
		local a, b = on(V(x, 0, z)), on(V(x, 0, z) + ahead.Unit * 3)
		return CFrame.lookAt(a, b)
	end
	function Curbs.bar(x, z, ahead, wide, long, color)
		return flat({ name = "Marking", size = V(wide, 0.05, long), at = mark(x, z, ahead), color = color or WHITE })
	end
	-- An arrow on the road, straight on or turning to one side.
	function Curbs.arrow(x, z, ahead, turn)
		local at = mark(x, z, ahead)
		local function head(frame)
			for _, s in { -1, 1 } do
				part(home, { name = "Marking", wedge = true, size = V(0.05, 2.6, 0.9), at = frame * CFrame.fromMatrix(V(s * 0.45, 0, -1.3), V(0, s, 0), V(0, 0, -1), V(-s, 0, 0)), color = WHITE, solid = false, shadow = false })
			end
		end
		if turn == 0 then
			flat({ name = "Marking", size = V(0.5, 0.05, 6), at = at * CFrame.new(0, 0, 1), color = WHITE })
			head(at * CFrame.new(0, 0, -2))
		else
			flat({ name = "Marking", size = V(0.5, 0.05, 5), at = at * CFrame.new(0, 0, 1.5), color = WHITE })
			flat({ name = "Marking", size = V(2.2, 0.05, 0.5), at = at * CFrame.new(turn * 0.85, 0, -1.2), color = WHITE })
			head(at * CFrame.new(turn * 1.9, 0, -1.2) * CFrame.Angles(0, -turn * math.pi / 2, 0))
		end
	end
	-- White bars across a street from a to b.
	function Curbs.crossing(ax, az, bx, bz)
		local along = V(bx - ax, 0, bz - az)
		local count = math.floor(along.Magnitude / 3)
		for i = 0, count do
			local p = V(ax, 0, az) + along * ((i + 0.5) / (count + 1))
			if place.cover(p.X, p.Z) == "b" then Curbs.bar(p.X, p.Z, along:Cross(Vector3.yAxis), 1.5, 7.5) end
		end
	end
	-- A wide, low bump to slow cars, with painted chevrons.
	function Curbs.hump(x, z, ahead, wide)
		local at = mark(x, z, ahead)
		flat({ name = "Hump", size = V(wide, 0.16, 4.4), at = at * CFrame.new(0, 0.05, 0), color = rgb(66, 67, 71), material = M.Asphalt })
		flat({ name = "Hump", size = V(wide, 0.16, 7.2), at = at * CFrame.new(0, 0, 0), color = rgb(72, 73, 77), material = M.Asphalt })
		for i = -2, 2 do
			for _, s in { -1, 1 } do
				flat({ name = "Marking", size = V(0.55, 0.03, 3.2), at = at * CFrame.new(i * wide / 5.4 + s * 0.6, 0.145, 0) * CFrame.Angles(0, s * 0.4, 0), color = WHITE })
			end
		end
	end
	-- The bumpy yellow plate at the foot of a ramp, and the ramp behind it.
	function Curbs.ramp(x, z, ahead)
		local at = mark(x, z, ahead)
		flat({ name = "Ramp", size = V(6.4, 0.1, 5.4), at = at * CFrame.new(0, 0.06, 3), color = shade(WALK, 1.08), material = M.Concrete })
		flat({ name = "Plate", size = V(5.6, 0.06, 2), at = at * CFrame.new(0, 0.12, 1.5), color = YELLOW, material = M.DiamondPlate })
	end
	-- An opening in the curb where rain runs away, with its lid and grate.
	function Curbs.drain(e)
		local mid = (e.a.at + e.b.at) / 2
		local at = CFrame.lookAt(V(mid.X, ground(mid.X, mid.Z), mid.Z), V(mid.X + e.out.X, ground(mid.X, mid.Z), mid.Z + e.out.Z))
		flat({ name = "Drain", size = V(5.4, 0.2, 3), at = at * CFrame.new(0, 0.44, -1.5), color = shade(CURB, 0.9), material = M.Concrete })
		flat({ name = "DrainMouth", size = V(4.4, 0.3, 0.12), at = at * CFrame.new(0, 0.2, 0.1), color = rgb(12, 12, 14) })
		flat({ name = "Grate", size = V(3.8, 0.05, 1.5), at = at * CFrame.new(0, 0.07, 1), color = rgb(44, 45, 48), material = M.DiamondPlate })
		Kit.post(home, at, 0, 0.55, -1.6, 0.06, 1.6, rgb(58, 59, 62), { name = "ManholeLid", material = M.DiamondPlate, solid = false, shadow = false })
	end

	------------------------------------------------------------ parking bays
	-- Where the pavement is much wider than two lanes there are spaces along the curb.
	local function clear(p, into, far) -- road all the way from the curb to `far` out
		for d = 2, far, 3 do
			local q = p + into * d
			if place.cover(q.X, q.Z) ~= "b" or under(q.X, q.Z, 1) then return false end
		end
		return true
	end
	local function taken(x, z, far)
		for _, s in Curbs.stalls do if (s.X - x) ^ 2 + (s.Z - z) ^ 2 < far * far then return true end end
		for _, c in world.cars do if (c[1] - x) ^ 2 + (c[2] - z) ^ 2 < 12 ^ 2 then return true end end
		return false
	end
	for _, line in lines do
		local points, n = line.points, #line.points
		local left = nil
		for i = 1, n - 2, 2 do
			-- One space is 8.4 studs wide, two points and a bit.
			local a, b = points[i], points[i + 2]
			local mid = (a.at + b.at) / 2
			local into = -(a.out + b.out).Unit
			local far = room.route(mid.X, mid.Z)
			local middle = mid + into * 9
			local ok = far < 96 and mid.X < 300 and mid.Z < (mid.X > -10 and 410 or 470) and not lane(mid.X, mid.Z) and a.out:Dot(b.out) > 0.98
				and place.cover(mid.X - into.X * 3, mid.Z - into.Z * 3) ~= "i" and not under(mid.X - into.X * 6, mid.Z - into.Z * 6, 1)
				and clear(a.at, into, 41) and clear(b.at, into, 41) and not stands(middle.X, middle.Z, 9)
			if ok and not taken(middle.X, middle.Z, 7.6) then
				-- Nobody parks across the street from a space without room to back out.
				local ahead = mid + into * 32
				if not taken(ahead.X, ahead.Z, 9) then
					table.insert(Curbs.stalls, CFrame.lookAt(V(middle.X, ground(middle.X, middle.Z), middle.Z), V(mid.X, ground(middle.X, middle.Z), mid.Z)))
					if left ~= i then Curbs.bar(a.at.X + into.X * 9.6, a.at.Z + into.Z * 9.6, into, 0.34, 15.6) end
					Curbs.bar(b.at.X + into.X * 9.6, b.at.Z + into.Z * 9.6, into, 0.34, 15.6)
					left = i + 2
				end
			end
		end
	end
	print(string.format("%d edges, %d studs of curb, %d parking spaces, %d squares of land moved", #Curbs.edges, paved, #Curbs.stalls, #changed))
	Curbs.rng = rng
	return Curbs
end
