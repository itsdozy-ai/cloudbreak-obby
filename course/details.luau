-- The small things that make a place look lived in: wear on the ground, fallen leaves,
-- mulch, rocks along the water, and what people leave outside. Only near the way out.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local Vector3, CFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance
local rgb, shade, M, part, post, within = Kit.rgb, Kit.shade, Kit.M, Kit.part, Kit.post, Kit.within
local function V(x, y, z) return Vector3.new(x, y, z) end

-- place: scenery, world, route (points), ground(x, z), cover(x, z), fromRoute(x, z)
return function(place)
	local rng = Kit.random(4242)
	local route, ground, cover, fromRoute, world = place.route, place.ground, place.cover, place.fromRoute, place.world
	local home = Kit.group("Details", place.scenery, "Folder")
	local function pick(list) return list[1 + math.floor(rng() * #list)] end
	local function flat(o) o.solid, o.shadow = false, false; return part(home, o) end
	local water = { e = true, f = true, g = true }

	-- How high the ground really is here: the top of whatever is laid on it, if anything.
	local laid = {}
	for _, p in place.floor:GetChildren() do
		if p.Name == "Path" or p.Name == "Walk" or p.Name == "Curb" or p.Name == "Slab" or p.Name == "Deck" then
			local at, size = p.CFrame, p.Size
			local r, u, l = at.RightVector, at.UpVector, at.LookVector
			table.insert(laid, { x = at.X, y = at.Y, z = at.Z, rx = r.X, rz = r.Z, ux = u.X, uy = u.Y, uz = u.Z, lx = l.X, lz = l.Z, w = size.X / 2, t = size.Y / 2, d = size.Z / 2, far = (size.X + size.Z) / 2 })
		end
	end
	local function surface(x, z)
		local best = ground(x, z)
		for _, p in laid do
			local dx, dz = x - p.x, z - p.z
			if math.abs(dx) < p.far and math.abs(dz) < p.far then
				local top = p.y + p.t / p.uy - (p.ux * dx + p.uz * dz) / p.uy
				local flat = math.sqrt(p.lx * p.lx + p.lz * p.lz)
				if math.abs(p.rx * dx + p.rz * dz) <= p.w and math.abs(p.lx * dx + p.lz * dz) / flat <= p.d * flat and top > best then best = top end
			end
		end
		return best
	end
	-- A spot on the surface people run on: how far along, to the side, and turned.
	local function on(i, side, along, up)
		local a, b = route[i], route[i + 1]
		local at = CFrame.lookAt(a, b) * CFrame.new(side, 0, -along)
		return CFrame.new(at.X, surface(at.X, at.Z) + up, at.Z) * at.Rotation
	end
	local kinds = {}
	for i, p in route do kinds[i] = cover(p.X, p.Z) end
	local function wide(i) return if kinds[i] == "b" then 9 elseif kinds[i] == "i" then 3.4 else 0 end
	local function smooth(i) return i > 14 and i < #route - 2 and (route[i + 1] - route[i]).Magnitude > 1 and wide(i) > 0 and kinds[i] == kinds[i + 1] end

	-- Leaves that have come down.
	local FALL = { rgb(138, 84, 40), rgb(166, 112, 48), rgb(118, 66, 36), rgb(150, 132, 62), rgb(98, 104, 52), rgb(92, 62, 42) }
	local function leaf(at)
		local s = rng(0.26, 0.46)
		flat({ name = "Litter", size = V(s, 0.03, s * rng(0.55, 0.8)), at = at * CFrame.Angles(rng(-0.22, 0.22), rng(0, 6.28), rng(-0.22, 0.22)), color = shade(pick(FALL), rng(0.8, 1.15)), material = M.Fabric })
	end
	for i = 15, #route - 3 do
		if smooth(i) then
			local w = wide(i)
			-- They gather at the edges.
			for _ = 1, 2 do
				if rng() < 0.62 then
					local side = (rng() < 0.75 and rng(0.72, 1.02) or rng(0, 0.7)) * w * (rng() < 0.5 and -1 or 1)
					leaf(on(i, side, rng(0, 4), if kinds[i] == "b" then 0.14 else 0.05))
				end
			end
		end
	end
	for _, t in world.trees do
		local away = fromRoute(t[1], t[2])
		if away < 48 and t[4] > 10 then
			for _ = 1, 13 do
				local a, r = rng(0, 6.28), math.sqrt(rng()) * t[5] * 0.75
				local x, z = t[1] + math.cos(a) * r, t[2] + math.sin(a) * r
				if not water[cover(x, z)] and fromRoute(x, z) > 4 then leaf(CFrame.new(x, surface(x, z) + 0.2, z)) end
			end
			-- A ring of mulch round the trunk, some with stones.
			local y = ground(t[1], t[2])
			if cover(t[1], t[2]) == "a" or cover(t[1], t[2]) == "h" then
				local across = math.clamp(t[5] * 0.42, 3.4, 7)
				post(home, CFrame.new(t[1], y, t[2]), 0, 0.12, 0, 0.5, across, shade(rgb(78, 54, 40), rng(0.85, 1.1)), { name = "Mulch", material = M.Ground, solid = false, shadow = false })
				if rng() < 0.45 then
					local n = math.floor(across * 2.6)
					for k = 1, n do
						local a = k / n * 6.283
						local s = rng(0.7, 1.05)
						flat({ name = "Edging", size = V(s * 1.15, s * 0.6, s * 0.8), at = CFrame.new(t[1] + math.cos(a) * across / 2, y + 0.24, t[2] + math.sin(a) * across / 2) * CFrame.Angles(rng(-0.12, 0.12), -a + math.pi / 2 + rng(-0.2, 0.2), rng(-0.12, 0.12)), color = shade(rgb(136, 130, 122), rng(0.8, 1.12)), material = M.Slate })
					end
				end
			end
		end
	end

	-- Cracks, tar, manholes, stains and puddles.
	local function crack(i, side, tar)
		local w = wide(i)
		local at = on(i, side, rng(0, 4), if kinds[i] == "b" then 0.05 else 0.002)
		local turn = rng(0, 6.28)
		for _ = 1, math.floor(rng(4, 7)) do
			local long = rng(0.7, 1.7)
			turn += rng(-0.65, 0.65)
			local go = at * CFrame.Angles(0, turn, 0)
			local tip = go * CFrame.new(0, 0, -long)
			if math.abs(on(i, 0, 0, 0):PointToObjectSpace(tip.Position).X) > w then break end
			flat({ name = tar and "Tar" or "Crack", size = V(tar and 0.18 or rng(0.05, 0.1), 0.02, long + 0.06), at = go * CFrame.new(0, 0, -long / 2), color = tar and rgb(44, 44, 47) or rgb(40, 40, 43), material = M.Asphalt })
			at = CFrame.new(tip.X, surface(tip.X, tip.Z) + (if kinds[i] == "b" then 0.05 else 0.002), tip.Z) * at.Rotation
		end
	end
	local last = { crack = 0, puddle = 0, manhole = 0, drain = 0 }
	for i = 15, #route - 3 do
		if smooth(i) then
			local w, road = wide(i), kinds[i] == "b"
			if i - last.crack >= 3 then
				last.crack = i
				crack(i, rng(-0.8, 0.8) * w, rng() < 0.4)
			end
			if i - last.puddle >= 17 and rng() < 0.4 then
				last.puddle = i
				local side = (rng() < 0.5 and -1 or 1) * w * rng(0.45, 0.75)
				local at = on(i, side, 0, if road then 0.09 else 0.02)
				for k = 1, 6 do
					local across = rng(0.6, 1.9) * (road and 1.6 or 0.9)
					local a, r = k * 1.05 + rng(-0.3, 0.3), rng(0.2, 0.8) * (road and 1.6 or 0.8)
					post(home, at, math.cos(a) * r * 0.8, -0.05, math.sin(a) * r * 1.6, 0.02 + k * 0.003, across, rgb(58, 62, 68), { name = "Puddle", material = M.Glass, clear = 0.5, solid = false, shadow = false }).Reflectance = 0.16
				end
			end
			if road and i - last.manhole >= 34 then
				last.manhole = i
				local at = on(i, rng(-4, 4), 0, 0.02)
				post(home, at, 0, 0, 0, 0.2, 2.3, rgb(52, 53, 56), { name = "Manhole", material = M.Metal, solid = false, shadow = false })
				post(home, at, 0, 0.02, 0, 0.2, 1.9, rgb(70, 71, 74), { name = "ManholeLid", material = M.DiamondPlate, solid = false, shadow = false })
			end
		end
	end

	-- White lines between parked cars, stops at the front, and oil underneath.
	for _, c in world.cars do
		local x, z = c[1], c[2]
		if fromRoute(x, z) < 90 then
			local at = CFrame.new(x, ground(x, z) + 0.08, z) * CFrame.Angles(0, math.rad(c[4] - 90), 0)
			for _, side in { -4.4, 4.4 } do
				local spot = at * CFrame.new(side, 0, 0)
				if cover(spot.X, spot.Z) == "b" then flat({ name = "Bay", size = V(0.34, 0.12, 17), at = spot, color = rgb(196, 196, 190) }) end
			end
			post(home, at, rng(-0.6, 0.6), 0, -3.5 + rng(-1, 1), 0.1, rng(1.4, 2.6), rgb(30, 30, 33), { name = "Oil", clear = 0.35, solid = false, shadow = false })
			flat({ name = "Stop", size = V(5.4, 0.5, 0.7), at = at * CFrame.new(0, 0.2, -8.3), color = rgb(168, 166, 158), material = M.Concrete })
		end
	end

	-- Rocks along the water and lily pads just off it.
	for _, l in world.lakes do
		local middle = V(0, 0, 0)
		for _, p in l.shore do middle += V(p[1], 0, p[2]) / #l.shore end
		for i, p in l.shore do
			local q = l.shore[i % #l.shore + 1]
			local a, b = V(p[1], l.level, p[2]), V(q[1], l.level, q[2])
			if (b - a).Magnitude > 0.5 and fromRoute((a.X + b.X) / 2, (a.Z + b.Z) / 2) < 75 then
				local steps = math.ceil((b - a).Magnitude / 3.2)
				local into = (b - a).Unit:Cross(Vector3.yAxis)
				local test = (a + b) / 2 + into * 5
				if not water[cover(test.X, test.Z)] then into = -into end
				for k = 1, steps do
					local at = a:Lerp(b, (k - rng()) / steps)
					if rng() < 0.7 then
						local s = rng(0.6, 2.1)
						local rock = flat({ name = "Rock", size = V(s * rng(1, 1.5), s * rng(0.6, 0.9), s), at = CFrame.new(at + into * rng(-0.6, 0.9) + V(0, rng(-0.15, 0.12), 0)) * CFrame.Angles(rng(-0.4, 0.4), rng(0, 6.28), rng(-0.4, 0.4)), color = shade(rgb(118, 114, 108), rng(0.7, 1.1)), material = M.Slate })
						local egg = Instance.new("SpecialMesh")
						egg.MeshType = roblox.Enum.MeshType.Sphere
						egg.Parent = rock
					end
					if rng() < 0.16 then
						for _ = 1, 4 do
							local spot = at + into * rng(3.4, 8) + V(rng(-1.8, 1.8), 0, rng(-1.8, 1.8))
							post(home, CFrame.new(spot.X, l.level + 0.05, spot.Z), 0, 0, 0, 0.05, rng(0.8, 1.7), shade(rgb(66, 98, 52), rng(0.8, 1.2)), { name = "Pad", solid = false, shadow = false, material = M.Grass })
						end
					end
				end
			end
		end
	end

	------------------------------------------------------------ things left outside
	local function free(x, z, room)
		local kind = cover(x, z)
		if water[kind] or kind == "b" or fromRoute(x, z) < room then return false end
		for _, b in world.buildings do
			local p = (CFrame.new(b[2], 0, b[3]) * CFrame.Angles(0, math.rad(b[4]), 0)):PointToObjectSpace(V(x, 0, z))
			if math.abs(p.X) < b[5] / 2 + 4 and math.abs(p.Z) < b[6] / 2 + 5 then return false end
		end
		for _, t in world.trees do if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < 36 then return false end end
		for _, c in world.cars do if (c[1] - x) ^ 2 + (c[2] - z) ^ 2 < 144 then return false end end
		for _, item in place.street:GetChildren() do
			local base = item:GetAttribute("Base")
			if base and (base.Position - V(x, base.Position.Y, z)).Magnitude < 7 then return false end
		end
		return (x - 278) ^ 2 + (z + 152) ^ 2 > 60 ^ 2 and (x - 261) ^ 2 + (z + 90) ^ 2 > 62 ^ 2
	end
	local put = 0
	-- Puts `what` beside the way at this share of it, facing the way.
	local function beside(share, side, out, name, what)
		local first = math.clamp(math.floor(share * #route), 16, #route - 3)
		for step = 0, 24 do
			local i = first + step
			if i > #route - 3 then return end
			local along = (route[i + 1] - route[i - 1]) * V(1, 0, 1)
			if along.Magnitude > 0.1 then
				for _, s in { side, -side } do
					local spot = route[i] + along.Unit:Cross(Vector3.yAxis) * s * out
					if free(spot.X, spot.Z, out - 1.5) then
						local feet = V(spot.X, ground(spot.X, spot.Z), spot.Z)
						local at = CFrame.lookAt(feet, V(route[i].X, feet.Y, route[i].Z))
						local m = Kit.group(name, home)
						m:SetAttribute("Base", at)
						what(m, within(m, at, false), at)
						put += 1
						return
					end
				end
			end
		end
	end
	local steel, black = rgb(150, 154, 158), rgb(26, 27, 30)
	local function wheel(m, at, x, y, z, across, thick)
		for k = 0, 11 do
			local a = k / 12 * 6.283
			part(m, { name = "Tire", size = V(thick, across * 0.27, thick), at = at * CFrame.new(x, y + math.sin(a) * across / 2, z + math.cos(a) * across / 2) * CFrame.Angles(-a, 0, 0), color = black, solid = false, shadow = false })
		end
		for k = 0, 3 do part(m, { name = "Spoke", size = V(0.03, across, 0.03), at = at * CFrame.new(x, y, z) * CFrame.Angles(k * math.pi / 4, 0, 0), color = steel, material = M.Metal, solid = false, shadow = false }) end
	end
	local function rod(m, at, a, b, thick, color)
		local along = b - a
		part(m, { name = "Rod", shape = "Cylinder", size = V(along.Magnitude, thick, thick), at = at * CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), color = color, material = M.Metal, solid = false, shadow = false })
	end
	-- A bicycle lying on its side in the grass, or leaning on its stand.
	local function bike(color, lying)
		return function(m, _, at)
			at = at * CFrame.Angles(0, 1.1, 0) * (lying and CFrame.new(0, 0.28, 0) * CFrame.Angles(0, 0, math.rad(83)) or CFrame.Angles(0, 0, math.rad(8)))
			wheel(m, at, 0, 1.05, -1.65, 1.9, 0.13)
			wheel(m, at, 0, 1.05, 1.65, 1.9, 0.13)
			local seat, neck, crank = V(0, 2.5, 0.75), V(0, 2.55, -1.15), V(0, 0.95, 0.35)
			for _, pair in { { seat, neck }, { seat, crank }, { neck, crank }, { crank, V(0, 1.05, 1.65) }, { V(0, 2.3, 0.7), V(0, 1.05, 1.65) }, { neck, V(0, 1.05, -1.65) }, { neck, V(0, 3, -1.05) } } do rod(m, at, pair[1], pair[2], 0.13, color) end
			rod(m, at, V(-0.75, 3.05, -0.9), V(0.75, 3.05, -0.9), 0.1, black)
			part(m, { name = "Saddle", size = V(0.38, 0.16, 0.8), at = at * CFrame.new(0, 2.72, 0.85), color = black, solid = false, shadow = false })
			rod(m, at, V(-0.45, 0.6, 0.35), V(0.45, 1.3, 0.35), 0.09, steel)
		end
	end
	beside(0.13, 1, 11, "Bike", bike(rgb(176, 40, 44), true))
	beside(0.41, 1, 17, "Bike", bike(rgb(40, 92, 168), false))
	beside(0.3, -1, 12, "Bike", bike(rgb(66, 146, 92), false))
	-- Kettle grills.
	for _, spot in { { 0.09, -1, 15 }, { 0.24, 1, 14 }, { 0.36, 1, 19 } } do
		beside(spot[1], spot[2], spot[3], "Grill", function(m, add, at)
			for k = 0, 2 do local a = k * 2.094; rod(m, at, V(math.cos(a) * 0.45, 1.5, math.sin(a) * 0.45), V(math.cos(a) * 0.95, 0, math.sin(a) * 0.95), 0.11, steel) end
			local bowl = add("Bowl", 0, 2, 0, 1.9, 1.5, 1.9, rgb(24, 25, 28), { shape = "Ball", material = M.Metal })
			bowl.Size = V(1.9, 1.9, 1.9)
			post(m, at, 0, 2.06, 0, 0.1, 2, steel, { name = "Rim", material = M.Metal, solid = false, shadow = false })
			add("Handle", 0, 3, 0, 0.6, 0.12, 0.14, rgb(110, 78, 50), { material = M.Wood })
			add("Shelf", 1.5, 2, 0, 1.2, 0.1, 1.1, rgb(120, 92, 66), { material = M.Wood })
			add("Bag", -1.7, 0.7, 0.4, 0.9, 1.4, 0.6, rgb(196, 188, 170), { material = M.Fabric, turn = CFrame.Angles(0.06, 0.4, 0.05) })
		end)
	end
	-- Green transformer boxes on concrete pads.
	for _, share in { 0.2, 0.44, 0.66, 0.86 } do
		beside(share, 1, 20, "Transformer", function(_, add)
			add("Pad", 0, 0.2, 0, 5.4, 0.6, 5, rgb(160, 158, 150), { material = M.Concrete })
			add("Box", 0, 2.1, 0, 4.4, 3.4, 3.8, rgb(56, 84, 62), { material = M.Metal, solid = true })
			add("Hood", 0, 3.9, 0, 4.7, 0.24, 4.1, rgb(50, 76, 56), { material = M.Metal })
			add("Split", 0, 2, -1.93, 0.05, 3, 0.04, rgb(28, 42, 32))
			add("Lock", 0.4, 2.1, -1.98, 0.24, 0.4, 0.14, steel, { material = M.Metal })
			add("Warning", -1.1, 2.8, -1.93, 0.9, 0.62, 0.03, rgb(238, 196, 52))
			add("WarningBar", -1.1, 2.98, -1.95, 0.9, 0.2, 0.03, rgb(30, 30, 32))
		end)
	end
	-- Dog stations: a green post with bags and a small bin.
	for _, share in { 0.075, 0.19, 0.33, 0.5 } do
		beside(share, -1, 9, "DogStation", function(m, add, at)
			post(m, at, 0, 2.6, 0, 5.4, 0.24, rgb(40, 62, 46), { name = "Pole", material = M.Metal, solid = false, shadow = false })
			add("Bags", 0, 4.1, -0.16, 0.9, 1.2, 0.36, rgb(44, 92, 58), { material = M.Metal })
			add("Slot", 0, 3.75, -0.35, 0.5, 0.12, 0.03, black)
			add("Plate", 0, 5.1, -0.14, 1.2, 0.8, 0.05, rgb(232, 232, 226))
			Kit.sign(add("Words", 0, 5.1, -0.18, 1.2, 0.8, 0.02, rgb(232, 232, 226)), "Front", "Clean up\nafter your dog", rgb(40, 84, 52), 8)
			post(m, at, 0, 1.5, -0.45, 1.6, 0.95, rgb(44, 70, 50), { name = "Bin", material = M.Metal, solid = false })
		end)
	end
	-- Notices.
	for _, sign in { { 0.045, -1, 8.5, "NO SWIMMING", "Lake is not guarded" }, { 0.17, -1, 8.5, "RESIDENTS\nFISHING ONLY", "Catch and release" }, { 0.52, 1, 17, "SPEED\nLIMIT 15", "Children at play" }, { 0.78, -1, 19, "SPEED\nLIMIT 15", "Children at play" } } do
		beside(sign[1], sign[2], sign[3], "Notice", function(m, add, at)
			post(m, at, 0, 3, 0, 6.4, 0.2, steel, { name = "Pole", material = M.Metal, solid = false })
			local face = add("Board", 0, 5.3, -0.13, 2.1, 2.5, 0.06, rgb(236, 236, 230))
			Kit.sign(face, "Front", sign[4] .. "\n \n ", rgb(24, 24, 28), 17)
			Kit.sign(add("Small", 0, 4.45, -0.17, 1.9, 0.5, 0.02, rgb(236, 236, 230)), "Front", sign[5], rgb(70, 70, 76), 9)
			add("Back", 0, 5.3, -0.08, 2.14, 2.54, 0.03, steel, { material = M.Metal })
		end)
	end
	-- What kids leave behind.
	beside(0.27, -1, 10, "Toys", function(_, add, at)
		add("Ball", 0, 0.42, 0, 0.84, 0.84, 0.84, rgb(236, 236, 234), { shape = "Ball" })
		for k = 1, 9 do local a, b = k * 2.4, math.acos(1 - 2 * (k - 0.5) / 9); part(add("Patch", 0, 0.42, 0, 0.2, 0.2, 0.02, black).Parent, { name = "Patch", size = V(0.24, 0.24, 0.03), at = at * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, a, 0) * CFrame.Angles(b, 0, 0) * CFrame.new(0, 0, -0.415), color = black, solid = false, shadow = false }) end
		local board = CFrame.new(3.4, 0.36, 1) * CFrame.Angles(0, 0.7, 0)
		local function on_(name, x, y, z, a, b, c, color, o) o = o or {}; o.name, o.size, o.at, o.color, o.solid, o.shadow = name, V(a, b, c), at * board * CFrame.new(x, y, z) * (o.turn or CFrame.new()), color, false, false; part(home, o) end
		on_("Deck", 0, 0, 0, 0.8, 0.07, 2.1, rgb(58, 42, 92))
		on_("Nose", 0, 0.09, -1.2, 0.8, 0.07, 0.44, rgb(58, 42, 92), { turn = CFrame.Angles(0.4, 0, 0) })
		on_("Tail", 0, 0.09, 1.2, 0.8, 0.07, 0.44, rgb(58, 42, 92), { turn = CFrame.Angles(-0.4, 0, 0) })
		for _, x in { -0.3, 0.3 } do for _, z in { -0.75, 0.75 } do on_("Roller", x, -0.2, z, 0.16, 0.24, 0.24, rgb(232, 226, 200), { shape = "Cylinder" }) end end
	end)
	-- Chairs somebody set out facing the lake.
	for _, spot in { { 0.06, -1, 14, rgb(150, 44, 46) }, { 0.11, -1, 11, rgb(44, 84, 130) }, { 0.21, -1, 12, rgb(214, 210, 200) } } do
		beside(spot[1], spot[2], spot[3], "Chairs", function(_, add)
			for _, x in { -1.7, 1.7 } do
				for k = -2, 2 do
					add("BackSlat", x + k * 0.42, 2.5, 0.95, 0.38, 2.5 - math.abs(k) * 0.22, 0.09, spot[4], { material = M.Wood, turn = CFrame.Angles(0.36, 0, 0) })
					add("SeatSlat", x, 1.25 + k * 0.07, k * -0.32, 2, 0.08, 0.3, spot[4], { material = M.Wood, turn = CFrame.Angles(0.2, 0, 0) })
				end
				for _, s in { -1.1, 1.1 } do
					add("ArmRest", x + s, 1.95, 0, 0.42, 0.08, 2.1, spot[4], { material = M.Wood })
					add("FrontLeg", x + s, 0.95, -0.8, 0.12, 1.9, 0.34, spot[4], { material = M.Wood })
					add("BackLeg", x + s * 0.92, 0.85, 0.7, 0.12, 0.4, 2.4, spot[4], { material = M.Wood, turn = CFrame.Angles(0.42, 0, 0) })
				end
			end
		end)
	end
	-- Mailboxes for a whole building, in one grey case.
	for _, share in { 0.385, 0.6, 0.82 } do
		beside(share, 1, 16.5, "Mailboxes", function(_, add)
			add("Foot", 0, 0.9, 0, 0.9, 1.9, 0.9, rgb(120, 124, 128), { material = M.Metal })
			add("Case", 0, 3.3, 0, 3.6, 3.2, 1.6, rgb(142, 146, 150), { material = M.Metal, solid = true })
			add("Hat", 0, 4.96, 0, 3.8, 0.14, 1.8, rgb(120, 124, 128), { material = M.Metal })
			for row = 0, 4 do for col = 0, 2 do
				add("Slot", (col - 1) * 1.14, 2 + row * 0.62, -0.82, 1.06, 0.55, 0.05, rgb(156, 160, 164), { material = M.Metal })
				add("Key", (col - 1) * 1.14 + 0.38, 2 + row * 0.62, -0.86, 0.09, 0.09, 0.03, black)
			end end
		end)
	end
	print(put .. " things left outside")
end
