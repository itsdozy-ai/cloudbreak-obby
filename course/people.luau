-- Everybody in the story, as cartoon figures: the four friends, three officers,
-- the neighbor and the driver.
--
-- add(joint, name, x, y, z, width, height, depth, color, extra). Feet are at
-- y = 0 and people face -Z, so their right hand is on +X. Joint says which limb a
-- part moves with. Parts marked base are plain blocks that a player's own body
-- stands in for when they wear the look.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local CFrame, Vector3, Color3 = roblox.CFrame, roblox.Vector3, roblox.Color3
local rgb, shade, M = Kit.rgb, Kit.shade, Kit.M

local ink, white, silver, gold = rgb(22, 18, 20), rgb(248, 248, 246), rgb(206, 212, 224), rgb(255, 200, 74)
local function tilt(x, y, z) return CFrame.Angles(x or 0, y or 0, z or 0) end
local function both(f) f(-1); f(1) end

local function body(add, look)
	both(function(side)
		local hand = side < 0 and "L" or "R"
		add("Leg" .. hand, "Thigh", side * 0.52, 1.6, 0, 0.94, 1, 0.96, look.Pants, { base = true })
		add("Shin" .. hand, "Shin", side * 0.52, 0.78, 0, 0.86, 0.8, 0.88, look.Pants, { base = true })
		add("Shin" .. hand, "Cuff", side * 0.52, 0.46, 0, 0.92, 0.14, 0.94, shade(look.Pants, 1.25), { base = true })
		add("Shin" .. hand, "Shoe", side * 0.52, 0.25, -0.14, 0.92, 0.36, 1.3, look.Shoe, { base = true })
		add("Shin" .. hand, "Sole", side * 0.52, 0.06, -0.16, 1, 0.12, 1.4, look.Sole or white, { base = true })
		add("Shin" .. hand, "Laces", side * 0.52, 0.45, -0.42, 0.4, 0.06, 0.5, look.Sole or white, { base = true })
		add("Arm" .. hand, "Sleeve", side * 1.42, 3.52, 0, 0.82, 0.96, 0.88, look.Sleeve, { base = true })
		add("Fore" .. hand, "Forearm", side * 1.42, 2.68, 0, 0.72, 0.8, 0.76, look.Forearm, { base = true })
		add("Fore" .. hand, "Hand", side * 1.42, 2.08, 0, 0.6, 0.46, 0.62, look.Skin, { base = true })
		add("Fore" .. hand, "Thumb", side * 1.12, 2.16, -0.18, 0.18, 0.32, 0.22, shade(look.Skin, 0.94), { base = true })
	end)
	add("Body", "Top", 0, 3.06, 0, 2, 1.88, 1, look.Shirt, { base = true })
	add("Body", "Belt", 0, 2.12, 0, 1.98, 0.2, 0.98, shade(look.Pants, 0.7), { base = true })
	add("Body", "Neck", 0, 4.02, 0, 0.66, 0.34, 0.64, shade(look.Skin, 0.9))
end

-- Eyes, nose, lips and ears. o: eye (height), lip, wide (nose), lash, brow
local function features(add, look, o)
	local skin, dark = look.Skin, shade(look.Skin, 0.86)
	add("Head", "Face", 0, 4.88, 0, 1.3, 0.96, 1.28, skin)
	add("Head", "Jaw", 0, 4.32, -0.01, 1.18, 0.44, 1.2, skin)
	add("Head", "Chin", 0, 4.1, -0.1, 0.78, 0.2, 0.94, skin)
	add("Head", "NoseBridge", 0, 4.8, -0.68, 0.17, 0.36, 0.12, shade(skin, 1.04))
	add("Head", "NoseTip", 0, 4.6, -0.72, 0.2, 0.17, 0.2, shade(skin, 1.06))
	both(function(side)
		add("Head", "Nostril", side * 0.13, 4.57, -0.69, 0.15 * o.wide, 0.13, 0.15, dark)
		add("Head", "Ear", side * 0.68, 4.74, 0.04, 0.14, 0.36, 0.26, skin)
		add("Head", "EarInner", side * 0.75, 4.74, 0, 0.03, 0.2, 0.13, dark)
		add("Head", "Eye", side * 0.29, 4.87, -0.64, 0.34, o.eye, 0.05, white)
		add("Head", "Iris", side * 0.28, 4.865, -0.665, 0.19, math.min(o.eye, 0.2), 0.04, rgb(74, 42, 26))
		add("Head", "Pupil", side * 0.28, 4.865, -0.685, 0.1, math.min(o.eye * 0.7, 0.12), 0.03, ink)
		add("Head", "Glint", side * 0.28 + 0.045, 4.91, -0.7, 0.045, 0.045, 0.03, white, { material = M.Neon })
		add("Head", "Lid", side * 0.29, 4.87 + o.eye / 2 + 0.02, -0.66, 0.38, 0.07, 0.08, dark)
		add("Head", "Lash", side * 0.29, 4.87 + o.eye / 2 - 0.02, -0.675, 0.36, 0.03, 0.06, ink)
		add("Head", "UnderEye", side * 0.29, 4.87 - o.eye / 2 - 0.03, -0.645, 0.3, 0.035, 0.04, shade(skin, 0.92))
		add("Head", "Brow", side * 0.23, 5.08 + (o.browUp or 0), -0.66, 0.22, o.brow, 0.09, ink, { turn = tilt(0, 0, side * 0.1) })
		add("Head", "Brow", side * 0.41, 5.085 + (o.browUp or 0), -0.65, 0.2, o.brow * 0.8, 0.08, ink, { turn = tilt(0, 0, side * -0.16) })
		add("Head", "Cheek", side * 0.42, 4.6, -0.625, 0.3, 0.16, 0.05, shade(skin, 1.05))
	end)
	add("Head", "Mouth", 0, 4.325, -0.622, 0.36, 0.05, 0.04, rgb(70, 26, 28))
	add("Head", "LipTop", 0, 4.37, -0.63, 0.42, 0.06, 0.05, shade(o.lip, 0.86))
	add("Head", "LipBottom", 0, 4.275, -0.63, 0.38, 0.08, 0.06, o.lip)
end

-- Curls spread evenly over the top and back of the head. keep() trims them.
local function curls(add, count, radius, size, tones, keep, name)
	for i = 1, count do
		local up = 1 - (i - 0.5) / count * 1.25
		local around = i * 2.39996
		local flat = math.sqrt(math.max(0, 1 - up * up))
		local x, y, z = math.cos(around) * flat * radius.X, 5.14 + up * radius.Y, math.sin(around) * flat * radius.Z + 0.1
		if not keep or keep(x, y, z) then
			local s = size * (0.86 + (i * 7 % 5) * 0.07)
			add("Head", name or "Curl", x, y, z, s, s, s, tones[i % #tones + 1], { shape = "Ball" })
		end
	end
end
-- Hair stays off the face.
local function offFace(x, y, z) return not (z < -0.2 and y < 5.24) and not (z < 0.15 and y < 4.95) end

local People = {}

People.Kyree = {
	Skin = rgb(196, 138, 100), Shirt = rgb(240, 233, 212), Sleeve = rgb(240, 233, 212), Forearm = rgb(196, 138, 100), Pants = rgb(62, 78, 108), Shoe = rgb(245, 245, 245),
	build = function(add, look)
		body(add, look)
		add("Body", "Collar", 0, 3.95, 0, 1.06, 0.16, 1.03, rgb(224, 216, 190))
		-- The brush characters on the chest, one above the other, stroke by stroke.
		local function stroke(x, y, wide, tall, lean)
			add("Body", "Brush", -x, y, -0.515, wide, tall, 0.03, ink, { turn = tilt(0, 0, lean or 0) })
		end
		stroke(0, 3.66, 0.34, 0.05, 0.05); stroke(0, 3.52, 0.28, 0.05, 0.04); stroke(0, 3.36, 0.44, 0.06, 0.03); stroke(0, 3.51, 0.055, 0.32)
		stroke(-0.03, 3.2, 0.28, 0.045, 0.05); stroke(0, 3.17, 0.05, 0.18); stroke(0, 3.09, 0.46, 0.05, 0.04); stroke(-0.02, 3.06, 0.05, 0.4, -0.72)
		stroke(-0.09, 2.85, 0.045, 0.28); stroke(0.13, 2.85, 0.045, 0.28); stroke(0.02, 2.97, 0.25, 0.04); stroke(0.02, 2.86, 0.22, 0.035); stroke(0.02, 2.73, 0.25, 0.04)
		features(add, look, { eye = 0.26, lip = rgb(178, 104, 90), wide = 1, brow = 0.09 })
		add("Head", "NoseStud", -0.2, 4.6, -0.78, 0.07, 0.07, 0.07, silver, { shape = "Ball", material = M.Metal })
		both(function(side)
			add("Head", "Mustache", side * 0.13, 4.45, -0.64, 0.26, 0.05, 0.05, rgb(58, 38, 32), { turn = tilt(0, 0, side * 0.14) })
			add("Head", "Goatee", side * 0.25, 4.25, -0.61, 0.05, 0.22, 0.05, rgb(58, 38, 32), { turn = tilt(0, 0, side * -0.15) })
		end)
		add("Head", "Goatee", 0, 4.13, -0.585, 0.42, 0.12, 0.08, rgb(48, 32, 28))
		-- A big curly fro, with one curl loose on the forehead.
		local tones = { ink, rgb(38, 28, 28), rgb(54, 40, 38) }
		add("Head", "Hair", 0, 5.4, 0.1, 1.42, 0.46, 1.36, ink)
		add("Head", "Hair", 0, 4.98, 0.56, 1.24, 0.8, 0.3, ink)
		curls(add, 74, Vector3.new(0.86, 0.78, 0.8), 0.44, tones, offFace)
		for i, spot in { { 0.03, 5.32, -0.72 }, { -0.05, 5.21, -0.74 }, { -0.02, 5.11, -0.74 }, { 0.05, 5.06, -0.73 } } do
			add("Head", "LooseCurl", spot[1], spot[2], spot[3], 0.13 - i * 0.012, 0.13, 0.1, tones[i % 3 + 1], { shape = "Ball" })
		end
	end,
}

People.Damari = {
	Skin = rgb(164, 106, 74), Shirt = rgb(26, 26, 31), Sleeve = rgb(26, 26, 31), Forearm = rgb(26, 26, 31), Pants = rgb(46, 46, 54), Shoe = rgb(196, 202, 214), Sole = rgb(236, 236, 240),
	build = function(add, look)
		body(add, look)
		-- Black hoodie, silver diamond on the chest, gold chain.
		add("Body", "Hood", 0, 3.94, 0.5, 1.5, 0.52, 0.5, rgb(36, 36, 42))
		both(function(side)
			add("Body", "Hood", side * 0.6, 3.98, 0.12, 0.34, 0.36, 0.9, rgb(36, 36, 42), { turn = tilt(0, 0, side * 0.35) })
			add("Body", "Drawstring", side * 0.24, 3.52, -0.53, 0.05, 0.6, 0.05, rgb(208, 208, 214))
			add("Body", "Diamond", -0.56 + side * 0.13, 3.38, -0.515, 0.05, 0.36, 0.03, silver, { material = M.Metal, turn = tilt(0, 0, side * 0.62) })
			add("Body", "Diamond", -0.56 + side * 0.13, 3.1, -0.515, 0.05, 0.36, 0.03, silver, { material = M.Metal, turn = tilt(0, 0, side * -0.62) })
		end)
		add("Body", "Pocket", 0, 2.52, -0.52, 1.24, 0.56, 0.06, rgb(34, 34, 40))
		for i = -5, 5 do
			local sag = 1 - (i / 5) ^ 2
			add("Body", "Link", i * 0.095, 3.98 - sag * 0.36, -0.55 - sag * 0.02, 0.12, 0.1, 0.05, gold, { material = M.Metal, turn = tilt(0, 0, i * 0.17) })
			add("Body", "LinkGap", i * 0.095, 3.98 - sag * 0.36, -0.572 - sag * 0.02, 0.05, 0.03, 0.02, rgb(120, 84, 24), { turn = tilt(0, 0, i * 0.17) })
		end
		features(add, look, { eye = 0.2, lip = rgb(146, 84, 74), wide = 1.05, brow = 0.08 })
		add("Head", "NoseStud", -0.2, 4.6, -0.78, 0.07, 0.07, 0.07, silver, { shape = "Ball", material = M.Metal })
		both(function(side)
			add("Head", "Mustache", side * 0.12, 4.45, -0.64, 0.24, 0.04, 0.05, rgb(60, 38, 30), { turn = tilt(0, 0, side * 0.14) })
		end)
		add("Head", "ChinHair", 0, 4.13, -0.585, 0.26, 0.07, 0.06, rgb(74, 46, 34))
		-- Two-strand twists from a middle part, down to the shoulders.
		local tones = { ink, rgb(44, 32, 30) }
		add("Head", "Hair", 0, 5.4, 0.06, 1.38, 0.24, 1.32, ink)
		add("Head", "Hair", 0, 5, 0.62, 1.34, 0.8, 0.2, ink)
		add("Head", "PartLine", 0, 5.53, -0.1, 0.05, 0.02, 1.04, look.Skin)
		local function twist(x, z, top, length, lean)
			for i = 1, length do
				add("Head", "Twist", x + lean * i * 0.05, top - i * 0.25, z, 0.15, 0.3, 0.15, tones[i % 2 + 1], { turn = tilt(0, 0.78, (i % 2 == 0 and 1 or -1) * 0.34) })
			end
		end
		both(function(side)
			for i = 0, 5 do
				twist(side * (0.72 + (i % 2) * 0.1), -0.6 + i * 0.25, 5.46 - (i % 3) * 0.06, 5 + i % 2, side * (0.3 + i % 2 * 0.3))
				add("Head", "TwistRoot", side * 0.42, 5.5, -0.56 + i * 0.23, 0.72, 0.15, 0.2, tones[i % 2 + 1], { turn = tilt(0, 0, side * -0.18) })
			end
		end)
		for i = -2, 2 do twist(i * 0.27, 0.74, 5.4, 6, 0) end
	end,
}

People.Mike = {
	Skin = rgb(116, 72, 50), Shirt = rgb(24, 25, 29), Sleeve = rgb(24, 25, 29), Forearm = rgb(116, 72, 50), Pants = rgb(84, 86, 74), Shoe = rgb(180, 44, 44),
	build = function(add, look)
		body(add, look)
		add("Body", "Collar", 0, 3.95, 0, 1.06, 0.18, 1.03, rgb(38, 40, 46))
		add("Body", "Seam", 0, 2.2, -0.51, 1.98, 0.06, 0.03, rgb(38, 40, 46))
		both(function(side) add("Body", "Seam", side * 0.99, 3.5, 0, 0.04, 0.96, 1.01, rgb(38, 40, 46)) end)
		features(add, look, { eye = 0.23, lip = rgb(128, 72, 66), wide = 1.2, brow = 0.1 })
		local beard = rgb(26, 20, 20)
		both(function(side)
			add("Head", "Mustache", side * 0.14, 4.455, -0.64, 0.3, 0.08, 0.07, beard, { turn = tilt(0, 0, side * 0.16) })
			add("Head", "Beard", side * 0.31, 4.29, -0.6, 0.1, 0.3, 0.1, beard, { turn = tilt(0, 0, side * -0.12) })
			add("Head", "Beard", side * 0.5, 4.2, -0.4, 0.22, 0.26, 0.5, beard)
		end)
		add("Head", "Beard", 0, 4.1, -0.5, 0.92, 0.26, 0.36, beard)
		add("Head", "Beard", 0, 3.95, -0.5, 0.66, 0.22, 0.32, beard)
		for i = -3, 3 do
			add("Head", "BeardCurl", i * 0.13, 4.02 - (i % 2) * 0.08, -0.66, 0.17, 0.17, 0.12, i % 2 == 0 and beard or rgb(42, 32, 32), { shape = "Ball" })
		end
		-- A full, short afro of little twists.
		local tones = { rgb(24, 18, 18), rgb(36, 27, 26), rgb(48, 37, 35) }
		add("Head", "Hair", 0, 5.4, 0.12, 1.34, 0.4, 1.2, tones[1])
		add("Head", "Hair", 0, 5, 0.58, 1.34, 0.8, 0.26, tones[1])
		both(function(side) add("Head", "Sideburn", side * 0.655, 4.98, -0.24, 0.05, 0.6, 0.3, tones[1]) end)
		curls(add, 66, Vector3.new(0.84, 0.66, 0.8), 0.36, tones, offFace)
		for i = -3, 3 do add("Head", "Curl", i * 0.21, 5.44 + (i % 2) * 0.06, -0.6, 0.27, 0.27, 0.27, tones[i % 3 + 1], { shape = "Ball" }) end
		for i = 1, 26 do
			local up, around = 1 - i / 26 * 0.8, i * 2.39996
			local flat = math.sqrt(1 - up * up)
			local x, z = math.cos(around) * flat * 0.84, math.sin(around) * flat * 0.78 + 0.1
			local y = 5.2 + up * 0.72
			if offFace(x, y, z) then
				add("Head", "TwistTip", x, y, z, 0.13, 0.32, 0.13, tones[i % 3 + 1], { turn = tilt(z * 1.1, i, -x * 1.1) })
			end
		end
	end,
}

People.Raman = {
	Skin = rgb(210, 158, 122), Shirt = rgb(25, 25, 29), Sleeve = rgb(25, 25, 29), Forearm = rgb(25, 25, 29), Pants = rgb(118, 104, 84), Shoe = rgb(40, 40, 46), Sole = rgb(230, 226, 214),
	build = function(add, look)
		body(add, look)
		-- A black half-zip: the collar stands up and the zipper runs down at a slant.
		both(function(side)
			add("Body", "Collar", side * 0.37, 4, -0.2, 0.2, 0.4, 0.72, rgb(35, 35, 41), { turn = tilt(0, side * 0.3, side * 0.2) })
			add("Body", "ZipTape", 0.06 + side * 0.05, 3.5, -0.51, 0.05, 1, 0.03, rgb(44, 44, 50), { turn = tilt(0, 0, 0.16) })
			add("Fore" .. (side < 0 and "L" or "R"), "CuffBand", side * 1.42, 2.34, 0, 0.75, 0.12, 0.79, rgb(42, 42, 48), { base = true })
		end)
		add("Body", "Collar", 0, 4.02, 0.32, 0.92, 0.42, 0.26, rgb(35, 35, 41))
		for i = 0, 9 do
			add("Body", "Zipper", -0.02 + i * 0.016 + 0.02, 3.04 + i * 0.1, -0.532, 0.07, 0.06, 0.03, i % 2 == 0 and silver or rgb(150, 156, 168), { material = M.Metal, turn = tilt(0, 0, 0.16) })
		end
		add("Body", "ZipPull", -0.01, 2.92, -0.55, 0.09, 0.2, 0.04, silver, { material = M.Metal })
		features(add, look, { eye = 0.24, lip = rgb(190, 116, 104), wide = 0.92, brow = 0.13 })
		-- Stubble under a full mustache that curls up at the ends.
		local stubble = rgb(166, 122, 96)
		both(function(side)
			add("Head", "Stubble", side * 0.36, 4.2, -0.6, 0.34, 0.2, 0.03, stubble)
			add("Head", "Stubble", side * 0.592, 4.3, -0.3, 0.02, 0.36, 0.54, stubble)
			add("Head", "Mustache", side * 0.12, 4.47, -0.66, 0.26, 0.12, 0.1, ink, { turn = tilt(0, 0, side * 0.12) })
			add("Head", "Mustache", side * 0.32, 4.43, -0.66, 0.22, 0.08, 0.08, ink, { turn = tilt(0, 0, side * 0.06) })
			add("Head", "MustacheTip", side * 0.45, 4.47, -0.655, 0.12, 0.06, 0.06, ink, { turn = tilt(0, 0, side * -0.7) })
			add("Head", "MustacheTip", side * 0.49, 4.54, -0.65, 0.05, 0.1, 0.05, ink)
		end)
		add("Head", "ChinPatch", 0, 4.16, -0.6, 0.18, 0.13, 0.05, rgb(56, 40, 36))
		-- Dark wavy hair pulled up and back, with loose curls falling over the top.
		local tones = { rgb(26, 19, 18), rgb(40, 28, 25), rgb(56, 40, 34) }
		add("Head", "Hair", 0, 5.4, 0.1, 1.36, 0.36, 1.26, tones[1])
		add("Head", "Hair", 0, 5, 0.6, 1.3, 0.76, 0.24, tones[1])
		both(function(side)
			add("Head", "HairSide", side * 0.655, 5.08, 0.1, 0.08, 0.5, 0.8, tones[2])
			add("Head", "Sideburn", side * 0.65, 4.72, -0.3, 0.03, 0.42, 0.2, tones[2])
		end)
		for i = -4, 4 do
			local lift = 0.16 - math.abs(i) * 0.025
			add("Head", "Wave", i * 0.15, 5.5 + lift, -0.42, 0.18, 0.26, 0.46, tones[i % 3 + 1], { turn = tilt(0.55, 0, i * -0.06) })
			add("Head", "Wave", i * 0.15, 5.66 + lift, 0.02, 0.18, 0.2, 0.6, tones[(i + 1) % 3 + 1], { turn = tilt(-0.1, 0, i * -0.08) })
			add("Head", "Wave", i * 0.14, 5.5 + lift, 0.52, 0.18, 0.24, 0.5, tones[(i + 2) % 3 + 1], { turn = tilt(-0.7, 0, 0) })
		end
		curls(add, 9, Vector3.new(0.3, 0.3, 0.26), 0.3, tones, nil, "Bun")
		for _, piece in { { 0.3, 5.62, -0.58, 0.3 }, { 0.18, 5.5, -0.7, 0.2 }, { 0.26, 5.36, -0.72, -0.3 }, { -0.12, 5.66, -0.62, 0.2 }, { -0.24, 5.52, -0.7, -0.4 }, { -0.42, 5.4, -0.68, 0.4 }, { 0.48, 5.44, -0.66, -0.3 }, { -0.5, 5.27, -0.66, 0.2 } } do
			add("Head", "LooseCurl", piece[1], piece[2], piece[3], 0.15, 0.19, 0.12, tones[2], { shape = "Ball" })
			add("Head", "LooseCurl", piece[1] + 0.05, piece[2] - 0.08, piece[3] - 0.02, 0.07, 0.18, 0.07, tones[3], { turn = tilt(0, 0, piece[4] * 2) })
		end
	end,
}

---------------------------------------------------------------- everyone else

local navy = rgb(30, 38, 66)
local function officer(add, look, o)
	body(add, look)
	features(add, look, { eye = o.eye or 0.22, lip = o.lip, wide = 1, brow = 0.09, browUp = -0.03 })
	add("Body", "Vest", 0, 3.1, -0.03, 1.7, 1.5, 1.14, rgb(20, 24, 42))
	add("Body", "Badge", -0.55, 3.5, -0.62, 0.26, 0.32, 0.05, gold, { material = M.Metal })
	add("Body", "NameTag", 0.55, 3.56, -0.62, 0.42, 0.12, 0.04, silver, { material = M.Metal })
	add("Body", "Radio", 0.72, 3.82, -0.5, 0.2, 0.36, 0.2, rgb(12, 12, 16))
	add("Body", "Patch", 0, 3.06, 0.56, 1.3, 0.34, 0.04, rgb(236, 238, 244))
	for i = -2, 2 do add("Body", "Pouch", i * 0.4, 2.12, -0.56, 0.28, 0.28, 0.2, rgb(14, 14, 18)) end
	add("Head", "CapBand", 0, 5.36, 0, 1.4, 0.2, 1.4, rgb(16, 20, 36))
	add("Head", "CapTop", 0, 5.58, 0.04, 1.62, 0.28, 1.6, navy)
	add("Head", "Visor", 0, 5.3, -0.82, 1.2, 0.07, 0.5, rgb(10, 10, 14), { turn = tilt(0.24, 0, 0) })
	add("Head", "CapBadge", 0, 5.46, -0.76, 0.24, 0.26, 0.06, gold, { material = M.Metal })
	-- The flashlight carries on the line of the right arm, so it shines wherever the
	-- arm points.
	add("ForeR", "Torch", 1.42, 1.5, 0, 0.24, 1.1, 0.24, rgb(16, 16, 20), { material = M.Metal })
	add("ForeR", "TorchHead", 1.42, 0.9, 0, 0.38, 0.3, 0.38, rgb(28, 28, 34), { material = M.Metal })
	add("ForeR", "Bulb", 1.42, 0.73, 0, 0.3, 0.05, 0.3, rgb(255, 250, 224), { material = M.Neon })
end
local function uniform(skin)
	return { Skin = skin, Shirt = navy, Sleeve = navy, Forearm = navy, Pants = rgb(22, 27, 46), Shoe = rgb(14, 14, 18), Sole = rgb(8, 8, 10) }
end

People.OfficerA = uniform(rgb(232, 190, 160))
People.OfficerA.build = function(add, look)
	officer(add, look, { lip = rgb(196, 124, 112) })
	add("Head", "HairSide", 0, 5.14, 0.36, 1.36, 0.36, 0.66, rgb(104, 70, 44))
	both(function(side) add("Head", "Mustache", side * 0.16, 4.46, -0.66, 0.34, 0.13, 0.1, rgb(112, 76, 48), { turn = tilt(0, 0, side * 0.2) }) end)
end
People.OfficerB = uniform(rgb(176, 120, 86))
People.OfficerB.build = function(add, look)
	officer(add, look, { lip = rgb(170, 84, 84), eye = 0.27 })
	add("Head", "HairSide", 0, 5.02, 0.38, 1.38, 0.6, 0.64, rgb(34, 24, 24))
	for i = 1, 4 do add("Head", "Ponytail", 0, 5.1 - i * 0.24, 0.84 + (i % 2) * 0.05, 0.36 - i * 0.03, 0.32, 0.3, rgb(34, 24, 24)) end
end
People.OfficerC = uniform(rgb(214, 164, 126))
People.OfficerC.build = function(add, look)
	officer(add, look, { lip = rgb(180, 108, 96), eye = 0.2 })
	add("Body", "Belly", 0, 2.72, -0.44, 1.7, 1, 0.5, navy)
	add("Head", "HairSide", 0, 5.14, 0.36, 1.36, 0.36, 0.66, rgb(52, 44, 44))
	add("Head", "DoubleChin", 0, 4.02, -0.2, 0.9, 0.24, 0.8, shade(look.Skin, 0.95))
end

People.Neighbor = {
	Skin = rgb(226, 184, 156), Shirt = rgb(120, 92, 158), Sleeve = rgb(120, 92, 158), Forearm = rgb(120, 92, 158), Pants = rgb(120, 92, 158), Shoe = rgb(240, 170, 186),
	build = function(add, look)
		body(add, look)
		features(add, look, { eye = 0.3, lip = rgb(190, 120, 112), wide = 1, brow = 0.07, browUp = 0.06 })
		both(function(side) add("Body", "Lapel", side * 0.26, 3.3, -0.53, 0.3, 1.3, 0.06, rgb(152, 124, 190), { turn = tilt(0, 0, side * 0.24) }) end)
		add("Body", "Sash", 0, 2.36, 0, 2.06, 0.22, 1.08, rgb(92, 66, 128))
		add("Body", "Robe", 0, 1.5, 0, 2.02, 1.2, 1.04, rgb(120, 92, 158))
		add("Head", "Hair", 0, 5.36, 0.1, 1.38, 0.3, 1.3, rgb(206, 206, 212))
		curls(add, 34, Vector3.new(0.72, 0.5, 0.7), 0.34, { rgb(206, 206, 212), rgb(188, 188, 196) }, offFace)
		both(function(side)
			for _, bar in { { 0, 0.17, 0.42, 0.04 }, { 0, -0.17, 0.42, 0.04 }, { 0.2, 0, 0.04, 0.36 }, { -0.2, 0, 0.04, 0.36 } } do
				add("Head", "Glasses", side * 0.3 + bar[1], 4.86 + bar[2], -0.74, bar[3], bar[4], 0.05, rgb(186, 60, 74))
			end
		end)
		add("ForeR", "Phone", 1.42, 1.96, -0.36, 0.3, 0.8, 0.1, rgb(18, 18, 24))
		add("ForeR", "PhoneScreen", 1.42, 1.96, -0.3, 0.26, 0.7, 0.03, rgb(170, 214, 255), { material = M.Neon })
	end,
}

People.Driver = {
	Skin = rgb(142, 94, 66), Shirt = rgb(70, 214, 170), Sleeve = rgb(70, 214, 170), Forearm = rgb(142, 94, 66), Pants = rgb(50, 54, 70), Shoe = rgb(240, 240, 240),
	build = function(add, look)
		body(add, look)
		features(add, look, { eye = 0.24, lip = rgb(140, 80, 72), wide = 1.1, brow = 0.09 })
		add("Head", "Cap", 0, 5.4, 0.04, 1.42, 0.36, 1.4, rgb(24, 28, 40))
		add("Head", "CapTop", 0, 5.62, 0.06, 1.1, 0.16, 1.1, rgb(24, 28, 40))
		add("Head", "Brim", 0, 5.28, -0.92, 1, 0.08, 0.56, rgb(70, 214, 170))
	end,
}

People.Friends = { "Kyree", "Damari", "Mike", "Raman" }

-- One model per person, feet at the origin, facing -Z.
function People.models()
	local all = Kit.group("Crew", nil, "Folder")
	for name, look in People do
		if type(look) == "table" and look.build then
			local figure = Kit.group(name, all)
			for key, value in look do
				if typeof(value) == "Color3" then figure:SetAttribute(key, value) end
			end
			look.build(function(joint, part, x, y, z, sx, sy, sz, color, extra)
				local o = extra or {}
				local base = o.base
				o.name, o.size, o.color, o.solid, o.shadow = part, Vector3.new(sx, sy, sz), color, false, base == true or part == "Hair"
				o.at = CFrame.new(x, y, z) * (o.turn or CFrame.new())
				local p = Kit.part(figure, o)
				p:SetAttribute("Joint", joint)
				if base then p:SetAttribute("Base", true) end
			end, look)
		end
	end
	return all
end

return People
