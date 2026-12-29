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
	local fine = Kit.random(91) -- for the small things, so they do not change anything else
	local number = 0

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
			if lit and fine() < 0.7 then
				-- Curtains, pulled to the sides.
				local cloth = ({ rgb(150, 128, 104), rgb(186, 176, 160), rgb(120, 70, 66), rgb(96, 108, 124) })[1 + math.floor(fine() * 4)]
				for _, side in { -1, 1 } do
					local w = wide * fine(0.14, 0.26)
					add("Curtain", x + side * (wide - w) / 2, y, z + face * 0.225, w, tall, 0.05, cloth, { solid = false, shadow = false, material = M.Fabric })
				end
			end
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

	-- What is only worth making on the sides people run past: the shadow line under every
	-- board, bands between floors, windows and lights on the ends, and balcony furniture.
	local function dress(m, frame, b, siding, floors, step)
		local long, deep, tall = b.long, b.deep, b.eave - b.base
		local core = deep * 0.66
		local q = { solid = false, shadow = false }
		local line = Kit.shade(siding, 0.7)
		local function near(x, z) local p = frame:PointToWorldSpace(Vector3.new(x, 0, z)); return Homes.close(p.X, p.Z) end
		-- One wall, seen from the front: z is out.
		local function wall(face, wide, out, laps)
			local add = Kit.within(m, face, false)
			if laps then
				for y = 1.85, tall - 0.5, 1.12 do add("Lap", 0, y, out + 0.03, wide - 0.06, 0.09, 0.1, line, table.clone(q)) end
			end
			return add
		end
		local turned = { [1] = frame, [-1] = frame * CFrame.Angles(0, math.pi, 0) }
		for _, face in { -1, 1 } do
			-- In a turned frame the wall always looks along +Z.
			local view = turned[face]
			for _, side in { -1, 1 } do
				for _, w in { { 0.4, 0.2, deep / 2, true }, { 0.165, 0.16, deep * 0.43, false }, { 0.2725, 0.053, core / 2, false } } do
					local away = near(side * face * w[1] * long, face * w[3])
					if away < 62 then
						local add = wall(view * CFrame.new(side * w[1] * long, 0, 0), w[2] * long, w[3], b.near < 30)
						if w[4] then for floor = 1, floors - 1 do add("Band", 0, floor * step + 0.2, w[3] + 0.06, w[2] * long, 0.5, 0.26, TRIM, table.clone(q)) end end
					end
				end
				-- Balcony things: chairs, a plant, sometimes a grill or a dish.
				local bx, bz = side * long * 0.165, deep * 0.43 + 2
				if near(bx * face, bz * face) < 70 then
					local add = Kit.within(m, view, false)
					for floor = 1, floors do
						local y = (floor - 0.46) * step + 0.4 - 3.4
						local cloth = ({ rgb(64, 92, 120), rgb(140, 62, 52), rgb(98, 104, 82), rgb(190, 180, 160) })[1 + math.floor(fine() * 4)]
						for _, cx in { -2.6, 0.4 } do
							if fine() < 0.66 then
								local turn = CFrame.Angles(0, fine(-0.5, 0.5), 0)
								local seat = CFrame.new(bx + cx, y, bz - 0.2) * turn
								local put = Kit.within(m, view * seat, false)
								put("Chair", 0, 1.2, 0, 1.5, 0.16, 1.5, cloth, { solid = false, shadow = false, material = M.Fabric })
								put("Chair", 0, 2.2, -0.72, 1.5, 1.8, 0.14, cloth, { solid = false, shadow = false, material = M.Fabric, turn = CFrame.Angles(-0.16, 0, 0) })
								for _, lx in { -0.7, 0.7 } do put("ChairLeg", lx, 0.8, 0, 0.1, 1.6, 1.3, rgb(60, 62, 66), { solid = false, shadow = false, clear = 0, material = M.Metal }) end
							end
						end
						if fine() < 0.6 then
							Kit.post(m, view, bx + 3.7, y + 0.5, bz + 1, 1, 1, rgb(150, 92, 66), { name = "Pot", solid = false, shadow = false, material = M.Concrete })
							for k = 1, 7 do add("Fern", bx + 3.7, y + 1.5, bz + 1, 0.16, 1.7, 0.4, Kit.shade(rgb(70, 104, 54), fine(0.8, 1.2)), { solid = false, shadow = false, material = M.LeafyGrass, turn = CFrame.Angles(0, k * 0.9, 0) * CFrame.Angles(0.55, 0, 0) * CFrame.new(0, 0.3, 0) }) end
						end
						if fine() < 0.3 then
							local dish = view * CFrame.new(bx - 4.8, y + 3.4, bz + 1.9) * CFrame.Angles(0, 0.7, 0) * CFrame.Angles(0.5, 0, 0)
							Kit.part(m, { name = "Dish", shape = "Cylinder", size = Vector3.new(0.14, 1.7, 1.7), at = dish * CFrame.Angles(0, math.pi / 2, 0), color = rgb(196, 198, 200), solid = false, shadow = false })
							Kit.part(m, { name = "DishArm", size = Vector3.new(0.08, 0.08, 1.2), at = dish * CFrame.new(0, -0.3, 0.6), color = rgb(120, 122, 126), solid = false, shadow = false })
						end
					end
				end
			end
			-- The number, between the stairs and the balconies.
			if near(0, face * core / 2) < 75 then
				local add = Kit.within(m, view, false)
				local plate = add("Number", 0, step - 0.9, core / 2 + 1.98, 3.4, 1, 0.08, rgb(40, 52, 66), table.clone(q))
				Kit.sign(plate, "Back", "BLDG " .. number, rgb(240, 236, 222), 34)
			end
		end
		for _, side in { -1, 1 } do
			local away = near(side * long / 2, 0)
			local face = frame * CFrame.Angles(0, side * math.pi / 2, 0)
			local add = wall(face, deep, long / 2, away < 62 and b.near < 30)
			local keep = rng
			rng = fine
			for floor = 1, floors do
				for _, off in { -0.27, 0.27 } do window(add, off * deep, (floor - 0.46) * step + 0.4, long / 2, 2.8, 4.2, 1, true) end
			end
			rng = keep
			if away < 80 then
				for floor = 1, floors - 1 do add("Band", 0, floor * step + 0.2, long / 2 + 0.06, deep, 0.5, 0.26, TRIM, table.clone(q)) end
				-- A light high on the wall, and the power meters.
				add("Fixture", 0, tall * 0.7 + 0.5, long / 2 + 0.4, 1.3, 0.4, 0.8, rgb(46, 48, 52), { solid = false, shadow = false, material = M.Metal })
				local bulb = add("Fixture", 0, tall * 0.7 + 0.2, long / 2 + 0.45, 1, 0.24, 0.6, rgb(255, 226, 176), { solid = false, shadow = false, material = M.Neon })
				if away < 50 then Kit.light(bulb, rgb(255, 214, 158), 38, 1.1) end
				local mx = -deep * 0.1
				add("MeterBoard", mx, 4.2, long / 2 + 0.2, 4.4, 2.8, 0.4, rgb(148, 152, 154), { solid = false, shadow = false, material = M.Metal })
				add("Conduit", mx + 1.6, 1.6, long / 2 + 0.2, 0.3, 3, 0.3, rgb(140, 144, 146), { solid = false, shadow = false, material = M.Metal })
				for k = 0, 5 do
					local at = face * CFrame.new(mx + (k % 3 - 1) * 1.36, 4.8 - (k // 3) * 1.26, long / 2 + 0.52)
					Kit.part(m, { name = "Meter", shape = "Cylinder", size = Vector3.new(0.4, 0.86, 0.86), at = at * CFrame.Angles(0, math.pi / 2, 0), color = rgb(178, 188, 192), material = M.Glass, solid = false, shadow = false })
				end
			end
		end
		-- The ridge, and pipes through the roof.
		local add = Kit.within(m, frame, false)
		add("Ridge", 0, b.ridge - b.base + 0.06, 0, long + 1, 0.24, 0.9, Kit.shade(ROOF, 0.84), { solid = false, shadow = false, material = M.RoofShingles })
		for k = 1, 5 do
			local x, z = (k / 6 - 0.5) * long * 0.9, (k % 2 * 2 - 1) * core * 0.2
			Kit.post(m, frame, x, tall + (b.ridge - b.eave) * (1 - 2 * math.abs(z) / (core + 2.4)) + 0.5, z, 2, 0.45, rgb(150, 152, 154), { name = "Pipe", solid = false, shadow = false, material = M.Metal })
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
		local siding = b.siding or SIDING[1 + math.floor(rng() * #SIDING)]
		b.siding = siding
		local core = deep * 0.66
		number += 1
		-- Close to the way the boards are made one by one, so the wall behind is plain.
		local boards = if b.near < 30 then M.Plastic else M.WoodPlanks
		add("Wall", 0, tall / 2 - 1, 0, long - 1, tall + 2, core, siding, { material = boards })
		add("Footing", 0, 0.4, 0, long - 0.4, 2.4, core + 0.5, rgb(150, 112, 96), { material = M.Brick })
		local wings = { { long * 0.4, long * 0.2, deep }, { long * 0.165, long * 0.16, deep * 0.86 } }
		for _, w in wings do
			for _, side in { -1, 1 } do
				add("Wall", side * w[1], tall / 2 - 1, 0, w[2], tall + 2, w[3], siding, { material = boards })
				add("Footing", side * w[1], 0.4, 0, w[2] + 0.5, 2.4, w[3] + 0.5, rgb(150, 112, 96), { material = M.Brick })
				local top = frame * CFrame.new(side * w[1], tall, 0) * CFrame.Angles(0, math.pi / 2, 0)
				local rise = math.max(3, (ridge - eave) * 0.86)
				Kit.gable(m, top, w[3] + 2.4, w[2] + 2, rise, ROOF, M.RoofShingles, { solid = false })
				Kit.gable(m, top * CFrame.new(0, 0.05, 0), w[3] + 2.7, w[2] - 0.6, rise * 0.8, siding, boards, { solid = false, shadow = false, name = "Gable" })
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
		if b.near < 40 then dress(m, frame, b, siding, floors, step) end
		return m
	end

	-- A row of garages or a covered shelter: low, grey-roofed.
	function Homes.shed(parent, b)
		local m = Kit.group("Garage", parent)
		local tall = math.clamp(b.eave - b.base, 7, 10)
		local frame = CFrame.new(b.x, b.base, b.z) * CFrame.Angles(0, math.rad(b.turn), 0)
		local add = Kit.within(m, frame, true)
		local close = b.near < 40
		add("Wall", 0, tall / 2 - 1, 0, b.long, tall + 2, b.deep, SIDING[2], { material = close and M.Plastic or M.WoodPlanks })
		if close then
			local q = { solid = false, shadow = false }
			local line, white, brick = Kit.shade(SIDING[2], 0.72), TRIM, rgb(146, 98, 82)
			-- Boards on the ends, a brick foot, corner posts, gutters and downspouts.
			for _, side in { -1, 1 } do
				for y = 2, tall - 0.4, 1.12 do add("Lap", side * (b.long / 2 + 0.03), y, 0, 0.1, 0.09, b.deep - 0.1, line, table.clone(q)) end
				add("Foot", side * (b.long / 2 + 0.05), 0.5, 0, 0.3, 1.6, b.deep + 0.3, brick, { solid = false, shadow = false, material = M.Brick })
				for _, face in { -1, 1 } do
					add("Corner", side * b.long / 2, tall / 2, face * b.deep / 2, 0.7, tall, 0.7, white, table.clone(q))
					add("Spout", side * (b.long / 2 - 0.7), tall / 2, face * (b.deep / 2 + 0.3), 0.32, tall, 0.32, white, table.clone(q))
					Kit.part(m, { name = "Spout", size = Vector3.new(0.32, 1.1, 0.32), at = frame * CFrame.new(side * (b.long / 2 - 0.7), 0.3, face * (b.deep / 2 + 0.7)) * CFrame.Angles(face * -0.95, 0, 0), color = white, solid = false, shadow = false })
				end
			end
			for _, face in { -1, 1 } do add("Gutter", 0, tall + 0.02, face * (b.deep / 2 + 1), b.long + 2, 0.4, 0.4, white, table.clone(q)) end
			-- A band of boards above the doors.
			for _, face in { -1, 1 } do for y = 8.2, tall - 0.3, 1.12 do add("Lap", 0, y, face * (b.deep / 2 + 0.03), b.long - 0.7, 0.09, 0.1, line, table.clone(q)) end end
		end
		Kit.gable(m, frame * CFrame.new(0, tall, 0), b.long + 2, b.deep + 2, 5, ROOF, M.RoofShingles, { solid = false })
		local doors = math.max(1, math.floor(b.long / 11))
		for i = 1, doors do
			for _, face in { -1, 1 } do
				local x = (i - (doors + 1) / 2) * b.long / doors
				add("Door", x, 3.4, face * b.deep / 2, b.long / doors - 2.4, 6.6, 0.3, TRIM, { solid = false, shadow = false })
				if close then
					local out = face * (b.deep / 2 + 0.2)
					-- The frame round the door, raised panels, a dark gap at the bottom and wear.
					local w = b.long / doors - 2.4
					for _, side in { -1, 1 } do add("Jamb", x + side * (w / 2 + 0.2), 3.4, face * (b.deep / 2 + 0.06), 0.42, 6.9, 0.44, rgb(206, 202, 192), { solid = false, shadow = false }) end
					add("Jamb", x, 6.92, face * (b.deep / 2 + 0.06), w + 0.84, 0.44, 0.44, rgb(206, 202, 192), { solid = false, shadow = false })
					add("Sweep", x, 0.16, face * (b.deep / 2 + 0.1), w, 0.18, 0.26, rgb(34, 34, 36), { solid = false, shadow = false, material = M.Rubber })
					for row = 0, 3 do
						for col = 1, 4 do
							add("Panel", x + (col - 2.5) * w / 4, 1.05 + row * 1.56, face * (b.deep / 2 + 0.17), w / 4 - 0.5, 1.02, 0.06, rgb(218, 214, 204), { solid = false, shadow = false })
						end
					end
					add("Pull", x, 1, out, 0.7, 0.14, 0.1, rgb(40, 42, 46), { solid = false, shadow = false, material = M.Metal })
					Kit.sign(add("Number", x, 7.4, out, 0.9, 0.7, 0.05, TRIM, { solid = false, shadow = false }), face < 0 and "Front" or "Back", tostring(i + (face > 0 and doors or 0)), rgb(40, 44, 50), 26)
					local lx = x + b.long / doors / 2 - 0.2
					add("Coach", lx, 5.6, out, 0.5, 0.9, 0.5, rgb(30, 32, 34), { solid = false, shadow = false, material = M.Metal })
					local bulb = add("Coach", lx, 5.5, face * (b.deep / 2 + 0.34), 0.34, 0.6, 0.34, rgb(255, 220, 164), { solid = false, shadow = false, material = M.Neon })
					if i == math.ceil(doors / 2) then Kit.light(bulb, rgb(255, 208, 150), 24, 1) end
				end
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
		-- White trim: corner boards, a band between floors, gutters and downspouts.
		local q = { solid = false, shadow = false }
		local siding = rgb(214, 208, 196)
		for _, side in { -1, 1 } do
			for _, face in { -1, 1 } do
				add("Corner", side * (b.long / 2 - 1), tall / 2, face * (b.deep / 2 - 1), 0.9, tall, 0.9, TRIM, table.clone(q))
				add("Downspout", side * (b.long / 2 - 2.2), tall / 2, face * (b.deep / 2 - 0.75), 0.4, tall, 0.36, TRIM, { solid = false, shadow = false, material = M.Metal })
			end
			add("Gutter", 0, tall + 0.1, side * (b.deep / 2 + 1.5), b.long + 2.6, 0.5, 0.5, TRIM, { solid = false, shadow = false, material = M.Metal })
		end
		Kit.gable(m, frame * CFrame.new(0, tall, 0), b.long - 1.6, b.deep - 1, b.ridge - b.eave + 1.6, siding, M.WoodPlanks, { solid = false, shadow = false, name = "Gable" })
		-- The two ends: a stone chimney up the middle, tall windows either side, boards.
		for _, side in { -1, 1 } do
			local view = frame * CFrame.Angles(0, side * -math.pi / 2, 0) * CFrame.new(0, 0, 1 - b.long / 2)
			local put = Kit.within(m, view, false)
			local wide, top = b.deep - 2, b.ridge - b.base + 6
			put("ChimneyStack", 0, top / 2 - 1, -1.1, 5.4, top + 2, 2.4, rgb(140, 128, 116), { solid = true, material = M.Cobblestone })
			put("ChimneyStack", 0, 3, -1.5, 7.6, 10, 2.8, rgb(134, 122, 110), { solid = true, shadow = false, material = M.Cobblestone })
			put("ChimneyCap", 0, top + 0.2, -1.1, 6.2, 0.6, 3.2, rgb(196, 190, 176), { solid = false, shadow = false, material = M.Concrete })
			for y = 3.9, tall, 1.5 do put("Lap", 0, y, -0.02, wide, 0.1, 0.1, Kit.shade(siding, 0.72), table.clone(q)) end
			put("Band", 0, tall * 0.52, -0.1, wide, 0.7, 0.3, TRIM, table.clone(q))
			put("Band", 0, tall - 0.3, -0.1, wide, 0.7, 0.3, TRIM, table.clone(q))
			for _, x in { -wide * 0.35, -wide * 0.19, wide * 0.19, wide * 0.35 } do
				for row = 0, 1 do
					local y = tall * (0.31 + row * 0.44)
					local lit = (row == 0) == (x < 0)
					put("Frame", x, y, -0.12, 4.5, 7.3, 0.3, TRIM, table.clone(q))
					put("Window", x, y, -0.24, 3.8, 6.6, 0.2, lit and LIT[2] or GLASS, { solid = false, shadow = false, material = lit and M.Neon or M.Glass })
					put("Bar", x, y + 0.9, -0.38, 3.8, 0.2, 0.1, TRIM, table.clone(q))
					put("Bar", x, y, -0.38, 0.2, 6.6, 0.1, TRIM, table.clone(q))
					put("Sill", x, y - 3.8, -0.4, 5, 0.3, 0.7, TRIM, table.clone(q))
				end
			end
		end
		-- A porch along the pool side, on white columns.
		local out = b.deep / 2
		add("PorchRoof", 0, tall * 0.86, -out - 2.6, b.long - 4, 0.5, 8, ROOF, { solid = false, material = M.RoofShingles, turn = CFrame.Angles(-0.12, 0, 0) })
		add("PorchBeam", 0, tall * 0.81, -out - 5.6, b.long - 4, 1, 0.7, TRIM, { solid = false, shadow = false })
		for i = 0, 6 do add("Column", (i / 6 - 0.5) * (b.long - 6), tall * 0.4, -out - 5.6, 0.9, tall * 0.82, 0.9, TRIM, { shadow = false }) end
		add("PorchFloor", 0, -0.1, -out - 2.6, b.long - 4, 1.6, 7.4, rgb(168, 160, 148), { material = M.Concrete, shadow = false })
	end

	-- The same block with more on it than its place along the way out would give it. The
	-- plain one is made first and thrown away, so that all the others stay as they were.
	function Homes.closer(parent, b, near, close)
		local before, usual, keep = number, Homes.close, rng
		Homes.block(Kit.group("Gone"), b, b.near < 75)
		b.near, number, Homes.close, rng = math.min(b.near, near), before, close, fine
		Homes.block(parent, b, true)
		Homes.close, rng = usual, keep
	end

	local LEAVES = { rgb(66, 88, 50), rgb(76, 98, 54), rgb(58, 78, 46), rgb(122, 108, 60), rgb(134, 98, 58), rgb(86, 98, 56) }
	-- `near` trees, the ones along the way, have branches and a full crown.
	function Homes.tree(parent, t, near, room)
		local m = Kit.group("Tree", parent)
		local x, z, y, tall, wide = t[1], t[2], t[3], t[4], t[5]
		local color = LEAVES[1 + math.floor(rng() ^ 1.5 * #LEAVES)]
		local frame = CFrame.new(x, y, z) * CFrame.Angles(0, rng(0, 6), 0)
		if tall > 30 and rng() < 0.2 then -- an evergreen, whose skirts stay out of the path
			if room then wide = math.min(wide, math.max(5, (room - 5.5) * 2)) end
			Kit.looks(m, near and "Pine" or "FarPine", frame, Vector3.new(math.clamp(wide / 13, 0.4, 1.6), tall / 40, math.clamp(wide / 13, 0.4, 1.6)))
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
