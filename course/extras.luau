-- Builds the floating concert, the squirrel's plane, the Draco and the street
-- scenery on The Block. The concert and the plane are plain parts with
-- attributes; src/client/Show.luau and Squirrel.luau bring them to life.

local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local rgb = Color3.fromRGB

return function(part, disc, label, rng, themes)
	local Extras = {}

	local function model(name, parent)
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = parent
		return m
	end
	local function face(head)
		local decal = Instance.new("Decal")
		decal.Name = "Face"
		decal.Texture = "rbxasset://textures/face.png"
		decal.Face = Enum.NormalId.Front
		decal.Parent = head
	end

	-- A blocky person, feet at y = 0, facing -Z. Joint says which limb a part
	-- belongs to, and Pivot is where that limb turns.
	local function person(parent, name, at, turn, scale, zone, style)
		local root = CFrame.new(at) * CFrame.Angles(0, turn, 0)
		local figure = model(name, parent)
		for key, value in { At = at, Turn = turn, Scale = scale, Zone = zone, Style = style } do figure:SetAttribute(key, value) end
		figure:AddTag("Dancer")
		return function(joint, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			props.name = props.name or joint
			props.size = Vector3.new(sx, sy, sz) * scale
			props.cframe = root * CFrame.new(Vector3.new(x, y, z) * scale) * (props.turn or CFrame.new())
			props.color, props.collide, props.shadow, props.parent = color, false, false, figure
			props.attributes = { Joint = joint }
			return part(props)
		end
	end

	function Extras.concert(parent)
		local show = model("Concert", parent)
		show:AddTag("Concert")
		local dark, trim = rgb(30, 30, 48), rgb(74, 78, 112)
		local function solid(name, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			props.name, props.size, props.cframe = name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z) * (props.turn or CFrame.new())
			props.color, props.collide, props.shadow, props.parent = color, false, false, show
			return part(props)
		end
		local function round(name, y, z, height, radius, color, material)
			return disc({ name = name, height = height, radius = radius, cframe = CFrame.new(0, y, z), color = color, material = material, collide = false, shadow = false, parent = show })
		end

		round("Deck", -1, 0, 2, 30, trim)
		round("Rim", -1.2, 0, 0.8, 30.6, rgb(255, 209, 82), Enum.Material.Neon):AddTag("ShowLight")
		round("Hull", -4, 0, 4, 25, dark)
		round("Hull", -8, 0, 4, 17, dark)
		round("Hull", -11.5, 0, 3, 9, dark)
		round("Thruster", -13.6, 0, 1.4, 6, rgb(96, 240, 230), Enum.Material.Neon):AddTag("ShowLight")

		solid("Riser", 0, 2, 14, 36, 4, 16, dark)
		solid("RiserEdge", 0, 3.7, 5.9, 36, 0.6, 0.3, rgb(255, 209, 82), { material = Enum.Material.Neon, tags = { "ShowLight" } })
		solid("Screen", 0, 13.5, 22.4, 34, 19, 1, rgb(16, 16, 30))
		for i = 1, 14 do
			solid("ScreenBar", -16.9 + i * 2.25, 9, 21.7, 1.5, 6, 0.3, themes[(i - 1) % 6 + 1].accent,
				{ material = Enum.Material.Neon, tags = { "ShowBar" }, attributes = { Index = i } })
		end
		for _, side in { -1, 1 } do
			solid("Tower", side * 19.4, 13, 14, 1.6, 26, 1.6, trim)
			for i, height in { 3.4, 9.2, 14 } do
				local size = 7 - i
				solid("Speaker", side * 23, height + (i == 1 and 0 or -0.4), 12.5, size, size, 5, dark)
				part({ name = "Cone", shape = Enum.PartType.Cylinder, size = Vector3.new(0.4, size * 0.66, size * 0.66),
					cframe = CFrame.new(side * 23, height + (i == 1 and 0 or -0.4), 9.9) * CFrame.Angles(0, math.rad(90), 0),
					color = rgb(120, 126, 160), collide = false, shadow = false, parent = show })
			end
		end
		solid("Beam", 0, 26.4, 14, 42, 1.6, 1.6, trim)
		local sign = solid("Sign", 0, 29.4, 14, 26, 4.4, 0.8, dark)
		label(sign, Enum.NormalId.Front, "CLOUDBREAK LIVE", rgb(255, 209, 82), 130)
		for i = 1, 5 do
			local x = -20 + i * 6.7
			solid("Lamp", x, 25, 13.4, 1.6, 1.6, 1.6, rgb(255, 246, 226), { material = Enum.Material.Neon })
			-- A shaft of light that swings from its lamp.
			solid("LightShaft", x, 12.5, 13.4, 1.8, 25, 1.8, themes[(i - 1) % 6 + 1].accent,
				{ material = Enum.Material.Neon, transparency = 0.8, tags = { "ShowShaft" }, attributes = { Index = i } })
		end

		-- The rapper: hoodie, cap turned back, shades, chain and mic.
		local skin, hoodie, gold = rgb(124, 78, 54), rgb(232, 64, 72), rgb(255, 200, 60)
		local add = person(show, "Rapper", Vector3.new(0, 4, 10.5), 0, 2.3, 1, "Rapper")
		for _, side in { -1, 1 } do
			add("Body", side * 0.52, 1.2, 0, 0.94, 1.8, 1, rgb(48, 58, 96), { name = "Leg" })
			add("Body", side * 0.52, 0.25, -0.16, 1.02, 0.5, 1.5, rgb(250, 250, 250), { name = "Shoe" })
			add(side < 0 and "ArmL" or "ArmR", side * 1.45, 3.1, 0, 0.86, 1.7, 0.9, hoodie, { name = "Sleeve" })
			add(side < 0 and "ArmL" or "ArmR", side * 1.45, 2, 0, 0.7, 0.55, 0.74, skin, { name = "Hand" })
		end
		add("Body", 0, 3, 0, 2.1, 2, 1.15, hoodie, { name = "Hoodie" })
		add("Body", 0, 3.98, 0.42, 1.6, 0.5, 0.7, rgb(196, 44, 56), { name = "Hood" })
		for i = -3, 3 do
			add("Body", i * 0.2, 3.35 + math.abs(i) * 0.17, -0.63, 0.17, 0.17, 0.1, gold, { name = "Chain", material = Enum.Material.Neon })
		end
		add("Body", 0, 3.1, -0.66, 0.42, 0.42, 0.12, gold, { name = "Medallion", material = Enum.Material.Neon })
		face(add("Head", 0, 4.72, 0, 1.35, 1.35, 1.3, skin, { name = "Head" }))
		add("Head", 0, 4.86, -0.7, 1.24, 0.34, 0.14, rgb(14, 14, 20), { name = "Shades" })
		add("Head", 0, 5.42, 0.02, 1.46, 0.5, 1.42, rgb(28, 32, 54), { name = "Cap" })
		add("Head", 0, 5.24, 0.98, 1.1, 0.14, 0.8, rgb(28, 32, 54), { name = "CapBrim" })
		add("Head", 0.42, 4.14, -1.36, 0.28, 0.28, 0.9, rgb(40, 40, 50), { name = "Mic", turn = CFrame.Angles(math.rad(-24), math.rad(16), 0) })
		add("Head", 0.28, 4.36, -0.96, 0.52, 0.52, 0.52, rgb(200, 204, 220), { name = "MicHead", shape = Enum.PartType.Ball })

		-- The DJ, up on a box behind the turntables.
		solid("Box", 0, 5, 18.4, 11, 2, 6, trim)
		solid("Booth", 0, 6.4, 15.4, 12, 4.8, 1.8, dark)
		solid("BoothStrip", 0, 7.2, 14.4, 11, 0.5, 0.2, rgb(255, 84, 170), { material = Enum.Material.Neon, tags = { "ShowLight" } })
		label(solid("BoothSign", 0, 5.9, 14.45, 9, 1.7, 0.1, dark), Enum.NormalId.Front, "DJ NIMBUS", rgb(255, 255, 255), 64, Enum.Font.PermanentMarker)
		for _, side in { -1, 1 } do
			for i, layer in { { 1.7, rgb(20, 20, 26) }, { 0.6, rgb(255, 84, 170) } } do
				disc({ name = "Record", height = 0.14 + i * 0.08, radius = layer[1], cframe = CFrame.new(side * 3.4, 8.9, 15.4), color = layer[2], collide = false, shadow = false, parent = show })
			end
		end
		local dj = person(show, "DJ", Vector3.new(0, 6, 18), 0, 1.9, 1, "DJ")
		local djSkin = rgb(92, 58, 42)
		dj("Body", 0, 1, 0, 1.9, 2, 1, rgb(36, 38, 52), { name = "Jeans" })
		dj("Body", 0, 3, 0, 2.1, 2, 1.1, rgb(255, 196, 60), { name = "Jersey" })
		label(dj("Body", 0, 3.1, -0.56, 1.5, 1.3, 0.06, rgb(255, 196, 60), { name = "Number" }), Enum.NormalId.Front, "94", rgb(28, 32, 54), 110)
		for _, side in { -1, 1 } do
			local arm = side < 0 and "ArmL" or "ArmR"
			dj(arm, side * 1.43, 3.6, 0, 0.86, 0.9, 0.9, rgb(255, 196, 60), { name = "Sleeve" })
			dj(arm, side * 1.43, 2.6, 0, 0.72, 1.4, 0.76, djSkin, { name = "Arm" })
			dj("Head", side * 0.78, 4.75, 0, 0.3, 0.8, 0.8, rgb(24, 24, 30), { name = "Headphone" })
		end
		face(dj("Head", 0, 4.7, 0, 1.3, 1.3, 1.3, djSkin))
		dj("Head", 0, 5.45, 0, 1.75, 0.24, 0.4, rgb(24, 24, 30), { name = "Band" })
		dj("Head", 0, 5.36, 0.05, 1.4, 0.4, 1.36, rgb(28, 22, 22), { name = "Fade" })

		-- Two breakdancers on the floor in front of the stage.
		for _, side in { -1, 1 } do
			local mat = side < 0 and rgb(96, 240, 230) or rgb(255, 84, 170)
			disc({ name = "Mat", height = 0.12, radius = 4.6, cframe = CFrame.new(side * 9.5, 0.06, 0.6), color = rgb(24, 24, 38), collide = false, shadow = false, parent = show })
			disc({ name = "MatEdge", height = 0.08, radius = 4.9, cframe = CFrame.new(side * 9.5, 0.04, 0.6), color = mat, material = Enum.Material.Neon, collide = false, shadow = false, parent = show })
			local b = person(show, "Breaker", Vector3.new(side * 9.5, 0, 0.6), 0, 1.4, 1, "Break")
			local tone = side < 0 and rgb(150, 98, 66) or rgb(224, 172, 124)
			for _, leg in { -1, 1 } do
				b("Body", leg * 0.52, 1.1, 0, 0.92, 1.8, 0.95, side < 0 and rgb(230, 50, 60) or rgb(48, 110, 214), { name = "Track" })
				b("Body", leg * 0.52, 0.22, -0.14, 0.98, 0.44, 1.3, rgb(250, 250, 250), { name = "Shoe" })
				b(leg < 0 and "ArmL" or "ArmR", leg * 1.42, 3, 0, 0.8, 2, 0.8, side < 0 and rgb(230, 50, 60) or rgb(48, 110, 214))
			end
			b("Body", 0, 3, 0, 2, 2, 1, side < 0 and rgb(230, 50, 60) or rgb(48, 110, 214), { name = "TrackTop" })
			b("Body", 0, 3, -0.52, 0.2, 2, 0.06, rgb(250, 250, 250), { name = "Zip" })
			face(b("Head", 0, 4.7, 0, 1.3, 1.3, 1.3, tone))
			b("Head", 0, 5.32, 0, 1.44, 0.5, 1.44, rgb(250, 250, 250), { name = "BucketHat" })
			b("Head", 0, 5.1, 0, 2, 0.14, 2, rgb(250, 250, 250), { name = "Brim" })
		end

		-- The crowd, facing the rapper. More of them turn up in each zone.
		local skins = { rgb(255, 214, 178), rgb(224, 172, 124), rgb(164, 108, 72), rgb(108, 70, 50), rgb(242, 194, 150) }
		local shirts = { rgb(255, 209, 82), rgb(94, 172, 255), rgb(255, 122, 92), rgb(96, 222, 190), rgb(190, 130, 255), rgb(250, 250, 250), rgb(255, 130, 190) }
		local hairs = { rgb(38, 28, 26), rgb(96, 60, 36), rgb(232, 190, 96), rgb(180, 72, 44), rgb(90, 90, 104) }
		local function pick(list) return list[1 + math.floor(rng() * #list)] end
		local spots = {}
		for row = 1, 4 do
			local count = ({ 9, 8, 7, 4 })[row]
			for i = 1, count do
				table.insert(spots, { x = (i - (count + 1) / 2) * 5 + (rng() - 0.5) * 1.6, z = -0.5 - row * 5.4 + (rng() - 0.5) * 1.6 })
			end
		end
		for i, spot in spots do
			local zone = i <= 9 and 1 or i <= 14 and 2 or i <= 18 and 3 or i <= 22 and 4 or i <= 25 and 5 or 6
			local fan = person(show, "Fan", Vector3.new(spot.x, 0, spot.z), math.pi + (rng() - 0.5) * 0.4, 1.2 + rng() * 0.3, zone, ({ "Wave", "Fist", "Clap" })[i % 3 + 1])
			local tone, shirt = pick(skins), pick(shirts)
			fan("Body", 0, 1, 0, 1.9, 2, 0.95, pick({ rgb(48, 58, 96), rgb(70, 70, 82), rgb(120, 92, 66) }), { name = "Legs" })
			fan("Body", 0, 3, 0, 2, 2, 1, shirt, { name = "Shirt" })
			fan("ArmL", -1.42, 3, 0, 0.8, 2, 0.8, tone)
			fan("ArmR", 1.42, 3, 0, 0.8, 2, 0.8, tone)
			face(fan("Head", 0, 4.7, 0, 1.3, 1.3, 1.3, tone))
			fan("Head", 0, 5.1, 0.12, 1.44, 0.95, 1.44, pick(hairs), { name = "Hair" })
			if i % 3 == 0 then -- a snapback, brim forward
				local cap = pick(shirts)
				fan("Head", 0, 5.46, 0.04, 1.54, 0.5, 1.54, cap, { name = "Cap" })
				fan("Head", 0, 5.28, -1, 1.2, 0.12, 0.7, cap, { name = "CapBrim" })
			end
			if i % 4 == 0 then
				fan("ArmR", 1.42, 1.3, 0, 0.26, 1.9, 0.26, themes[i % 3 + 2].accent, { name = "GlowStick", material = Enum.Material.Neon })
			end
		end
		return show
	end

	-- A tiny red biplane and its pilot. Origin in the middle, nose towards -Z.
	function Extras.squirrel(parent)
		local plane = model("SquirrelPlane", parent)
		plane:AddTag("SquirrelPlane")
		local red, deep, cream = rgb(214, 40, 44), rgb(150, 24, 34), rgb(255, 240, 214)
		local fur, tan, leather = rgb(176, 98, 46), rgb(244, 208, 160), rgb(92, 56, 36)
		local ball, tube = Enum.PartType.Ball, Enum.PartType.Cylinder
		local along, across = CFrame.Angles(0, math.rad(90), 0), CFrame.new()
		local function add(name, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			props.name, props.size, props.cframe = name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z) * (props.turn or CFrame.new())
			props.color, props.collide, props.shadow, props.parent = color, false, false, plane
			return part(props)
		end
		add("Fuselage", 0, 0, -0.6, 7, 2.9, 2.9, red, { shape = tube, turn = along })
		add("Tail", 0, 0.25, 4.2, 1.5, 1.6, 3.6, red)
		add("Cowl", 0, 0, -4.3, 0.9, 3.1, 3.1, deep, { shape = tube, turn = along })
		add("Spinner", 0, 0, -4.9, 1, 1, 1, cream, { shape = ball })
		add("Propeller", 0, 0, -5.1, 0.5, 6, 0.16, rgb(70, 50, 40), { attributes = { Joint = "Propeller" } })
		add("WingLow", 0, -1.1, -1.4, 13, 0.3, 2.6, red)
		add("WingTop", 0, 2.6, -1.8, 14, 0.3, 2.6, red)
		for _, side in { -1, 1 } do
			add("WingStripe", side * 5, 2.63, -1.8, 1, 0.32, 2.64, cream)
			add("WingStripe", side * 5, -1.07, -1.4, 1, 0.32, 2.64, cream)
			add("Strut", side * 4.2, 0.75, -2.2, 0.24, 3.6, 0.24, cream)
			add("Strut", side * 4.2, 0.75, -1, 0.24, 3.6, 0.24, cream)
			add("Gun", side * 2.6, -0.7, -3, 0.5, 0.5, 2.6, rgb(60, 60, 72))
			add("Muzzle", side * 2.6, -0.7, -4.5, 0.7, 0.7, 0.7, rgb(255, 62, 36), { shape = ball, material = Enum.Material.Neon, attributes = { Joint = "Muzzle" } })
			add("Wheel", side * 1.5, -2.6, -2.4, 0.5, 1.4, 1.4, rgb(36, 36, 44), { shape = tube, turn = across })
			add("Leg", side * 1.3, -1.8, -2.4, 0.24, 1.4, 0.24, cream)
		end
		add("TailWing", 0, 0.6, 5.4, 5, 0.26, 1.5, red)
		add("Fin", 0, 1.7, 5.5, 0.26, 2.2, 1.6, red)
		add("FinStripe", 0, 2.1, 5.5, 0.3, 0.5, 1.64, cream)

		-- The pilot: leather flying cap, goggles, scarf and a proud tail.
		add("Seat", 0, 1.35, 1.2, 2, 0.5, 2.2, leather)
		add("Chest", 0, 1.9, 1.1, 1.7, 1.8, 1.4, rgb(118, 74, 44), { shape = ball })
		add("Head", 0, 3.6, 0.9, 2.3, 2.3, 2.3, fur, { shape = ball })
		add("Muzzleface", 0, 3.2, -0.06, 1.2, 1.2, 1.2, tan, { shape = ball })
		add("Nose", 0, 3.45, -0.66, 0.36, 0.36, 0.36, rgb(40, 26, 24), { shape = ball })
		add("Teeth", 0, 2.72, -0.52, 0.4, 0.42, 0.14, rgb(255, 255, 250))
		add("Cap", 0, 3.98, 1.16, 2.5, 2.5, 2.5, leather, { shape = ball })
		add("CapBand", 0, 4.15, 0.62, 2.36, 0.26, 1.9, rgb(66, 40, 28))
		for _, side in { -1, 1 } do
			add("CapFlap", side * 1.14, 3.1, 1, 0.3, 1.3, 1, leather)
			add("Ear", side * 0.82, 5.25, 1.3, 0.5, 1, 0.4, fur, { turn = CFrame.Angles(0, 0, side * -0.25) })
			add("GoggleRim", side * 0.5, 3.95, -0.08, 0.34, 0.98, 0.98, rgb(226, 176, 72), { shape = tube, turn = along })
			add("Goggle", side * 0.5, 3.95, -0.2, 0.3, 0.74, 0.74, rgb(150, 226, 255), { shape = tube, turn = along, material = Enum.Material.Neon })
			add("Paw", side * 0.7, 2.1, 0.1, 0.55, 0.55, 0.55, fur, { shape = ball })
		end
		add("Scarf", 0, 2.55, 1, 1.7, 0.5, 1.6, cream)
		for i = 1, 3 do
			add("ScarfEnd", 0.7, 2.6, 1.6 + i * 0.95, 0.5, 0.12, 1, cream, { attributes = { Joint = "Scarf", Index = i } })
		end
		for i, puff in { { 2.2, 2.6, 1.7 }, { 3.4, 3.1, 2 }, { 4.8, 3.1, 2.2 }, { 5.9, 2.4, 1.8 } } do
			add("TailPuff", -0.1, puff[1], puff[2], puff[3], puff[3], puff[3], i == 4 and tan or fur, { shape = ball })
		end
		return plane
	end

	-- The Draco: a stubby AK pistol with wood furniture and a curved magazine.
	-- Held at the Handle, barrel towards -Z. Metal parts turn gold later on.
	function Extras.draco()
		local gun = Instance.new("Tool")
		gun.Name = "Draco"
		gun.CanBeDropped = false
		gun.ManualActivationOnly = true
		gun.RequiresHandle = true
		local steel, black, wood = rgb(58, 60, 70), rgb(30, 31, 38), rgb(156, 86, 40)
		local tube, along = Enum.PartType.Cylinder, CFrame.Angles(0, math.rad(90), 0)
		local handle
		local function add(name, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			local metal = color ~= wood and color ~= black
			props.name, props.size, props.cframe = name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z) * (props.turn or CFrame.new())
			props.color, props.collide, props.shadow, props.parent = color, false, true, gun
			props.material = props.material or (color == wood and Enum.Material.Wood or Enum.Material.Metal)
			props.attributes = metal and { Metal = true } or nil
			local p = part(props)
			p.Anchored, p.Massless, p.CanQuery = false, true, false
			if handle then
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = handle, p
				weld.C0 = handle.CFrame:ToObjectSpace(p.CFrame)
				weld.Parent = p
			else
				handle = p
			end
			return p
		end
		local lean = function(degrees) return CFrame.Angles(math.rad(degrees), 0, 0) end
		add("Handle", 0, 0, 0, 0.26, 0.6, 0.3, black, { transparency = 1 })
		add("Grip", 0, 0, 0.06, 0.3, 0.82, 0.4, wood, { turn = lean(-16) })
		add("Receiver", 0, 0.56, -0.5, 0.4, 0.5, 1.7, steel)
		add("DustCover", 0, 0.82, -0.42, 0.34, 0.2, 1.5, steel)
		add("EndCap", 0, 0.58, 0.38, 0.34, 0.46, 0.1, black)
		add("Bolt", 0.27, 0.68, -0.6, 0.2, 0.1, 0.12, steel)
		add("TriggerGuard", 0, 0.16, -0.44, 0.1, 0.07, 0.52, black)
		add("Trigger", 0, 0.26, -0.38, 0.08, 0.2, 0.08, black, { turn = lean(14) })
		add("Handguard", 0, 0.5, -1.8, 0.46, 0.42, 0.95, wood)
		add("GasTube", 0, 0.8, -1.76, 0.32, 0.24, 0.8, wood)
		add("RearSight", 0, 0.95, -1.24, 0.22, 0.14, 0.26, black)
		add("Barrel", 0, 0.54, -2.6, 0.9, 0.18, 0.18, steel, { shape = tube, turn = along })
		add("GasBlock", 0, 0.68, -2.42, 0.2, 0.42, 0.24, black)
		add("FrontSight", 0, 0.92, -2.78, 0.1, 0.5, 0.16, black)
		add("Muzzle", 0, 0.54, -3.12, 0.4, 0.28, 0.28, black, { shape = tube, turn = along })
		for i, m in { { 0.1, -0.98, -8 }, { -0.28, -1.1, -20 }, { -0.62, -1.28, -34 }, { -0.92, -1.52, -48 } } do
			add("Magazine", 0, m[1], m[2], 0.28, 0.46, 0.52, i % 2 == 1 and steel or black, { turn = lean(-m[3]) })
		end
		return gun
	end

	-- Street scenery around the checkpoints of The Block, and a boombox by the
	-- start. `fits(centre, radius)` says whether a spot is clear of the course.
	function Extras.street(map, frames, startFrame, fits)
		local street = Instance.new("Folder")
		street.Name = "Street"
		street.Parent = map
		local brick, roof, dark, chrome = rgb(142, 66, 56), rgb(70, 72, 88), rgb(26, 26, 36), rgb(206, 212, 226)
		local pink, cyan, gold, lime = rgb(255, 84, 170), rgb(96, 240, 230), rgb(255, 200, 60), rgb(150, 255, 120)
		local neon, tube, ball = Enum.Material.Neon, Enum.PartType.Cylinder, Enum.PartType.Ball
		local function at(home, scale)
			return function(name, x, y, z, sx, sy, sz, color, extra)
				local props = extra or {}
				props.name, props.size = name, Vector3.new(sx, sy, sz) * scale
				props.cframe = home * CFrame.new(Vector3.new(x, y, z) * scale) * (props.turn or CFrame.new())
				props.color, props.collide, props.parent = color, false, street
				if props.material == neon then props.shadow = false end
				return part(props)
			end
		end
		local function mural(wall, text, color, size)
			label(wall, Enum.NormalId.Front, text, color, size, Enum.Font.PermanentMarker)
		end
		local along = CFrame.Angles(0, math.rad(90), 0)

		-- Every one of these faces -Z.
		local function boombox(home, scale)
			local add = at(home, scale)
			add("Case", 0, 4, 0, 15, 8, 4, dark)
			add("Face", 0, 4, -2.05, 14.2, 7.2, 0.2, roof)
			add("Grille", 0, 7.1, -2.2, 13, 0.5, 0.2, pink, { material = neon })
			add("Deck", 0, 3.6, -2.2, 3.4, 2.6, 0.3, dark)
			for _, side in { -1, 1 } do
				for i, cone in { { 5.4, chrome }, { 4.6, rgb(20, 20, 26) }, { 1.6, pink } } do
					add("Cone", side * 4.4, 3.7, -2.1 - i * 0.12, 0.3, cone[1], cone[1], cone[2], { shape = tube, turn = along, material = cone[2] == pink and neon or nil })
				end
				add("Reel", side * 0.8, 3.7, -2.4, 0.2, 0.9, 0.9, chrome, { shape = tube, turn = along })
				add("HandlePost", side * 6.4, 9, 0, 0.7, 2.4, 0.9, chrome)
			end
			add("Handle", 0, 10, 0, 13.5, 0.7, 0.9, chrome)
			add("Antenna", 6.6, 12, 1.2, 0.2, 8, 0.2, chrome, { turn = CFrame.Angles(0, 0, math.rad(-22)) })
			for i = 1, 5 do add("Button", -2.8 + i * 0.95, 1.4, -2.25, 0.7, 0.5, 0.3, i % 2 == 0 and cyan or gold, { material = neon }) end
		end

		local function lamp(add, x, z)
			add("LampPost", x, 6, z, 0.5, 12, 0.5, dark)
			add("LampArm", x, 12, z - 1.4, 0.4, 0.4, 3.2, dark)
			local bulb = add("LampBulb", x, 11.7, z - 2.8, 1.4, 0.4, 1.4, rgb(255, 222, 160), { material = neon })
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = rgb(255, 210, 150), 26, 1.6
			light.Parent = bulb
		end

		local function building(home, text, color)
			local add = at(home, 1)
			add("Wall", 0, 0, 0, 20, 26, 12, brick, { material = Enum.Material.Brick })
			add("Cornice", 0, 13.2, 0, 21, 1, 13, roof, { material = Enum.Material.Concrete })
			add("Footing", 0, -14.5, 0, 15, 3, 9, roof, { material = Enum.Material.Concrete })
			add("Footing", 0, -17.5, 0, 9, 3, 6, roof, { material = Enum.Material.Concrete })
			for row = 0, 1 do
				for column = -2, 2 do
					local lit = rng() < 0.65
					add("Window", column * 3.7, -9 + row * 5.4, -6.05, 2.2, 3.2, 0.2, lit and rgb(255, 214, 130) or rgb(40, 44, 66), { material = lit and neon or nil })
				end
			end
			mural(add("Mural", 0, 6.6, -6.1, 18.6, 9.6, 0.2, rgb(34, 30, 52)), text, color, 190)
			add("MuralEdge", 0, 1.6, -6.15, 18.6, 0.3, 0.2, color, { material = neon })
			-- Water tower on the roof.
			for _, x in { -1, 1 } do for _, z in { -1, 1 } do add("TankLeg", 5 + x * 1.6, 16, 1 + z * 1.6, 0.4, 5, 0.4, dark) end end
			add("Tank", 5, 21, 1, 5.4, 5.4, 5.4, rgb(120, 82, 56), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)), material = Enum.Material.WoodPlanks })
			add("TankRoof", 5, 24, 1, 1, 5.8, 5.8, roof, { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)) })
			add("Vent", -5, 14.7, 1, 3, 2.4, 3, chrome, { material = Enum.Material.DiamondPlate })
		end

		local function lowrider(home, paint)
			local add = at(home, 1)
			add("Road", 0, -0.5, 0, 24, 1, 13, rgb(52, 54, 68), { material = Enum.Material.Asphalt })
			add("RoadBase", 0, -2, 0, 20, 2, 10, roof, { material = Enum.Material.Concrete })
			for i = -2, 2 do add("Dash", i * 4.8, 0.04, 5, 2.6, 0.1, 0.4, gold, { material = neon }) end
			add("Glow", 0, 0.12, -0.5, 15, 0.2, 6.2, pink, { material = neon, transparency = 0.25 })
			-- Nose up on its hydraulics.
			local tilt = CFrame.Angles(0, 0, math.rad(5))
			add("Body", 0, 2.1, -0.5, 16, 1.7, 6, paint, { turn = tilt, material = Enum.Material.SmoothPlastic })
			add("Trim", 0, 2, -3.55, 15.6, 0.24, 0.2, chrome, { turn = tilt })
			add("Cabin", -1.2, 3.7, -0.5, 6.6, 1.8, 5.2, rgb(150, 210, 240), { turn = tilt, material = Enum.Material.Glass })
			add("Roof", -1.2, 4.7, -0.5, 6.2, 0.3, 5.3, paint, { turn = tilt })
			for _, x in { -5, 5 } do
				for _, z in { -3.4, 2.4 } do
					local y = x > 0 and 1.6 or 1.1
					add("Tyre", x, y, z, 0.9, 2.2, 2.2, dark, { shape = tube, turn = along })
					add("Rim", x, y, z, 1, 1.5, 1.5, gold, { shape = tube, turn = along, material = Enum.Material.Metal })
				end
			end
			for _, z in { -2.6, 1.6 } do add("Headlight", 8.05, 2.9, z, 0.2, 0.7, 1.2, rgb(255, 250, 220), { material = neon }) end
			lamp(add, -9.5, 5.6)
			boombox(home * CFrame.new(8.6, 0, 4.6), 0.4)
		end

		local function court(home)
			local add = at(home, 1)
			add("Court", 0, -0.5, 0, 22, 1, 16, rgb(56, 84, 150), { material = Enum.Material.Concrete })
			add("CourtBase", 0, -2.2, 0, 18, 2.4, 12, roof, { material = Enum.Material.Concrete })
			add("Key", 0, 0.04, 3.4, 8, 0.1, 9, rgb(214, 74, 92), { material = Enum.Material.Concrete })
			for _, side in { -1, 1 } do
				add("Line", side * 4, 0.08, 3.4, 0.25, 0.1, 9, rgb(250, 250, 250))
				add("Fence", side * 11, 3, 0, 0.3, 6, 16, chrome, { transparency = 0.72, material = Enum.Material.DiamondPlate })
			end
			add("Line", 0, 0.08, -1.1, 8.2, 0.1, 0.25, rgb(250, 250, 250))
			add("Pole", 0, 5, 7.4, 0.6, 10, 0.6, dark)
			add("Backboard", 0, 10, 6.4, 6.4, 4.4, 0.3, rgb(250, 250, 250))
			add("Square", 0, 9.6, 6.2, 2.4, 1.8, 0.1, rgb(255, 90, 60), { material = neon })
			for i = 1, 8 do
				local a = i / 8 * 2 * math.pi
				add("Hoop", math.cos(a) * 1.1, 8.5, 5 + math.sin(a) * 1.1, 0.9, 0.2, 0.2, rgb(255, 120, 40), { turn = CFrame.Angles(0, -a + math.pi / 2, 0), material = neon })
				add("Net", math.cos(a) * 0.9, 7.6, 5 + math.sin(a) * 0.9, 0.1, 1.7, 0.1, rgb(250, 250, 250))
			end
			add("Ball", -6, 1, -3.4, 2, 2, 2, rgb(236, 120, 44), { shape = ball })
			lamp(add, 9.6, 6.6)
		end

		local murals = { { "CLOUD\nBREAK", pink }, { "STAY\nFLY", cyan }, { "RUN\nIT UP", gold }, { "SKY HIGH\nCREW", lime }, { "KEEP\nCLIMBING", pink }, { "NO\nLIMITS", cyan } }
		local built = 0
		for i, frame in frames do
			for turn, side in { -1, 1 } do
				local kind = (i + turn) % 2 == 0 and "building" or i % 3 == 0 and "court" or i % 3 == 1 and "lowrider" or "boombox"
				local radius = kind == "building" and 22 or kind == "boombox" and 10 or 15
				local spot
				for out = 16 + radius, 62, 3 do
					for _, forward in { 4, 14, -8, 26, 38 } do
						for _, lift in { kind == "building" and -4 or 2, 9, -14 } do
							local centre = frame * CFrame.new(side * out, lift, -forward)
							if not spot and fits(centre.Position, radius) then spot = centre end
						end
					end
				end
				if spot then
					local toward = frame.Position + frame.LookVector * 22
					local home = CFrame.lookAt(spot.Position, Vector3.new(toward.X, spot.Position.Y, toward.Z))
					if kind == "building" then
						local art = murals[(built % #murals) + 1]
						building(home, art[1], art[2])
					elseif kind == "court" then court(home)
					elseif kind == "lowrider" then lowrider(home, ({ rgb(128, 60, 214), rgb(214, 40, 70), rgb(30, 140, 130) })[i % 3 + 1])
					else boombox(home, 0.95) end
					built += 1
				end
			end
		end
		boombox(startFrame * CFrame.new(12.4, 0, 9.5) * CFrame.Angles(0, math.rad(52), 0), 0.62)
		return built
	end

	return Extras
end
