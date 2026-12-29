-- A freight train, one of each kind of car. The game copies them, strings them together
-- and runs them over the crossing. Every car faces -Z with the rail under it at y = 0.
-- The railroad and its number are made up.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local CFrame, Vector3, Enum = roblox.CFrame, roblox.Vector3, roblox.Enum
local rgb, M = Kit.rgb, Kit.M

local STEEL, BLACK, RUST = rgb(138, 140, 144), rgb(26, 27, 30), rgb(104, 72, 54)
local NAVY, GOLD = rgb(28, 44, 78), rgb(226, 162, 44)

return function(all)
	local train = Kit.group("Train", all)
	local count = 0
	local function car(name, long)
		local m = Kit.group(name, train)
		local base = CFrame.new(6000 + count * 40, -400, 0)
		count += 1
		m:SetAttribute("Base", base)
		m:SetAttribute("Long", long)
		local put = Kit.within(m, base, false)
		local function add(part, x, y, z, sx, sy, sz, color, extra)
			local o = extra or {}
			o.shadow = o.shadow == true
			return put(part, x, y, z, sx, sy, sz, color, o)
		end
		local function rod(part, x, y, z, long_, wide, color, extra) -- along the car
			local o = extra or {}
			o.shape, o.turn = "Cylinder", CFrame.Angles(0, math.pi / 2, 0)
			return add(part, x, y, z, long_, wide, wide, color, o)
		end
		-- A truck: two side frames with springs, on two or three axles.
		local function truck(z, axles)
			local span = (axles - 1) * 5.4
			for _, side in { -1, 1 } do
				add("Side", side * 3.5, 1.75, z, 0.5, 1, span + 3.4, Kit.shade(BLACK, 1.3), { material = M.CorrodedMetal })
				add("Bolster", side * 3.62, 2.1, z, 0.5, 1.5, 2.2, Kit.shade(BLACK, 1.5), { material = M.CorrodedMetal })
				for i = 0, axles - 1 do
					local at = z - span / 2 + i * 5.4
					add("Wheel", side * 2.75, 1.45, at, 0.5, 2.9, 2.9, RUST, { shape = "Cylinder", material = M.CorrodedMetal })
					add("Tread", side * 2.75, 1.45, at, 0.56, 2.3, 2.3, Kit.shade(STEEL, 0.6), { shape = "Cylinder", material = M.Metal })
					add("Box", side * 3.8, 1.45, at, 0.5, 0.9, 0.9, Kit.shade(BLACK, 1.8), { material = M.Metal })
				end
			end
		end
		local function ends(half, height)
			for _, z in { -1, 1 } do
				add("Coupler", 0, 2.7, z * (half + 0.9), 0.9, 0.9, 1.9, Kit.shade(BLACK, 1.6), { material = M.CorrodedMetal })
				rod("Hose", 1.4, 1.9, z * (half + 0.6), 1.4, 0.24, BLACK)
				for k = 0, 4 do add("Rung", 4.1 * z, 3 + k * 1.3, z * (half - 1), 0.16, 0.12, 1.5, STEEL, { material = M.Metal }) end
			end
			return height
		end
		return m, add, rod, truck, ends, base
	end
	local function words(part, text, size, color)
		for _, face in { "Left", "Right" } do
			local gui = Kit.sign(part, face, text, color, size, Enum.Font.GothamBlack)
			gui.PixelsPerStud = 24
			gui.LightInfluence = 1
		end
	end

	---------------------------------------------------------------- the engine
	do
		local m, add, rod, truck, _, base = car("Engine", 62)
		truck(-20, 3)
		truck(20, 3)
		add("Deck", 0, 4.2, 0, 9, 1, 61, BLACK, { material = M.DiamondPlate, shadow = true })
		add("Edge", 0, 4.2, 0, 9.1, 0.5, 61.1, GOLD)
		add("Tank", 0, 2.4, 0, 7.4, 2.8, 17, Kit.shade(BLACK, 1.2), { material = M.Metal })
		-- The long hood, with doors, louvers and fans.
		add("Hood", 0, 8.6, 9.4, 6, 8, 41, NAVY, { material = M.Metal, shadow = true })
		add("Stripe", 0, 6.4, 9.4, 6.08, 1.1, 41.04, GOLD)
		add("HoodTop", 0, 12.8, 9.4, 5, 0.5, 40, Kit.shade(NAVY, 0.8), { material = M.Metal })
		for _, side in { -1, 1 } do
			for i = 0, 10 do add("Door", side * 3.03, 9.2, -8 + i * 2.6, 0.06, 4.4, 2.3, Kit.shade(NAVY, i % 2 == 0 and 1.12 or 1.02), { material = M.Metal }) end
			for i = 0, 6 do add("Louver", side * 3.08, 7.6 + i * 0.62, 25.2, 0.16, 0.34, 7.4, Kit.shade(BLACK, 1.5), { material = M.Metal, turn = CFrame.Angles(0, 0, side * 0.5) }) end
			-- The handrail along the walkway.
			rod("Rail", side * 4.3, 8, 9, 42, 0.16, GOLD)
			for i = 0, 7 do add("Stanchion", side * 4.3, 6.3, -11 + i * 5.7, 0.14, 3.4, 0.14, GOLD) end
			add("Steps", side * 3.9, 2.8, -28.6, 1, 3, 2.6, Kit.shade(BLACK, 1.4), { material = M.DiamondPlate })
			add("Steps", side * 3.9, 2.8, 28.6, 1, 3, 2.6, Kit.shade(BLACK, 1.4), { material = M.DiamondPlate })
		end
		for i = 0, 2 do Kit.post(m, base, 0, 13.2, 14 + i * 5.4, 0.4, 4.4, Kit.shade(BLACK, 1.6), { name = "Fan", material = M.DiamondPlate, solid = false, shadow = false }) end
		add("Stack", 0, 13.5, 3, 1.4, 1, 2.4, BLACK, { material = M.CorrodedMetal })
		-- The cab, glass all round, and the short nose in front.
		add("Cab", 0, 9.3, -16.4, 8.8, 9.4, 9.4, NAVY, { material = M.Metal, shadow = true })
		add("CabRoof", 0, 14.2, -16.4, 8.2, 0.6, 9.8, Kit.shade(NAVY, 0.75), { material = M.Metal })
		add("CabStripe", 0, 6.4, -16.4, 8.9, 1.1, 9.5, GOLD)
		for _, x in { -2.7, 2.7 } do
			add("Windshield", x, 11.9, -21.16, 2.7, 2.3, 0.12, rgb(255, 214, 140), { material = M.Neon })
			add("Wiper", x, 11.6, -21.26, 0.08, 1.7, 0.06, BLACK, { turn = CFrame.Angles(0, 0, 0.5) })
			for _, z in { -18.4, -14.6 } do add("SideGlass", x > 0 and 4.42 or -4.42, 11.7, z, 0.1, 2.2, 2.9, rgb(66, 74, 86), { material = M.Glass }) end
		end
		add("Nose", 0, 7.6, -25.2, 6.2, 5.9, 8.2, NAVY, { material = M.Metal, shadow = true })
		add("NoseTop", 0, 10.8, -25.4, 6, 0.6, 7.6, Kit.shade(NAVY, 0.85), { material = M.Metal })
		add("NoseStripe", 0, 6.4, -25.2, 6.28, 1.1, 8.28, GOLD)
		for i = -2, 2 do add("Chevron", i * 1.7, 3.4, -31.6, 0.9, 2.2, 0.1, i % 2 == 0 and GOLD or BLACK, { turn = CFrame.Angles(0, 0, 0.6) }) end
		add("Plow", 0, 2.2, -31.2, 8.6, 2.6, 0.7, Kit.shade(BLACK, 1.5), { material = M.Metal, turn = CFrame.Angles(math.rad(-14), 0, 0) })
		for _, x in { -0.75, 0.75 } do
			local lamp = add("Headlight", x, 13.5, -21.4, 0.3, 1.1, 1.1, rgb(255, 248, 226), { shape = "Cylinder", turn = CFrame.Angles(0, math.pi / 2, 0), material = M.Neon })
			if x > 0 then
				local glow = Kit.light(lamp, rgb(255, 240, 210), 50, 3)
				glow.Shadows = false
			end
			add("Ditch", x * 4.4, 5.2, -30.7, 0.3, 0.8, 0.8, rgb(255, 246, 220), { shape = "Cylinder", turn = CFrame.Angles(0, math.pi / 2, 0), material = M.Neon })
		end
		for i = -1, 1 do rod("Horn", i * 0.5, 15, -17, 1.7 - math.abs(i) * 0.4, 0.5, GOLD, { material = M.Metal }) end
		words(add("Name", 0, 10.6, 16, 6.14, 2, 17, NAVY, { clear = 1 }), "LAKESIDE LINE", 60, GOLD)
		words(add("Number", 0, 8.6, -16.4, 9, 1.7, 6, NAVY, { clear = 1 }), "2046", 44, rgb(236, 232, 220))
	end

	---------------------------------------------------------------- a boxcar
	do
		local m, add, _, truck, ends = car("Boxcar", 50)
		truck(-17, 2)
		truck(17, 2)
		ends(24, 0)
		local paint = rgb(122, 52, 40)
		add("Sill", 0, 3.6, 0, 8.6, 0.9, 48, Kit.shade(paint, 0.6), { material = M.CorrodedMetal })
		add("Body", 0, 9, 0, 8.8, 10.4, 47.6, paint, { material = M.CorrodedMetal, shadow = true })
		add("Roof", 0, 14.4, 0, 9, 0.5, 47.8, rgb(150, 150, 146), { material = M.CorrodedMetal })
		for _, side in { -1, 1 } do
			for i = 0, 14 do
				local z = -22.4 + i * 3.2
				if math.abs(z) > 6 then add("Rib", side * 4.5, 9, z, 0.24, 10.2, 0.4, Kit.shade(paint, 0.86), { material = M.CorrodedMetal }) end
			end
			add("SlidingDoor", side * 4.55, 8.8, 0, 0.3, 9.6, 10.4, Kit.shade(paint, 1.18), { material = M.CorrodedMetal })
			for _, y in { 4.2, 13.6 } do add("DoorTrack", side * 4.66, y, 3, 0.3, 0.4, 20, Kit.shade(STEEL, 0.6), { material = M.Metal }) end
			for _, z in { -3.4, 3.4 } do add("Bar", side * 4.76, 8.8, z, 0.14, 9, 0.24, STEEL, { material = M.Metal }) end
		end
		words(add("Name", 0, 10.6, -14, 9.24, 2.4, 14, paint, { clear = 1 }), "LAKESIDE LINE", 50, rgb(230, 222, 204))
	end

	---------------------------------------------------------------- a tank car
	do
		local m, add, rod, truck, ends, base = car("Tanker", 48)
		truck(-16, 2)
		truck(16, 2)
		ends(23, 0)
		local paint = rgb(38, 40, 44)
		add("Sill", 0, 3.4, 0, 2.6, 0.9, 46, Kit.shade(paint, 1.2), { material = M.CorrodedMetal })
		rod("Barrel", 0, 8.6, 0, 41, 9.4, paint, { material = M.Metal, shadow = true })
		for _, z in { -20.4, 20.4 } do add("Cap", 0, 8.6, z, 9.3, 9.3, 9.3, paint, { shape = "Ball", material = M.Metal, shadow = true }) end
		for i = -2, 2 do rod("Band", 0, 8.6, i * 9, 0.4, 9.56, Kit.shade(paint, 1.5), { material = M.Metal }) end
		rod("Stripe", 0, 8.6, 0, 4, 9.5, rgb(214, 208, 192), { material = M.CorrodedMetal })
		Kit.post(m, base, 0, 13.9, 0, 1.6, 3, Kit.shade(paint, 1.3), { name = "Dome", material = M.Metal, solid = false, shadow = false })
		add("Platform", 0, 13.5, 0, 6.4, 0.2, 7, Kit.shade(BLACK, 1.6), { material = M.DiamondPlate })
		for _, x in { -3.2, 3.2 } do
			rod("PlatformRail", x, 15.6, 0, 7, 0.14, GOLD)
			for _, z in { -3.4, 0, 3.4 } do add("Stanchion", x, 14.6, z, 0.14, 2, 0.14, GOLD) end
			for k = 0, 7 do add("Rung", x * 1.5, 4.4 + k * 1.2, 0, 0.14, 0.14, 1.8, STEEL, { material = M.Metal }) end
		end
		words(add("Name", 0, 9.4, -12, 9.7, 2, 11, paint, { clear = 1 }), "LSDX 4417", 44, rgb(226, 222, 210))
	end

	---------------------------------------------------------------- a hopper, heaped with stone
	do
		local m, add, _, truck, ends = car("Hopper", 46)
		truck(-15.5, 2)
		truck(15.5, 2)
		ends(22, 0)
		local paint = rgb(64, 84, 72)
		add("Sill", 0, 3.6, 0, 3, 0.9, 44, Kit.shade(paint, 0.6), { material = M.CorrodedMetal })
		add("Body", 0, 9.2, 0, 8.8, 7.6, 43.6, paint, { material = M.CorrodedMetal, shadow = true })
		for _, z in { -8, 8 } do add("Chute", 0, 4.4, z, 7, 3.4, 9, Kit.shade(paint, 0.7), { material = M.CorrodedMetal }) end
		add("Rim", 0, 13, 0, 9.2, 0.6, 44, Kit.shade(paint, 1.2), { material = M.CorrodedMetal })
		for _, side in { -1, 1 } do
			for i = 0, 11 do add("Rib", side * 4.5, 9.1, -20 + i * 3.64, 0.4, 7.6, 0.5, Kit.shade(paint, 0.85), { material = M.CorrodedMetal }) end
		end
		for i = 0, 6 do add("Heap", (i % 2 - 0.5) * 1.2, 12.6, -18 + i * 6, 7.6, 3 + i % 3 * 0.7, 8.4, Kit.shade(rgb(120, 114, 106), 0.9 + i % 3 * 0.08), { shape = "Ball", material = M.Pebble }) end
		words(add("Name", 0, 10, 12, 9.4, 2, 11, paint, { clear = 1 }), "LSDX 803", 44, rgb(230, 226, 210))
	end

	---------------------------------------------------------------- containers, two high
	do
		local m, add, _, truck, ends = car("Stack", 48)
		truck(-18, 2)
		truck(18, 2)
		ends(23, 0)
		add("Well", 0, 3.3, 0, 9, 1.8, 46, Kit.shade(GOLD, 0.8), { material = M.CorrodedMetal })
		for level, paint in { rgb(42, 92, 118), rgb(168, 84, 40) } do
			local y = 6.4 + (level - 1) * 7.2
			add("Container", 0, y, 0, 8, 7, 39, paint, { material = M.CorrodedMetal, shadow = true })
			for _, side in { -1, 1 } do
				for i = 0, 25 do add("Ridge", side * 4.03, y, -18.6 + i * 1.49, 0.14, 6.2, 0.7, Kit.shade(paint, 0.88), { material = M.Metal }) end
				for _, z in { -19.3, 19.3 } do add("Corner", side * 3.85, y, z, 0.4, 7.1, 0.5, Kit.shade(paint, 0.7), { material = M.Metal }) end
				for _, dy in { -3.4, 3.4 } do add("Beam", side * 3.92, y + dy, 0, 0.3, 0.4, 39.2, Kit.shade(paint, 0.75), { material = M.Metal }) end
			end
		end
	end
	return train
end
