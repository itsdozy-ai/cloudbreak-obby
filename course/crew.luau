-- Kyree, Damari and Mike: how each of them looks as a cartoon. The same look is
-- used on stage, in the caption portraits and on whoever plays as them.
--
-- `add(joint, name, x, y, z, sx, sy, sz, color, extra)`: feet at y = 0, body from
-- 2 to 4, head from 4.05 to 5.35, facing -Z. Parts marked base are plain blocks
-- that a player's own limbs stand in for.

local roblox = require("@lune/roblox")
local Enum, CFrame, Color3 = roblox.Enum, roblox.CFrame, roblox.Color3

local rgb = Color3.fromRGB
local BALL, NEON, METAL = Enum.PartType.Ball, Enum.Material.Neon, Enum.Material.Metal
local white, ink, silver, gold = rgb(250, 250, 250), rgb(24, 20, 24), rgb(210, 214, 226), rgb(255, 200, 70)

local function body(add, look)
	for _, side in { -1, 1 } do
		local arm = side < 0 and "ArmL" or "ArmR"
		add("Body", "Leg", side * 0.52, 1.2, 0, 0.94, 1.8, 0.98, look.Pants, { base = true })
		add("Body", "Shoe", side * 0.52, 0.22, -0.16, 1, 0.44, 1.36, look.Shoe, { base = true })
		add(arm, "Sleeve", side * 1.45, 3.5, 0, 0.88, 1, 0.92, look.Sleeve, { base = true })
		add(arm, "Forearm", side * 1.45, 2.7, 0, 0.78, 0.9, 0.82, look.Forearm, { base = true })
		add(arm, "Hand", side * 1.45, 2.08, 0, 0.68, 0.5, 0.72, look.Skin, { base = true })
	end
	add("Body", "Top", 0, 3, 0, 2, 2, 1, look.Shirt, { base = true })
end

local function features(add, look, shade, eyeHeight)
	add("Head", "Face", 0, 4.7, 0, 1.3, 1.3, 1.3, look.Skin)
	add("Head", "Nose", 0, 4.62, -0.7, 0.34, 0.26, 0.16, shade)
	for _, side in { -1, 1 } do
		add("Head", "Ear", side * 0.69, 4.72, 0.04, 0.14, 0.34, 0.26, shade)
		add("Head", "Eye", side * 0.29, 4.86, -0.66, 0.34, eyeHeight, 0.06, white)
		add("Head", "Pupil", side * 0.27, 4.85, -0.7, 0.17, eyeHeight * 0.72, 0.05, rgb(48, 28, 20))
		add("Head", "Glint", side * 0.27 - 0.04, 4.9, -0.73, 0.06, 0.06, 0.03, white, { material = NEON })
	end
end

local Crew = {}

Crew.Kyree = {
	Skin = rgb(190, 128, 90), Shirt = rgb(238, 232, 210), Sleeve = rgb(238, 232, 210), Forearm = rgb(190, 128, 90), Pants = rgb(48, 52, 74), Shoe = rgb(250, 250, 250),
	build = function(add, look)
		body(add, look)
		-- A cream tee with a brush-stroke badge.
		add("Body", "Collar", 0, 3.98, 0, 1.2, 0.2, 1.02, rgb(222, 214, 188))
		for _, s in { { 0, 3.42, 0.34, 0.07, 0.1 }, { 0.02, 3.22, 0.46, 0.08, -0.12 }, { 0, 3.12, 0.08, 0.5, 0.2 }, { -0.12, 2.86, 0.3, 0.07, 0.5 }, { 0.1, 2.74, 0.26, 0.07, -0.3 } } do
			add("Body", "Brush", s[1], s[2], -0.53, s[3], s[4], 0.05, ink, { turn = CFrame.Angles(0, 0, s[5]) })
		end
		features(add, look, rgb(172, 112, 78), 0.32)
		for _, side in { -1, 1 } do
			add("Head", "Brow", side * 0.31, 5.12, -0.68, 0.46, 0.12, 0.08, ink, { turn = CFrame.Angles(0, 0, side * -0.12) })
			add("Head", "Mustache", side * 0.17, 4.47, -0.68, 0.32, 0.08, 0.07, ink, { turn = CFrame.Angles(0, 0, side * 0.2) })
			add("Head", "Smile", side * 0.26, 4.36, -0.68, 0.08, 0.12, 0.06, rgb(120, 56, 50))
			add("Head", "HairSide", side * 0.7, 5.12, 0.2, 0.2, 0.7, 0.96, ink)
		end
		add("Head", "Mouth", 0, 4.31, -0.68, 0.46, 0.08, 0.06, rgb(120, 56, 50))
		add("Head", "Goatee", 0, 4.08, -0.6, 0.56, 0.16, 0.2, ink)
		-- A big curly fro.
		add("Head", "Hair", 0, 5.46, 0.08, 1.46, 0.5, 1.4, ink)
		add("Head", "HairBack", 0, 5, 0.7, 1.4, 1, 0.22, ink)
		for i = 1, 14 do
			local a = i * math.pi / 7
			add("Head", "Curl", math.cos(a) * 0.72, 5.5 + (i % 2) * 0.14, math.sin(a) * 0.68 + 0.08, 0.54, 0.54, 0.54, i % 3 == 0 and rgb(44, 34, 36) or ink, { shape = BALL })
		end
		for i = 1, 7 do
			local a = i * math.pi / 3.5
			add("Head", "Curl", math.cos(a) * 0.4, 5.84 + (i % 2) * 0.08, math.sin(a) * 0.38 + 0.08, 0.56, 0.56, 0.56, i % 3 == 0 and rgb(44, 34, 36) or ink, { shape = BALL })
		end
	end,
}

Crew.Damari = {
	Skin = rgb(168, 104, 72), Shirt = rgb(30, 30, 36), Sleeve = rgb(30, 30, 36), Forearm = rgb(30, 30, 36), Pants = rgb(40, 40, 50), Shoe = rgb(210, 214, 226),
	build = function(add, look)
		body(add, look)
		-- A black hoodie, a silver cross on the chest and a gold chain.
		add("Body", "Hood", 0, 3.96, 0.52, 1.6, 0.5, 0.5, rgb(40, 40, 48))
		add("Body", "NeckLine", 0, 3.92, -0.5, 0.5, 0.2, 0.06, look.Skin)
		add("Body", "Emblem", -0.62, 3.2, -0.53, 0.09, 0.78, 0.05, silver, { material = METAL })
		add("Body", "Emblem", -0.62, 3.36, -0.53, 0.42, 0.09, 0.05, silver, { material = METAL })
		for i = 1, 4 do
			for _, side in { -1, 1 } do add("Body", "Chain", side * (0.5 - i * 0.11), 4 - i * 0.2, -0.55, 0.13, 0.13, 0.08, gold, { material = METAL }) end
		end
		add("Body", "Pendant", 0, 2.94, -0.56, 0.11, 0.48, 0.08, gold, { material = METAL })
		add("Body", "Pendant", 0, 3.03, -0.56, 0.32, 0.11, 0.08, gold, { material = METAL })
		features(add, look, rgb(150, 90, 62), 0.22) -- easygoing eyes
		for _, side in { -1, 1 } do
			add("Head", "Brow", side * 0.31, 5.06, -0.68, 0.42, 0.09, 0.08, ink)
			add("Head", "Mustache", side * 0.15, 4.47, -0.68, 0.28, 0.06, 0.06, rgb(52, 34, 30), { turn = CFrame.Angles(0, 0, side * 0.16) })
			add("Head", "Earring", side * 0.7, 4.46, -0.44, 0.16, 0.16, 0.16, silver, { shape = BALL, material = METAL })
		end
		add("Head", "Teeth", 0, 4.36, -0.68, 0.44, 0.08, 0.06, white)
		add("Head", "Mouth", 0, 4.29, -0.68, 0.52, 0.08, 0.06, rgb(120, 56, 50))
		add("Head", "ChinHair", 0, 4.1, -0.62, 0.36, 0.1, 0.12, rgb(52, 34, 30))
		-- Locs with a middle part, down to the shoulders.
		add("Head", "Hair", 0, 5.42, 0.04, 1.44, 0.26, 1.4, ink)
		add("Head", "Part", 0, 5.56, -0.12, 0.06, 0.02, 1, look.Skin)
		for _, side in { -1, 1 } do
			for i = 0, 5 do
				add("Head", "Loc", side * (0.78 + (i % 2) * 0.05), 4.72 - (i % 3) * 0.08, -0.5 + i * 0.22, 0.2, 1.5, 0.2, i % 2 == 0 and ink or rgb(44, 32, 32))
				add("Head", "LocTop", side * (0.18 + i * 0.1), 5.52 - i * 0.03, -0.55 + i * 0.22, 0.34, 0.18, 0.2, ink)
			end
			for i = 1, 2 do add("Head", "Loc", side * (0.3 + i * 0.19), 5.26 - i * 0.05, -0.69, 0.18, 0.4 + i * 0.1, 0.14, ink, { turn = CFrame.Angles(0, 0, side * 0.35) }) end
		end
		for i = -3, 3 do add("Head", "Loc", i * 0.23, 4.62 - (i % 2) * 0.1, 0.76, 0.2, 1.7, 0.2, i % 2 == 0 and ink or rgb(44, 32, 32)) end
	end,
}

Crew.Mike = {
	Skin = rgb(126, 78, 52), Shirt = rgb(40, 46, 54), Sleeve = rgb(40, 46, 54), Forearm = rgb(40, 46, 54), Pants = rgb(58, 62, 78), Shoe = rgb(64, 156, 255),
	build = function(add, look)
		body(add, look)
		-- A black quarter-zip with the collar up.
		for _, side in { -1, 1 } do add("Body", "Collar", side * 0.42, 3.98, -0.3, 0.5, 0.36, 0.6, rgb(22, 24, 30), { turn = CFrame.Angles(0, 0, side * 0.3) }) end
		add("Body", "CollarBack", 0, 4, 0.32, 1.3, 0.36, 0.4, rgb(22, 24, 30))
		add("Body", "Zip", 0, 3.44, -0.52, 0.07, 0.86, 0.05, silver, { material = METAL })
		add("Body", "ZipPull", 0, 3.02, -0.56, 0.12, 0.22, 0.06, silver, { material = METAL })
		for _, side in { -1, 1 } do add("Body", "Piping", side * 0.76, 3, -0.52, 0.05, 1.7, 0.04, rgb(64, 156, 255), { material = NEON }) end
		features(add, look, rgb(110, 66, 44), 0.26)
		for _, side in { -1, 1 } do
			add("Head", "Brow", side * 0.31, 5.08, -0.68, 0.42, 0.1, 0.08, ink)
			add("Head", "Mustache", side * 0.18, 4.47, -0.68, 0.36, 0.09, 0.08, ink, { turn = CFrame.Angles(0, 0, side * 0.18) })
			add("Head", "Jaw", side * 0.52, 4.2, -0.56, 0.22, 0.4, 0.26, ink, { turn = CFrame.Angles(0, 0, side * -0.2) })
			add("Head", "HairSide", side * 0.69, 5.14, 0.16, 0.16, 0.6, 1, ink)
		end
		add("Head", "Mouth", 0, 4.33, -0.68, 0.44, 0.08, 0.06, rgb(130, 66, 60))
		add("Head", "Beard", 0, 4.06, -0.54, 0.94, 0.28, 0.4, ink)
		add("Head", "Beard", 0, 3.9, -0.56, 0.62, 0.2, 0.32, ink)
		-- Short twists.
		add("Head", "Hair", 0, 5.4, 0.06, 1.44, 0.36, 1.38, ink)
		add("Head", "HairBack", 0, 5, 0.68, 1.38, 0.9, 0.18, ink)
		for x = -2, 2 do
			for z = -2, 2 do
				add("Head", "Twist", x * 0.31, 5.66 - (math.abs(x) + math.abs(z)) * 0.04, z * 0.3 + 0.06, 0.2, 0.36, 0.2, (x + z) % 2 == 0 and ink or rgb(46, 36, 38), { turn = CFrame.Angles(z * 0.24, 0, x * -0.26) })
			end
		end
	end,
}

return Crew
