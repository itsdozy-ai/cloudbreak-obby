-- What stands along the streets and paths of a place like this: walks up to the doors,
-- planting beds, parked cars and carports, signs, benches, the pool fence, the rail between
-- the lakes and the front entrance. Everything asks first whether its spot is free.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local Vector3, CFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance
local rgb, shade, M, part, post, within, strip = Kit.rgb, Kit.shade, Kit.M, Kit.part, Kit.post, Kit.within, Kit.strip
local function V(x, y, z) return Vector3.new(x, y, z) end

local BRICK, STONE, CONCRETE = rgb(146, 92, 76), rgb(196, 190, 176), rgb(168, 164, 154)
local IRON, STEEL, WHITE, MULCH = rgb(26, 28, 30), rgb(150, 154, 158), rgb(232, 232, 226), rgb(70, 48, 36)
local NAVY, GREEN, WOOD = rgb(34, 58, 84), rgb(52, 78, 58), rgb(126, 98, 74)

-- place: floor, scenery, lights, world, route (points), ground, cover, room, curbs, lamp
return function(place)
	local floor, scenery, world, ground, room, curbs = place.floor, place.scenery, place.world, place.ground, place.room, place.curbs
	local home = Kit.group("Neighborhood", scenery, "Folder")
	local rng = Kit.random(1986)
	local function pick(list) return list[1 + math.floor(rng() * #list)] end
	local water = { e = true, f = true, g = true }

	local cut = 0 -- pieces of path taken away
	-- What the ground is now that the streets have smooth edges.
	local fresh = {}
	for _, square in curbs.changed do fresh[square[1] * 1000 + square[2]] = square[3] end
	local function cover(x, z)
		return fresh[(math.floor((z - place.top) / 4) + 1) * 1000 + math.floor((x - place.left) / 4) + 1] or place.cover(x, z)
	end
	-- Ends of paths that lay out on the asphalt stop at the curb now.
	local function inStreet(q, list) -- on the road side of the nearest bit of curb
		local best, near = nil, 11 ^ 2
		for _, e in list do
			local d = (e.a.at.X - q.X) ^ 2 + (e.a.at.Z - q.Z) ^ 2
			if d < near then best, near = e.a, d end
		end
		if best then return (q - best.at):Dot(V(best.out.X, 0, best.out.Z)) < -0.4 end
		return cover(q.X, q.Z) == "b"
	end
	local corners = {}
	for _, e in curbs.edges do table.insert(corners, { e.a.at.X, e.a.at.Z, e }) end
	for _, p in floor:GetChildren() do
		local x0, z0 = p.CFrame.X, p.CFrame.Z
		if p.Name == "Path" and (cover(x0, z0) == "b" or cover(x0, z0) == "i") then
			local spots, on, list = {}, 0, {}
			for _, c in corners do if (c[1] - x0) ^ 2 + (c[2] - z0) ^ 2 < 21 ^ 2 then table.insert(list, c[3]) end end
			for _, x in { -2.6, 0, 2.6 } do for _, z in { -0.36, -0.12, 0.12, 0.36 } do table.insert(spots, p.CFrame * V(x, 0, z * p.Size.Z)) end end
			for _, q in spots do if inStreet(q, list) then on += 1 end end
			if on >= 8 then
				for _, q in spots do
					if cover(q.X, q.Z) == "i" and inStreet(q, list) then
						local r, c = math.floor((q.Z - place.top) / 4) + 1, math.floor((q.X - place.left) / 4) + 1
						fresh[r * 1000 + c] = "b"
						table.insert(curbs.changed, { r, c, "b" })
					end
				end
				p:Destroy()
				cut += 1
			end
		end
	end
	-- Lamps, hydrants and bins those edges left standing in the street step back behind the curb.
	for _, folder in { place.lights, scenery.Street } do
		for _, item in folder:GetChildren() do
			local at = item:GetAttribute("Base")
			if at and cover(at.X, at.Z) == "b" then
				-- The nearest curb with room behind it, well off the way out.
				local to, near = nil, 26 ^ 2
				for _, e in curbs.edges do
					local d = (e.a.at.X - at.X) ^ 2 + (e.a.at.Z - at.Z) ^ 2
					local q = e.a.at + e.a.out * 2.6
					if d < near and room.route(q.X, q.Z) > 10.4 and room.drive(q.X, q.Z) > 11 then to, near = q, d end
				end
				if to then
					local by = V(to.X - at.X, ground(to.X, to.Z) - ground(at.X, at.Z) + 0.2, to.Z - at.Z)
					for _, p in item:GetDescendants() do if p:IsA("BasePart") then p.CFrame = p.CFrame + by end end
					item:SetAttribute("Base", at + by)
				end
			end
		end
	end

	---------------------------------------------------------------- where things can go
	-- What stands around already, as circles on the ground.
	local taken = {}
	local function cell(x, z) return math.floor(x / 14) * 4096 + math.floor(z / 14) end
	local function block(x, z, r)
		local k = cell(x, z)
		taken[k] = taken[k] or {}
		table.insert(taken[k], { x, z, r })
	end
	local LOW = { Litter = true, Pad = true, Rock = true, Paint = true, Reed = true, Branch = true, Edging = true, Mulch = true, Net = true, Rim = true, Fence = true }
	local function note(p)
		if LOW[p.Name] then return end
		local at, size = p.CFrame, p.Size / 2
		local r, u, l = at.RightVector, at.UpVector, at.LookVector
		local up = math.abs(r.Y) * size.X + math.abs(u.Y) * size.Y + math.abs(l.Y) * size.Z
		local y = ground(at.X, at.Z)
		if at.Y + up < y + 0.7 or at.Y - up > y + (p.Name == "Leaves" and 3 or 7) then return end
		if p.Name == "Leaves" then return block(at.X, at.Z, math.min(size.X, size.Y, size.Z) * 0.7) end
		-- Long things are a row of circles.
		local sides = { V(r.X, 0, r.Z) * size.X, V(u.X, 0, u.Z) * size.Y, V(l.X, 0, l.Z) * size.Z }
		table.sort(sides, function(a, b) return a.Magnitude > b.Magnitude end)
		local long, thick = sides[1], math.max(0.3, sides[2].Magnitude)
		if long.Magnitude > 40 then return end
		local count = math.max(1, math.ceil(long.Magnitude / thick / 1.4))
		for i = 1, count do
			local t = count == 1 and 0 or (i - 1) / (count - 1) * 2 - 1
			local q = at.Position + long * t * math.max(0, 1 - thick / math.max(thick, long.Magnitude))
			block(q.X, q.Z, thick * 1.05)
		end
	end
	for _, folder in { scenery, place.lights } do
		for _, p in folder:GetDescendants() do if p:IsA("BasePart") and p.Parent.Name ~= "Home" and p.Parent.Name ~= "Curbs" then note(p) end end
	end
	for _, t in world.trees do block(t[1], t[2], 2.2) end
	local function free(x, z, r)
		for i = -1, 1 do for j = -1, 1 do
			for _, c in taken[cell(x + i * 14, z + j * 14)] or {} do
				if (c[1] - x) ^ 2 + (c[2] - z) ^ 2 < (c[3] + r) ^ 2 then return false end
			end
		end end
		return true
	end
	local function inside(x, z, more)
		for _, b in world.buildings do
			local a = math.rad(b[4])
			local dx, dz = x - b[2], z - b[3]
			if math.abs(dx * math.cos(a) - dz * math.sin(a)) < b[5] / 2 + more and math.abs(dx * math.sin(a) + dz * math.cos(a)) < b[6] / 2 + more then return true end
		end
		return false
	end
	local function toLine(x, z, a, b)
		local dx, dz = b.X - a.X, b.Z - a.Z
		local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
		return math.sqrt((a.X + dx * t - x) ^ 2 + (a.Z + dz * t - z) ^ 2)
	end
	-- Kept open for people, the police, cars and the cameras of the story.
	local function open(x, z, r, tall)
		local low = tall and tall <= 0.6
		if room.route(x, z) < (low and 5.4 or 9.7) + r or room.police(x, z) < 6.3 + r then return false end
		if room.drive(x, z) < 11 + r or room.stroll(x, z) < 4.6 + r then return false end
		if (x + 354) ^ 2 + (z - 146) ^ 2 < (14 + r) ^ 2 then return false end
		if (tall or 9) > 1.5 then
			if toLine(x, z, V(256, 0, 571), V(289, 0, 566)) < 4 + r or toLine(x, z, V(289, 0, 571), V(353, 0, 570)) < 4 + r then return false end
			if (x - 240) ^ 2 + (z - 601) ^ 2 < (8 + r) ^ 2 or (x - 225) ^ 2 + (z - 594) ^ 2 < (8 + r) ^ 2 then return false end
		end
		return true
	end
	-- o: tall, wall (may stand against a building), road (may stand on the street)
	local function fits(x, z, r, o)
		o = o or {}
		local kind = cover(x, z)
		if water[kind] or (kind == "b" and not o.road) then return false end
		-- Not on the ball courts.
		for _, c in { { 278, -152.7, 50.7, 23, 49 }, { 261, -90, 40.1, 26, 52 } } do
			local a = math.rad(c[3])
			local dx, dz = x - c[1], z - c[2]
			if math.abs(dx * math.cos(a) - dz * math.sin(a)) < c[4] + r and math.abs(dx * math.sin(a) + dz * math.cos(a)) < c[5] + r then return false end
		end
		return open(x, z, r, o.tall) and (o.wall or not inside(x, z, 1 + r)) and free(x, z, r)
	end

	-- How high the ground really is: the top of whatever is laid on it.
	local laid = {}
	for _, p in floor:GetChildren() do
		if p.Name ~= "Pier" and p.Size.X < 30 and p.Size.Z < 40 then
			local at, w, l = p.CFrame, p.Size.X / 2, p.Size.Z / 2
			local reach = math.sqrt(w * w + l * l)
			for i = math.floor((at.X - reach) / 12), math.floor((at.X + reach) / 12) do
				for j = math.floor((at.Z - reach) / 12), math.floor((at.Z + reach) / 12) do
					local k = i * 4096 + j
					laid[k] = laid[k] or {}
					table.insert(laid[k], { at, w, l, p.Size.Y / 2 })
				end
			end
		end
	end
	local function top(x, z)
		local best = ground(x, z)
		for _, one in laid[math.floor(x / 12) * 4096 + math.floor(z / 12)] or {} do
			local q = one[1]:PointToObjectSpace(V(x, one[1].Y, z))
			if math.abs(q.X) <= one[2] and math.abs(q.Z) <= one[3] then
				local u = one[1].UpVector
				best = math.max(best, one[1].Y + one[4] / u.Y - (u.X * (x - one[1].X) + u.Z * (z - one[1].Z)) / u.Y)
			end
		end
		return best
	end
	-- No tall grass here: the squares of ground under a bed or a slab are kept short.
	local function mown(x, z, r)
		for i = -r, r, 2 do for j = -r, r, 2 do
			if cover(x + i, z + j) == "a" then table.insert(curbs.changed, { math.floor((z + j - place.top) / 4) + 1, math.floor((x + i - place.left) / 4) + 1, "h" }) end
		end end
	end
	-- A strip that follows the ground from a to b in a few pieces, its top `up` above it.
	local function trail(a, b, pieces, wide, up, color, material, name)
		local side = (b - a).Unit:Cross(Vector3.yAxis) * wide * 0.4
		local function high(p) return V(p.X, math.max(ground(p.X, p.Z), (ground(p.X + side.X, p.Z + side.Z) + ground(p.X - side.X, p.Z - side.Z)) / 2) + up, p.Z) end
		for i = 1, pieces do
			local p, n = high(a:Lerp(b, (i - 1) / pieces)), high(a:Lerp(b, i / pieces))
			if room.route((p.X + n.X) / 2, (p.Z + n.Z) / 2) < 7.4 + wide / 2 then continue end
			strip(place.scenery.Neighborhood, p, n, wide, 1, color, { name = name, material = material, over = 0.1, solid = false, shadow = false })
			mown(n.X, n.Z, math.ceil(wide / 2))
			if i == 1 then mown(p.X, p.Z, math.ceil(wide / 2)) end
		end
	end
	-- Upright here, facing (-Z) along `ahead`.
	local function stand(x, z, ahead)
		local at = V(x, top(x, z), z)
		return CFrame.lookAt(at, at + V(ahead.X, 0, ahead.Z))
	end
	-- Lying on the slope here, with -Z along `ahead`.
	local function lie(x, z, ahead, up)
		ahead = V(ahead.X, 0, ahead.Z).Unit
		local side = ahead:Cross(Vector3.yAxis)
		local function g(p) return V(p.X, ground(p.X, p.Z), p.Z) end
		local at = V(x, 0, z)
		local z_ = (g(at - ahead * 2) - g(at + ahead * 2)).Unit
		local x_ = (g(at + side * 2) - g(at - side * 2)).Unit
		local y_ = z_:Cross(x_).Unit
		return CFrame.fromMatrix(g(at) + V(0, up or 0, 0), y_:Cross(z_).Unit, y_, z_)
	end

	-- The way out, measured along.
	local route, along = place.route, { 0 }
	for i = 2, #route do along[i] = along[i - 1] + (route[i] - route[i - 1]).Magnitude end
	local function way(s)
		local i = 1
		while i < #route - 1 and along[i + 1] < s do i += 1 end
		local a, b = route[math.max(1, i - 1)], route[math.min(#route, i + 2)]
		return route[i]:Lerp(route[i + 1], math.clamp((s - along[i]) / math.max(0.01, along[i + 1] - along[i]), 0, 1)), ((b - a) * V(1, 0, 1)).Unit
	end
	local count, missed = 0, {}
	-- Puts something beside the way: `out` studs to the right of it (or left, if negative),
	-- as near to `s` as there is room. It faces the way, the runners ("back") or the lake ("away").
	local function beside(name, s, out, r, build, o)
		o = o or {}
		for _, slip in { 0, 4, -4, 8, -8, 13, -13, 19, -19, 26, -26 } do
			for _, more in { 0, 1.5, 3.5 } do
				local at, ahead = way(s + slip)
				local side = ahead:Cross(Vector3.yAxis) * math.sign(out)
				local q = at + side * (math.abs(out) + more)
				if fits(q.X, q.Z, r, o) then
					local face = o.face == "back" and -ahead or o.face == "away" and side or -side
					local frame = stand(q.X, q.Z, face)
					local m = Kit.group(name, home)
					build(m, within(m, frame, false), frame)
					block(q.X, q.Z, r)
					count += 1
					return frame
				end
			end
		end
		table.insert(missed, name .. " " .. s)
		return nil
	end
	-- The same at a spot picked by hand, facing (tx, tz).
	local function put(name, x, z, tx, tz, r, build, o)
		if not (o and o.sure) and not fits(x, z, r, o) then table.insert(missed, string.format("%s %d,%d", name, x, z)) return nil end
		local frame = stand(x, z, V(tx - x, 0, tz - z))
		local m = Kit.group(name, home)
		build(m, within(m, frame, false), frame)
		block(x, z, r)
		count += 1
		return frame
	end
	local function q(o) o = o or {}; o.solid, o.shadow = o.solid or false, false; return o end
	local function flat(m, at, x, y, z, sx, sy, sz, color, material, name)
		return part(m, { name = name or "Slab", size = V(sx, sy, sz), at = at * CFrame.new(x, y, z), color = color, material = material, solid = false, shadow = false })
	end
	local function round(m, at, x, y, z, tall, wide, color, o) return post(m, at, x, y, z, tall, wide, color, q(o)) end

	---------------------------------------------------------------- planting
	local GREENS = { rgb(62, 84, 46), rgb(74, 92, 50), rgb(50, 72, 46), rgb(88, 84, 48) }
	local function shrub(x, z, s, color)
		local y = top(x, z)
		local m = Kit.group("Shrubs", home)
		color = color or shade(pick(GREENS), rng(0.85, 1.15))
		part(m, { name = "Shrub", shape = "Ball", size = V(s, s, s), at = CFrame.new(x, y + s * 0.32, z), color = color, solid = false, shadow = false, material = M.LeafyGrass })
		Kit.looks(m, "Shrub", CFrame.new(x, y, z) * CFrame.Angles(0, rng(0, 6.28), 0), V(s * 1.12 / 3, s / 3, s * 1.12 / 3))
		m:SetAttribute("Leaves", color)
	end
	-- A clump of tall ornamental grass, gone straw-colored for the fall.
	local function grass(x, z, s)
		local at = CFrame.new(x, top(x, z), z) * CFrame.Angles(0, rng(0, 6), 0)
		for k = 1, 5 do
			local tall = s * rng(0.85, 1.15)
			part(home, { name = "Grasses", size = V(0.34, tall, 0.1), at = at * CFrame.Angles(0, k * 1.257, 0) * CFrame.Angles(-0.3, 0, 0) * CFrame.new(0, tall * 0.46, -0.12), color = shade(pick({ rgb(156, 142, 92), rgb(134, 132, 74), rgb(168, 150, 104) }), rng(0.85, 1.1)), material = M.Grass, solid = false, shadow = false })
		end
	end
	local MUMS = { rgb(196, 142, 44), rgb(150, 54, 40), rgb(176, 92, 36), rgb(226, 220, 204), rgb(118, 48, 74) }
	local function mum(x, z, color)
		local s = rng(1, 1.4)
		part(home, { name = "Mum", shape = "Ball", size = V(s, s, s), at = CFrame.new(x, top(x, z) + s * 0.22, z), color = shade(color, rng(0.9, 1.1)), material = M.Grass, solid = false, shadow = false })
	end
	local function boulder(x, z, s)
		local rock = part(home, { name = "Boulder", size = V(s * rng(1.1, 1.5), s * rng(0.6, 0.85), s), at = CFrame.new(x, top(x, z) + s * 0.16, z) * CFrame.Angles(rng(-0.2, 0.2), rng(0, 6.28), rng(-0.2, 0.2)), color = shade(rgb(130, 124, 116), rng(0.8, 1.15)), material = M.Slate, solid = false, shadow = false })
		local egg = Instance.new("SpecialMesh")
		egg.MeshType = roblox.Enum.MeshType.Sphere
		egg.Parent = rock
	end
	-- A bed of mulch lying on the ground, with an edge of brick or stone.
	local function bed(x, z, ahead, wide, long, edging)
		mown(x, z, math.ceil(math.min(wide, long) / 2))
		local at = lie(x, z, ahead, 0.1)
		flat(home, at, 0, -0.3, 0, wide, 0.7, long, shade(MULCH, rng(0.9, 1.1)), M.Ground, "Mulch")
		if edging then
			for _, s in { -1, 1 } do
				flat(home, at, s * wide / 2, -0.12, 0, 0.35, 0.7, long + 0.35, edging, M.Brick, "Edging")
				flat(home, at, 0, -0.12, s * long / 2, wide, 0.7, 0.35, edging, M.Brick, "Edging")
			end
		end
		return at
	end

	---------------------------------------------------------------- street furniture
	local function bench(m, add, at)
		Kit.looks(m, "Bench", at)
		add("Slat", 0, 1.42, 0, 6.2, 0.16, 1.8, WOOD, q({ material = M.Wood }))
		add("Slat", 0, 2.4, 0.95, 6.2, 1.3, 0.14, WOOD, q({ material = M.Wood, turn = CFrame.Angles(0.22, 0, 0) }))
		for _, x in { -2.6, 2.6 } do add("Leg", x, 0.9, 0.2, 0.18, 1.8, 1.5, IRON, q({ material = M.Metal })) end
	end
	local function pad(m, at, wide, deep) mown(at.X, at.Z, math.ceil(math.max(wide, deep) / 2)); flat(m, at, 0, -0.42, 0, wide, 1, deep, CONCRETE, M.Concrete, "Pad") end
	local function bin(m, _, at)
		round(m, at, 0, 1.45, 0, 2.7, 1.7, GREEN, { name = "Barrel", material = M.Metal })
		round(m, at, 0, 2.86, 0, 0.2, 1.86, IRON, { name = "Hoop", material = M.Metal })
		round(m, at, 0, 3.02, 0, 0.18, 1.2, rgb(16, 17, 19), { name = "Hoop" })
		round(m, at, 0, 0.3, 0, 0.16, 1.8, IRON, { name = "Hoop", material = M.Metal })
	end
	-- A plate on a post. Text goes on both sides if `both`.
	local function sign(wide, tall, up, words, size, ink, face, o)
		o = o or {}
		return function(m, add, at)
			if o.posts then for _, x in { -wide / 2 + 0.3, wide / 2 - 0.3 } do add("SignPost", x, up / 2, 0.14, 0.3, up, 0.3, o.posts, q({ material = M.Wood })) end
			else post(m, at, 0, up / 2, 0.1, up, 0.17, STEEL, q({ name = "SignPost", material = M.Metal })) end
			local board = add("Board", 0, up - tall / 2, 0, wide, tall, 0.08, face, q())
			Kit.sign(board, "Front", words, ink, size)
			if o.both then Kit.sign(board, "Back", words, ink, size) end
		end
	end
	local function names(first, second)
		return function(m, add, at)
			post(m, at, 0, 4.9, 0, 9.8, 0.2, STEEL, q({ name = "SignPost", material = M.Metal }))
			for i, name in { first, second } do
				local blade = add("StreetName", 0, 8.4 + i * 0.75, 0, 0.12 + #name * 0.36, 0.7, 0.08, rgb(24, 92, 62), q({ turn = CFrame.Angles(0, i * math.pi / 2, 0) }))
				Kit.sign(blade, "Front", name, WHITE, 25)
				Kit.sign(blade, "Back", name, WHITE, 25)
			end
		end
	end
	local function ring(m, add, at)
		add("RingPost", 0, 2.4, 0.2, 0.4, 4.8, 0.4, WOOD, q({ material = M.Wood }))
		add("RingBoard", 0, 3.7, 0, 2.3, 2.5, 0.14, WHITE, q({ material = M.Wood }))
		for k = 0, 7 do
			local a = k / 8 * 6.283
			add("Ring", math.cos(a) * 0.72, 3.7 + math.sin(a) * 0.72, -0.18, 0.36, 0.64, 0.24, k % 2 == 0 and rgb(206, 84, 36) or WHITE, q({ turn = CFrame.Angles(0, 0, a) }))
		end
	end
	local function transformer(m, add)
		add("Pad", 0, 0, 0, 5.2, 0.9, 4.8, CONCRETE, q({ material = M.Concrete }))
		add("Box", 0, 2, 0, 4.2, 3.3, 3.6, GREEN, q({ solid = true, material = M.Metal }))
		add("Hood", 0, 3.72, 0, 4.5, 0.22, 3.9, shade(GREEN, 0.88), q({ material = M.Metal }))
		add("Split", 0, 1.9, -1.83, 0.05, 2.9, 0.04, shade(GREEN, 0.5), q())
		add("Warning", -1.05, 2.7, -1.83, 0.86, 0.6, 0.03, rgb(222, 180, 52), q())
	end
	-- The short boxes telephone and cable lines come up in.
	local function pedestal(m, add)
		for _, x in { -0.9, 0.8 } do
			add("Pedestal", x, 1.2, 0, 0.9, 2.6, 0.9, x < 0 and GREEN or rgb(150, 148, 138), q({ material = M.Metal }))
			add("PedestalCap", x, 2.56, 0, 1.04, 0.2, 1.04, x < 0 and shade(GREEN, 0.8) or rgb(128, 126, 118), q({ material = M.Metal }))
		end
	end
	local function goose(m, _, at)
		at = at * CFrame.Angles(0, rng(0, 6.28), 0)
		Kit.looks(m, "Goose", at)
		part(m, { name = "Goose", shape = "Ball", size = V(1.3, 1.3, 1.3), at = at * CFrame.new(0, 1.2, 0), color = rgb(112, 98, 82), solid = false, shadow = false })
	end
	local function rack(m, _, at) -- for bicycles
		for _, x in { -1.8, 0, 1.8 } do
			for _, z in { -1, 1 } do round(m, at, x, 1.2, z, 2.4, 0.2, STEEL, { name = "Rack", material = M.Metal }) end
			flat(m, at, x, 2.4, 0, 0.2, 0.2, 2.2, STEEL, M.Metal, "Rack")
		end
	end
	local function picnic(m, add)
		add("PicnicTop", 0, 2.5, 0, 6, 0.24, 2.6, WOOD, q({ material = M.WoodPlanks }))
		for _, s in { -1, 1 } do
			add("PicnicSeat", 0, 1.45, s * 2.3, 6, 0.2, 0.9, WOOD, q({ material = M.WoodPlanks }))
			add("PicnicLeg", s * 2.1, 1.2, 0, 0.3, 2.4, 0.4, shade(WOOD, 0.7), q({ material = M.Wood }))
			add("PicnicLeg", s * 2.1, 1.3, 0, 0.3, 0.3, 5, shade(WOOD, 0.7), q({ material = M.Wood }))
		end
	end
	local function parkGrill(m, add, at) -- the iron kind on a post
		round(m, at, 0, 1.2, 0, 2.4, 0.3, IRON, { name = "GrillPost", material = M.Metal })
		add("GrillBox", 0, 2.7, 0, 2.2, 0.8, 1.6, rgb(34, 33, 32), q({ material = M.Metal }))
		add("GrillRack", 0, 3.14, 0, 1.9, 0.06, 1.3, rgb(70, 66, 62), q({ material = M.DiamondPlate }))
	end

	---------------------------------------------------------------- up to the doors
	-- Each building on the way gets walks to its stairs, beds along its walls, and the small
	-- things on them: mats, pots, splash blocks, vents, a hose, boxes for the wires.
	local function lay(points, wide, color) -- a walk along these spots
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			strip(floor, a, b, wide, 1.4, color, { name = "Walk", material = M.Concrete, over = 0.12, shadow = false })
		end
	end
	for _, b in world.buildings do
		local long, deep, tall = b[5], b[6], b[8] - b[7]
		if b[1] == "home" and b[10] < 75 then
			local core = deep * 0.66
			local frame = CFrame.new(b[2], b[7], b[3]) * CFrame.Angles(0, math.rad(b[4]), 0)
			local floors = math.clamp(math.floor(tall / 8.6 + 0.4), 2, 4)
			local step = tall / floors
			for _, face in { -1, 1 } do
				local view = frame * CFrame.Angles(0, face < 0 and 0 or math.pi, 0) -- so that -Z is out
				local add = within(home, view, false)
				local function world_(x, z) local p = view * V(x, 0, z); return p.X, p.Z end
				local dx, dz = world_(0, -core / 2)
				local away = math.min(room.route(dx, dz), room.stroll(dx, dz) + 8)
				if away < 70 then
					-- Out from the stairs until there is something paved to join.
					local ends, points = nil, {}
					for d = 3.4, 60, 2 do
						local x, z = world_(0, -core / 2 - d)
						local kind = cover(x, z)
						if water[kind] or (d > (deep - core) / 2 + 4 and inside(x, z, 1)) then break end
						if kind == "b" or kind == "i" or top(x, z) > ground(x, z) + 0.08 then ends = d break end
					end
					if ends and ends > 5 then
						for d = 3, ends + 1, math.max(4, (ends - 2) / math.ceil((ends - 2) / 9)) do
							local x, z = world_(0, -core / 2 - d)
							table.insert(points, V(x, ground(x, z) + 0.14, z))
						end
						local x, z = world_(0, -core / 2 - ends - 1)
						table.insert(points, V(x, ground(x, z) + 0.14, z))
						lay(points, 4.4, CONCRETE)
					end
					-- Three steps up to the landing, with a rail either side.
					for k = 0, 2 do add("Step", 0, 1.35 - k * 0.5, -core / 2 - 2.4 - k * 1.05, 6.4, 0.9, 1.1, CONCRETE, q({ material = M.Concrete })) end
					for _, s in { -1, 1 } do
						add("StairRail", s * 3.1, 3.2, -core / 2 - 3.5, 0.16, 0.16, 3.4, IRON, q({ material = M.Metal, turn = CFrame.Angles(-0.42, 0, 0) }))
						add("StairRail", s * 3.1, 1.6, -core / 2 - 4.9, 0.16, 2.2, 0.16, IRON, q({ material = M.Metal }))
						add("Mat", s * 1.9, 1.88, -core / 2 - 1.2, 2, 0.06, 1.2, pick({ rgb(74, 58, 46), rgb(58, 62, 66), rgb(96, 74, 52) }), q({ material = M.Fabric }))
					end
				end
				if away < 64 then
					-- Beds in front of the two wings, under the shrubs that are there.
					for _, s in { -1, 1 } do
						local x1, z1 = world_(s * long * 0.4 - long * 0.105, -deep / 2 - 2.1)
						local x2, z2 = world_(s * long * 0.4 + long * 0.105, -deep / 2 - 2.1)
						local a, c, out = V(x1, 0, z1), V(x2, 0, z2), view.LookVector * 2.3
						trail(a, c, 3, 4.4, 0.16, shade(MULCH, rng(0.9, 1.1)), M.Ground, "Mulch")
						trail(a + out, c + out, 3, 0.4, 0.3, shade(BRICK, 0.9), M.Brick, "Edging")
						for k = 0, 2 do
							local x, z = world_(s * long * 0.4 + (k - 1) * long * 0.06, -deep / 2 - 3.5)
							if open(x, z, 0.4, 1.2) then mum(x, z, MUMS[1 + (k + b[4] // 7) % #MUMS]) end
						end
						-- A block for the rain to splash on, and slabs under the condensers.
						add("Splash", s * long * 0.294, 0.24, -core / 2 - 1.4, 0.9, 0.24, 2, CONCRETE, q({ material = M.Concrete }))
						add("Elbow", s * long * 0.294, 0.5, -core / 2 - 0.62, 0.36, 0.34, 0.9, WHITE, q({ material = M.Metal }))
						add("Slab", s * long * 0.275, 0.3, -core / 2 - 2.6, 3.4, 0.5, 3.4, CONCRETE, q({ material = M.Concrete }))
						add("Line", s * long * 0.275 + 0.7, 1.9, -core / 2 - 0.9, 0.16, 0.16, 1.8, IRON, q())
						-- Dryer vents by the balconies.
						for floor_ = 1, floors do
							add("Vent", s * long * 0.265 - s * 2.6, (floor_ - 0.46) * step + 2.6, -core / 2 - 0.12, 0.7, 0.7, 0.26, WHITE, q())
						end
					end
				end
			end
			-- The ends of the building: cable and phone boxes, a hose, a tap and a gas pipe.
			for _, side in { -1, 1 } do
				local view = frame * CFrame.Angles(0, side * -math.pi / 2, 0) * CFrame.new(0, 0, -long / 2)
				if room.route(view.X, view.Z) < 60 then
					local add = within(home, view, false)
					add("CableBox", deep * 0.02, 4.1, -0.3, 1.5, 2, 0.5, rgb(158, 156, 146), q({ material = M.Metal }))
					add("CableBox", deep * 0.02 + 1.4, 3.7, -0.25, 0.8, 1.2, 0.4, rgb(120, 122, 120), q({ material = M.Metal }))
					add("Conduit", deep * 0.02 - 0.4, 1.7, -0.2, 0.2, 3, 0.2, rgb(150, 150, 144), q({ material = M.Metal }))
					part(home, { name = "HoseReel", shape = "Cylinder", size = V(0.5, 1.5, 1.5), at = view * CFrame.new(deep * 0.36, 2.2, -0.4) * CFrame.Angles(0, math.pi / 2, 0), color = rgb(54, 88, 62), solid = false, shadow = false })
					-- A strip of stone against the wall where nothing grows.
					trail(view * V(-deep / 2 + 1.5, 0, -1.1), view * V(deep / 2 - 1.5, 0, -1.1), 4, 2, 0.12, rgb(140, 134, 124), M.Pebble, "Gravel")
				end
			end
		end
	end

	---------------------------------------------------------------- cars and carports
	local function clearBox(at, w, l)
		for _, x in { -w, 0, w } do for _, z in { -l, -l / 2, 0, l / 2, l } do
			local p = at * V(x, 0, z)
			if not open(p.X, p.Z, 0, 4) or not free(p.X, p.Z, 0.2) then return false end
		end end
		return true
	end
	local LOOKS = { { "SedanWhite", rgb(222, 223, 220) }, { "SedanBlack", rgb(24, 25, 28) }, { "SedanGray", rgb(82, 86, 91) }, { "HatchSilver", rgb(158, 162, 168) }, { "HatchBlue", rgb(34, 50, 88) }, { "HatchRed", rgb(112, 22, 24) }, { "SuvBlack", rgb(26, 27, 30) }, { "SuvGreen", rgb(56, 66, 54) }, { "TruckWhite", rgb(218, 219, 214) }, { "TruckNavy", rgb(26, 34, 54) } }
	local function car(at)
		local kind = pick(LOOKS)
		local m = Kit.looks(Kit.group("Car", home), kind[1], at)
		local add = within(m, at, false)
		add("Body", 0, 1.9, 0, 5.6, 1.7, 13, kind[2], { solid = true })
		add("Cabin", 0, 3.3, 0.6, 4.7, 1.3, 6.4, rgb(24, 30, 42), q({ material = M.Glass }))
		add("Top", 0, 3.98, 0.7, 4.5, 0.16, 4.6, kind[2], q())
		for _, z in { -4.1, 4.1 } do part(m, { name = "Tire", shape = "Cylinder", size = V(5.7, 2.1, 2.1), at = at * CFrame.new(0, 1.05, z), color = rgb(18, 18, 22), solid = false, shadow = false }) end
		for z = -6, 6, 3 do local p = at * V(0, 0, z); block(p.X, p.Z, 3) end
	end
	-- Rows of spaces far enough from the way out get a roof over them.
	local stalls, roofs = curbs.stalls, 0
	local covered = {}
	local i = 1
	while i <= #stalls - 3 do
		local a, b = stalls[i], stalls[i + 3]
		local middle = a:Lerp(b, 0.5)
		local span = (b.Position - a.Position).Magnitude
		if roofs < 3 and span > 23 and span < 27 and a.LookVector:Dot(b.LookVector) > 0.97 and clearBox(middle * CFrame.new(0, 0, 1), span / 2 + 5, 10) then
			roofs += 1
			for k = i, i + 3 do covered[k] = true end
			local m = Kit.group("Carport", home)
			local high = -math.huge
			for _, x in { -1, 1 } do for _, z in { -1, 1 } do local p = middle * V(x * 16, 0, z * 9); high = math.max(high, ground(p.X, p.Z)) end end
			local at = CFrame.new(middle.X, high, middle.Z) * middle.Rotation
			local add = within(m, at, false)
			local wide = span + 9.4
			for _, x in { -wide / 2 + 1, 0, wide / 2 - 1 } do
				for _, z in { -7.4, 6 } do add("CarportPost", x, 2.6, z, 0.5, 9.4, 0.5, rgb(206, 202, 192), { solid = true, shadow = false, material = M.Metal }) end
				add("CarportBeam", x, 7.3, -0.6, 0.36, 0.6, 17.4, rgb(206, 202, 192), q({ material = M.Metal }))
			end
			add("CarportRoof", 0, 7.9, -0.6, wide, 0.3, 18.6, rgb(120, 116, 112), { solid = false, material = M.Metal, turn = CFrame.Angles(0.03, 0, 0) })
			for _, z in { -9.9, 8.7 } do add("CarportEdge", 0, 7.9 + z * -0.03, z, wide + 0.3, 0.9, 0.24, WHITE, q({ material = M.Metal })) end
			i += 4
		else i += 1 end
	end
	local parked = 0
	for k, at in stalls do
		local here = at * CFrame.new(rng(-0.3, 0.3), 0, rng(-0.4, 0.6)) * CFrame.Angles(0, (rng() < 0.2 and math.pi or 0) + rng(-0.03, 0.03), 0)
		if parked < 17 and (covered[k] or rng() < 0.6) and clearBox(here, 3.1, 7) then parked += 1; car(here) end
		-- A concrete stop at the head of every other space.
		if k % 2 == 0 and room.route(at.X, at.Z) > 16 then flat(home, at, 0, 0.3, -6.7, 5.2, 0.46, 0.66, CONCRETE, M.Concrete, "Stop") end
	end

	---------------------------------------------------------------- along the lake
	for _, spot in { { 120, 15 }, { 236, 15 }, { 420, -14 } } do beside("Bin", spot[1], spot[2], 1.2, bin) end
	beside("LifeRing", 70, 11.5, 1.2, ring)
	beside("LifeRing", 470, 9.8, 1.2, ring)
	beside("Notice", 330, 11, 1.2, sign(2.2, 2.4, 6.4, "THIN ICE\nKEEP OFF\nTHE LAKE", 21, rgb(150, 30, 28), WHITE), { face = "back" })
	for _, spot in { { 90, -19 }, { 98, -22 }, { 104, -18 }, { 268, 13 }, { 276, 15 }, { 570, 12 }, { 578, 13 } } do beside("Goose", spot[1], spot[2], 1, goose) end
	beside("Pedestal", 372, -16, 1.4, pedestal)
	beside("Pedestal", 690, 16, 1.4, pedestal)
	beside("Rack", 712, 17, 2.4, rack)
	beside("Picnic", 172, -27, 4, picnic)
	beside("ParkGrill", 186, -26, 1.6, parkGrill)

	---------------------------------------------------------------- the street and the courts
	beside("Resident", 842, 17, 0.6, sign(1.8, 2.4, 6.8, "RESIDENT\nPARKING\nBY PERMIT", 17, rgb(28, 84, 56), WHITE))
	beside("FireLane", 826, 22, 0.6, sign(1.6, 2.4, 6.8, "NO\nPARKING\nFIRE LANE", 17, rgb(156, 28, 28), WHITE))
	beside("StreetName", 893, -19, 0.7, names("Heron Pond Ln", "Willow Dock Ct"))
	beside("Pedestal", 868, 21, 1.4, pedestal)
	beside("Transformer", 1036, -20, 3.2, transformer)
	-- Two dumpsters behind a board fence.
	local function dumpsters(m, add, at)
		pad(m, at, 17, 10)
		local board = shade(WOOD, 0.82)
		add("Boards", 0, 2.9, 4.6, 16.6, 6, 0.3, board, { solid = true, material = M.WoodPlanks })
		for _, s in { -1, 1 } do
			add("Boards", s * 8.2, 2.9, 0, 0.3, 6, 9.2, board, { solid = true, shadow = false, material = M.WoodPlanks })
			add("Boards", s * 7.4, 2.9, -6.6, 0.24, 5.6, 4.4, board, q({ material = M.WoodPlanks, turn = CFrame.Angles(0, s * -0.42, 0) }))
			for _, z in { -4.6, 4.6 } do add("FencePost", s * 8.2, 3.2, z, 0.6, 7, 0.6, shade(board, 0.85), q({ material = M.Wood })) end
			local spot = at * CFrame.new(s * 3.8, 0.1, 0.8)
			local d = Kit.looks(Kit.group("Dumpster", m), "Dumpster", spot)
			local box = within(d, spot, false)
			box("Bin", 0, 2, 0, 6.2, 3.4, 3.8, rgb(46, 74, 56), q({ material = M.Metal }))
			box("Lid", 0, 3.9, 0, 6.4, 0.3, 4, rgb(30, 32, 34), q())
		end
	end
	put("Dumpsters", 217, -17, 217, 20, 8.4, dumpsters)
	-- Roofs over the mailboxes.
	for _, item in scenery:GetDescendants() do
		if item.Name == "Mailboxes" then
			local at = item:GetAttribute("Base")
			if at and at.Z < 80 and open(at.X, at.Z, 4.6, 8) then
				local m = Kit.group("MailStop", home)
				local add = within(m, at, false)
				pad(m, at, 9, 7)
				for _, x in { -3.6, 3.6 } do for _, z in { -2.4, 2.4 } do add("MailPost", x, 3.8, z, 0.44, 7.8, 0.44, WHITE, q({ material = M.Wood })) end end
				Kit.gable(m, at * CFrame.new(0, 7.6, 0), 9.4, 7.4, 2.3, rgb(108, 101, 97), M.RoofShingles, { solid = false, shadow = false })
				Kit.gable(m, at * CFrame.new(0, 7.62, 0), 8.6, 6.2, 1.9, WHITE, M.WoodPlanks, { solid = false, shadow = false, name = "Gable" })
				add("Notices", 3.2, 3.9, 1.6, 0.2, 2.6, 2.6, rgb(140, 108, 78), q({ material = M.Cardboard }))
				for k = 0, 3 do add("Paper", 3.08, 3.3 + k % 2 * 1.2, 1 + k // 2 * 1.2, 0.03, 0.9, 0.7, pick({ WHITE, rgb(226, 214, 150), rgb(170, 200, 214) }), q()) end
			end
		end
	end
	-- By the courts: benches, water, rules, somewhere to eat.
	beside("Bench", 1128, 14, 3.2, function(m, add, at) pad(m, at, 7.4, 4); bench(m, add, at) end)
	beside("Bin", 1118, 14, 1.2, bin)
	beside("Rules", 1148, -11, 0.8, sign(3, 3.2, 6.6, "COURT RULES\nDawn to dusk\nShare the court\nNo glass", 15, WHITE, NAVY, { posts = WHITE }), { face = "back" })
	beside("Bench", 1296, 15, 3.2, function(m, add, at) pad(m, at, 7.4, 4); bench(m, add, at) end)
	beside("Fountain", 1306, 12, 1.2, function(m, add, at)
		pad(m, at, 3.6, 3.6)
		add("Stand", 0, 1.5, 0, 0.8, 3, 0.8, rgb(150, 146, 136), q({ material = M.Concrete }))
		add("Basin", 0, 3, -0.3, 1.2, 0.4, 1.5, STEEL, q({ material = M.Metal }))
		add("Spout", 0, 3.3, 0.2, 0.2, 0.4, 0.3, STEEL, q({ material = M.Metal }))
	end)
	beside("Picnic", 1334, 20, 4, picnic)
	beside("Picnic", 1352, 27, 4, picnic)
	beside("ParkGrill", 1343, 24, 1.6, parkGrill)
	beside("Bin", 1330, 13, 1.2, bin)
	beside("Transformer", 1384, -19, 3.2, transformer)
	beside("Pedestal", 1374, -17, 1.4, pedestal)
	-- Where everybody cuts across the grass it has worn down to dirt.
	for s = 1346, 1386, 5 do
		local at, ahead = way(s)
		flat(home, lie(at.X, at.Z, ahead, 0.03), rng(-0.6, 0.6), 0, 0, rng(2.4, 3.6), 0.1, 6, shade(rgb(104, 88, 62), rng(0.9, 1.08)), M.Ground, "Worn")
	end

	---------------------------------------------------------------- between the lakes
	-- A black rail along the top of the bank, with gaps at the seats and the dock.
	local nooks = place.nooks
	local function gap(s, side)
		for _, n in nooks do if n[2] == side and math.abs(n[1] - s) < 8 then return true end end
		return false
	end
	for _, side in { -1, 1 } do
		local last
		for s = 1668, 1916, 8 do
			local at, ahead = way(s)
			local p = at + ahead:Cross(Vector3.yAxis) * side * 21.6
			local here = V(p.X, ground(p.X, p.Z), p.Z)
			local dock = (p.X - 88) ^ 2 + (p.Z - 262) ^ 2 < 12 ^ 2
			if dock or not free(p.X, p.Z, 0.5) then last = nil else
				if last then
					for _, up in { 0.6, 1.9, 3.3 } do strip(home, last + V(0, up, 0), here + V(0, up, 0), up == 3.3 and 0.3 or 0.16, 0.2, IRON, { name = "BankRail", material = M.Metal, solid = false, shadow = false }) end
				end
				post(home, CFrame.new(here), 0, 1.4, 0, 4, 0.28, IRON, q({ name = "BankPost", material = M.Metal }))
				last = here
			end
		end
	end
	for k, n in nooks do
		local at, ahead = way(n[1])
		local side = ahead:Cross(Vector3.yAxis) * n[2]
		local p = at + side * 18.7
		local frame = CFrame.lookAt(V(p.X, ground(p.X, p.Z) + 0.3, p.Z), V(p.X + side.X, ground(p.X, p.Z) + 0.3, p.Z + side.Z)) -- looks at the water
		local m = Kit.group("Seat", home)
		flat(m, frame, 0, -0.5, 0, 13, 1.2, 4.4, rgb(186, 160, 126), M.Brick, "Pad")
		local spot = frame * CFrame.new(-1.4, 0.1, 0)
		local b = Kit.group("Bench", m)
		bench(b, within(b, spot, false), spot)
		if k % 2 == 1 then bin(m, nil, frame * CFrame.new(4.6, 0.1, 0.2))
		else
			-- A round pot of mums.
			round(m, frame, 4.4, 1, 0.2, 2, 2.2, rgb(150, 142, 130), { name = "Planter", material = M.Concrete })
			for j = 0, 2 do part(m, { name = "Mum", shape = "Ball", size = V(1.3, 1.3, 1.3), at = frame * CFrame.new(4.4 + math.cos(j * 2.1) * 0.5, 2.3, 0.2 + math.sin(j * 2.1) * 0.5), color = MUMS[k % #MUMS + 1], material = M.Grass, solid = false, shadow = false }) end
		end
		block(p.X, p.Z, 6)
	end
	-- The yellow line down the middle, worn away in places.
	for s = 1652, 1896, 13 do
		if math.abs(s - 1722) > 9 and math.abs(s - 1868) > 9 then
			local a, b = way(s), way(s + 11.6)
			for _, x in { -0.32, 0.32 } do
				local side = (b - a).Unit:Cross(Vector3.yAxis) * x
				strip(home, V(a.X, ground(a.X, a.Z) + 0.07, a.Z) + side, V(b.X, ground(b.X, b.Z) + 0.07, b.Z) + side, 0.3, 0.06, shade(rgb(188, 148, 52), rng(0.75, 1)), { name = "Line", solid = false, shadow = false })
			end
		end
	end
	-- The pipe that joins the two lakes comes out under the road on both sides.
	for _, spot in { { 1786, -29 }, { 1786, 43 } } do
		local at, ahead = way(spot[1])
		local side = ahead:Cross(Vector3.yAxis) * math.sign(spot[2])
		local p = at + side * math.abs(spot[2])
		local frame = CFrame.lookAt(V(p.X, ground(p.X, p.Z), p.Z), V(p.X + side.X, ground(p.X, p.Z), p.Z + side.Z))
		local m = Kit.group("Headwall", home)
		flat(m, frame, 0, 0, 0, 11, 6.4, 1.2, CONCRETE, M.Concrete, "Wall")
		flat(m, frame, 0, 3.3, 0, 11.6, 0.4, 1.7, shade(CONCRETE, 1.08), M.Concrete, "Coping")
		for _, s in { -1, 1 } do part(m, { name = "Wing", size = V(6.4, 4.6, 0.9), at = frame * CFrame.new(s * 7.8, -0.6, -2) * CFrame.Angles(0, s * 0.75, 0), color = CONCRETE, material = M.Concrete, solid = false, shadow = false }) end
		for j, one in { { 3.8, 0.5, shade(CONCRETE, 0.9) }, { 3, 0.7, rgb(14, 15, 17) } } do
			part(m, { name = "PipeEnd", shape = "Cylinder", size = V(one[2], one[1], one[1]), at = frame * CFrame.new(0, 0.6, -0.6) * CFrame.Angles(0, math.pi / 2, 0), color = one[3], material = j == 1 and M.Concrete or nil, solid = false, shadow = false })
		end
		for _ = 1, 9 do local r = frame * V(rng(-6, 6), 0, rng(-8, -2.4)); boulder(r.X, r.Z, rng(1.4, 2.8)) end
	end
	-- The box in the water that keeps the lake at its level, with bars to stop branches.
	do
		local level
		for _, l in world.lakes do if l.name == "B" then level = l.level end end
		local at = CFrame.new(84, level, 330) * CFrame.Angles(0, 0.5, 0)
		local m = Kit.group("Riser", home)
		flat(m, at, 0, -1.4, 0, 6, 5.4, 6, shade(CONCRETE, 0.88), M.Concrete, "Riser")
		flat(m, at, 0, 1.36, 0, 4.6, 0.14, 4.6, rgb(16, 17, 19), nil, "RiserHole")
		for k = -2, 2 do part(m, { name = "Bars", size = V(0.2, 0.2, 5.6), at = at * CFrame.new(k * 1.05, 2, 0), color = rgb(92, 78, 64), material = M.CorrodedMetal, solid = false, shadow = false }) end
	end
	beside("Notice", 1700, 20, 0.6, sign(2.2, 2.6, 6.4, "NO\nSWIMMING", 22, rgb(150, 30, 28), WHITE), { face = "back" })
	beside("Notice", 1886, -20, 0.6, sign(2.2, 2.6, 6.4, "NO\nSWIMMING", 22, rgb(150, 30, 28), WHITE), { face = "back" })
	do -- a life ring and a small boat at the fishing dock
		local at = CFrame.new(38.2 * 3, 0, 89.8 * 3) * CFrame.Angles(0, math.rad(-23), 0)
		local b
		for _, l in world.lakes do if l.name == "B" then b = l.level end end
		local deck = at * CFrame.new(8.8, b + 8.2, -6)
		ring(Kit.group("LifeRing", home), within(home, deck * CFrame.Angles(0, math.pi / 2, 0), false), deck)
		local seat = at * CFrame.new(3, b + 8.2, 5.4) * CFrame.Angles(0, math.pi, 0)
		local m = Kit.group("Bench", home)
		bench(m, within(m, seat, false), seat)
		local boat = at * CFrame.new(-5, b + 0.1, 15) * CFrame.Angles(0, 1.35, 0)
		local add = within(Kit.group("Rowboat", home), boat, false)
		add("Hull", 0, 0.3, 0, 3.4, 1, 7, rgb(60, 92, 78), q({ material = M.Wood }))
		add("Bow", 0, 0.3, -4.5, 3.4, 1, 2.4, rgb(60, 92, 78), q({ wedge = true, material = M.Wood }))
		add("Well", 0, 0.76, 0, 2.8, 0.12, 6.4, rgb(48, 38, 30), q({ material = M.WoodPlanks }))
		for _, z in { -1.8, 1.4 } do add("Thwart", 0, 0.92, z, 3, 0.12, 0.8, WOOD, q({ material = M.Wood })) end
	end
	-- Banners on the lamp posts along the last stretch.
	local flown = 0
	for _, lamp in place.lights:GetChildren() do
		local at = lamp:GetAttribute("Base")
		if at and flown < 14 and at.Z > 80 and at.X > -40 and room.route(at.X, at.Z) < 30 and room.route(at.X, at.Z) > 12 then
			flown += 1
			local best, ahead = math.huge, Vector3.zAxis
			for s = 1560, along[#along], 12 do local p, d = way(s); local m = (p.X - at.X) ^ 2 + (p.Z - at.Z) ^ 2; if m < best then best, ahead = m, d end end
			local frame = CFrame.lookAt(at.Position, at.Position + ahead)
			local add = within(home, frame, false)
			for _, y in { 9.6, 5.9 } do add("BannerArm", 1.1, y, 0, 2.2, 0.1, 0.1, IRON, q({ material = M.Metal })) end
			add("Banner", 1.2, 7.75, 0, 1.8, 3.6, 0.05, flown % 2 == 0 and NAVY or rgb(66, 106, 92), q({ material = M.Fabric }))
			add("BannerStripe", 1.2, 6.5, 0, 1.8, 0.5, 0.07, rgb(222, 210, 178), q({ material = M.Fabric }))
		end
	end

	---------------------------------------------------------------- the last stretch
	-- Planting down the middle of the divided road: grasses, low shrubs, stones and mums.
	for _, e in curbs.edges do
		local mid = (e.a.at + e.b.at) / 2
		if e.island and mid.Z > 440 and mid.X < 218 and room.route(mid.X, mid.Z) < 40 then
			-- Straight across to the far curb, to find the middle and how wide it is.
			local wide = 4
			while wide < 40 and cover(mid.X + e.out.X * (wide + 1), mid.Z + e.out.Z * (wide + 1)) ~= "b" do wide += 1 end
			local c = mid + e.out * wide / 2
			if wide > 5 and wide < 26 and e.out.Z > 0 then
				local ahead = (e.b.at - e.a.at).Unit
				local long = (e.b.at - e.a.at).Magnitude
				flat(home, lie(c.X, c.Z, ahead, 0.16), 0, -0.2, 0, math.max(2, wide - 4), 0.6, long + 0.6, shade(MULCH, rng(0.92, 1.08)), M.Ground, "Mulch")
				for k = -1, 1 do
					local p = c + ahead * k * long / 3 + e.out * rng(-0.16, 0.16) * wide
					if fits(p.X, p.Z, 0.9, { tall = 2 }) then
						local roll = rng()
						if roll < 0.34 then grass(p.X, p.Z, rng(2, 2.9)) elseif roll < 0.72 then shrub(p.X, p.Z, rng(1.7, 2.5)) elseif roll < 0.84 then boulder(p.X, p.Z, rng(1.4, 2.2))
						else local color = pick(MUMS); for j = -1, 1 do mum(p.X + ahead.X * j * 1.3, p.Z + ahead.Z * j * 1.3, color) end end
						block(p.X, p.Z, 0.9)
					end
				end
			end
		end
	end
	-- A stone wall holds back the hill on the right, with grasses along the top.
	for _, e in curbs.edges do
		local mid = (e.a.at + e.b.at) / 2
		if not e.island and mid.X > 6 and mid.X < 98 and mid.Z > 500 and mid.Z < 575 and e.out.Z > 0.3 and (e.b.at - e.a.at).Magnitude > 2 then
			local a, b = e.a.at + e.a.out * 7.6, e.b.at + e.b.out * 7.6
			local c = (a + b) / 2
			if free(c.X, c.Z, 1.2) and room.route(c.X, c.Z) > 11 then
				local high = math.max(ground(c.X, c.Z) + 1.5, ground(c.X + e.out.X * 4, c.Z + e.out.Z * 4) + 0.5)
				local foot = math.min(ground(a.X, a.Z), ground(b.X, b.Z)) - 0.8
				local frame = CFrame.lookAt(V(a.X, 0, a.Z):Lerp(V(b.X, 0, b.Z), 0.5), V(b.X, 0, b.Z))
				part(home, { name = "StoneWall", size = V(1.5, high - foot, (b - a).Magnitude + 0.3), at = frame * CFrame.new(0, (high + foot) / 2, 0), color = shade(rgb(150, 140, 124), rng(0.95, 1.05)), material = M.Cobblestone, shadow = false })
				part(home, { name = "WallCap", size = V(2, 0.36, (b - a).Magnitude + 0.4), at = frame * CFrame.new(0, high + 0.16, 0), color = STONE, material = M.Concrete, solid = false, shadow = false })
				for k = 0, 1 do
					local p = a:Lerp(b, 0.25 + k * 0.5) + e.out * 2.4
					if fits(p.X, p.Z, 0.9, { tall = 3 }) then if rng() < 0.5 then grass(p.X, p.Z, rng(2.2, 3)) else shrub(p.X, p.Z, rng(1.9, 2.8)) end; block(p.X, p.Z, 0.9) end
				end
			end
		end
	end
	-- A split-rail fence between the road in and the lake, with shrubs at some of its posts.
	do
		local last
		for _, e in curbs.edges do
			local mid = (e.a.at + e.b.at) / 2
			if not e.island and mid.X > 26 and mid.X < 226 and mid.Z > 440 and mid.Z < 545 and e.out.Z < 0 and room.route(mid.X, mid.Z) > 24 then
				local a, b = e.a.at + e.a.out * 8.4, e.b.at + e.b.out * 8.4
				if (b - a).Magnitude > 3 and free((a.X + b.X) / 2, (a.Z + b.Z) / 2, 1) then
					local pa, pb = V(a.X, ground(a.X, a.Z), a.Z), V(b.X, ground(b.X, b.Z), b.Z)
					for _, up in { 1.3, 2.7 } do strip(home, pa + V(0, up, 0), pb + V(0, up, 0), 0.26, 0.34, shade(WOOD, 0.92), { name = "SplitRail", material = M.Wood, over = 0.5, solid = false, shadow = false }) end
					part(home, { name = "SplitPost", size = V(0.6, 4.4, 0.6), at = CFrame.new(pa) * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0.4, 0), color = shade(WOOD, 0.8), material = M.Wood, solid = false, shadow = false })
					if rng() < 0.4 then shrub(a.X + e.a.out.X * 1.8, a.Z + e.a.out.Z * 1.8, rng(1.8, 2.6)) end
				end
			end
		end
	end
	beside("StreetName", 1974, -19, 0.7, names("Lakeside Way", "Willow Dock Ct"))
	beside("Pedestal", 2020, 21, 1.4, pedestal)
	beside("Slow", 2046, 19, 0.6, sign(2.4, 2.4, 6.4, "SLOW\nCHILDREN\nAT PLAY", 20, rgb(28, 28, 30), rgb(222, 180, 52)), { face = "back" })
	beside("Visitors", 2196, 18, 0.6, sign(1.8, 2.2, 6.4, "VISITOR\nPARKING", 18, rgb(28, 84, 56), WHITE))
	beside("Transformer", 2236, 27, 3.2, transformer)

	---------------------------------------------------------------- the front entrance
	local brass = rgb(255, 222, 168)
	local function pier(m, at, x, z, tall, glow)
		local add = within(m, at, false)
		add("Pier", x, tall / 2 - 0.6, z, 2.8, tall + 1.2, 2.8, BRICK, { solid = true, material = M.Brick })
		add("PierFoot", x, 0.3, z, 3.3, 1.4, 3.3, STONE, q({ material = M.Concrete }))
		add("PierCap", x, tall + 0.2, z, 3.5, 0.5, 3.5, STONE, q({ material = M.Concrete }))
		add("PierCap", x, tall + 0.6, z, 2.4, 0.4, 2.4, STONE, q({ material = M.Concrete }))
		if glow then
			add("PierLamp", x, tall + 1.6, z, 0.9, 1.5, 0.9, brass, q({ material = M.Neon }))
			for _, dx in { -0.5, 0.5 } do for _, dz in { -0.5, 0.5 } do add("PierLamp", x + dx, tall + 1.6, z + dz, 0.12, 1.7, 0.12, IRON, q({ material = M.Metal })) end end
			add("PierLamp", x, tall + 2.5, z, 1.4, 0.26, 1.4, IRON, q({ material = M.Metal }))
			Kit.light(add("PierLight", x, tall + 1.6, z, 0.3, 0.3, 0.3, brass, q({ clear = 1 })), rgb(255, 214, 150), 26, 1.1)
		end
	end
	-- A low brick wall between two piers on each side, then iron fence into the trees.
	for _, w in { { 282, 527.5, 1 }, { 282, 605, -1 } } do
		local x, z, face = w[1], w[2], w[3]
		local at = CFrame.new(x, math.max(ground(x - 10, z), ground(x + 10, z), ground(x, z)), z) * CFrame.Angles(0, face > 0 and math.pi or 0, 0)
		local m = Kit.group("Gateway", home)
		local add = within(m, at, false)
		pier(m, at, -11, 0, 7.4, true); pier(m, at, 11, 0, 7.4, false)
		add("GateWall", 0, 1.4, 0.3, 20, 5.2, 1.3, BRICK, { solid = true, material = M.Brick })
		add("GateCap", 0, 4.2, 0.3, 20, 0.4, 1.9, STONE, q({ material = M.Concrete }))
		add("GatePlaque", 0, 2.4, -0.42, 7.4, 1.7, 0.16, NAVY, q())
		Kit.sign(add("GateName", 0, 2.4, -0.52, 7, 1.4, 0.04, NAVY, q()), "Front", "Lakeside", rgb(236, 226, 198), 54, roblox.Enum.Font.Merriweather)
		-- Flowers and low shrubs at its foot.
		flat(m, at, 0, -0.1, -2.7, 19, 0.7, 4, MULCH, M.Ground, "Mulch")
		for k = -4, 4 do
			local a, c = at * V(k * 2.05, 0, -3.6), at * V(k * 2.05 + 0.8, 0, -1.9)
			mum(a.X, a.Z, MUMS[(k + 4) % 3 + 1])
			if k % 2 == 0 then shrub(c.X, c.Z, 1.9, rgb(58, 82, 48)) end
		end
		-- The iron fence, away from the road at either end.
		for _, s in { -1, 1 } do
			for k = 0, 2 do
				local a, c = at * V(s * (13 + k * 8), 0, 0.3 + k * 2.2), at * V(s * (21 + k * 8), 0, 2.5 + k * 2.2)
				if fits(c.X, c.Z, 0.6) and fits((a.X + c.X) / 2, (a.Z + c.Z) / 2, 0.6) then
					local pa, pc = V(a.X, ground(a.X, a.Z), a.Z), V(c.X, ground(c.X, c.Z), c.Z)
					for _, up in { 0.7, 4.2 } do strip(m, pa + V(0, up, 0), pc + V(0, up, 0), 0.2, 0.2, IRON, { name = "IronRail", material = M.Metal, solid = false, shadow = false }) end
					for j = 1, 6 do local p = pa:Lerp(pc, j / 7); part(m, { name = "Picket", size = V(0.13, 4.6, 0.13), at = CFrame.new(p) * CFrame.new(0, 2.4, 0), color = IRON, material = M.Metal, solid = false, shadow = false }) end
					part(m, { name = "FencePost", size = V(0.4, 5.6, 0.4), at = CFrame.new(pc) * CFrame.new(0, 2.4, 0), color = IRON, material = M.Metal, solid = false, shadow = false })
				end
			end
		end
	end
	-- The island with the sign: mulch, low flowers in front, shrubs behind the ends.
	do
		bed(288, 562, Vector3.zAxis, 11, 17, nil)
		for k = -4, 4 do mum(284.6 + math.abs(k) * 0.15, 562 + k * 1.7, MUMS[(k + 4) % 2 * 3 + 1]) end
		for _, z in { 554.6, 569.6 } do shrub(289.6, z, 1.7, rgb(58, 82, 48)) end
		for k = 0, 5 do grass(296 + k % 3 * 2.4, 558 + k // 3 * 6 + k % 2 * 1.6, 2.2) end
		for k = 0, 3 do boulder(300 + rng(-3, 3), 561 + k * 1.6 - 2, rng(1, 1.8)) end
		-- Small lamps in the ground, shining up at the name.
		for _, x in { 281.6, 294.6 } do
			local y = top(x, 562)
			flat(home, CFrame.new(x, y, 562), 0, 0.3, 0, 0.8, 0.5, 1.4, IRON, M.Metal, "Uplight")
			local glow = flat(home, CFrame.new(x, y, 562), 0, 0.58, 0, 0.6, 0.06, 1.1, brass, M.Neon, "Uplight")
			Kit.light(glow, rgb(255, 224, 172), 15, 0.9)
		end
		local keep = stand(305, 562, Vector3.xAxis)
		sign(2, 2.6, 5.4, "KEEP\nRIGHT", 24, rgb(28, 28, 30), WHITE)(home, within(home, keep, false), keep)
	end
	-- Three flags on the south lawn: the country's, and two plain ones.
	for k, x in { 252, 261, 270 } do
		local z = 616
		local at = CFrame.new(x, ground(x, z), z)
		local m = Kit.group("Flagpole", home)
		local tall = k == 2 and 31 or 27
		round(m, at, 0, 0.3, 0, 1.2, 2.6, STONE, { name = "PoleBase", material = M.Concrete })
		round(m, at, 0, tall / 2, 0, tall, 0.36, rgb(206, 208, 210), { name = "Flagpole", material = M.Metal })
		part(m, { name = "PoleBall", shape = "Ball", size = V(0.8, 0.8, 0.8), at = at * CFrame.new(0, tall + 0.3, 0), color = rgb(206, 176, 92), material = M.Metal, solid = false, shadow = false })
		local cloth = at * CFrame.new(0.2, tall - 2.6, 0) * CFrame.Angles(0, -0.35, -0.1)
		if k == 2 then
			for s = 0, 6 do flat(m, cloth, 3.9, 2.1 - s * 0.62, 0, 7.6, 0.62, 0.06, s % 2 == 0 and rgb(158, 32, 40) or rgb(230, 228, 222), M.Fabric, "Flag") end
			flat(m, cloth, 1.7, 1.17, 0, 3.2, 2.5, 0.09, rgb(38, 46, 92), M.Fabric, "Flag")
		else flat(m, cloth, 3, 0.4, 0, 5.8, 3.6, 0.06, k == 1 and NAVY or rgb(66, 106, 92), M.Fabric, "Flag"); flat(m, cloth, 3, 0.4, 0, 5.8, 0.6, 0.08, rgb(222, 210, 178), M.Fabric, "Flag") end
	end
	-- A board with arrows for visitors, and the way out.
	put("Directions", 236, 531, 300, 531, 2.6, sign(7, 4.4, 6.4, "LEASING OFFICE  >\nCLUBHOUSE & POOL  >\nVISITOR PARKING  <", 22, rgb(236, 226, 198), NAVY, { posts = STONE }))
	put("SpeedLimit", 262, 533, 300, 533, 0.6, sign(2, 2.6, 6.6, "SPEED\nLIMIT\n15", 25, rgb(24, 24, 28), WHITE))
	put("StreetName", 304, 604.5, 330, 604.5, 0.7, names("Lakeside Way", "Heron Pond Ln"))
	do
		local at = stand(300, 601.5, V(-1, 0, 0))
		if fits(300, 601.5, 0.7) then
			local m = Kit.looks(Kit.group("StopSign", home), "StopSign", at)
			post(m, at, 0, 4, 0.1, 8, 0.2, STEEL, q({ name = "SignPost", material = M.Metal }))
			for k = 0, 3 do part(m, { name = "Octagon", size = V(2.5, 1.036, 0.08), at = at * CFrame.new(0, 7.2, -0.04) * CFrame.Angles(0, 0, k * math.pi / 4), color = rgb(166, 26, 30), solid = false, shadow = false }) end
			Kit.sign(part(m, { name = "Face", size = V(2.4, 1, 0.02), at = at * CFrame.new(0, 7.2, -0.1), color = rgb(166, 26, 30), solid = false, shadow = false }), "Front", "STOP", rgb(240, 240, 240), 40)
		end
	end
	-- A band of brick across the road at the gateway, a crossing, and the line to stop at.
	for x = 268, 276, 4 do
		for z = 540, 594, 6 do
			if cover(x, z) == "b" and cover(x, z + 3) == "b" and cover(x, z - 3) == "b" then
				flat(home, lie(x, z, Vector3.xAxis, 0.05), 0, 0, 0, 6.1, 0.06, x == 272 and 5.2 or 1.4, x == 272 and rgb(142, 96, 80) or CONCRETE, x == 272 and M.Brick or M.Concrete, "BrickBand")
			end
		end
	end
	curbs.crossing(315, 538, 315, 602)
	curbs.bar(308.5, 585, Vector3.xAxis, 21, 1.4)
	curbs.bar(308.5, 545.4, -Vector3.xAxis, 0.4, 0.4)

	---------------------------------------------------------------- the main road outside
	for _, spot in { { 398, 470 }, { 398, 560 }, { 404, 380 } } do -- tall street lamps that lean out over it
		local x, z = spot[1], spot[2]
		if fits(x, z, 1) then
			local at = stand(x, z, V(-1, 0, 0))
			local m = Kit.group("StreetLamp", home)
			round(m, at, 0, 13, 0, 27, 0.6, STEEL, { name = "LampPole", material = M.Metal })
			flat(m, at, 0, 26.6, -3.4, 0.3, 0.3, 7, STEEL, M.Metal, "LampArm")
			flat(m, at, 0, 26.6, -7.4, 0.9, 0.5, 2.4, rgb(110, 114, 118), M.Metal, "LampHead")
			local glow = flat(m, at, 0, 26.3, -7.4, 0.7, 0.1, 1.8, rgb(255, 226, 180), M.Neon, "LampGlow")
			if z > 450 then Kit.light(glow, rgb(255, 222, 176), 50, 1.3) end
		end
	end

	-- A line of trees closes the view across it, and up the hill to the south.
	do
		local FALL = { rgb(66, 88, 50), rgb(76, 98, 54), rgb(58, 78, 46), rgb(122, 108, 60), rgb(134, 98, 58) }
		local function far(x, z)
			local size, y = rng(0.85, 1.3), ground(x, z)
			if not fits(x, z, 3) then return end
			local pine = rng() < 0.3
			local m = Kit.looks(Kit.group("Tree", home), pine and "FarPine" or pick({ "FarA", "FarB" }), CFrame.new(x, y, z) * CFrame.Angles(0, rng(0, 6), 0), V(size, size, size))
			local color = pine and rgb(44, 62, 46) or pick(FALL)
			if not pine then m:SetAttribute("Leaves", color) end
			round(m, CFrame.new(x, y, z), 0, 7 * size, 0, 16 * size, 1.4, rgb(80, 66, 56), { name = "Trunk", material = M.Wood })
			for k = 0, 1 do
				local s = (pine and 11 or 19) * size * (1 - k * 0.3)
				part(m, { name = "Leaves", shape = "Ball", size = V(s, s, s), at = CFrame.new(x, y + (20 + k * 10) * size, z), color = shade(color, 0.9 + k * 0.15), material = M.LeafyGrass, solid = false, shadow = false })
			end
			block(x, z, 5)
		end
		for z = -80, 640, 26 do far(502 + rng(-14, 18), z + rng(-6, 6)) end
		for x = 60, 470, 27 do far(x + rng(-8, 8), 634 + rng(-8, 8)) end
	end

	---------------------------------------------------------------- pool, fence and terrace
	do
		local y = place.terrace
		local function level(p) return V(p.X, math.max(y, ground(p.X, p.Z) + 0.1), p.Z) end
		local function run(corners)
			for c = 1, #corners - 1 do
				local a, b = V(corners[c][1], 0, corners[c][2]), V(corners[c + 1][1], 0, corners[c + 1][2])
				local pieces = math.ceil((b - a).Magnitude / 11.7)
				for k = 0, pieces do
					local p = level(a:Lerp(b, k / pieces))
					if k > 0 or c == 1 then part(home, { name = "PoolPost", size = V(0.34, 6, 0.34), at = CFrame.new(p) * CFrame.new(0, 2, 0), color = IRON, material = M.Metal, solid = false, shadow = false }) end
					if k > 0 then
						local o = level(a:Lerp(b, (k - 1) / pieces))
						local frame = CFrame.lookAt((o + p) / 2, p)
						for _, up in { 0.6, 4.4 } do flat(home, frame, 0, up, 0, 0.18, 0.18, (p - o).Magnitude, IRON, M.Metal, "PoolRail") end
						part(home, { name = "Pickets", size = V(0.08, 3.7, (p - o).Magnitude), at = frame * CFrame.new(0, 2.5, 0), color = IRON, solid = false, shadow = false, clear = 0.74 })
					end
				end
			end
		end
		-- Round both pools, with a gate on the lake side and one up by the clubhouse.
		run({ { -2, 43 }, { -2, 29 }, { 40, 29 }, { 40, 64 }, { 60, 69 } })
		run({ { 66, 70.5 }, { 73, 71 }, { 92, 89 }, { 50, 133 }, { 38, 124.6 }, { -2, 124.6 }, { -2, 111 } })
		run({ { -13.4, 52 }, { -13.4, 94 } })
		-- Folded umbrellas, small tables, the lifeguard's chair and ladders into the water.
		for k, p in { { 35, 34 }, { 36, 78 }, { 4, 34 }, { 25, 116 }, { 8, 116 } } do
			local at = CFrame.new(p[1], y, p[2])
			round(home, at, 0, 3.6, 0, 7.2, 0.18, WHITE, { name = "Umbrella", material = M.Metal })
			round(home, at, 0, 5.4, 0, 3.6, 0.8, k % 2 == 0 and NAVY or rgb(196, 186, 160), { name = "Umbrella", material = M.Fabric })
			round(home, at, 0, 2.1, 0, 0.16, 3, WHITE, { name = "PoolTable" })
			round(home, at, 0, 1, 0, 2, 0.4, WHITE, { name = "PoolTable" })
		end
		local at = CFrame.new(33.6, y, 60) * CFrame.Angles(0, math.pi / 2, 0)
		local add = within(Kit.group("Lifeguard", home), at, false)
		for _, x in { -1, 1 } do for _, z in { -1, 1 } do add("GuardLeg", x * 1.2, 2.6, z * 1.1, 0.24, 5.4, 0.24, WHITE, q({ turn = CFrame.Angles(z * -0.1, 0, x * 0.1) })) end end
		add("GuardSeat", 0, 5.2, 0, 2.2, 0.24, 2, WHITE, q()); add("GuardSeat", 0, 6.5, 0.95, 2.2, 2.4, 0.2, WHITE, q())
		for k = 1, 3 do add("GuardStep", 0, k * 1.2, -1.35 + k * 0.1, 2.3, 0.16, 0.3, WHITE, q()) end
		local rules = CFrame.new(level(V(75, 0, 72))) * CFrame.Angles(0, -math.pi * 0.75, 0)
		sign(2.8, 3, 4.6, "POOL RULES\nNo diving\nNo running\nNo lifeguard after 8", 14, NAVY, WHITE)(home, within(home, rules, false), rules)
	end

	---------------------------------------------------------------- the walk round the far side of the lake
	-- The crew come this way at the start, slowly, so it is seen from close up.
	do
		local path
		for _, l in world.paths do for _, p in l do if (p[1] + 296) ^ 2 + (p[3] - 2) ^ 2 < 100 then path = l end end end
		-- Finds the side of the path the lake is on and puts something there, or opposite.
		local function near(name, x, z, out, lake, r, build, o)
			local best, i = math.huge, 1
			for k, p in path do local d = (p[1] - x) ^ 2 + (p[3] - z) ^ 2; if d < best and k > 1 and k < #path then best, i = d, k end end
			local a, b = V(path[i - 1][1], 0, path[i - 1][3]), V(path[i + 1][1], 0, path[i + 1][3])
			local ahead = (b - a).Unit
			local side = ahead:Cross(Vector3.yAxis)
			local toward = V(-300, 0, -120) - V(path[i][1], 0, path[i][3])
			if (side:Dot(toward) > 0) ~= lake then side = -side end
			for _, slip in { 0, 4, -4, 8, -8, 12, -12 } do
				local p = V(path[i][1], 0, path[i][3]) + side * out + ahead * slip
				if fits(p.X, p.Z, r, o) then
					local face = (o and o.face == "away") and p + side or p - side
					return put(name, p.X, p.Z, face.X, face.Z, r, build, { sure = true })
				end
			end
			table.insert(missed, name .. string.format(" %d,%d", x, z))
			return nil
		end
		local seat = function(m, add, at) pad(m, at, 7.4, 4); bench(m, add, at) end
		near("Bench", -330, 106, 8.6, false, 2.6, seat)
		near("Bench", -330, -6, 9, false, 2.6, seat)
		near("Bench", -388, -30, 9, false, 2.6, seat)
		near("Bench", -300, 40, 9, true, 2.6, seat)
		near("Bin", -345, -8, 7, false, 1.1, bin)
		near("Bin", -324, 96, 7, false, 1.1, bin)
		near("Bin", -404, -150, 9, false, 1.1, bin)
		near("LifeRing", -352, -10, 8, true, 1.1, ring)
		near("Notice", -306, 20, 7, true, 0.6, sign(2.2, 2.4, 6.4, "NO\nSWIMMING", 22, rgb(150, 30, 28), WHITE))
		near("Notice", -326, 82, 7, false, 0.6, sign(2.2, 2.4, 6.2, "PLEASE\nLEASH AND\nCLEAN UP", 18, rgb(40, 84, 52), WHITE))
		near("Rack", -340, 116, 9, false, 2.4, rack)
		near("Pedestal", -322, 70, 8, false, 1.4, pedestal)
		near("Picnic", -420, -60, 17, false, 4, picnic)
		near("Picnic", -300, 60, 16, true, 4, picnic)
		near("ParkGrill", -304, 68, 14, true, 1.6, parkGrill)
		for k = 1, 4 do near("Goose", -290 + k * 3, 30 - k * 6, 12 + k * 2.4, true, 1, goose) end
		-- Low planting between the path and the water, and stones.
		for _, s in { { -404, -58 }, { -396, -42 }, { -386, -28 }, { -366, -14 }, { -346, -10 }, { -322, -8 }, { -306, -2 } } do
			near("Planting", s[1], s[2], 7.6, true, 1.8, function(_, _, at)
				for k = -1, 1 do
					local p = at * V(k * 2.2 + rng(-0.4, 0.4), 0, rng(-0.5, 0.8))
					if k == 0 then grass(p.X, p.Z, rng(1.5, 2)) elseif rng() < 0.6 then shrub(p.X, p.Z, rng(1.3, 1.9)) else boulder(p.X, p.Z, rng(1, 1.7)) end
				end
			end, { tall = 1.4 })
		end
		put("StreetName", -330, 118, -330, 200, 0.7, names("Otter Bank Way", "Lake Path"))
	end

	---------------------------------------------------------------- drains and humps
	do
		local list = {}
		for _, e in curbs.edges do
			local p = (e.a.at + e.b.at) / 2
			local d = math.min(room.route(p.X, p.Z), room.stroll(p.X, p.Z) + 6)
			if (e.b.at - e.a.at).Magnitude > 6 and d > 8 and d < 44 and #list < 14 then
				local clear = true
				for _, other in list do if (other - p).Magnitude < 105 then clear = false end end
				if clear then table.insert(list, p); curbs.drain(e) end
			end
		end
		for _, s in { 806, 1722, 1868, 2110 } do local at, ahead = way(s); curbs.hump(at.X, at.Z, ahead, 21) end
-- A ramp with a bumpy yellow plate wherever the way out goes over a curb.
		local ramps = {}
		for _, e in curbs.edges do
			local a, b = e.a.at, e.b.at
			if room.route((a.X + b.X) / 2, (a.Z + b.Z) / 2) < 12 then
				for i = 1, #route - 1 do
					local p, n = route[i], route[i + 1]
					local rx, rz, sx, sz = n.X - p.X, n.Z - p.Z, b.X - a.X, b.Z - a.Z
					local across = rx * sz - rz * sx
					if math.abs(across) > 1e-6 then
						local t, u = ((a.X - p.X) * sz - (a.Z - p.Z) * sx) / across, ((a.X - p.X) * rz - (a.Z - p.Z) * rx) / across
						-- Only where it is crossed, not where they run side by side.
						if t >= 0 and t < 1 and u >= 0 and u <= 1 and math.abs(e.out.X * rx + e.out.Z * rz) > 0.45 * math.sqrt(rx * rx + rz * rz) then
							local clear, q = true, V(a.X + sx * u, 0, a.Z + sz * u)
							for _, other in ramps do if (other - q).Magnitude < 12 then clear = false end end
							if clear then table.insert(ramps, q); curbs.ramp(q.X + e.out.X * 0.6, q.Z + e.out.Z * 0.6, -e.out) end
						end
					end
				end
			end
		end
		print(#ramps .. " ramps")
	end
	print(cut .. " ends of paths cut; " .. count .. " things along the streets, " .. parked .. " more cars, " .. roofs .. " carports" .. (#missed > 0 and "; no room for " .. table.concat(missed, ", ") or ""))
end
