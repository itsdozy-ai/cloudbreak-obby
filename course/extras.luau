-- Builds the floating concert and the squirrel's plane. They are plain parts
-- with attributes; src/client/Show.luau and Squirrel.luau bring them to life.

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
			solid("ScreenBar", -16.9 + i * 2.25, 9, 21.7, 1.5, 6, 0.3, themes[(i - 1) % 4 + 1].accent,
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
			solid("LightShaft", x, 12.5, 13.4, 1.8, 25, 1.8, themes[(i - 1) % 4 + 1].accent,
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

		-- The crowd, facing the rapper. More of them turn up in each zone.
		local skins = { rgb(255, 214, 178), rgb(224, 172, 124), rgb(164, 108, 72), rgb(108, 70, 50), rgb(242, 194, 150) }
		local shirts = { rgb(255, 209, 82), rgb(94, 172, 255), rgb(255, 122, 92), rgb(96, 222, 190), rgb(190, 130, 255), rgb(250, 250, 250), rgb(255, 130, 190) }
		local hairs = { rgb(38, 28, 26), rgb(96, 60, 36), rgb(232, 190, 96), rgb(180, 72, 44), rgb(90, 90, 104) }
		local function pick(list) return list[1 + math.floor(rng() * #list)] end
		local spots = {}
		for row = 1, 4 do
			local count = ({ 9, 8, 7, 4 })[row]
			for i = 1, count do
				table.insert(spots, { x = (i - (count + 1) / 2) * 5 + (rng() - 0.5) * 1.6, z = 3 - row * 5.6 + (rng() - 0.5) * 1.6 })
			end
		end
		for i, spot in spots do
			local zone = i <= 9 and 1 or i <= 17 and 2 or i <= 24 and 3 or 4
			local fan = person(show, "Fan", Vector3.new(spot.x, 0, spot.z), math.pi + (rng() - 0.5) * 0.4, 1.2 + rng() * 0.3, zone, ({ "Wave", "Fist", "Clap" })[i % 3 + 1])
			local tone, shirt = pick(skins), pick(shirts)
			fan("Body", 0, 1, 0, 1.9, 2, 0.95, pick({ rgb(48, 58, 96), rgb(70, 70, 82), rgb(120, 92, 66) }), { name = "Legs" })
			fan("Body", 0, 3, 0, 2, 2, 1, shirt, { name = "Shirt" })
			fan("ArmL", -1.42, 3, 0, 0.8, 2, 0.8, tone)
			fan("ArmR", 1.42, 3, 0, 0.8, 2, 0.8, tone)
			face(fan("Head", 0, 4.7, 0, 1.3, 1.3, 1.3, tone))
			fan("Head", 0, 5.1, 0.12, 1.44, 0.95, 1.44, pick(hairs), { name = "Hair" })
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

	return Extras
end
