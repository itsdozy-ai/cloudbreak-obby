-- Buildings, trees and lamps, sized and placed from the survey of the real place.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local rgb, M = Kit.rgb, Kit.M

local ROOF, TRIM = rgb(108, 101, 97), rgb(238, 238, 234)
local GLASS, LIT = rgb(38, 48, 72), { rgb(255, 214, 140), rgb(255, 226, 170), rgb(214, 226, 255) }
local SIDING = { rgb(126, 150, 172), rgb(206, 200, 188), rgb(150, 166, 180), rgb(190, 186, 178) }

return function(rng)
	local Homes = {}

	local function window(add, x, y, z, wide, tall, face, detailed)
		local lit = rng() < 0.3
		if detailed then add("Frame", x, y, z, wide + 0.6, tall + 0.6, 0.3, TRIM, { solid = false, shadow = false }) end
		add("Window", x, y, z + face * 0.14, wide, tall, 0.2, lit and LIT[1 + math.floor(rng() * 3)] or GLASS,
			{ solid = false, shadow = false, material = lit and M.Neon or M.Glass })
		if detailed then add("Bar", x, y, z + face * 0.26, 0.14, tall, 0.08, TRIM, { solid = false, shadow = false }) end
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

	local LEAVES = { rgb(58, 92, 50), rgb(70, 104, 54), rgb(48, 80, 46), rgb(132, 118, 62), rgb(150, 108, 58), rgb(88, 106, 58) }
	function Homes.tree(parent, t, near)
		local m = Kit.group("Tree", parent)
		local x, z, y, tall, wide = t[1], t[2], t[3], t[4], t[5]
		local color = LEAVES[1 + math.floor(rng() ^ 1.5 * #LEAVES)]
		local frame = CFrame.new(x, y, z) * CFrame.Angles(0, rng(0, 6), 0)
		if tall > 30 and rng() < 0.2 then -- an evergreen
			Kit.post(m, frame, 0, tall * 0.2 - 1, 0, tall * 0.4 + 2, 1.5, rgb(74, 58, 46), { name = "Trunk", material = M.Wood, solid = near })
			local layers = near and 5 or 3
			for i = 1, layers do
				local up = (i - 0.5) / layers
				Kit.post(m, frame, 0, tall * (0.2 + up * 0.8), 0, tall * 0.8 / layers + 0.6, math.max(1.4, wide * 1.5 * (1.05 - up)), Kit.shade(rgb(40, 74, 52), 0.85 + up * 0.35), { name = "Leaves", material = M.LeafyGrass, solid = false, shadow = i < 3 })
			end
			return
		end
		Kit.post(m, frame, 0, tall * 0.25 - 1, 0, tall * 0.5 + 2, math.clamp(tall * 0.035, 0.9, 2.6), rgb(82, 64, 52), { name = "Trunk", material = M.Wood, solid = near })
		local crown = math.min(tall * 0.62, wide * 2)
		Kit.part(m, { name = "Leaves", shape = "Ball", size = Vector3.new(crown, crown, crown), at = frame * CFrame.new(0, tall - crown * 0.5, 0), color = color, material = M.LeafyGrass, solid = false })
		for i = 1, near and 4 or 1 do
			local a, s = i * 1.7 + rng(), crown * rng(0.5, 0.7)
			Kit.part(m, { name = "Leaves", shape = "Ball", size = Vector3.new(s, s, s), color = Kit.shade(color, rng(0.82, 1.14)), material = M.LeafyGrass, solid = false, shadow = false,
				at = frame * CFrame.new(math.cos(a) * crown * 0.38, tall - crown * rng(0.42, 0.78), math.sin(a) * crown * 0.38) })
		end
	end

	function Homes.lamp(parent, x, y, z)
		local m = Kit.group("Lamp", parent)
		local frame = CFrame.new(x, y, z)
		local dark = rgb(28, 32, 36)
		Kit.post(m, frame, 0, 0.6, 0, 1.6, 1.1, dark, { name = "Base", shadow = false })
		Kit.post(m, frame, 0, 5.4, 0, 11, 0.42, dark, { name = "Pole", shadow = false })
		Kit.post(m, frame, 0, 11, 0, 0.3, 1.5, dark, { name = "Plate", solid = false, shadow = false })
		local glow = Kit.post(m, frame, 0, 12, 0, 1.8, 1.2, rgb(255, 222, 160), { name = "Lantern", material = M.Neon, solid = false, shadow = false })
		Kit.post(m, frame, 0, 13.1, 0, 0.4, 1.9, dark, { name = "Hat", solid = false, shadow = false })
		Kit.light(glow, rgb(255, 205, 140), 42, 1.5)
	end

	return Homes
end
