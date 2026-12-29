-- The safe house: somebody's cousin's place, with a garage big enough for the ride,
-- and the living room inside, which is kept up out of the way of everything.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local CFrame, Vector3, Enum = roblox.CFrame, roblox.Vector3, roblox.Enum
local rgb, M = Kit.rgb, Kit.M

local TRIM, SIDING, STONE = rgb(234, 232, 224), rgb(104, 124, 138), rgb(138, 128, 118)
local WARM = rgb(255, 210, 150)

-- `frame` is the middle of the plot with the road off its front (-Z).
return function(parent, frame, Homes)
	local house = Kit.group("SafeHouse", parent)
	local add = Kit.within(house, frame, false)
	local function q(o) o = o or {}; o.shadow = false; return o end
	local function round(name, x, y, z, height, wide, color, extra)
		local o = q(extra); o.name, o.solid = name, false
		return Kit.post(house, frame, x, y, z, height, wide, color, o)
	end
	-- Boards on a wall: x across, from z, facing the road (-1) or a side.
	local function boards(x, wide, low, high, z, color)
		local n = math.floor((high - low) / 0.95)
		for i = 0, n - 1 do
			add("Lap", x, low + (i + 0.5) * 0.95, z, wide, 0.98, 0.18, Kit.shade(color, 0.96 + (i % 3) * 0.03), q({ turn = CFrame.Angles(math.rad(-5), 0, 0), material = M.WoodPlanks }))
		end
	end
	local function boardsSide(x, z, deep, low, high, color, face)
		for i = 0, math.floor((high - low) / 0.95) - 1 do
			add("Lap", x, low + (i + 0.5) * 0.95, z, 0.18, 0.98, deep, Kit.shade(color, 0.96 + (i % 3) * 0.03), q({ turn = CFrame.Angles(0, 0, math.rad(5 * face)), material = M.WoodPlanks }))
		end
	end
	local function window(x, y, z, wide, tall, lit)
		add("Frame", x, y, z, wide + 0.8, tall + 0.8, 0.36, TRIM, q())
		local glass = add("Window", x, y, z - 0.14, wide, tall, 0.2, lit and rgb(226, 178, 112) or rgb(30, 36, 48), q({ material = lit and M.Neon or M.Glass }))
		if lit then
			for _, side in { -1, 1 } do
				for i = 0, 2 do add("Curtain", x + side * (wide / 2 - 0.3 - i * 0.44), y, z - 0.27 - (i % 2) * 0.05, 0.46, tall, 0.08, Kit.shade(rgb(168, 142, 112), 1 - i * 0.05), q({ material = M.Fabric })) end
			end
		end
		add("Bar", x, y, z - 0.32, wide, 0.2, 0.1, TRIM, q())
		add("Bar", x, y, z - 0.32, 0.2, tall, 0.1, TRIM, q())
		add("Sill", x, y - tall / 2 - 0.5, z - 0.3, wide + 1.2, 0.26, 0.7, TRIM, q())
		for _, side in { -1, 1 } do
			local at = x + side * (wide / 2 + 1.15)
			add("Shutter", at, y, z - 0.1, 1.3, tall + 0.6, 0.16, rgb(44, 54, 66), q())
			for i = -4, 4 do add("Slat", at, y + i * tall / 9.4, z - 0.22, 1, 0.3, 0.12, rgb(54, 66, 80), q({ turn = CFrame.Angles(0.5, 0, 0) })) end
		end
		return glass
	end

	-- The main house.
	add("Wall", 13, 10, 4, 40, 21, 28, SIDING, { material = M.WoodPlanks })
	add("Stone", 13, 1.6, 4, 40.7, 4, 28.7, STONE, { material = M.Cobblestone })
	boards(13, 40.3, 3.8, 20.4, -10.1, SIDING)
	boardsSide(33.1, 4, 28.2, 3.8, 20.4, SIDING, 1)
	Kit.gable(house, frame * CFrame.new(13, 20.4, 4), 44, 32, 11, rgb(74, 70, 70), M.RoofShingles, { solid = false })
	for _, x in { -6.9, 32.9 } do
		add("Gutter", x, 10, -10.4, 0.5, 20, 0.5, TRIM, q())
	end
	add("Fascia", 13, 20.4, -12, 44, 0.9, 0.4, TRIM, q())
	round("Gutter", 13, 20.5, -12.4, 0, 0, TRIM).Size = Vector3.new(44, 0.7, 0.7)
	house:GetChildren()[#house:GetChildren()].CFrame = frame * CFrame.new(13, 20.5, -12.4)
	-- A front gable over the porch.
	Kit.gable(house, frame * CFrame.new(20, 20.4, -4) * CFrame.Angles(0, math.pi / 2, 0), 18, 18, 7, rgb(74, 70, 70), M.RoofShingles, { solid = false })
	add("Chimney", 28, 28, 9, 4, 14, 3.4, rgb(122, 74, 62), { material = M.Brick })
	add("ChimneyCap", 28, 35.2, 9, 4.8, 0.5, 4.2, STONE, q({ material = M.Concrete }))
	local living = window(26, 6.6, -10.3, 8.4, 6, true)
	living.Name = "LivingWindow"
	Kit.light(living, WARM, 22, 1.1)
	window(6, 15.4, -10.3, 4, 5, false)
	window(20, 15.4, -10.3, 4, 5, true)
	window(29, 15.4, -10.3, 4, 5, false)
	window(0, 6.6, -10.3, 4, 5, false)

	-- The porch: floor, steps, posts, rail, a roof, a door and its light.
	add("Porch", 15, 0.9, -14.4, 14, 1.8, 8, rgb(150, 132, 112), { material = M.WoodPlanks })
	for i = 0, 2 do add("Step", 13, 1.2 - i * 0.6, -19 - i * 1.3, 6.4, 0.6, 1.5, rgb(158, 156, 150), { material = M.Concrete, solid = false }) end
	add("PorchRoof", 15, 11.5, -14.8, 15.6, 0.6, 9.6, TRIM)
	for _, turn in { 0 } do
		Kit.part(house, { name = "Roof", wedge = true, size = Vector3.new(16.4, 2.6, 10), at = frame * CFrame.new(15, 13.1, -15), color = rgb(74, 70, 70), material = M.RoofShingles, solid = false })
	end
	for _, x in { 8.8, 21.2 } do
		round("Column", x, 6.4, -17.8, 9.4, 0.9, TRIM, { material = M.SmoothPlastic })
		round("ColumnFoot", x, 2.2, -17.8, 0.8, 1.4, TRIM)
		round("ColumnTop", x, 11, -17.8, 0.5, 1.4, TRIM)
	end
	add("Handrail", 18.6, 4.8, -17.8, 5, 0.3, 0.5, TRIM, q())
	for i = 0, 7 do round("Baluster", 16.4 + i * 0.62, 3.3, -17.8, 3, 0.18, TRIM) end
	add("DoorFrame", 13, 5.8, -10.4, 5.6, 9, 0.4, TRIM, q())
	add("Door", 13, 5.6, -10.6, 4, 8, 0.3, rgb(122, 34, 36), q({ material = M.Wood }))
	for _, p in { { -0.9, 7.6 }, { 0.9, 7.6 }, { -0.9, 3.9 }, { 0.9, 3.9 } } do add("DoorPanel", 13 + p[1], p[2], -10.78, 1.3, 2.6, 0.08, rgb(106, 28, 30), q({ material = M.Wood })) end
	Kit.part(house, { name = "Knob", shape = "Ball", size = Vector3.new(0.4, 0.4, 0.4), at = frame * CFrame.new(14.6, 5.4, -10.95), color = rgb(196, 160, 84), material = M.Metal, solid = false, shadow = false })
	add("Mat", 13, 1.86, -12.4, 4, 0.1, 2, rgb(88, 70, 52), q({ material = M.Fabric }))
	local porch = Kit.part(house, { name = "PorchLight", shape = "Ball", size = Vector3.new(0.9, 0.9, 0.9), at = frame * CFrame.new(16.6, 8, -11.2), color = WARM, material = M.Neon, solid = false, shadow = false })
	Kit.light(porch, WARM, 30, 1.8)
	round("PorchLightTop", 16.6, 8.6, -11.2, 0.3, 1.2, rgb(30, 30, 32))
	for i, x in { 9.6, 20.4 } do
		round("Pot", x, 2.5, -13.6, 1.4, 1.6, rgb(146, 84, 60), { material = M.Slate })
		for k = 0, 4 do Kit.part(house, { name = "Fern", shape = "Ball", size = Vector3.new(1.1, 1.1, 1.1), at = frame * CFrame.new(x + math.cos(k * 1.26) * 0.6, 3.6 + (k % 2) * 0.3, -13.6 + math.sin(k * 1.26) * 0.6), color = rgb(62 + i * 6, 96, 52), material = M.LeafyGrass, solid = false, shadow = false }) end
	end

	-- The garage, hollow, with its door on tracks. The game rolls the door.
	local G = -18
	for _, x in { -10.6, 10.4 } do add("GarageWall", G + x, 6.4, -3, 0.8, 13.6, 27, SIDING, { material = M.WoodPlanks }) end
	add("GarageBack", G, 6.4, 10.4, 21, 13.6, 0.8, rgb(196, 190, 180), { material = M.Concrete })
	add("GarageCeiling", G, 13, -3, 21, 0.6, 27, rgb(206, 202, 194), { material = M.Concrete })
	add("GarageFloor", G, 0.12, -3, 20.6, 0.5, 27, rgb(146, 146, 142), { material = M.Concrete })
	for _, x in { -9.4, 9.2 } do add("GarageFront", G + x, 6.4, -16.2, 2.8, 13.6, 0.8, SIDING, { material = M.WoodPlanks }) end
	add("GarageFront", G, 12, -16.2, 21.4, 2.6, 0.8, SIDING, { material = M.WoodPlanks })
	boards(G, 21.6, 10.8, 13.2, -16.7, SIDING)
	boardsSide(G - 11.1, -3, 27.2, 0.6, 13.2, SIDING, -1)
	add("GarageTrim", G, 10.9, -16.76, 17, 0.7, 0.3, TRIM, q())
	for _, x in { -8.2, 8 } do add("GarageTrim", G + x, 5.6, -16.76, 0.7, 11, 0.3, TRIM, q()) end
	Kit.gable(house, frame * CFrame.new(G, 13.3, -3) * CFrame.Angles(0, math.pi / 2, 0), 30, 25, 7.6, rgb(74, 70, 70), M.RoofShingles, { solid = false })
	Kit.gable(house, frame * CFrame.new(G, 13.3, -3) * CFrame.Angles(0, math.pi / 2, 0), 27.6, 22, 6.8, SIDING, M.WoodPlanks, { solid = false, name = "GableEnd" })
	local roll = Kit.group("GarageDoor", house)
	roll:SetAttribute("Foot", frame * CFrame.new(G - 0.1, 0.4, -16))
	for i = 0, 4 do
		local at = frame * CFrame.new(G - 0.1, 0.4 + (i + 0.5) * 2.06, -16)
		local panel = Kit.part(roll, { name = "Panel", size = Vector3.new(15.6, 2.02, 0.3), at = at, color = rgb(222, 220, 212), solid = false })
		panel:SetAttribute("Row", i)
		for k = -2, 1 do
			local bit = i == 3 and Kit.part(roll, { name = "Pane", size = Vector3.new(3, 1.2, 0.1), at = at * CFrame.new((k + 0.5) * 3.7, 0, -0.14), color = rgb(34, 40, 50), material = M.Glass, solid = false, shadow = false })
				or Kit.part(roll, { name = "Raised", size = Vector3.new(3.1, 1.3, 0.1), at = at * CFrame.new((k + 0.5) * 3.7, 0, -0.14), color = rgb(208, 206, 198), solid = false, shadow = false })
			bit:SetAttribute("Row", i)
		end
	end
	local tube = add("GarageLight", G, 12.4, -2, 1, 0.3, 7, rgb(236, 240, 246), q({ material = M.Neon }))
	Kit.light(tube, rgb(226, 234, 246), 26, 1.7)
	-- Shelves of the things that end up in a garage.
	local clutter = Kit.random(8)
	for _, y in { 4, 7.4 } do
		add("Shelf", G, y, 9, 18, 0.3, 2, rgb(150, 122, 88), q({ material = M.WoodPlanks }))
		for i = 0, 6 do
			local w = clutter(1.2, 2.2)
			add("Box", G - 7.6 + i * 2.5, y + 0.15 + w * 0.4, 9, w, w * 0.8, 1.6, Kit.shade(({ rgb(172, 138, 96), rgb(60, 92, 132), rgb(150, 60, 52), rgb(196, 190, 176) })[1 + math.floor(clutter() * 4)], clutter(0.85, 1.1)), q({ material = M.Cardboard }))
		end
	end
	for i = 0, 1 do
		local lamp = Kit.part(house, { name = "GarageLamp", shape = "Ball", size = Vector3.new(0.9, 0.9, 0.9), at = frame * CFrame.new(G + (i == 0 and -9.2 or 9), 9, -17.4), color = WARM, material = M.Neon, solid = false, shadow = false })
		if i == 0 then Kit.light(lamp, WARM, 26, 1.5) end
	end

	-- Driveway, walk, mailbox, shrubs and a fence.
	for i = 0, 5 do add("Drive", G, -0.05, -19.4 - i * 5.6, 18, 0.5, 5.4, Kit.shade(rgb(168, 166, 160), 0.97 + (i % 2) * 0.05), { material = M.Concrete }) end
	for i = 0, 4 do add("Walk", 13, -0.06, -24.6 - i * 3.6, 5, 0.4, 3.4, Kit.shade(rgb(172, 168, 160), 0.96 + (i % 2) * 0.05), { material = M.Concrete }) end
	add("Walk", 0.6, -0.06, -40.8, 30, 0.4, 4.6, rgb(170, 166, 158), { material = M.Concrete })
	round("MailPost", -31, 1.7, -46, 4.2, 0.5, rgb(96, 74, 56), { material = M.Wood })
	add("MailBox", -31, 4.2, -46, 1.2, 1, 2.2, rgb(38, 42, 48), q({ material = M.Metal }))
	add("MailBox", -31, 4.7, -46, 2.2, 1.2, 1.2, rgb(38, 42, 48), q({ material = M.Metal, shape = "Cylinder", turn = CFrame.Angles(0, math.pi / 2, 0) }))
	add("MailFlag", -30.3, 4.8, -45.6, 0.08, 1.1, 0.5, rgb(186, 40, 36), q())
	for i, spot in { { -2, -12.6 }, { 1, -12.8 }, { 4, -12.4 }, { 24, -13 }, { 27, -12.8 }, { 30, -13.2 }, { 32.4, -12.6 } } do
		for k = 0, 2 do
			local w = clutter(2.2, 3.4)
			Kit.part(house, { name = "Shrub", shape = "Ball", size = Vector3.new(w, w, w), at = frame * CFrame.new(spot[1] + clutter(-0.7, 0.7), 0.5 + w * 0.32 + k * 0.3, spot[2] + clutter(-0.6, 0.6)), color = Kit.shade(rgb(60, 88, 50), clutter(0.8, 1.2)), material = M.LeafyGrass, solid = false, shadow = k == 0 })
		end
		if i % 2 == 0 then Kit.part(house, { name = "Bloom", shape = "Ball", size = Vector3.new(0.6, 0.6, 0.6), at = frame * CFrame.new(spot[1], 2.8, spot[2] - 1.2), color = rgb(214, 120, 140), solid = false, shadow = false }) end
	end
	for side = -1, 1, 2 do
		for i = 0, 9 do
			add("Fence", side * 42, 3, 34 - i * 4, 0.3, 6, 3.8, Kit.shade(rgb(140, 110, 82), clutter(0.88, 1.08)), { material = M.WoodPlanks, solid = false })
		end
	end
	for _, t in { { -38, 30, 38, 18 }, { 2, 34, 44, 22 }, { 38, 28, 36, 18 }, { 36, -30, 27, 14 } } do
		local at = frame * CFrame.new(t[1], -0.4, t[2])
		Homes.tree(house, { at.X, at.Z, at.Y, t[3], t[4] }, true)
	end

	---------------------------------------------------------------- the living room
	-- Everything faces the middle; the camera looks in where the front wall would be.
	local room = Kit.group("SafeRoom", parent)
	local base = CFrame.new(6000, 900, 2000)
	room:SetAttribute("Base", base)
	local put = Kit.within(room, base, false)
	local function disc(name, x, y, z, height, wide, color, extra)
		local o = q(extra); o.name, o.solid = name, false
		return Kit.post(room, base, x, y, z, height, wide, color, o)
	end
	local function ball(name, x, y, z, size, color, material)
		return Kit.part(room, { name = name, shape = "Ball", size = Vector3.new(size, size, size), at = base * CFrame.new(x, y, z), color = color, material = material, solid = false, shadow = false })
	end
	local wall, wood = rgb(176, 164, 146), rgb(122, 88, 60)
	put("Floor", 0, -0.5, 0, 44, 1, 34, wood, { material = M.WoodPlanks })
	put("Rug", 0, 0.06, -1, 20, 0.12, 14, rgb(96, 44, 48), q({ material = M.Fabric }))
	put("Rug", 0, 0.09, -1, 18.6, 0.12, 12.6, rgb(168, 146, 112), q({ material = M.Fabric }))
	put("Rug", 0, 0.12, -1, 17.4, 0.12, 11.4, rgb(76, 58, 66), q({ material = M.Fabric }))
	put("Back", 0, 7, 12, 44, 15, 1, wall, { material = M.Plaster })
	for _, x in { -20, 20 } do put("Side", x, 7, 0, 1, 15, 34, Kit.shade(wall, 0.92), { material = M.Plaster }) end
	put("Ceiling", 0, 14.4, 0, 44, 0.6, 34, rgb(222, 218, 210), { material = M.Plaster })
	put("Skirting", 0, 0.6, 11.4, 40, 1.1, 0.3, TRIM, q())
	put("Crown", 0, 13.8, 11.3, 40, 0.7, 0.5, TRIM, q())
	-- The couch: rounded arms, cushions, throw pillows.
	local couch = rgb(74, 84, 98)
	put("CouchBase", 0, 1, 6.6, 15, 1.2, 4.4, Kit.shade(couch, 0.8), { material = M.Fabric })
	for i = -1, 1 do
		put("Cushion", i * 4.5, 1.98, 6.1, 4.4, 0.86, 4.2, Kit.shade(couch, 1.04 + i * 0.03), q({ material = M.Fabric }))
		put("Cushion", i * 4.5, 4, 8.3, 4.4, 3.5, 1.2, couch, q({ material = M.Fabric, turn = CFrame.Angles(math.rad(10), 0, 0) }))
		put("Roll", i * 4.5, 5.6, 8.68, 4.4, 1.2, 1.2, couch, q({ material = M.Fabric, shape = "Cylinder" }))
	end
	put("CouchBack", 0, 3.2, 9.4, 15, 5, 0.9, Kit.shade(couch, 0.82), { material = M.Fabric })
	for _, x in { -7.9, 7.9 } do
		put("Arm", x, 2, 6.8, 1.4, 3.2, 4.8, couch, { material = M.Fabric })
		put("ArmRoll", x, 3.7, 6.8, 4.8, 1.7, 1.7, couch, q({ material = M.Fabric, shape = "Cylinder", turn = CFrame.Angles(0, math.pi / 2, 0) }))
		put("Pillow", x * 0.8, 3.4, 7, 2, 1.9, 0.7, rgb(196, 138, 62), q({ material = M.Fabric, turn = CFrame.Angles(0.3, 0, x > 0 and -0.3 or 0.3) }))
	end
	-- Two armchairs, turned in.
	for _, side in { -1, 1 } do
		local at = base * CFrame.new(side * 11.6, 0, -0.6) * CFrame.Angles(0, side * math.rad(66), 0)
		local on = Kit.within(room, at, false)
		local cloth = rgb(126, 82, 58)
		on("ChairBase", 0, 1, 0, 4.6, 1.2, 4, Kit.shade(cloth, 0.8), { material = M.Leather })
		on("Cushion", 0, 1.98, -0.3, 3.4, 0.86, 3.6, cloth, q({ material = M.Leather }))
		on("ChairBack", 0, 3.9, 1.9, 3.7, 4, 0.9, cloth, { material = M.Leather, turn = CFrame.Angles(math.rad(10), 0, 0) })
		on("Roll", 0, 5.9, 2.24, 3.7, 1, 1, cloth, q({ material = M.Leather, shape = "Cylinder" }))
		for _, x in { -2.1, 2.1 } do
			on("Arm", x, 2, 0, 0.9, 2.2, 3.9, cloth, { material = M.Leather })
			on("ArmRoll", x, 3.2, 0, 3.9, 1.1, 1.1, cloth, q({ material = M.Leather, shape = "Cylinder", turn = CFrame.Angles(0, math.pi / 2, 0) }))
		end
	end
	-- The table, with what is on it.
	put("Table", 0, 1.7, -1, 8, 0.4, 4.4, wood, { material = M.Wood })
	put("Shelf", 0, 0.7, -1, 7.2, 0.2, 3.6, Kit.shade(wood, 0.85), q({ material = M.Wood }))
	for _, x in { -3.6, 3.6 } do for _, z in { -2.8, 0.8 } do disc("Leg", x, 0.85, z, 1.6, 0.44, Kit.shade(wood, 0.8), { material = M.Wood }) end end
	put("Pizza", -2, 2, -1, 3, 0.24, 3, rgb(206, 186, 150), q({ material = M.Cardboard, turn = CFrame.Angles(0, 0.2, 0) }))
	put("PizzaLid", -2.2, 2.5, 1.7, 3, 3, 0.12, rgb(196, 174, 138), q({ material = M.Cardboard, turn = CFrame.Angles(0, 0.2, 0) * CFrame.Angles(1.25, 0, 0) }))
	disc("Crust", -2, 2.18, -1, 0.14, 2.6, rgb(196, 142, 78))
	disc("Cheese", -2, 2.24, -1, 0.1, 2.3, rgb(236, 190, 92))
	for i = 0, 7 do disc("Topping", -2 + math.cos(i * 0.9) * (0.4 + i % 3 * 0.28), 2.3, -1 + math.sin(i * 0.9) * (0.4 + i % 3 * 0.28), 0.06, 0.38, rgb(168, 52, 40)) end
	for i, x in { 0.6, 1.5, 3 } do
		disc("Can", x, 2.5, -1.9 + i * 0.5, 1.2, 0.62, ({ rgb(108, 60, 140), rgb(196, 60, 52), rgb(60, 130, 90) })[i], { material = M.Metal })
		disc("CanTop", x, 3.12, -1.9 + i * 0.5, 0.06, 0.52, rgb(190, 194, 198), { material = M.Metal })
	end
	disc("Bowl", 2.6, 2.2, -2.1, 0.6, 1.8, rgb(66, 96, 120))
	for i = 0, 8 do ball("Chip", 2.6 + math.cos(i * 2.4) * 0.5, 2.6 + (i % 3) * 0.08, -2.1 + math.sin(i * 2.4) * 0.5, 0.5, rgb(222, 168, 74)) end
	-- A lamp each side of the couch, pictures, a plant, a window with the blinds shut.
	for _, x in { -10.6, 10.6 } do
		disc("SideTable", x, 2.3, 8.6, 0.3, 3, wood, { material = M.Wood })
		disc("Leg", x, 1.1, 8.6, 2.2, 0.5, wood, { material = M.Wood })
		disc("LampBase", x, 3.2, 8.6, 1.6, 0.9, rgb(150, 120, 84), { material = M.Slate })
		local shade = disc("LampShade", x, 5, 8.6, 1.9, 2.2, rgb(255, 224, 172), { material = M.Neon })
		Kit.light(shade, rgb(255, 206, 142), 22, 1.5)
	end
	put("WindowFrame", 0, 9.6, 11.4, 9, 5.8, 0.3, TRIM, q())
	put("Night", 0, 9.6, 11.3, 8.2, 5, 0.2, rgb(20, 24, 36), q())
	for i = 0, 12 do put("Blind", 0, 7.3 + i * 0.38, 11.1, 8.1, 0.3, 0.14, rgb(214, 208, 196), q({ turn = CFrame.Angles(0.6, 0, 0) })) end
	for i, picture in { { -12, 9.4, 3.4, 4.2 }, { -15.8, 8.8, 2.6, 2.6 }, { 12, 9.4, 4.4, 3.2 }, { 16.2, 9, 2.4, 3 } } do
		put("PictureFrame", picture[1], picture[2], 11.4, picture[3] + 0.5, picture[4] + 0.5, 0.3, rgb(44, 36, 32), q({ material = M.Wood }))
		put("Picture", picture[1], picture[2], 11.22, picture[3], picture[4], 0.1, ({ rgb(150, 172, 176), rgb(190, 150, 110), rgb(112, 134, 104), rgb(172, 128, 130) })[i], q())
		put("Picture", picture[1], picture[2] - picture[4] * 0.26, 11.16, picture[3], picture[4] * 0.46, 0.08, ({ rgb(84, 106, 84), rgb(132, 92, 70), rgb(76, 92, 116), rgb(112, 74, 86) })[i], q())
	end
	disc("Pot", -17, 1.2, 8.4, 2.4, 2.6, rgb(196, 188, 174), { material = M.Slate })
	disc("Stem", -17, 3.6, 8.4, 3, 0.3, rgb(96, 78, 54), { material = M.Wood })
	for i = 0, 13 do
		local a, up = i * 2.4, i / 13
		put("Leaf", -17 + math.cos(a) * (1.7 - up * 0.8), 4.2 + up * 3.4, 8.4 + math.sin(a) * (1.7 - up * 0.8), 0.9, 0.08, 2.4, Kit.shade(rgb(62, 104, 58), 0.85 + up * 0.35), q({ material = M.LeafyGrass, turn = CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(0.5, 0, 0) }))
	end
	-- The television is where the camera is; its light comes from there.
	local glow = put("Screen", 0, 4, -14, 1, 1, 0.2, rgb(120, 160, 220), q())
	glow.Transparency = 1
	Kit.light(glow, rgb(132, 168, 226), 30, 1.1)
	-- All of it was laid out large; this brings it down to the size of the people.
	local SMALL = 0.62
	for _, p in room:GetDescendants() do
		if p:IsA("BasePart") then
			local own = base:ToObjectSpace(p.CFrame)
			p.Size *= SMALL
			p.CFrame = base * CFrame.new(own.Position * SMALL) * own.Rotation
		elseif p:IsA("PointLight") then
			p.Range *= 0.8
			p.Brightness *= 1.25
		end
	end
	return house
end
