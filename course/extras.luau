-- Builds the floating concert, Mr. Grumbley and his flying lawnmower, the gear and
-- the scenery of each zone. The concert and the mower are plain parts with
-- attributes; src/client/Show.luau and Villain.luau bring them to life.

local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local rgb = Color3.fromRGB
local crew = require("./crew")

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
			props.attributes = { Joint = joint, Base = props.base }
			return part(props)
		end
	end

	local function wear(name, add)
		crew[name].build(function(joint, part, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			props.name = part
			return add(joint, x, y, z, sx, sy, sz, color, props)
		end, crew[name])
	end

	-- Kyree, Damari and Mike on their own, for portraits and for players to wear.
	function Extras.crew()
		local all = Instance.new("Folder")
		all.Name = "Crew"
		for name, look in crew do
			wear(name, person(all, name, Vector3.zero, 0, 1, 1, "Still"))
			local figure = all:FindFirstChild(name)
			figure:RemoveTag("Dancer")
			for key, value in look do
				if key ~= "build" then figure:SetAttribute(key, value) end
			end
		end
		return all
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
			solid("ScreenBar", -16.9 + i * 2.25, 9, 21.7, 1.5, 6, 0.3, themes[(i - 1) % 8 + 1].accent,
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
		-- Everything below with a Set belongs to one zone and is hidden in the rest,
		-- so the stage is rebuilt as the player climbs.
		local set = 1
		local ball, tube, neon, standing = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.Material.Neon, CFrame.Angles(0, 0, math.rad(90))
		local function piece(name, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			props.attributes = { Set = set }
			return solid(name, x, y, z, sx, sy, sz, color, props)
		end
		local function both(f) f(-1); f(1) end
		for zone, title in { "BACKYARD JAM", "BLOCK PARTY", "MALL TOUR", "TOY BOX TOUR", "DOJO SESSIONS", "FIRE TOUR", "SKY ARENA", "GALAXY TOUR" } do
			set = zone
			label(piece("Sign", 0, 29.4, 14, 28, 4.4, 0.8, dark), Enum.NormalId.Front, title, themes[zone].accent, 150, themes[zone].font)
		end
		set = 1 -- a back yard: fence, grill and string lights
		for i = -5, 5 do
			if math.abs(i) > 2 then
				piece("Picket", i * 4.6, 2, 4.6 + (5 - math.abs(i)) * 0.5, 1.1, 4, 0.4, rgb(250, 250, 250))
				piece("Rail", i * 4.6, 2.4, 4.9 + (5 - math.abs(i)) * 0.5, 4.6, 0.5, 0.3, rgb(250, 250, 250))
			end
		end
		both(function(side)
			piece("Hedge", side * 27, 2.4, 1.4, 4.4, 4.8, 4.4, rgb(74, 164, 84), { shape = ball })
			for i = 1, 6 do piece("StringLight", side * i * 3, 23.6 + (i - 3.5) ^ 2 * 0.24, 12.6, 0.9, 0.9, 0.9, rgb(255, 222, 150), { shape = ball, material = neon }) end
		end)
		piece("Grill", 20.5, 2.6, 1, 3.4, 3.4, 3.4, dark, { shape = ball })
		piece("GrillLeg", 20.5, 0.8, 1, 0.5, 1.8, 0.5, trim)
		set = 2 -- the block: brick, fire escape, hydrants, giant boomboxes
		both(function(side)
			piece("Brick", side * 25.6, 8, 17.4, 5, 16, 5, rgb(142, 66, 56), { material = Enum.Material.Brick })
			for i = 0, 2 do piece("Pane", side * 25.6, 4 + i * 4.6, 14.8, 2.4, 2.6, 0.2, i == 1 and rgb(40, 44, 66) or rgb(255, 214, 130), { material = i ~= 1 and neon or nil }) end
			piece("BoomBox", side * 20.4, 2.2, 1.6, 8, 4.4, 2.2, dark)
			for _, x in { -2.4, 2.4 } do piece("BoomCone", side * 20.4 + x, 2.1, 0.4, 0.3, 3, 3, rgb(255, 84, 170), { shape = tube, turn = CFrame.Angles(0, math.rad(90), 0) }) end
			piece("BoomHandle", side * 20.4, 5.2, 1.6, 6, 0.4, 0.5, trim)
		end)
		set = 3 -- the mall: escalators and giant shopping bags
		both(function(side)
			piece("Escalator", side * 24, 5.4, 3.6, 3.4, 1, 13, rgb(150, 156, 180), { turn = CFrame.Angles(math.rad(-38), 0, 0) })
			for _, x in { -1.7, 1.7 } do piece("EscalatorRail", side * 24 + x, 6.9, 3.6, 0.3, 0.6, 13, rgb(176, 255, 92), { turn = CFrame.Angles(math.rad(-38), 0, 0), material = neon }) end
			piece("Bag", side * 17.4, 3, 1.4, 4.4, 6, 2.6, side < 0 and rgb(255, 120, 170) or rgb(96, 200, 255))
			label(piece("BagFace", side * 17.4, 3, 0.04, 4, 4, 0.1, rgb(255, 255, 255)), Enum.NormalId.Front, "SALE", rgb(214, 40, 70), 64)
			piece("BagHandle", side * 17.4, 6.8, 1.4, 2.4, 0.3, 0.3, rgb(250, 250, 250))
		end)
		set = 4 -- toys: alphabet blocks and stacking rings
		both(function(side)
			for i, block in { { 0, 2, 4, rgb(255, 82, 66) }, { 4.4, 2, 4, rgb(255, 196, 40) }, { 2.2, 6, 4, rgb(64, 156, 255) } } do
				label(piece("Block", side * (18 + block[1]), block[2], 1.6, block[3], block[3], block[3], block[4]), Enum.NormalId.Front, ({ "R", "A", "P" })[i], rgb(255, 255, 255), 130)
			end
			for i = 1, 4 do piece("Ring", side * 26.6, i * 1.7 - 0.6, 6, 1.6, 6.6 - i * 1.1, 6.6 - i * 1.1, ({ rgb(255, 82, 66), rgb(255, 196, 40), rgb(96, 222, 120), rgb(64, 156, 255) })[i], { shape = tube, turn = standing }) end
		end)
		set = 5 -- the dojo: a timber gate, lanterns and big drums
		both(function(side)
			piece("GatePillar", side * 16.6, 10, 3.4, 1.8, 20, 1.8, rgb(190, 52, 48))
			piece("Drum", side * 22.4, 3.6, 1.6, 4, 6, 6, rgb(150, 60, 44), { shape = tube, turn = CFrame.Angles(0, math.rad(90), 0) })
			piece("DrumSkin", side * 22.4, 3.6, -0.5, 0.3, 5.4, 5.4, rgb(250, 240, 214), { shape = tube, turn = CFrame.Angles(0, math.rad(90), 0) })
			for i = 1, 3 do piece("Lantern", side * (3 + i * 3.6), 17 - i % 2, 3.4, 2.2, 2.2, 2.2, rgb(255, 170, 90), { shape = ball, material = neon }) end
		end)
		piece("GateBeam", 0, 19.4, 3.4, 40, 1.4, 2, rgb(190, 52, 48))
		piece("GateRoof", 0, 21.2, 3.4, 45, 1.2, 3, rgb(40, 40, 54))
		set = 6 -- the furnace: cauldrons and flame jets
		both(function(side)
			piece("Cauldron", side * 20.4, 2.6, 1.6, 7, 7, 7, rgb(46, 38, 46), { shape = ball })
			piece("Molten", side * 20.4, 5, 1.6, 0.6, 5.4, 5.4, rgb(255, 120, 30), { shape = tube, turn = standing, material = neon })
			for i = 1, 3 do piece("Flame", side * 20.4 + (i - 2) * 1.6, 7 + i % 2 * 1.4, 1.6, 1.5, 4, 1.5, i == 2 and rgb(255, 220, 110) or rgb(255, 146, 40), { material = neon, turn = CFrame.Angles(0, i, 0.12 * (i - 2)) }) end
			for i = 1, 5 do piece("Chain", side * 26.4, 4 + i * 3.4, 8, 0.8, 2.4, 0.8, rgb(120, 116, 130), { turn = CFrame.Angles(0, i * 1.57, 0) }) end
		end)
		set = 7 -- the sky arena: glass pillars and clouds
		both(function(side)
			for i = 1, 3 do piece("Pillar", side * (14 + i * 4), 4 + i * 2.4, 2 + i, 1.6, 8 + i * 4.8, 1.6, rgb(150, 236, 255), { material = neon, transparency = 0.35 }) end
			for i = 1, 4 do piece("Puff", side * (17 + i * 2.6), 1.4 + i % 2, -0.4 + i % 3, 4.6, 4.6, 4.6, rgb(236, 244, 255), { shape = ball }) end
		end)
		set = 8 -- galaxy: planets hanging around the stage
		both(function(side)
			piece("Orb", side * 21, 11, 2.4, 7.4, 7.4, 7.4, side < 0 and rgb(206, 96, 224) or rgb(84, 128, 236), { shape = ball })
			piece("OrbRing", side * 21, 11, 2.4, 0.4, 13, 13, rgb(255, 214, 160), { shape = tube, turn = CFrame.Angles(0.4, 0, math.rad(90) + side * 0.3), material = neon, transparency = 0.3 })
			for i = 1, 5 do piece("Spark", side * (13 + i * 2.7), 3 + (i * 7) % 17, 1 + i % 3, 0.9, 0.9, 0.9, rgb(255, 255, 255), { shape = ball, material = neon }) end
		end)
		for i = 1, 5 do
			local x = -20 + i * 6.7
			solid("Lamp", x, 25, 13.4, 1.6, 1.6, 1.6, rgb(255, 246, 226), { material = Enum.Material.Neon })
			-- A shaft of light that swings from its lamp.
			solid("LightShaft", x, 12.5, 13.4, 1.8, 25, 1.8, themes[(i - 1) % 8 + 1].accent,
				{ material = Enum.Material.Neon, transparency = 0.8, tags = { "ShowShaft" }, attributes = { Index = i } })
		end

		-- The rapper: hoodie, cap turned back, shades, chain and mic.
		local skin, hoodie, gold = rgb(124, 78, 54), rgb(232, 64, 72), rgb(255, 200, 60)
		local add = person(show, "Kyree", Vector3.new(0, 4, 10.5), 0, 2.3, 1, "Rapper")
		wear("Kyree", add)
		add("Head", 0.42, 4.14, -1.36, 0.28, 0.28, 0.9, rgb(40, 40, 50), { name = "Mic", turn = CFrame.Angles(math.rad(-24), math.rad(16), 0) })
		add("Head", 0.28, 4.36, -0.96, 0.52, 0.52, 0.52, rgb(200, 204, 220), { name = "MicHead", shape = Enum.PartType.Ball })

		-- The DJ, up on a box behind the turntables.
		solid("Box", 0, 5, 18.4, 11, 2, 6, trim)
		solid("Booth", 0, 6.4, 15.4, 12, 4.8, 1.8, dark)
		solid("BoothStrip", 0, 7.2, 14.4, 11, 0.5, 0.2, rgb(255, 84, 170), { material = Enum.Material.Neon, tags = { "ShowLight" } })
		label(solid("BoothSign", 0, 5.9, 14.45, 9, 1.7, 0.1, dark), Enum.NormalId.Front, "DJ DAMARI", rgb(255, 255, 255), 64, Enum.Font.PermanentMarker)
		for _, side in { -1, 1 } do
			for i, layer in { { 1.7, rgb(20, 20, 26) }, { 0.6, rgb(255, 84, 170) } } do
				disc({ name = "Record", height = 0.14 + i * 0.08, radius = layer[1], cframe = CFrame.new(side * 3.4, 8.9, 15.4), color = layer[2], collide = false, shadow = false, parent = show })
			end
		end
		local dj = person(show, "Damari", Vector3.new(0, 6, 18), 0, 1.9, 1, "DJ")
		wear("Damari", dj)
		for _, side in { -1, 1 } do dj("Head", side * 0.94, 4.75, 0, 0.26, 0.8, 0.8, rgb(255, 84, 170), { name = "Headphone" }) end
		dj("Head", 0, 5.6, 0, 2.1, 0.2, 0.36, rgb(24, 24, 30), { name = "Band" })

		-- Mike on the keys.
		solid("Keys", 14.2, 8, 12.2, 6, 0.8, 2.2, dark)
		solid("KeysWhite", 14.2, 8.45, 11.9, 5.6, 0.14, 1.4, rgb(250, 250, 250))
		for k = -5, 5 do
			if k % 4 ~= 0 then solid("KeysBlack", 14.2 + k * 0.48, 8.56, 12.2, 0.24, 0.14, 0.8, rgb(20, 20, 26)) end
		end
		solid("KeysGlow", 14.2, 8, 11.05, 6, 0.3, 0.1, rgb(64, 156, 255), { material = Enum.Material.Neon, tags = { "ShowLight" } })
		label(solid("KeysName", 14.2, 6.6, 11.6, 4.6, 1.5, 0.1, dark), Enum.NormalId.Front, "MIKE", rgb(255, 255, 255), 64, Enum.Font.PermanentMarker)
		for _, side in { -1, 1 } do solid("KeysLeg", 14.2 + side * 2.6, 5.8, 12.4, 0.4, 3.6, 0.4, trim) end
		wear("Mike", person(show, "Mike", Vector3.new(14.2, 4, 15), 0, 2, 1, "Keys"))

		-- The Golden Record, hanging over the stage. A slice comes back for every
		-- boss that goes down.
		disc({ name = "RecordBack", height = 0.5, radius = 7, cframe = CFrame.new(0, 39.4, 14.6) * CFrame.Angles(math.rad(90), 0, 0), color = rgb(40, 38, 58), collide = false, shadow = false, parent = show })
		disc({ name = "RecordHub", height = 1.2, radius = 1.5, cframe = CFrame.new(0, 39.4, 14.3) * CFrame.Angles(math.rad(90), 0, 0), color = rgb(255, 84, 170), material = Enum.Material.Neon, collide = false, shadow = false, parent = show })
		for i = 1, 8 do
			local turn = CFrame.new(0, 39.4, 14.1) * CFrame.Angles(0, 0, math.rad(-45 * (i - 0.5)))
			for ring, wide in { 1.7, 2.7, 3.7, 4.6 } do
				part({ name = "RecordSlice", size = Vector3.new(wide, 1.2, 0.5), cframe = turn * CFrame.new(0, 0.9 + ring * 1.3, 0), color = ring % 2 == 0 and rgb(255, 200, 60) or rgb(255, 222, 120),
					material = Enum.Material.Neon, transparency = 1, collide = false, shadow = false, parent = show, attributes = { Slice = i } })
			end
		end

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
			local zone = i <= 8 and 1 or math.min(8, 2 + (i - 9) // 3)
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

	-- Mr. Grumbley, president of the homeowners' association, on a red riding
	-- lawnmower with home-made wings. Origin in the middle, nose towards -Z.
	-- Parts marked Pilot float off under a parachute when the mower goes down.
	function Extras.villain(parent)
		local mower = model("Villain", parent)
		mower:AddTag("Villain")
		local red, deep, cream = rgb(214, 40, 44), rgb(150, 24, 34), rgb(255, 240, 214)
		local dark, chrome, wood = rgb(38, 40, 50), rgb(204, 210, 224), rgb(196, 146, 92)
		local ball, tube, neon = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.Material.Neon
		local along, up = CFrame.Angles(0, math.rad(90), 0), CFrame.Angles(0, 0, math.rad(90))
		local function add(name, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			props.name, props.size, props.cframe = name, Vector3.new(sx, sy, sz), CFrame.new(x, y, z) * (props.turn or CFrame.new())
			props.color, props.collide, props.shadow, props.parent = color, false, false, mower
			return part(props)
		end
		-- The mower
		add("Fuselage", 0, -0.2, -0.4, 7.4, 1.1, 2.6, deep, { turn = along })
		add("Hood", 0, 0.9, -2.6, 2.9, 1.7, 3.2, red)
		add("HoodStripe", 0, 1.78, -2.6, 0.7, 0.1, 3.2, cream)
		add("Cowl", 0, 0.8, -4.3, 2.7, 1.5, 0.3, dark)
		for _, side in { -1, 1 } do
			add("Headlight", side * 0.85, 1.1, -4.5, 0.8, 0.8, 0.2, rgb(255, 250, 210), { material = neon })
			add("Fender", side * 2, 0.4, 2, 1.1, 0.4, 3, red)
			add("Tyre", side * 2.1, -1, 2.1, 1.1, 3, 3, dark, { shape = tube })
			add("Rim", side * 2.1, -1, 2.1, 1.2, 1.5, 1.5, rgb(255, 209, 82), { shape = tube })
			add("Tyre", side * 1.9, -1.4, -3.2, 0.8, 1.9, 1.9, dark, { shape = tube })
			add("Rim", side * 1.9, -1.4, -3.2, 0.9, 0.9, 0.9, rgb(255, 209, 82), { shape = tube })
			add("Strut", side * 3.4, 0.95, -0.9, 0.24, 2.1, 0.24, chrome)
			-- A leaf blower under each wing. These do the shooting.
			add("Blower", side * 3.6, -0.7, -1.4, 1.2, 1.2, 2.4, rgb(255, 150, 40))
			add("Nozzle", side * 3.6, -0.7, -3.4, 1.8, 0.7, 0.7, dark, { shape = tube, turn = along })
			add("Muzzle", side * 3.6, -0.7, -4.4, 0.7, 0.7, 0.7, rgb(255, 62, 36), { shape = ball, material = neon, attributes = { Joint = "Muzzle" } })
			add("WingPatch", side * 4.8, 2.21, -0.9, 1.6, 0.1, 1.2, side < 0 and rgb(96, 172, 255) or rgb(255, 209, 82))
		end
		add("Deck", 0, -1.9, -0.6, 5.4, 0.6, 3.4, rgb(255, 209, 82))
		-- Low enough that everybody can see the outfit.
		add("WingTop", 0, 2, -0.9, 14, 0.3, 2.6, wood, { material = Enum.Material.WoodPlanks })
		add("Spinner", 0, 0.8, -4.9, 0.8, 0.8, 0.8, cream, { shape = ball })
		add("Propeller", 0, 0.8, -5.1, 0.45, 5.6, 0.16, chrome, { attributes = { Joint = "Propeller" } })
		add("Pipe", 1.15, 2.1, -3.4, 0.9, 0.4, 0.4, chrome, { shape = tube, turn = up })
		add("Seat", 0, 0.8, 1.4, 1.9, 0.5, 1.8, dark)
		add("SeatBack", 0, 1.8, 2.4, 1.9, 1.8, 0.4, dark)
		add("Pole", -1.3, 3.2, 3.4, 0.18, 5, 0.18, chrome)
		label(add("Sign", -1.3, 5.2, 3.4, 2.6, 1.5, 0.12, rgb(250, 250, 250)), Enum.NormalId.Front, "KEEP\nQUIET", rgb(214, 40, 44), 30)
		add("GrassBag", 0, -0.2, 4.1, 2.6, 2.2, 1.6, rgb(74, 140, 76), { material = Enum.Material.Fabric })
		-- The man himself: long, thin, silver-haired and dressed to be noticed.
		local function he(name, x, y, z, sx, sy, sz, color, extra)
			local props = extra or {}
			props.attributes = props.attributes or {}
			props.attributes.Pilot = true
			return add(name, x, y, z, sx, sy, sz, color, props)
		end
		local metal, velvet = Enum.Material.Metal, Enum.Material.Fabric
		local skin, gray, gold, shine = rgb(112, 70, 48), rgb(206, 208, 216), rgb(255, 196, 44), rgb(255, 226, 120)
		local purple, plum, black, fur, spot = rgb(118, 38, 158), rgb(82, 22, 116), rgb(22, 20, 28), rgb(252, 244, 228), rgb(224, 200, 164)
		-- A purple velvet coat over a black shirt, open at the neck.
		he("Coat", 0, 2.4, 1.3, 1.5, 2.6, 1, purple, { material = velvet })
		he("Shirt", 0, 2.6, 0.78, 0.7, 2.2, 0.1, black)
		he("Open", 0, 3.62, 0.72, 0.4, 0.36, 0.1, skin)
		he("Neck", 0, 4.1, 1.3, 0.9, 0.5, 0.5, skin, { shape = tube, turn = up })
		he("Belt", 0, 1.5, 0.76, 1.3, 0.2, 0.12, black)
		he("Buckle", 0, 1.5, 0.68, 0.42, 0.32, 0.1, gold, { material = metal })
		-- Fur round the collar and down the front.
		for i = 0, 10 do
			local a = math.rad(-52 + i * 28.4)
			he("Fur", math.cos(a) * 0.8, 3.86, 1.34 + math.sin(a) * 0.66, 0.78, 0.78, 0.78, i % 2 == 0 and fur or spot, { shape = ball })
		end
		for _, side in { -1, 1 } do
			for i = 0, 3 do
				he("Fur", side * (0.66 - i * 0.02), 3.4 - i * 0.4, 0.74, 0.56, 0.56, 0.56, i % 2 == 0 and fur or spot, { shape = ball })
			end
		end
		-- The chain: fat gold links down to a medallion.
		for _, side in { -1, 1 } do
			for i = 0, 5 do
				he("Link", side * (0.44 - i * 0.055), 3.74 - i * 0.12, 0.46 - i * 0.012, 0.25, 0.25, 0.16, i % 2 == 0 and gold or shine, { material = metal, turn = CFrame.Angles(0, 0, side * 0.4 + i % 2 * math.rad(45)) })
			end
		end
		he("Medallion", 0, 2.84, 0.4, 0.12, 1, 1, gold, { shape = tube, turn = along, material = metal })
		label(he("MedallionFace", 0, 2.84, 0.32, 0.7, 0.4, 0.05, rgb(74, 40, 10)), Enum.NormalId.Front, "HOA", shine, 17)
		-- A long face with a wide grin and one gold tooth.
		he("Head", 0, 5.4, 1.2, 1.4, 2.1, 1.4, skin)
		he("Nose", 0, 5.16, 0.4, 0.5, 0.38, 0.5, rgb(96, 58, 40))
		he("Mouth", 0, 4.52, 0.46, 0.86, 0.3, 0.1, rgb(74, 24, 28))
		for i = -2, 2 do
			local prize = i == 1
			he(prize and "GoldTooth" or "Tooth", i * 0.15, 4.58, prize and 0.38 or 0.39, prize and 0.17 or 0.14, prize and 0.22 or 0.15, 0.06, prize and gold or rgb(250, 248, 240), prize and { material = metal } or nil)
		end
		he("ToothGlint", 0.18, 4.64, 0.335, 0.06, 0.06, 0.03, rgb(255, 252, 220), { material = neon })
		he("ChinHair", 0, 4.26, 0.46, 0.4, 0.2, 0.2, gray)
		he("Mustache", 0, 4.84, 0.36, 1.5, 0.22, 0.28, gray)
		-- Big square shades. Nobody sees his eyes.
		he("ShadesBridge", 0, 5.62, 0.36, 0.3, 0.12, 0.12, gold, { material = metal })
		for _, side in { -1, 1 } do
			he("MustacheTip", side * 0.82, 4.76, 0.36, 0.22, 0.42, 0.24, gray)
			he("ShadesFrame", side * 0.4, 5.52, 0.42, 0.76, 0.6, 0.14, gold, { material = metal })
			he("Shades", side * 0.4, 5.52, 0.34, 0.62, 0.46, 0.1, rgb(20, 16, 30))
			he("ShadesGlint", side * 0.4 + 0.12, 5.6, 0.285, 0.07, 0.3, 0.02, rgb(176, 150, 214), { turn = CFrame.Angles(0, 0, -0.6) })
			he("ShadesArm", side * 0.74, 5.6, 0.9, 0.08, 0.12, 0.9, gold, { material = metal })
			he("Ear", side * 0.76, 5.3, 1.3, 0.16, 0.42, 0.34, rgb(96, 58, 40))
			he("Earring", side * 0.8, 5.04, 1.24, 0.17, 0.17, 0.17, shine, { shape = ball, material = metal })
			he("Brow", side * 0.42, 5.94, 0.42, 0.7, 0.12, 0.16, gray, { turn = CFrame.Angles(0, 0, side * 0.3) })
			he("SideHair", side * 0.73, 5.86, 1.3, 0.14, 0.62, 1.24, rgb(180, 182, 192))
			he("Sleeve", side * 1.05, 2.92, 0.45, 0.52, 0.52, 1.8, purple, { turn = CFrame.Angles(math.rad(-6), side * -0.16, 0), material = velvet })
			he("Cuff", side * 1.18, 2.84, -0.32, 0.74, 0.74, 0.74, fur, { shape = ball })
			he("Hand", side * 1.24, 2.84, -0.72, 0.5, 0.5, 0.5, skin, { shape = ball })
			he("Ring", side * 1.24, 2.94, -0.95, 0.3, 0.13, 0.13, gold, { material = metal })
		end
		-- The hat, worn a little to one side, with a feather.
		local tilt = CFrame.Angles(0.04, 0, -0.1)
		he("HatBrim", 0, 6.4, 1.1, 0.16, 2.7, 2.7, purple, { shape = tube, turn = tilt * up, material = velvet })
		he("HatBand", 0.03, 6.62, 1.16, 1.62, 0.3, 1.62, gold, { turn = tilt, material = metal })
		he("HatCrown", 0.07, 7.02, 1.18, 1.52, 0.62, 1.52, purple, { turn = tilt, material = velvet })
		he("HatDent", 0.1, 7.34, 1.18, 0.5, 0.06, 1.2, plum, { turn = tilt })
		he("Feather", -1.0, 7.2, 1.1, 0.1, 1.5, 0.42, rgb(255, 92, 150), { turn = CFrame.Angles(0.55, 0, 0.24) })
		he("FeatherTip", -1.18, 7.86, 1.5, 0.11, 0.42, 0.36, fur, { turn = CFrame.Angles(0.55, 0, 0.24) })
		he("Clipboard", 1.72, 3.1, -0.85, 0.8, 1.2, 0.1, wood, { turn = CFrame.Angles(math.rad(-16), -0.5, -0.12) })
		-- A black cane with a gold top.
		he("Cane", -1.3, 3.15, -0.72, 2, 0.17, 0.17, black, { shape = tube, turn = CFrame.Angles(0, 0, 0.12) * up })
		he("CaneTop", -1.43, 4.24, -0.72, 0.42, 0.42, 0.42, gold, { shape = ball, material = metal })
		for i = 1, 3 do
			-- Tickets flapping behind him.
			add("Ticket", 0.9, 2, 2.6 + i * 0.95, 0.8, 0.1, 0.9, i % 2 == 0 and rgb(255, 209, 82) or rgb(250, 250, 250), { attributes = { Joint = "Scarf", Index = i } })
		end
		for i, layer in { { 9, 0.9, 11.4, rgb(255, 209, 82) }, { 6.6, 1, 12.2, rgb(214, 40, 44) }, { 3.4, 0.8, 13, rgb(255, 209, 82) } } do
			he("Chute", 0, layer[3], 1.3, layer[2], layer[1], layer[1], layer[4], { shape = tube, turn = up, transparency = 1, attributes = { Joint = "Chute" } })
		end
		for _, side in { -1, 1 } do
			he("Chute", side * 2, 7.6, 1.3, 0.12, 7.6, 0.12, cream, { turn = CFrame.Angles(0, 0, side * -0.46), transparency = 1, attributes = { Joint = "Chute" } })
		end
		return mower
	end

	-- A sword for the player's back, handed over in The Dojo.
	function Extras.katana()
		local sword = Instance.new("Model")
		sword.Name = "Katana"
		local handle
		for _, piece in {
			{ "Sheath", 0, 0, 0, 0.26, 3.4, 0.36, rgb(34, 30, 52), Enum.Material.SmoothPlastic },
			{ "Band", 0, 1.1, 0, 0.32, 0.22, 0.42, rgb(255, 176, 206), Enum.Material.Neon },
			{ "Guard", 0, 1.8, 0, 0.6, 0.14, 0.6, rgb(255, 200, 60), Enum.Material.Metal },
			{ "Grip", 0, 2.4, 0, 0.24, 1.1, 0.32, rgb(240, 236, 226), Enum.Material.Fabric },
			{ "Cap", 0, 3, 0, 0.3, 0.16, 0.38, rgb(255, 200, 60), Enum.Material.Metal },
		} do
			local p = part({ name = piece[1], size = Vector3.new(piece[5], piece[6], piece[7]), cframe = CFrame.new(piece[2], piece[3], piece[4]), color = piece[8], material = piece[9], collide = false, parent = sword })
			p.Anchored, p.Massless, p.CanQuery = false, true, false
			if handle then
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1, weld.C0 = handle, p, handle.CFrame:ToObjectSpace(p.CFrame)
				weld.Parent = p
			else
				handle = p
			end
		end
		return sword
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

	-- Scenery around the checkpoints of the first five zones, a neighbour waiting
	-- at the start of each zone, and a boombox by the start.
	-- `fits(centre, radius)` says whether a spot is clear of the course.
	function Extras.neighborhood(map, zones, startFrame, fits)
		local street = Instance.new("Folder")
		street.Name = "Neighborhood"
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

		-- Cloud Court: houses on floating lawns, a cul-de-sac and an ice cream van.
		local function lawn(add, wide, deep)
			add("Lawn", 0, -0.5, 0, wide, 1, deep, rgb(98, 184, 82), { material = Enum.Material.Grass })
			add("Soil", 0, -2.4, 0, wide - 4, 3, deep - 4, rgb(134, 92, 62), { material = Enum.Material.Ground })
			add("Soil", 0, -5, 0, wide - 10, 2.6, deep - 9, rgb(110, 74, 50), { material = Enum.Material.Ground })
		end
		local function house(home, paint)
			local add = at(home, 1)
			local white, lit = rgb(248, 246, 238), rgb(255, 214, 130)
			lawn(add, 30, 24)
			add("House", 0, 4.6, 3, 18, 9.2, 11, paint)
			for _, side in { -1, 1 } do
				add("Roof", side * 5.1, 11.2, 3, 12.4, 0.8, 12.6, rgb(74, 62, 92), { turn = CFrame.Angles(0, 0, side * -0.56) })
				add("Pane", side * 5.6, 4.8, -2.6, 3.4, 3.2, 0.2, lit, { material = neon })
				add("PaneBar", side * 5.6, 4.8, -2.75, 0.24, 3.2, 0.1, white)
				add("PaneSill", side * 5.6, 3, -2.8, 4, 0.4, 0.5, white)
				add("PorchPost", side * 3.4, 2.6, -5.8, 0.5, 5.2, 0.5, white)
				add("Shrub", side * 6, 0.9, -4, 2.6, 2.6, 2.6, rgb(74, 164, 84), { shape = ball })
			end
			add("Attic", 0, 11, -2, 6, 3.4, 1, paint)
			add("AtticPane", 0, 11, -2.6, 2, 2, 0.2, lit, { material = neon })
			add("Door", 0, 2.6, -2.6, 2.6, 5.2, 0.3, rgb(190, 60, 60))
			add("Knob", 0.9, 2.5, -2.9, 0.3, 0.3, 0.3, gold, { shape = ball })
			add("Porch", 0, 0.3, -4.6, 9, 0.6, 3.6, white)
			add("PorchRoof", 0, 5.4, -4.6, 9.6, 0.5, 4.4, rgb(74, 62, 92))
			add("Chimney", 5.4, 13.4, 5, 2, 5, 2, brick, { material = Enum.Material.Brick })
			add("Path", 0, 0.06, -9, 2.8, 0.1, 6, rgb(196, 190, 200), { material = Enum.Material.Concrete })
			for i = -6, 6 do
				if math.abs(i) > 1 then
					add("Picket", i * 2.2, 1.1, -11.4, 0.7, 2.6, 0.3, white)
					add("Rail", i * 2.2, 1.3, -11.2, 2.2, 0.3, 0.2, white)
				end
			end
			add("MailPost", 3.4, 1.2, -11.2, 0.3, 2.4, 0.3, rgb(110, 74, 50))
			add("MailBox", 3.4, 2.7, -11.2, 0.9, 0.9, 1.5, rgb(64, 120, 220))
			add("MailFlag", 3.9, 3.1, -11.2, 0.1, 0.8, 0.3, rgb(255, 82, 66))
			lamp(add, -13, -8)
		end
		local function van(home)
			local add = at(home, 1)
			add("Road", 0, -0.5, 0, 24, 1, 14, rgb(52, 54, 68), { material = Enum.Material.Asphalt })
			add("RoadBase", 0, -2, 0, 20, 2, 10, rgb(134, 92, 62), { material = Enum.Material.Ground })
			for i = -2, 2 do add("Dash", i * 4.8, 0.04, -5.4, 2.6, 0.1, 0.4, gold, { material = neon }) end
			add("Van", 1, 4.4, 0, 12, 6.4, 6, rgb(255, 246, 236))
			add("Cab", -6.6, 3.4, 0, 3.4, 4.4, 5.8, rgb(255, 176, 206))
			add("VanStripe", 1, 2.4, -3.05, 12, 0.9, 0.1, rgb(255, 120, 170))
			add("Hatch", 1.6, 5, -3.05, 5.4, 2.6, 0.1, rgb(255, 222, 160), { material = neon })
			add("Awning", 1.6, 6.9, -4, 6, 0.3, 2.2, rgb(96, 200, 255), { turn = CFrame.Angles(0.3, 0, 0) })
			add("Windscreen", -8.35, 4, 0, 0.1, 2, 4.8, rgb(150, 210, 240))
			for _, x in { -5.6, 4.4 } do add("Tyre", x, 1.1, -2.9, 2.2, 2.2, 0.6, dark, { shape = tube, turn = along }) end
			add("Cone", 2, 9, 0, 1.6, 3, 1.6, rgb(226, 166, 96))
			for i, scoop in { rgb(255, 150, 190), rgb(255, 246, 220), rgb(150, 110, 80) } do add("Scoop", 2, 10 + i * 1.3, 0, 2.9 - i * 0.4, 2.9 - i * 0.4, 2.9 - i * 0.4, scoop, { shape = ball }) end
		end
		-- The Mall: shop fronts and a fountain.
		local function shop(home, name, color)
			local add = at(home, 1)
			add("Tiles", 0, -0.5, 0, 24, 1, 14, rgb(226, 220, 236), { material = Enum.Material.Marble })
			add("TilesBase", 0, -2.2, 0, 20, 2.4, 10, rgb(88, 78, 132))
			add("Shop", 0, 6, 3, 22, 12, 7, rgb(88, 78, 132))
			label(add("ShopSign", 0, 9.8, -0.7, 20, 3.4, 0.4, dark), Enum.NormalId.Front, name, color, 130)
			add("ShopTrim", 0, 7.8, -0.75, 20, 0.3, 0.4, color, { material = neon })
			for _, side in { -1, 1 } do
				add("Display", side * 6, 3.8, -0.6, 7, 5.8, 0.2, rgb(255, 232, 190), { material = neon })
				add("Dummy", side * 6, 2.8, -1, 1.4, 3.4, 0.7, side < 0 and color or pink)
				add("DummyHead", side * 6, 5.2, -1, 1.1, 1.1, 1.1, rgb(240, 236, 226), { shape = ball })
				add("Planter", side * 9.6, 1, -4.6, 2, 2, 2, rgb(250, 250, 250))
				add("Plant", side * 9.6, 3.2, -4.6, 3, 3, 3, rgb(74, 164, 84), { shape = ball })
			end
			add("ShopDoor", 0, 3, -0.6, 3.4, 6, 0.2, rgb(150, 210, 240))
		end
		local function fountain(home)
			local add = at(home, 1)
			for i, tier in { { 9, 1.6, 0.8 }, { 5, 1.4, 3.6 }, { 2.6, 1.2, 6 } } do
				add("Bowl", 0, tier[3], 0, tier[2], tier[1] * 2, tier[1] * 2, rgb(226, 220, 236), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)), material = Enum.Material.Marble })
				add("Water", 0, tier[3] + tier[2] / 2, 0, 0.2, tier[1] * 2 - 1, tier[1] * 2 - 1, cyan, { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)), material = neon, transparency = 0.2 })
				if i < 3 then add("Stem", 0, tier[3] + 1.6, 0, 3, 1.6, 1.6, rgb(226, 220, 236), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)) }) end
			end
			add("FountainBase", 0, -1.6, 0, 3, 14, 14, rgb(88, 78, 132), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)) })
			add("Jet", 0, 8.6, 0, 0.8, 4, 0.8, rgb(210, 250, 255), { material = neon, transparency = 0.2 })
		end
		-- Toy Works: a rocket and a tower of blocks.
		local function rocket(home)
			local add = at(home, 1)
			add("Toy", 0, -0.6, 0, 1.2, 13, 13, rgb(255, 196, 40), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)) })
			add("Rocket", 0, 8.4, 0, 12, 5.4, 5.4, rgb(250, 244, 230), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)) })
			add("Nose", 0, 14.6, 0, 5.4, 5.4, 5.4, rgb(255, 82, 66), { shape = ball })
			add("Porthole", 0, 10.4, -2.7, 0.4, 2.6, 2.6, rgb(120, 210, 255), { shape = tube, turn = along, material = neon })
			for i = 1, 4 do add("RocketFin", math.cos(i * 1.571) * 3.6, 3.4, math.sin(i * 1.571) * 3.6, 3, 5, 0.6, rgb(255, 82, 66), { turn = CFrame.Angles(0, -i * 1.571, 0) }) end
		end
		local function blocks(home)
			local add = at(home, 1)
			for i, b in { { -3.6, 3, 7, rgb(255, 82, 66), "J" }, { 3.6, 3, 7, rgb(255, 196, 40), "A" }, { 0, 9.6, 6.4, rgb(64, 156, 255), "M" }, { 0.6, 15, 4.4, rgb(96, 222, 120), "Z" } } do
				label(add("Toy", b[1], b[2], 0, b[3], b[3] * 0.95, b[3], b[4], { turn = CFrame.Angles(0, (i - 2) * 0.12, 0) }), Enum.NormalId.Front, b[5], rgb(255, 255, 255), 220)
			end
		end
		-- The Dojo: a pagoda, a garden gate and bamboo.
		local function pagoda(home)
			local add = at(home, 1)
			add("Rock", 0, -1.4, 0, 3, 24, 24, rgb(52, 74, 72), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)), material = Enum.Material.Slate })
			for i = 0, 3 do
				local wide = 13 - i * 2.4
				add("Storey", 0, 2.4 + i * 5, 0, wide, 4.2, wide, rgb(246, 236, 214))
				for _, x in { -1, 1 } do add("Beam", x * wide / 2, 2.4 + i * 5, -wide / 2, 0.6, 4.2, 0.6, rgb(150, 44, 44)) end
				add("Screen", 0, 2.2 + i * 5, -wide / 2 - 0.05, wide * 0.42, 2.8, 0.2, rgb(255, 214, 130), { material = neon })
				add("Eave", 0, 4.9 + i * 5, 0, wide + 5, 0.8, wide + 5, rgb(44, 60, 72))
				add("EaveTop", 0, 5.5 + i * 5, 0, wide + 1.6, 0.6, wide + 1.6, rgb(44, 60, 72))
			end
			add("Spire", 0, 23.4, 0, 0.5, 5, 0.5, gold, { material = neon })
		end
		local function grove(home)
			local add = at(home, 1)
			add("Rock", 0, -1.2, 0, 2.6, 20, 20, rgb(52, 74, 72), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)), material = Enum.Material.Slate })
			add("Moss", 0, 0.2, 0, 0.4, 19, 19, rgb(84, 140, 92), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)), material = Enum.Material.Grass })
			for i = 1, 9 do
				local a, far, tall = i * 2.4, 3 + i * 0.6, 11 + rng() * 6
				add("Bamboo", math.cos(a) * far, tall / 2, math.sin(a) * far, tall, 0.8, 0.8, rgb(112, 190, 96), { shape = tube, turn = CFrame.Angles(0, 0, math.rad(90)) })
				add("BambooLeaf", math.cos(a) * far, tall, math.sin(a) * far, 3.4, 1, 1.6, rgb(74, 160, 84), { turn = CFrame.Angles(0, a, 0.3) })
			end
			for _, side in { -1, 1 } do
				add("GardenPost", side * 4.4, 4.6, -7.4, 0.9, 9, 0.9, rgb(190, 52, 48))
				add("Lantern", side * 2.4, 6, -7.4, 1.5, 1.5, 1.5, rgb(255, 170, 90), { shape = ball, material = neon })
			end
			add("GardenBeam", 0, 7.6, -7.4, 10, 0.6, 0.7, rgb(190, 52, 48))
			add("GardenTop", 0, 9.2, -7.4, 12.4, 0.8, 1.3, rgb(44, 40, 54))
		end

		local paints = { rgb(150, 190, 226), rgb(240, 206, 140), rgb(186, 214, 160), rgb(228, 160, 150) }
		local shops = { { "KICKS & CAPS", gold }, { "VINYL VAULT", pink }, { "NOODLE BAR", cyan }, { "PIXEL ARCADE", lime } }
		-- What each zone is built from: how much room it needs, how high it sits.
		local kinds = {
			{ { 21, -3, function(home, n) house(home, paints[n % #paints + 1]) end }, { 15, 2, van } },
			{ { 22, -4, function(home, n) building(home, murals[n % #murals + 1][1], murals[n % #murals + 1][2]) end }, { 15, 2, court },
				{ 15, 2, function(home, n) lowrider(home, ({ rgb(128, 60, 214), rgb(214, 40, 70), rgb(30, 140, 130) })[n % 3 + 1]) end }, { 10, 2, function(home) boombox(home, 0.95) end } },
			{ { 16, 0, function(home, n) shop(home, shops[n % #shops + 1][1], shops[n % #shops + 1][2]) end }, { 13, 0, fountain } },
			{ { 14, -2, rocket }, { 13, -2, blocks } },
			{ { 21, -6, pagoda }, { 14, 0, grove } },
		}
		local built = {}
		for zone, list in kinds do
			built[zone] = 0
			for i, frame in zones[zone] do
				for turn, side in { -1, 1 } do
					local kind = list[(i + (turn - 1) * (#list // 2) + (turn == 2 and i // #list or 0)) % #list + 1]
					local radius, sits, build = kind[1], kind[2], kind[3]
					local spot
					for out = 16 + radius, 66, 3 do
						for _, forward in { 4, 14, -8, 26, 38 } do
							for _, lift in { sits, sits + 9, sits - 14 } do
								local centre = frame * CFrame.new(side * out, lift, -forward)
								if not spot and fits(centre.Position, radius) then spot = centre end
							end
						end
					end
					if spot then
						local toward = frame.Position + frame.LookVector * 22
						build(CFrame.lookAt(spot.Position, Vector3.new(toward.X, spot.Position.Y, toward.Z)), built[zone])
						built[zone] += 1
					end
				end
			end
		end

		-- One neighbour per zone, standing on its first checkpoint.
		local neighbours = {
			-- name, skin, top, legs, hair, and what makes them them
			{ "Auntie Opal", rgb(124, 78, 54), rgb(255, 209, 82), rgb(96, 70, 150), rgb(150, 80, 210), function(n)
				n("Body", 0, 2.6, -0.56, 1.7, 2.6, 0.1, rgb(250, 250, 250), { name = "Apron" })
				n("Head", 0, 5.9, 0.2, 1.1, 1, 1.1, rgb(150, 80, 210), { name = "Wrap" })
				n("ArmR", 1.42, 2.2, -1.3, 0.2, 0.2, 2, rgb(204, 210, 224), { name = "Spatula" })
				n("ArmR", 1.42, 2.2, -2.5, 0.8, 0.1, 0.8, rgb(204, 210, 224), { name = "Spatula" })
			end },
			{ "Kiko", rgb(232, 186, 140), rgb(96, 222, 120), rgb(48, 52, 72), rgb(30, 26, 30), function(n)
				n("Head", 0, 5.36, -0.1, 1.5, 0.5, 1.6, rgb(255, 120, 40), { name = "Beanie" })
				n("Body", -1.9, 1.7, 0.3, 0.3, 3.4, 1, rgb(255, 84, 170), { name = "Skateboard", turn = CFrame.Angles(0.14, 0, 0.14) })
			end },
			{ "Rosa", rgb(214, 150, 106), rgb(74, 126, 214), rgb(40, 58, 110), rgb(70, 40, 30), function(n)
				n("Head", 0, 5.4, -0.1, 1.5, 0.4, 1.5, rgb(40, 58, 110), { name = "PostCap" })
				n("Head", 0, 5.24, -1, 1.2, 0.12, 0.7, rgb(40, 58, 110), { name = "PostBrim" })
				n("Body", 1.2, 1.9, 0.5, 0.8, 1.5, 1.8, rgb(150, 96, 56), { name = "Satchel" })
			end },
			{ "Coach Dev", rgb(170, 112, 76), rgb(255, 140, 50), rgb(255, 140, 50), rgb(24, 20, 22), function(n)
				n("Body", 0, 3, -0.56, 0.24, 2, 0.1, rgb(250, 250, 250), { name = "Zip" })
				n("Body", 0.2, 3.1, -0.7, 0.4, 0.3, 0.3, rgb(204, 210, 224), { name = "Whistle" })
				n("Head", 0, 5.2, 0, 1.44, 0.24, 1.44, rgb(250, 250, 250), { name = "Sweatband" })
			end },
			{ "Sensei Bo", rgb(236, 196, 156), rgb(236, 236, 240), rgb(60, 64, 84), rgb(236, 236, 240), function(n)
				n("Head", 0, 3.8, -0.66, 0.7, 1.9, 0.3, rgb(236, 236, 240), { name = "Beard" })
				n("Head", 0, 5.9, 0.1, 0.6, 0.7, 0.6, rgb(236, 236, 240), { name = "Topknot" })
				n("Body", 0, 2.2, 0, 2.1, 0.4, 1.1, rgb(30, 30, 40), { name = "Belt" })
				n("ArmR", 1.7, 2.4, -0.7, 0.24, 5.6, 0.24, rgb(150, 104, 60), { name = "Staff" })
			end },
			{ "Big Theo", rgb(92, 58, 42), rgb(222, 176, 70), rgb(222, 176, 70), rgb(24, 20, 22), function(n)
				n("Body", 0, 2.6, 0, 2.2, 0.3, 1.2, rgb(190, 255, 80), { name = "Stripe", material = neon })
				n("Head", 0, 5.4, 0, 1.6, 0.7, 1.6, rgb(200, 40, 40), { name = "Helmet" })
				n("Head", 0, 5.1, 0.1, 2.2, 0.16, 2.4, rgb(200, 40, 40), { name = "HelmetBrim" })
			end },
			{ "Juno", rgb(150, 98, 66), rgb(120, 80, 54), rgb(70, 90, 80), rgb(200, 70, 90), function(n)
				n("Head", 0, 5, -0.66, 1.2, 0.4, 0.2, rgb(96, 240, 230), { name = "Goggles", material = neon })
				n("Head", 0, 5.5, 0.5, 1.6, 1.6, 1.2, rgb(200, 70, 90), { name = "Curls" })
				n("Body", 0.6, 3.9, 0.7, 0.5, 0.4, 1.8, rgb(255, 209, 82), { name = "Scarf" })
			end },
			{ "Professor Lux", rgb(244, 206, 176), rgb(250, 250, 250), rgb(90, 60, 150), rgb(120, 230, 240), function(n)
				n("Head", 0, 5.7, 0, 1.9, 1.1, 1.7, rgb(120, 230, 240), { name = "WildHair" })
				for _, side in { -1, 1 } do n("Head", side * 0.36, 4.8, -0.7, 0.6, 0.6, 0.16, rgb(255, 214, 100), { name = "Specs", material = neon }) end
			end },
		}
		for zone, who in neighbours do
			local frame = zones[zone][1]
			local spot, look = (frame * CFrame.new(6, 0, 3.2)).Position, frame.LookVector
			-- Turned to face whoever is standing on the checkpoint.
			local turn = math.atan2(-look.X, -look.Z) + math.rad(118)
			local n = person(street, who[1], spot, turn, 1.15, zone, "Still")
			local figure = street:FindFirstChild(who[1])
			figure:RemoveTag("Dancer")
			figure:AddTag("Neighbour")
			for _, side in { -1, 1 } do
				n("Body", side * 0.52, 1.1, 0, 0.94, 1.9, 0.98, who[4], { name = "Leg" })
				n("Body", side * 0.52, 0.2, -0.14, 1, 0.4, 1.3, rgb(40, 40, 52), { name = "Shoe" })
				local arm = side < 0 and "ArmL" or "ArmR"
				n(arm, side * 1.42, 3.4, 0, 0.84, 1.2, 0.86, who[3], { name = "Sleeve" })
				n(arm, side * 1.42, 2.4, 0, 0.7, 0.9, 0.74, who[2], { name = "Hand" })
			end
			n("Body", 0, 3, 0, 2, 2, 1.05, who[3], { name = "Top" })
			face(n("Head", 0, 4.7, 0, 1.3, 1.3, 1.3, who[2]))
			n("Head", 0, 5.1, 0.14, 1.44, 0.9, 1.42, who[5], { name = "Hair" })
			who[6](n)
		end
		boombox(startFrame * CFrame.new(12.4, 0, 9.5) * CFrame.Angles(0, math.rad(52), 0), 0.62)
		return built
	end

	return Extras
end
