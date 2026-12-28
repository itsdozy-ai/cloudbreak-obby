-- Buildings, trees and lamps, sized and placed from the survey of the real place.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local rgb, M = Kit.rgb, Kit.M

local ROOF, TRIM = rgb(108, 101, 97), rgb(238, 238, 234)
local GLASS, LIT = rgb(30, 36, 48), { rgb(222, 168, 98), rgb(226, 186, 126), rgb(168, 184, 214) }
local SIDING = { rgb(122, 138, 152), rgb(196, 189, 176), rgb(142, 153, 162), rgb(180, 174, 164) }

return function(rng)
	local Homes = {}

	-- A sash window. Some are lit, with the blinds part of the way down.
	local function window(add, x, y, z, wide, tall, face, detailed)
		local lit = rng() < 0.3
		local q = { solid = false, shadow = false }
		if detailed then
			add("Frame", x, y, z, wide + 0.6, tall + 0.6, 0.3, TRIM, table.clone(q))
			add("Sill", x, y - tall / 2 - 0.36, z + face * 0.24, wide + 1, 0.24, 0.5, TRIM, table.clone(q))
		end
		add("Window", x, y, z + face * 0.12, wide, tall, 0.2, lit and LIT[1 + math.floor(rng() * 3)] or GLASS,
			{ solid = false, shadow = false, material = lit and M.Neon or M.Glass })
		if detailed then
			local down = lit and rng(0.25, 0.7) or (rng() < 0.5 and rng(0.3, 1) or 0)
			if down > 0 then add("Blind", x, y + tall * (1 - down) / 2, z + face * 0.2, wide, tall * down, 0.06, lit and rgb(214, 190, 150) or rgb(150, 152, 156), { solid = false, shadow = false, material = M.Fabric }) end
			add("Bar", x, y, z + face * 0.28, wide, 0.18, 0.1, TRIM, table.clone(q))
			for _, side in { -1, 1 } do
				add("Shutter", x + side * (wide / 2 + 0.75), y, z + face * 0.12, 0.8, tall + 0.4, 0.16, rgb(52, 60, 72), { solid = false, shadow = false, material = M.WoodPlanks })
			end
		end
	end

	-- A clump of evergreen shrubs against a wall.
	local function shrubs(add, x, z, count, spread)
		for i = 1, count do
			local s = rng(1.8, 2.8)
			local px, pz = x + (i - (count + 1) / 2) * spread + rng(-0.3, 0.3), z + rng(-0.3, 0.3)
			local ball = add("Shrub", px, s * 0.32, pz, s * 1.15, s, s, Kit.shade(rgb(62, 82, 46), rng(0.8, 1.2)), { shape = "Ball", solid = false, shadow = false, material = M.LeafyGrass })
			local home = Kit.group("Shrubs", ball.Parent)
			ball.Parent = home
			local foot = ball.CFrame.Position - Vector3.new(0, s * 0.32, 0)
			Kit.looks(home, "Shrub", CFrame.new(foot) * CFrame.Angles(0, rng(0, 6.28), 0), Vector3.new(s * 1.12 / 3, s / 3, s * 1.12 / 3))
			home:SetAttribute("Leaves", ball.Color)
		end
	end

	-- An apartment block: a long ridge, four gables on each side, white chimneys,
	-- a stairwell in the middle and balconies.
	function Homes.block(parent, b, detailed)
		local m = Kit.group("Home", parent)
		local base, eave, ridge = b.base, b.eave, b.ridge
		local long, deep, tall = b.long, b.deep, eave - base
		local frame = CFrame.new(b.x, base, b.z) * CFrame.Angles(0, math.rad(b.turn), 0)
		local add = Kit.within(m, frame, true)
		local siding = SIDING[1 + math.floor(rng() * #SIDING)]
		local core = deep * 0.66
		add("Wall", 0, tall / 2 - 1, 0, long - 1, tall + 2, core, siding, { material = M.WoodPlanks })
		add("Footing", 0, 0.4, 0, long - 0.4, 2.4, core + 0.5, rgb(150, 112, 96), { material = M.Brick })
		local wings = { { long * 0.4, long * 0.2, deep }, { long * 0.165, long * 0.16, deep * 0.86 } }
		for _, w in wings do
			for _, side in { -1, 1 } do
				add("Wall", side * w[1], tall / 2 - 1, 0, w[2], tall + 2, w[3], siding, { material = M.WoodPlanks })
				add("Footing", side * w[1], 0.4, 0, w[2] + 0.5, 2.4, w[3] + 0.5, rgb(150, 112, 96), { material = M.Brick })
				local top = frame * CFrame.new(side * w[1], tall, 0) * CFrame.Angles(0, math.pi / 2, 0)
				local rise = math.max(3, (ridge - eave) * 0.86)
				Kit.gable(m, top, w[3] + 2.4, w[2] + 2, rise, ROOF, M.RoofShingles, { solid = false })
				Kit.gable(m, top * CFrame.new(0, 0.05, 0), w[3] + 2.7, w[2] - 0.6, rise * 0.8, siding, M.WoodPlanks, { solid = false, shadow = false, name = "Gable" })
				for _, face in { -1, 1 } do
					add("Fascia", side * w[1], tall - 0.1, face * (w[3] / 2 + 1.3), w[2] + 1.6, 0.6, 0.3, TRIM, { solid = false, shadow = false })
					if detailed then
						add("Vent", side * w[1], tall + rise * 0.36, face * (w[3] / 2 + 1.42), 1.6, 1.8, 0.2, TRIM, { solid = false, shadow = false })
						for _, corner in { -1, 1 } do
							add("Corner", side * w[1] + corner * w[2] / 2, tall / 2, face * w[3] / 2, 0.7, tall, 0.7, TRIM, { solid = false, shadow = false })
						end
					end
				end
			end
		end
		Kit.gable(m, frame * CFrame.new(0, tall, 0), long + 1, core + 2.4, ridge - eave, ROOF, M.RoofShingles, { solid = false })
		for i = 1, 6 do
			local x = (i - 3.5) * long * 0.155
			add("Chimney", x, ridge - base - 0.4, (i % 2 * 2 - 1) * deep * 0.16, 2, 4.4, 2, TRIM, { solid = false, material = M.Concrete })
		end
		if detailed then
			for _, face in { -1, 1 } do
				-- Gutters, downspouts, air conditioners and planting at the foot of the walls.
				add("Gutter", 0, tall + 0.05, face * (core / 2 + 1.35), long * 0.98, 0.5, 0.5, TRIM, { solid = false, shadow = false, material = M.Metal })
				for _, side in { -1, 1 } do
					add("Downspout", side * long * 0.294, tall / 2, face * (core / 2 + 0.3), 0.36, tall, 0.3, TRIM, { solid = false, shadow = false, material = M.Metal })
					add("Conditioner", side * long * 0.275, 1.9, face * (core / 2 + 2.6), 2.6, 2.8, 2.6, rgb(150, 152, 150), { solid = false, material = M.Metal })
					add("ConditionerTop", side * long * 0.275, 3.36, face * (core / 2 + 2.6), 2.2, 0.12, 2.2, rgb(48, 50, 52), { solid = false, shadow = false, material = M.DiamondPlate })
					shrubs(add, side * long * 0.4, face * (deep / 2 + 1.7), 6, long * 0.03)
				end
			end
		end
		local floors = math.clamp(math.floor(tall / 8.6 + 0.4), 2, 4)
		local step = tall / floors
		for _, face in { -1, 1 } do
			for floor = 1, floors do
				local y = (floor - 0.46) * step + 0.4
				for _, side in { -1, 1 } do
					for _, off in { -1, 1 } do window(add, side * long * 0.4 + off * long * 0.048, y, face * deep / 2, 3.2, 4.4, face, detailed) end
					window(add, side * long * 0.275, y, face * core / 2, 3, 4.4, face, detailed)
					local front = face * deep * 0.43
					window(add, side * long * 0.165, y - 0.4, front, 6, 5.6, face, false)
					if detailed then
						add("Balcony", side * long * 0.165, y - 3.6, front + face * 2, 10, 0.4, 4, TRIM, { solid = false })
						add("Rail", side * long * 0.165, y - 0.9, front + face * 3.9, 10, 0.25, 0.25, TRIM, { solid = false, shadow = false })
						add("Rail", side * long * 0.165, y - 2.1, front + face * 3.9, 10, 1.9, 0.08, TRIM, { solid = false, shadow = false, clear = 0.45 })
						for _, end_ in { -1, 1 } do
							add("Post", side * long * 0.165 + end_ * 4.8, y - 2, front + face * 3.8, 0.4, 7, 0.4, TRIM, { solid = false, shadow = false })
						end
					end
				end
				-- The open stairwell, with a light on every landing.
				add("Stairwell", 0, y - 0.2, face * core / 2, 7, step - 1.4, 0.3, rgb(52, 50, 56), { solid = false, shadow = false })
				local bulb = add("Bulb", 0, y + 2.4, face * (core / 2 + 0.3), 1, 0.5, 0.3, rgb(255, 224, 160), { solid = false, shadow = false, material = M.Neon })
				if detailed and floor == 1 then Kit.light(bulb, rgb(255, 210, 150), 26, 1) end
				if detailed then
					-- A front door on each side of the stairs.
					for _, side in { -1, 1 } do
						add("DoorFrame", side * 1.9, y - 0.3, face * (core / 2 + 0.18), 2.9, 6, 0.1, TRIM, { solid = false, shadow = false })
						add("Door", side * 1.9, y - 0.4, face * (core / 2 + 0.24), 2.4, 5.6, 0.12, rgb(92, 40, 38), { solid = false, shadow = false, material = M.Wood })
						add("Knob", side * 1.1, y - 0.6, face * (core / 2 + 0.36), 0.18, 0.18, 0.18, rgb(196, 168, 96), { shape = "Ball", solid = false, shadow = false, material = M.Metal })
					end
					add("Landing", 0, y - 3.4, face * (core / 2 + 1), 7.4, 0.4, 2, TRIM, { solid = false, shadow = false })
					add("Rail", 0, y - 1.6, face * (core / 2 + 1.9), 7.4, 0.25, 0.2, TRIM, { solid = false, shadow = false })
				end
			end
		end
		return m
	end

	-- A row of garages or a covered shelter: low, grey-roofed.
	function Homes.shed(parent, b)
		local m = Kit.group("Garage", parent)
		local tall = math.clamp(b.eave - b.base, 7, 10)
		local frame = CFrame.new(b.x, b.base, b.z) * CFrame.Angles(0, math.rad(b.turn), 0)
		local add = Kit.within(m, frame, true)
		add("Wall", 0, tall / 2 - 1, 0, b.long, tall + 2, b.deep, SIDING[2], { material = M.WoodPlanks })
		Kit.gable(m, frame * CFrame.new(0, tall, 0), b.long + 2, b.deep + 2, 5, ROOF, M.RoofShingles, { solid = false })
		local doors = math.max(1, math.floor(b.long / 11))
		for i = 1, doors do
			for _, face in { -1, 1 } do
				local x = (i - (doors + 1) / 2) * b.long / doors
				add("Door", x, 3.4, face * b.deep / 2, b.long / doors - 2.4, 6.6, 0.3, TRIM, { solid = false, shadow = false })
				for j = 1, 3 do add("Groove", x, 1.2 + j * 1.5, face * (b.deep / 2 + 0.17), b.long / doors - 2.6, 0.08, 0.05, rgb(190, 190, 188), { solid = false, shadow = false }) end
			end
		end
	end

	-- Plain houses at the edge of the map.
	function Homes.plain(parent, b)
		local m = Kit.group("Home", parent)
		local tall = b.eave - b.base
		local frame = CFrame.new(b.x, b.base, b.z) * CFrame.Angles(0, math.rad(b.turn), 0)
		local add = Kit.within(m, frame, true)
		add("Wall", 0, tall / 2 - 1, 0, b.long, tall + 2, b.deep, SIDING[2], { material = M.Brick })
		Kit.gable(m, frame * CFrame.new(0, tall, 0), b.long + 2, b.deep + 2, math.max(4, b.ridge - b.eave), ROOF, M.RoofShingles, { solid = false })
		for i = 1, math.floor(b.long / 14) do
			for floor = 0, math.floor(tall / 10) - 1 do
				for _, face in { -1, 1 } do window(add, -b.long / 2 + (i - 0.5) * 14, 5 + floor * 9.4, face * b.deep / 2, 3.6, 4.6, face, false) end
			end
		end
	end

	-- The clubhouse: hipped roof, dormers and big lit windows onto the pool.
	function Homes.club(parent, b)
		local m = Kit.group("Clubhouse", parent)
		local tall = b.eave - b.base
		local frame = CFrame.new(b.x, b.base, b.z) * CFrame.Angles(0, math.rad(b.turn), 0)
		local add = Kit.within(m, frame, true)
		add("Wall", 0, tall / 2 - 1, 0, b.long - 2, tall + 2, b.deep - 2, rgb(214, 208, 196), { material = M.WoodPlanks })
		add("Stone", 0, 1, 0, b.long - 1.4, 4, b.deep - 1.4, rgb(140, 128, 116), { material = M.Cobblestone })
		Kit.gable(m, frame * CFrame.new(0, tall, 0), b.long + 3, b.deep + 3, b.ridge - b.eave + 3, ROOF, M.RoofShingles, { solid = false })
		for _, face in { -1, 1 } do
			for i = -2, 2 do
				add("Frame", i * b.long * 0.18, tall * 0.5, face * (b.deep / 2 - 0.9), 9, tall * 0.62, 0.3, TRIM, { solid = false, shadow = false })
				local glow = add("Window", i * b.long * 0.18, tall * 0.5, face * (b.deep / 2 - 0.7), 8, tall * 0.55, 0.2, LIT[1], { solid = false, shadow = false, material = M.Neon })
				if i == 0 then Kit.light(glow, LIT[1], 44, 1.2) end
			end
			for i = -1, 1 do
				local spot = frame * CFrame.new(i * b.long * 0.24, tall + 2, face * b.deep * 0.28)
				Kit.part(m, { name = "Dormer", size = Vector3.new(5, 4.4, 5), at = spot, color = TRIM, solid = false })
				Kit.gable(m, spot * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, math.pi / 2, 0), 6.4, 6.4, 2.6, ROOF, M.RoofShingles, { solid = false })
			end
		end
	end

	local LEAVES = { rgb(66, 88, 50), rgb(76, 98, 54), rgb(58, 78, 46), rgb(122, 108, 60), rgb(134, 98, 58), rgb(86, 98, 56) }
	-- `near` trees, the ones along the way, have branches and a full crown.
	function Homes.tree(parent, t, near)
		local m = Kit.group("Tree", parent)
		local x, z, y, tall, wide = t[1], t[2], t[3], t[4], t[5]
		local color = LEAVES[1 + math.floor(rng() ^ 1.5 * #LEAVES)]
		local frame = CFrame.new(x, y, z) * CFrame.Angles(0, rng(0, 6), 0)
		if tall > 30 and rng() < 0.2 then -- an evergreen
			Kit.looks(m, near and "Pine" or "FarPine", frame, Vector3.new(math.clamp(wide / 13, 0.7, 1.6), tall / 40, math.clamp(wide / 13, 0.7, 1.6)))
			Kit.post(m, frame, 0, tall * 0.2 - 1, 0, tall * 0.4 + 2, 1.3, rgb(74, 60, 50), { name = "Trunk", material = M.Wood, solid = near })
			local layers = near and 9 or 4
			for i = 1, layers do
				local up = (i - 0.5) / layers
				Kit.post(m, frame * CFrame.Angles(rng(-0.05, 0.05), 0, rng(-0.05, 0.05)), 0, tall * (0.14 + up * 0.86), 0, tall * 0.62 / layers, math.max(0.8, wide * 1.35 * (1.04 - up) * rng(0.9, 1.1)), Kit.shade(rgb(44, 62, 46), 0.8 + up * 0.35), { name = "Leaves", material = M.LeafyGrass, solid = false, shadow = i % 3 == 1 })
			end
			return
		end
		local looks = near and ({ "OakA", "OakB", "OakC" })[1 + math.floor(rng() * 3)] or ({ "FarA", "FarB" })[1 + math.floor(rng() * 2)]
		local crown = math.min(tall * 0.62, wide * 2)
		Kit.looks(m, looks, frame, Vector3.new(math.clamp(math.max(wide, crown) / 24, 0.4, 1.7), tall / 35, math.clamp(math.max(wide, crown) / 24, 0.4, 1.7)))
		m:SetAttribute("Leaves", color)
		local thick = math.clamp(tall * 0.033, 0.8, 2.3)
		local bark = Kit.shade(rgb(88, 74, 62), rng(0.85, 1.1))
		Kit.post(m, frame, 0, tall * 0.2 - 1, 0, tall * 0.4 + 2, thick, bark, { name = "Trunk", material = M.Wood, solid = near })
		Kit.post(m, frame * CFrame.new(0, tall * 0.4, 0) * CFrame.Angles(rng(-0.08, 0.08), 0, rng(-0.08, 0.08)), 0, tall * 0.15, 0, tall * 0.34, thick * 0.68, bark, { name = "Trunk", material = M.Wood, solid = false })
		local low, high = tall - crown, tall
		local clumps = near and 11 or 4
		for i = 1, clumps do
			-- Clumps of leaves spaced round an egg-shaped crown.
			local up = 1 - 2 * (i - 0.5) / clumps
			local round = math.sqrt(1 - up * up)
			local a = i * 2.39996 + rng(0, 0.6)
			local s = crown * (near and rng(0.36, 0.5) or rng(0.56, 0.68))
			local spot = Vector3.new(math.cos(a) * round * crown * 0.36, (low + high) / 2 + up * crown * 0.36, math.sin(a) * round * crown * 0.36)
			Kit.part(m, { name = "Leaves", shape = "Ball", size = Vector3.new(s, s, s), at = frame * CFrame.new(spot) * CFrame.Angles(rng(0, 3), rng(0, 3), 0), color = Kit.shade(color, 0.86 + up * 0.14 + rng(-0.07, 0.07)), material = M.LeafyGrass, solid = false, shadow = i % 2 == 1 })
			if near and i % 3 == 1 then
				local from = Vector3.new(0, low + crown * (0.1 + (up + 1) * 0.12), 0)
				local along = spot - from
				Kit.part(m, { name = "Branch", shape = "Cylinder", size = Vector3.new(along.Magnitude, thick * 0.34, thick * 0.34), at = frame * CFrame.lookAt(from + along / 2, spot) * CFrame.Angles(0, math.rad(90), 0), color = bark, material = M.Wood, solid = false, shadow = false })
			end
		end
		if near then
			local s = crown * 0.62
			Kit.part(m, { name = "Leaves", shape = "Ball", size = Vector3.new(s, s, s), at = frame * CFrame.new(0, (low + high) / 2, 0), color = Kit.shade(color, 0.7), material = M.LeafyGrass, solid = false, shadow = false })
		end
	end

	function Homes.lamp(parent, x, y, z)
		local m = Kit.group("Lamp", parent)
		local frame = CFrame.new(x, y, z)
		local dark = rgb(28, 30, 32)
		Kit.looks(m, "Lamp", frame)
		Kit.post(m, frame, 0, 0.6, 0, 1.6, 1.1, dark, { name = "Base", shadow = false })
		Kit.post(m, frame, 0, 5.4, 0, 11, 0.42, dark, { name = "Pole", shadow = false })
		Kit.post(m, frame, 0, 11, 0, 0.3, 1.5, dark, { name = "Plate", solid = false, shadow = false })
		local glow = Kit.post(m, frame, 0, 12, 0, 1.6, 0.8, rgb(255, 214, 150), { name = "Lantern", material = M.Neon, solid = false, shadow = false })
		for _, a in { 0.785, 2.356, 3.927, 5.498 } do Kit.post(m, frame, math.cos(a) * 0.56, 12, math.sin(a) * 0.56, 2, 0.1, dark, { name = "Cage", solid = false, shadow = false, material = M.Metal }) end
		Kit.post(m, frame, 0, 13, 0, 0.26, 1.7, dark, { name = "Hat", solid = false, shadow = false })
		Kit.post(m, frame, 0, 13.3, 0, 0.4, 0.9, dark, { name = "Hat", solid = false, shadow = false })
		Kit.light(glow, rgb(255, 205, 140), 42, 1.5)
	end

	return Homes
end
