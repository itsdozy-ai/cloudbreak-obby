-- The road out of town for the getaway: asphalt and paint, guard rails, street lights,
-- poles and wires, signs, an overpass, the railroad crossing, and the woods beside it.
-- Where it runs is in src/shared/Highway.luau.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local Road = require("../src/shared/Highway")
local CFrame, Vector3, Enum = roblox.CFrame, roblox.Vector3, roblox.Enum
local rgb, M, part, post, within = Kit.rgb, Kit.M, Kit.part, Kit.post, Kit.within

local CONCRETE, STEEL, DARK = rgb(150, 148, 142), rgb(150, 155, 160), rgb(40, 42, 46)
local WHITE, YELLOW = rgb(226, 226, 220), rgb(214, 168, 52)

return function(Homes)
	local rng = Kit.random(4021)
	local all = Kit.group("Highway", nil, "Folder")
	local function group(name) return Kit.group(name, all) end

	-- A spot beside the road, facing the way you drive.
	local function spot(s, side, up)
		local x, y, z, turn = Road.at(s, side)
		return CFrame.new(x, y + (up or 0), z) * CFrame.Angles(0, -turn, 0)
	end
	local function land(s, side)
		local x, _, z, turn = Road.at(s, side)
		return CFrame.new(x, (Road.land(x, z)), z) * CFrame.Angles(0, -turn, 0)
	end
	local function ribbon(parent, name, from, to, side, up, wide, thick, color, extra)
		local o = table.clone(extra or {})
		o.name, o.solid, o.shadow = name, false, false
		return Kit.strip(parent, spot(from, side, up).Position, spot(to, side, up).Position, wide, thick, color, o)
	end
	local function round(parent, name, a, b, wide, color, material)
		local along = b - a
		return part(parent, { name = name, shape = "Cylinder", size = Vector3.new(along.Magnitude, wide, wide), color = color, material = material, solid = false, shadow = false,
			at = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0) })
	end
	local function words(on, face, text, color, size, density, font)
		local gui = Kit.sign(on, face, text, color, size, font)
		gui.PixelsPerStud = density
		gui.LightInfluence = 0.7
		return gui
	end

	---------------------------------------------------------------- the road itself
	local surface = group("Road")
	local STEP = 16
	for i = 0, Road.Length // STEP - 1 do
		local s = i * STEP
		ribbon(surface, "Asphalt", s, s + STEP, 0, i % 2 * 0.012, 39, 1, Kit.shade(rgb(70, 71, 75), rng(0.95, 1.05)), { over = 0.9, material = M.Asphalt })
		if math.abs(s + 8 - Road.Cross) > 22 then
			ribbon(surface, "Yellow", s, s + STEP, -17.2, 0.05, 0.5, 0.06, YELLOW, { over = 0.1 })
			ribbon(surface, "White", s, s + STEP, 17.2, 0.05, 0.5, 0.06, WHITE, { over = 0.1 })
		end
		-- Tar along the old cracks, and darker patches where it has been mended.
		if rng() < 0.4 then
			local side = rng(-14, 14)
			ribbon(surface, "Tar", s, s + rng(7, 15), side, 0.035, rng(0.2, 0.4), 0.04, rgb(38, 38, 41))
		end
		if rng() < 0.12 then
			ribbon(surface, "Patch", s, s + rng(6, 14), ({ -12, 0, 12 })[1 + math.floor(rng() * 3)] + rng(-1, 1), 0.03, rng(5, 9), 0.04, rgb(56, 57, 61), { material = M.Asphalt })
		end
	end
	-- By the houses it is an ordinary street, with one yellow pair down the middle.
	for s = 4720, Road.Length - STEP, STEP do
		for _, side in { -0.5, 0.5 } do ribbon(surface, "Yellow", s, s + STEP, side, 0.05, 0.4, 0.06, YELLOW, { over = 0.1 }) end
	end
	for s = 4, 4690, 40 do
		if math.abs(s + 5 - Road.Cross) > 30 then
			for _, side in { -6, 6 } do ribbon(surface, "Dash", s, s + 10, side, 0.05, 0.5, 0.06, WHITE) end
		end
	end

	---------------------------------------------------------------- guard rails
	local rails = group("Rails")
	for _, run in { { 260, 980, 1 }, { 760, 1500, -1 }, { 1660, 2380, 1 }, { 1820, 2300, -1 }, { 2620, 3300, -1 }, { 2900, 3560, 1 }, { 4240, 4700, -1 } } do
		local side = run[3] * 20.6
		for s = run[1], run[2] - STEP, STEP do
			local here, there = spot(s, side), spot(s + STEP, side)
			-- The two humps of a real one, and the web between them.
			for _, up in { 1.72, 2.36 } do round(rails, "Rail", here * Vector3.new(0, up, 0), there * Vector3.new(0, up, 0), 0.42, STEEL, M.Metal) end
			ribbon(rails, "Web", s, s + STEP, side + run[3] * 0.1, 2.5, 0.12, 0.92, Kit.shade(STEEL, 0.8), { material = M.Metal })
			part(rails, { name = "RailPost", size = Vector3.new(0.45, 4, 0.55), at = here * CFrame.new(run[3] * 0.45, 0.4, 0), color = rgb(116, 100, 84), material = M.Wood, solid = false, shadow = false })
			if s // STEP % 3 == 0 then part(rails, { name = "Glint", size = Vector3.new(0.1, 0.34, 0.34), at = here * CFrame.new(-run[3] * 0.26, 2.05, 0), color = run[3] < 0 and rgb(240, 180, 60) or rgb(236, 236, 230), material = M.Neon, solid = false, shadow = false }) end
		end
		-- The end that slopes into the ground.
		local first = spot(run[1], side)
		round(rails, "Rail", first * Vector3.new(0, 2, 0), first * Vector3.new(run[3] * 1.4, -0.6, 12), 0.5, STEEL, M.Metal)
	end

	---------------------------------------------------------------- street lights
	local lamps = group("Lamps")
	for i = 0, 36 do
		local s = 40 + i * 150
		if math.abs(s - Road.Cross) > 40 and math.abs(s - 2050) > 50 then
			local hand = i % 2 == 0 and 1 or -1
			local base = spot(s, hand * 23.4)
			post(lamps, base, 0, 0.1, 0, 1.6, 1.5, CONCRETE, { name = "Foot", material = M.Concrete, solid = false, shadow = false })
			post(lamps, base, 0, 7, 0, 14, 0.72, STEEL, { name = "Pole", material = M.Metal, solid = false, shadow = false })
			post(lamps, base, 0, 20, 0, 13, 0.52, STEEL, { name = "Pole", material = M.Metal, solid = false, shadow = false })
			local bend = { Vector3.new(0, 26.4, 0), Vector3.new(-hand * 1, 28.2, 0), Vector3.new(-hand * 3.4, 29.2, 0), Vector3.new(-hand * 7.4, 29.6, 0) }
			for k = 1, 3 do round(lamps, "Arm", base * bend[k], base * bend[k + 1], 0.4, STEEL, M.Metal) end
			local head = part(lamps, { name = "Head", size = Vector3.new(3.2, 0.5, 1.4), at = base * CFrame.new(-hand * 8.6, 29.55, 0), color = rgb(92, 96, 100), material = M.Metal, solid = false, shadow = false })
			local glass = part(lamps, { name = "Glow", size = Vector3.new(2.4, 0.14, 1), at = base * CFrame.new(-hand * 8.7, 29.26, 0), color = rgb(255, 214, 156), material = M.Neon, solid = false, shadow = false })
			local light = roblox.Instance.new("SpotLight")
			light.Color, light.Brightness, light.Range, light.Angle, light.Face, light.Shadows = rgb(255, 206, 142), 2.6, 60, 118, Enum.NormalId.Bottom, false
			light.Parent = glass
			head.Name = "Head"
		end
	end

	---------------------------------------------------------------- poles and wires
	local poles = group("Poles")
	local last
	for i = 0, 41 do
		local s = 90 + i * 132
		if math.abs(s - Road.Cross) < 30 then s -= 30 end
		local base = land(s, -36)
		local bark = Kit.shade(rgb(92, 76, 62), rng(0.85, 1.1))
		post(poles, base, 0, 16, 0, 36, 1, bark, { name = "Pole", material = M.Wood, solid = false, shadow = false })
		for _, up in { 32, 28.4 } do part(poles, { name = "Crossarm", size = Vector3.new(8.4, 0.5, 0.4), at = base * CFrame.new(0, up, 0.6), color = bark, material = M.Wood, solid = false, shadow = false }) end
		local tops = {}
		for _, x in { -3.7, 0, 3.7 } do
			post(poles, base, x, 32.6, 0.6, 0.8, 0.36, rgb(120, 134, 140), { name = "Insulator", material = M.Glass, solid = false, shadow = false })
			table.insert(tops, base * Vector3.new(x, 33, 0.6))
		end
		table.insert(tops, base * Vector3.new(0.6, 23, 0))
		if i % 3 == 1 then
			post(poles, base, 1.5, 26, 0, 3.4, 1.9, rgb(116, 122, 126), { name = "Can", material = M.Metal, solid = false, shadow = false })
			post(poles, base, 1.5, 27.9, 0, 0.4, 2.1, rgb(96, 102, 106), { name = "Can", material = M.Metal, solid = false, shadow = false })
		end
		if last then
			for k, from in last do
				local middle = (from + tops[k]) / 2 - Vector3.new(0, k == 4 and 3.4 or 2.6, 0)
				round(poles, "Wire", from, middle, k == 4 and 0.24 or 0.12, rgb(20, 20, 22))
				round(poles, "Wire", middle, tops[k], k == 4 and 0.24 or 0.12, rgb(20, 20, 22))
			end
		end
		last = tops
	end

	---------------------------------------------------------------- signs
	local signs = group("Signs")
	-- A board that faces the traffic, on one or two posts.
	local function board(s, side, up, wide, tall, color, posts)
		local base = land(s, side)
		local top = spot(s, side).Y - base.Y
		for i = 1, posts do
			local x = posts == 1 and 0 or (i == 1 and -1 or 1) * wide * 0.34
			post(signs, base, x, (top + up + tall / 2) / 2 - 1, -0.14, top + up + tall / 2 + 2, posts == 1 and 0.3 or 0.5, STEEL, { name = "SignPost", material = M.Metal, solid = false, shadow = false })
		end
		return base * CFrame.new(0, top + up, 0.1), part(signs, { name = "Board", size = Vector3.new(wide, tall, 0.12), at = base * CFrame.new(0, top + up, 0.1), color = color, solid = false, shadow = false })
	end
	for _, s in { 420, 2500, 4460 } do
		local at = board(s, 24, 7.4, 3.1, 3.9, rgb(24, 24, 26), 1)
		local face = part(signs, { name = "Face", size = Vector3.new(2.9, 3.7, 0.1), at = at * CFrame.new(0, 0, 0.06), color = rgb(232, 232, 228), solid = false, shadow = false })
		words(face, "Back", "SPEED\nLIMIT\n45", rgb(20, 20, 22), 58, 50, Enum.Font.GothamBold)
	end
	-- Arrows round the bends, on the outside.
	for s = 120, Road.Cross - 500, 56 do
		local _, _, _, a = Road.at(s)
		local _, _, _, b = Road.at(s + 60)
		if math.abs(b - a) > 0.17 then
			local right = b > a
			local _, plate = board(s, right and -24.4 or 24.4, 5, 2.4, 3, YELLOW, 1)
			words(plate, "Back", right and ">" or "<", rgb(24, 22, 18), 100, 34, Enum.Font.GothamBlack)
		end
	end
	-- Over the road: how far to home.
	do
		local frame = spot(1180, 0)
		for _, side in { -1, 1 } do
			post(signs, frame, side * 24.6, 11, 0, 25, 1.3, STEEL, { name = "Mast", material = M.Metal, solid = false })
		end
		for _, up in { 20.4, 23.2 } do
			for _, z in { -0.9, 0.9 } do round(signs, "Truss", frame * Vector3.new(-24.6, up, z), frame * Vector3.new(24.6, up, z), 0.4, STEEL, M.Metal) end
		end
		for i = -8, 8 do
			for _, z in { -0.9, 0.9 } do round(signs, "Truss", frame * Vector3.new(i * 2.9 - 1.4, 20.4, z), frame * Vector3.new(i * 2.9 + 1.4, 23.2, z), 0.22, STEEL, M.Metal) end
		end
		for _, sign in { { -9.4, 17, "HOME\n2 MILES" }, { 11, 15, "SNACKS\nNEXT EXIT  >" } } do
			local plate = part(signs, { name = "Guide", size = Vector3.new(sign[2], 7.6, 0.2), at = frame * CFrame.new(sign[1], 20.6, 1.4), color = rgb(222, 226, 222), solid = false, shadow = false })
			local face = part(signs, { name = "Face", size = Vector3.new(sign[2] - 0.4, 7.2, 0.2), at = plate.CFrame * CFrame.new(0, 0, 0.04), color = rgb(16, 92, 60), solid = false, shadow = false })
			words(face, "Back", sign[3], rgb(240, 244, 240), 60, 24, Enum.Font.GothamBold).LightInfluence = 0.35
		end
	end
	-- Two billboards, lit from below.
	for _, ad in { { 700, -46, "SWOOP", "RIDES HOME. NO QUESTIONS.", rgb(18, 26, 30), rgb(70, 214, 170) }, { 3000, 47, "SPADES NIGHT", "EVERY NIGHT. LAKESIDE GAZEBO.", rgb(112, 26, 34), rgb(244, 224, 180) } } do
		local base = land(ad[1], ad[2]) * CFrame.Angles(0, ad[2] < 0 and -0.3 or 0.3, 0)
		for _, x in { -9, 9 } do post(signs, base, x, 8, -0.6, 22, 1.1, rgb(96, 92, 88), { name = "Leg", material = M.Metal, solid = false }) end
		part(signs, { name = "Frame", size = Vector3.new(33, 13.6, 0.7), at = base * CFrame.new(0, 24.6, 0), color = rgb(60, 60, 62), material = M.Metal, solid = false })
		local face = part(signs, { name = "Poster", size = Vector3.new(32, 12.6, 0.1), at = base * CFrame.new(0, 24.6, 0.4), color = ad[5], solid = false, shadow = false })
		local gui = words(face, "Back", ad[3], ad[6], 96, 16, Enum.Font.GothamBlack)
		gui.LightInfluence = 0.25
		gui.TextLabel.Position, gui.TextLabel.Size = roblox.UDim2.fromScale(0, 0.08), roblox.UDim2.fromScale(1, 0.56)
		local small = gui.TextLabel:Clone()
		small.Name, small.Text, small.TextSize = "Small", ad[4], 26
		small.Position, small.Size = roblox.UDim2.fromScale(0, 0.64), roblox.UDim2.fromScale(1, 0.24)
		small.Parent = gui
		part(signs, { name = "Catwalk", size = Vector3.new(33, 0.3, 2.4), at = base * CFrame.new(0, 17.4, 1.4), color = rgb(84, 86, 88), material = M.DiamondPlate, solid = false, shadow = false })
		for _, x in { -10, 0, 10 } do
			round(signs, "Lamp", base * Vector3.new(x, 17.6, 2.4), base * Vector3.new(x, 18, 5), 0.24, DARK, M.Metal)
			local bulb = part(signs, { name = "Glow", size = Vector3.new(1.6, 0.4, 0.6), at = base * CFrame.new(x, 18.2, 5) * CFrame.Angles(math.rad(-40), 0, 0), color = rgb(255, 240, 210), material = M.Neon, solid = false, shadow = false })
			if x == 0 then Kit.light(bulb, rgb(255, 236, 204), 26, 1.6) end
		end
	end

	---------------------------------------------------------------- the overpass
	do
		local bridge = group("Overpass")
		local frame = spot(2050, 0)
		local add = within(bridge, frame, false)
		local rough = { material = M.Concrete }
		add("Deck", 0, 19.4, 0, 250, 1.6, 30, CONCRETE, table.clone(rough))
		for i = -2, 2 do add("Girder", 0, 17.5, i * 5.8, 214, 2.6, 1.2, rgb(92, 112, 104), { material = M.Metal }) end
		for _, z in { -1, 1 } do
			add("Parapet", 0, 21.6, z * 14.6, 250, 3, 0.8, Kit.shade(CONCRETE, 1.06), table.clone(rough))
			add("Lip", 0, 23.2, z * 14.6, 250, 0.3, 1.2, CONCRETE, table.clone(rough))
			for i = -12, 12 do post(bridge, frame, i * 10, 25.4, z * 14.6, 4.4, 0.2, STEEL, { name = "FencePost", material = M.Metal, solid = false, shadow = false }) end
			add("FenceRail", 0, 27.4, z * 14.6, 250, 0.16, 0.16, STEEL, { material = M.Metal, shadow = false })
			add("FenceRail", 0, 25.4, z * 14.6, 250, 0.1, 0.1, STEEL, { material = M.Metal, shadow = false })
		end
		for _, side in { -1, 1 } do
			for _, z in { -9, 0, 9 } do
				post(bridge, frame, side * 25.4, 7, z, 18, 3.2, CONCRETE, { name = "Column", material = M.Concrete, solid = false })
			end
			add("Cap", side * 25.4, 15.4, 0, 4, 2, 27, CONCRETE, table.clone(rough))
			-- The bank it sits on, stepping up to the hill.
			for i = 0, 5 do add("Bank", side * (72 + i * 11), 2 + i * 2.6 - 6, 0, 12, 12 + i * 5.2, 40 - i * 1.6, Kit.shade(CONCRETE, 0.9 + (i % 2) * 0.05), table.clone(rough)) end
		end
		words(add("Plate", 0, 17.6, 15.08, 12, 1.8, 0.1, rgb(226, 190, 60)), "Back", "CLEARANCE 16 FT", rgb(24, 22, 18), 34, 30, Enum.Font.GothamBold)
	end

	---------------------------------------------------------------- the railroad
	do
		local line = group("Railroad")
		local frame = spot(Road.Cross, 0)
		local add = within(line, frame, false)
		local flat = { shadow = false }
		local function plain(material) return { shadow = false, material = material } end
		add("Ballast", 0, -0.55, 0, Road.Portal * 2 + 8, 0.7, 13, rgb(112, 108, 104), plain(M.Cobblestone))
		for i = -28, 28 do
			if math.abs(i * 4) > 20 then add("Tie", i * 4, -0.12, 0, 1.1, 0.4, 8.6, Kit.shade(rgb(74, 60, 50), rng(0.85, 1.15)), plain(M.Wood)) end
		end
		for _, z in { -2.2, 2.2 } do
			add("RailBase", 0, 0.1, z, Road.Portal * 2 + 8, 0.12, 0.7, rgb(92, 72, 60), plain(M.CorrodedMetal))
			add("RailHead", 0, 0.24, z, Road.Portal * 2 + 8, 0.2, 0.32, rgb(186, 188, 192), plain(M.Metal))
		end
		for _, z in { { 0, 3.6 }, { -4.4, 3.6 }, { 4.4, 3.6 } } do
			for i = -2, 2 do add("Panel", i * 7.8, 0.02, z[1], 7.6, 0.4, z[2], Kit.shade(rgb(126, 124, 120), rng(0.92, 1.06)), plain(M.Concrete)) end
		end
		add("StopLine", 0, -0.02, 22, 34, 0.12, 1.6, WHITE, flat)
		for _, side in { -1, 1 } do
			-- Where the tracks go into the hills.
			local portal = frame * CFrame.new(side * (Road.Portal + 2), 0, 0)
			local put = within(line, portal, false)
			for _, z in { -1, 1 } do put("Portal", 0, 9, z * 11, 5, 26, 7, CONCRETE, { material = M.Concrete }) end
			put("Portal", 0, 23.4, 0, 5, 7, 29, CONCRETE, { material = M.Concrete })
			put("Lip", -side * 2.7, 20.3, 0, 0.8, 1, 17, Kit.shade(CONCRETE, 1.1), { material = M.Concrete })
			put("Dark", side * 1.4, 9, 0, 0.6, 24, 16, rgb(4, 4, 5), flat)
			-- The signal: crossed boards, two lamps, and an arm that comes down.
			local mast = frame * CFrame.new(side * 23, 0, 15.6)
			local lift = Kit.group("Signal", line)
			local on = within(lift, mast, false)
			post(lift, mast, 0, 0.5, 0, 1.4, 2.6, CONCRETE, { name = "Foot", material = M.Concrete, solid = false, shadow = false })
			post(lift, mast, 0, 8, 0, 16, 0.56, STEEL, { name = "Mast", material = M.Metal, solid = false })
			for _, lean in { -1, 1 } do on("Cross", 0, 14.4, 0.4 + lean * 0.04, 6.6, 1.15, 0.12, rgb(236, 236, 232), { shadow = false, turn = CFrame.Angles(0, 0, lean * math.rad(45)) }) end
			on("Bracket", 0, 10.6, 0.3, 4.6, 0.3, 0.3, DARK, flat)
			for _, x in { -1, 1 } do
				local lens = post(lift, mast * CFrame.new(x * 1.9, 10.6, 0.7) * CFrame.Angles(math.rad(90), 0, 0), 0, 0, 0, 0.3, 1.3, rgb(255, 40, 36), { name = x < 0 and "LampA" or "LampB", solid = false, shadow = false })
				Kit.light(lens, rgb(255, 40, 36), 26, 2)
				post(lift, mast * CFrame.new(x * 1.9, 10.6, 0.45) * CFrame.Angles(math.rad(90), 0, 0), 0, 0, 0, 0.3, 2.5, rgb(18, 18, 20), { name = "Shade", solid = false, shadow = false })
				post(lift, mast * CFrame.new(x * 1.9, 11.3, 0.95) * CFrame.Angles(math.rad(90), 0, 0), 0, 0, 0, 0.9, 1.5, rgb(18, 18, 20), { name = "Hood", solid = false, shadow = false }).Transparency = 1
			end
			on("Box", 0, 4.6, 0.9, 1.6, 2, 1.8, rgb(176, 180, 182), { material = M.Metal, shadow = false })
			-- The arm, lying flat; the game swings it up about its hinge.
			lift:SetAttribute("Hinge", Vector3.new(mast.X, mast.Y + 4.6, mast.Z + 1.9))
			lift:SetAttribute("Side", side)
			for i = 0, 6 do
				on("Arm", -side * (1.6 + i * 3), 4.6, 1.9, 3, 0.5, 0.22, i % 2 == 0 and rgb(224, 224, 218) or rgb(206, 34, 34), flat)
			end
			for i = 0, 2 do
				on("Arm", -side * (5 + i * 7), 4.98, 1.9, 0.4, 0.3, 0.4, rgb(255, 50, 44), { shadow = false, material = M.Neon })
			end
			on("Arm", side * 1.8, 4.6, 1.9, 2.6, 1.4, 0.7, DARK, { shadow = false, material = M.Metal })
		end
		-- The round yellow warning on the way there, on both sides.
		for _, side in { -24, 24 } do
			local at = board(Road.Cross - 300, side, 7, 0.4, 0.4, DARK, 1)
			local face = post(signs, at * CFrame.new(0, 0, 0.16) * CFrame.Angles(math.rad(90), 0, 0), 0, 0, 0, 0.12, 4.4, YELLOW, { name = "Disc", solid = false, shadow = false })
			for _, lean in { -1, 1 } do part(signs, { name = "Bar", size = Vector3.new(4.2, 0.4, 0.04), at = at * CFrame.new(0, 0, 0.26 + lean * 0.01) * CFrame.Angles(0, 0, lean * math.rad(45)), color = rgb(22, 22, 20), solid = false, shadow = false }) end
			for _, x in { -1.35, 1.35 } do
				local letter = part(signs, { name = "Letter", size = Vector3.new(1, 1.2, 0.04), at = at * CFrame.new(x, 0, 0.26), color = YELLOW, solid = false, shadow = false })
				words(letter, "Back", "R", rgb(22, 22, 20), 54, 50, Enum.Font.GothamBlack)
			end
			face.Name = "Disc"
		end
	end

	---------------------------------------------------------------- places out there
	local places = group("Places")
	for i, home in { { 560, 104, 24 }, { 1420, -98, -20 }, { 1560, 106, 160 }, { 2440, -104, 30 }, { 3260, 100, 80 }, { 4560, -98, 12 }, { 4860, -92, 200 }, { 5230, 96, 170 }, { 5250, -90, 14 } } do
		local at = land(home[1], home[2])
		Homes.plain(places, { x = at.X, z = at.Z, base = at.Y - 1, eave = at.Y + 17, ridge = at.Y + 26, long = 40 + i % 3 * 8, deep = 26, turn = home[3] })
	end
	-- A barn and its silo.
	do
		local at = land(3440, 88) * CFrame.Angles(0, math.rad(64), 0)
		local add = within(places, at, false)
		local red = rgb(112, 38, 32)
		add("Barn", 0, 7, 0, 44, 18, 30, red, { material = M.WoodPlanks })
		Kit.gable(places, at * CFrame.new(0, 16, 0), 47, 34, 13, rgb(84, 84, 88), M.CorrodedMetal, { solid = false })
		for _, x in { -1, 1 } do add("BarnDoor", x * 3.2, 5.6, -15.1, 6, 12, 0.3, rgb(226, 222, 212), { material = M.WoodPlanks, shadow = false }) end
		local lamp = add("Glow", 0, 14, -15.6, 1, 0.7, 0.8, rgb(255, 214, 150), { material = M.Neon, shadow = false })
		Kit.light(lamp, rgb(255, 206, 142), 34, 1.6)
		post(places, at, 32, 14, 4, 34, 13, rgb(156, 156, 152), { name = "Silo", material = M.Concrete, solid = false })
		part(places, { name = "SiloTop", shape = "Ball", size = Vector3.new(13, 13, 13), at = at * CFrame.new(32, 31, 4), color = rgb(172, 176, 180), material = M.Metal, solid = false })
	end

	---------------------------------------------------------------- the woods
	local woods = group("Woods")
	local planted = 0
	local function plant(s, side, near)
		local x, y, z = land(s, side):GetComponents()
		if math.abs(s - Road.Cross) < 24 and math.abs(side) < Road.Portal + 10 then return end
		if math.abs(s - 2050) < 30 then return end
		for _, b in { { 700, -46, 24 }, { 3000, 47, 24 }, { 560, 104, 34 }, { 1420, -98, 34 }, { 1560, 106, 34 }, { 2440, -104, 34 }, { 3260, 100, 34 }, { 4560, -98, 34 }, { 4860, -92, 34 }, { 5230, 96, 34 }, { 5250, -90, 34 }, { Road.House[1], Road.House[2], 52 }, { 3440, 88, 46 } } do
			if math.abs(s - b[1]) < b[3] and math.abs(side - b[2]) < b[3] + 6 then return end
		end
		local tall = rng(24, 46)
		Homes.tree(woods, { x, z, y - 0.6, tall, tall * rng(0.42, 0.6) }, near)
		planted += 1
	end
	for _, hand in { -1, 1 } do
		-- Thick in some places and open in others.
		for s = 10, Road.Length - 10, 24 do
			local thick = math.noise(s / 260, hand * 5.3, 2.2) + 0.55
			if rng() < thick then plant(s + rng(-9, 9), hand * rng(42, 62), rng() < 0.3) end
			if rng() < 0.62 then plant(s + rng(-9, 9), hand * rng(70, 92), false) end
			if rng() < 0.9 then plant(s + rng(-9, 9), hand * rng(98, 128), false) end
		end
	end
	-- Bushes along the ditch.
	for s = 30, Road.Length - 30, 34 do
		local hand = rng() < 0.5 and -1 or 1
		if math.abs(s - Road.Cross) > 40 and math.abs(s - Road.House[1]) > 60 and rng() < 0.7 then
			local at = land(s, hand * rng(29, 40))
			local wide = rng(3, 6)
			for _ = 1, 3 do
				part(woods, { name = "Bush", shape = "Ball", size = Vector3.new(wide, wide, wide) * rng(0.6, 1), at = at * CFrame.new(rng(-2, 2), wide * 0.2, rng(-2, 2)), color = Kit.shade(rgb(66, 88, 48), rng(0.8, 1.15)), material = M.LeafyGrass, solid = false, shadow = false })
			end
		end
	end
	require("./train")(all)
	require("./safehouse")(all, spot(Road.House[1], Road.House[2]) * CFrame.new(0, -0.4, 0) * CFrame.Angles(0, math.pi / 2, 0), Homes)
	print(planted .. " trees along the road out of town")
	return all
end
