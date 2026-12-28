-- What obstacles and moving platforms look like in each zone. Everything here is
-- decoration welded onto the part that does the work, so a new look never
-- changes how a stage plays. Anything that hurts has glowing red on it.
--
-- Each look gets `add(name, x, y, z, sx, sy, sz, color, extra)`, in studs from
-- the middle of the working part, and that part's size.

local roblox = require("@lune/roblox")
local Enum, CFrame, Color3 = roblox.Enum, roblox.CFrame, roblox.Color3

local rgb = Color3.fromRGB
local RED = rgb(255, 62, 36)
local BALL, TUBE, NEON, METAL, WOOD = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Wood
local STANDING, FACING = CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(0, math.rad(90), 0)
local white, dark, chrome, gold = rgb(250, 250, 250), rgb(34, 36, 48), rgb(204, 210, 224), rgb(255, 209, 82)

local Looks = {}

-- Low rows to jump over.
Looks.bar = {
	[1] = function(add, sx, sy, sz) -- a hedge full of roses
		add("Hedge", 0, 0, 0, sx, sy, sz, rgb(58, 138, 70), { material = Enum.Material.Grass })
		for i = 0, math.floor(sx / 1.4) do
			add("Rose", -sx / 2 + 0.7 + i * 1.4, (i % 2) * 0.5 + sy / 2 - 0.5, (i % 3 - 1) * sz * 0.4, 0.7, 0.7, 0.7, RED, { shape = BALL, material = NEON })
		end
	end,
	[2] = function(add, sx, sy, sz) -- a road-works barrier
		for i = 1, 6 do add("Board", (i - 3.5) * sx / 6, sy * 0.16, 0, sx / 6, sy * 0.5, 0.4, i % 2 == 0 and white or RED, { material = i % 2 == 1 and NEON or nil }) end
		for _, side in { -1, 1 } do
			add("Leg", side * sx * 0.42, -sy * 0.2, 0, 0.4, sy * 0.7, sz, dark)
			add("Lamp", side * sx * 0.42, sy * 0.5, 0, 0.8, 0.8, 0.8, gold, { shape = BALL, material = NEON })
		end
	end,
	[3] = function(add, sx, sy, sz) -- a velvet queue rope
		for i = 0, 4 do
			local x = (i / 4 - 0.5) * (sx - 0.8)
			add("Post", x, 0, 0, sy, 0.4, 0.4, gold, { shape = TUBE, turn = STANDING, material = METAL })
			add("Knob", x, sy / 2, 0, 0.7, 0.7, 0.7, gold, { shape = BALL, material = METAL })
			add("Foot", x, -sy / 2 + 0.1, 0, 0.2, 1.2, 1.2, gold, { shape = TUBE, turn = STANDING, material = METAL })
			if i < 4 then
				local step = (sx - 0.8) / 4
				for _, side in { -1, 1 } do add("Rope", x + step / 2 + side * step / 4, sy * 0.1, 0, step / 2 + 0.2, 0.45, 0.45, RED, { material = NEON, turn = CFrame.Angles(0, 0, side * 0.4) }) end
			end
		end
	end,
	[4] = function(add, sx, sy, sz) -- crayons lying across the belt
		for i, y in { -sy * 0.25, sy * 0.25 } do
			add("Crayon", 0, y, 0, sx - 1.6, sy / 2, sy / 2, i == 1 and RED or rgb(64, 156, 255), { shape = TUBE, material = i == 1 and NEON or nil })
			add("CrayonBand", -sx * 0.3, y, 0, 0.5, sy / 2 + 0.1, sy / 2 + 0.1, dark, { shape = TUBE })
			add("CrayonTip", sx / 2 - 0.5, y, 0, 0.8, sy / 4, sy / 4, RED, { shape = TUBE, material = NEON })
		end
	end,
}

-- Long arms going round.
Looks.sweeper = {
	[2] = function(add, length) -- a record player's arm
		add("Arm", 0, 0.1, 0, length, 0.5, 0.5, chrome, { shape = TUBE, material = METAL })
		for _, side in { -1, 1 } do
			add("Cartridge", side * (length / 2 - 1.2), -0.1, 0, 2.4, 1.3, 1.1, dark)
			add("Needle", side * (length / 2 - 0.9), -0.7, 0, 1.4, 0.3, 0.7, RED, { material = NEON })
			add("Glow", side * length / 4, 0.1, 0, length / 4, 0.62, 0.62, RED, { shape = TUBE, material = NEON })
		end
	end,
	[4] = function(add, length) -- a candy cane
		local count = math.floor(length / 1.8)
		for i = 1, count do add("Candy", (i - 0.5 - count / 2) * length / count, 0, 0, length / count, 1.4, 1.4, i % 2 == 0 and white or RED, { shape = TUBE, material = i % 2 == 1 and NEON or nil }) end
	end,
	[5] = function(add, length) -- a wooden training dummy's staves
		add("Stave", 0, 0, 0, length, 0.7, 0.7, rgb(178, 124, 72), { shape = TUBE, material = WOOD })
		for _, side in { -1, 1 } do
			add("Wrap", side * (length / 2 - 1.4), 0, 0, 2.8, 1.3, 1.3, RED, { shape = TUBE, material = NEON })
			add("Wrap", side * (length / 2 - 4.6), 0, 0, 0.6, 1, 1, white, { shape = TUBE })
		end
	end,
	[6] = function(add, length) -- a chain of fire
		local count = math.floor(length / 2)
		for i = 0, count do
			local x = (i / count - 0.5) * (length - 1.4)
			if i % 2 == 0 then
				add("FireBall", x, 0, 0, 1.6, 1.6, 1.6, i % 4 == 0 and RED or rgb(255, 150, 40), { shape = BALL, material = NEON })
			else
				add("Chain", x, 0, 0, 2, 0.5, 0.5, rgb(90, 84, 96), { material = METAL })
			end
		end
	end,
	[8] = function(add, length) -- a pulsar's beam
		add("Beam", 0, 0, 0, length, 1, 1, RED, { shape = TUBE, material = NEON })
		add("Halo", 0, 0, 0, length, 1.5, 1.5, rgb(255, 120, 230), { shape = TUBE, material = NEON, transparency = 0.6 })
	end,
}

-- Heavy things that come down. The part is sx wide, 7 tall.
Looks.piston = {
	[4] = function(add, sx, sy, sz) -- a boxing glove on a spring
		add("Glove", 0, -1.3, 0, sx * 0.9, 4.2, sz, RED, { material = NEON })
		add("Thumb", sx * 0.3, 0.4, -sz * 0.4, sx * 0.35, 1.6, 1.4, rgb(214, 40, 44))
		add("Cuff", 0, 1.5, 0, sx * 0.62, 1.2, sz * 0.8, white)
		for i = 1, 5 do add("Spring", 0, 2 + i * 1.3, 0, 0.5, 2.4, 2.4, chrome, { shape = TUBE, turn = STANDING * CFrame.Angles(0, 0.2, 0), material = METAL }) end
	end,
	[5] = function(add, sx, sy, sz) -- a temple bell
		add("Bell", 0, 0.8, 0, sx * 0.86, 5, sz * 0.94, rgb(150, 108, 60), { material = METAL })
		add("BellCrown", 0, 3.7, 0, sx * 0.6, 1.2, sz * 0.7, rgb(120, 84, 46), { material = METAL })
		add("BellRim", 0, -2.6, 0, sx, 1.8, sz, RED, { material = NEON })
		for i = -1, 1 do add("Stud", i * sx * 0.26, 1.4, -sz * 0.48, 1, 1, 0.5, gold, { shape = BALL }) end
		add("BellRope", 0, 9.4, 0, 0.6, 11, 0.6, rgb(214, 180, 120))
	end,
	[6] = function(add, sx, sy, sz) -- a forge hammer
		add("HammerHead", 0, 0.7, 0, sx, 5.6, sz, rgb(84, 82, 98), { material = METAL })
		add("HotFace", 0, -2.8, 0, sx, 1.4, sz, RED, { material = NEON })
		add("Band", 0, 1.6, 0, sx + 0.1, 0.7, sz + 0.2, rgb(255, 150, 60), { material = NEON })
		add("Shaft", 0, 9.4, 0, 1.6, 12, 1.6, chrome, { material = METAL })
	end,
	[7] = function(add, sx, sy, sz) -- a thundercloud having a bad day
		for i = -2, 2 do add("StormCloud", i * sx * 0.18, 1.4 + (i % 2) * 0.9, 0, 4.6, 4.6, 4.6, rgb(92, 96, 138), { shape = BALL }) end
		for i = -1, 1 do
			add("Bolt", i * sx * 0.3 + 0.3, -0.9, 0, 0.7, 2.6, 0.7, RED, { material = NEON, turn = CFrame.Angles(0, 0, 0.4) })
			add("Bolt", i * sx * 0.3, -2.4, 0, 0.7, 2.2, 0.7, rgb(255, 230, 90), { material = NEON, turn = CFrame.Angles(0, 0, -0.4) })
			add("Brow", i * 1.5, 2.2, -2.3, i == 0 and 0.01 or 1.5, 0.4, 0.4, dark, { turn = CFrame.Angles(0, 0, i * 0.4) })
		end
	end,
	[8] = function(add, sx, sy, sz) -- a falling meteor
		add("Meteor", 0, 0.6, 0, sx * 0.9, 5.4, sz * 0.9, rgb(82, 62, 104), { material = Enum.Material.Slate, turn = CFrame.Angles(0, 0, 0.06) })
		add("MeteorFace", 0, -2.7, 0, sx, 1.6, sz, RED, { material = NEON })
		for i = -1, 1 do add("Tail", i * sx * 0.28, 5.4, 0, 1.2, 5 - math.abs(i) * 1.6, 1.2, rgb(255, 150, 230), { material = NEON, transparency = 0.3 }) end
	end,
}

-- Things that go back and forth across the path, about 2.4 wide and 5 tall.
Looks.slider = {
	[1] = function(add) -- a garden gnome on patrol
		add("Boots", 0, -2.2, 0, 1.8, 0.6, 1.8, dark)
		add("Coat", 0, -1, 0, 2.2, 2, 2, rgb(64, 120, 220))
		add("Belt", 0, -1.4, 0, 2.3, 0.4, 2.1, gold)
		add("Face", 0, 0.4, 0, 1.6, 1.2, 1.6, rgb(246, 206, 180))
		add("Beard", 0, -0.2, -0.7, 1.5, 1.6, 0.8, white)
		add("Nose", 0, 0.5, -0.9, 0.5, 0.5, 0.5, rgb(240, 150, 140), { shape = BALL })
		for i = 0, 3 do add("Hat", 0, 1.2 + i * 0.6, 0, 2.1 - i * 0.5, 0.62, 2.1 - i * 0.5, RED, { material = NEON }) end
		add("Rake", 1.2, -0.2, -0.6, 0.2, 4.4, 0.2, rgb(178, 124, 72))
	end,
	[3] = function(add) -- a runaway shopping cart
		for _, side in { -1, 1 } do
			for i = 0, 3 do add("Wire", 0, -0.7 + i * 0.7, side * 1.05, 2.6, 0.16, 0.16, chrome, { material = METAL }) end
			for i = -2, 2 do add("Wire", i * 0.62, 0.35, side * 1.05, 0.14, 2.2, 0.14, chrome, { material = METAL }) end
			for _, x in { -0.9, 0.9 } do add("Wheel", x, -2.1, side * 0.8, 0.3, 0.8, 0.8, dark, { shape = TUBE, turn = FACING }) end
		end
		add("Basket", 0, -0.8, 0, 2.6, 0.2, 2.2, chrome, { material = METAL })
		add("Frame", 0, -1.5, 0, 2, 0.24, 1.8, chrome, { material = METAL })
		add("Handle", 0, 1.8, 0, 2.6, 0.4, 0.4, RED, { material = NEON })
		add("Handle", 0, -1.1, 0, 2.8, 0.4, 2.4, RED, { material = NEON })
		for i, c in { rgb(255, 120, 170), rgb(96, 200, 255), rgb(176, 255, 92) } do add("Shopping", (i - 2) * 0.8, 0.6 + i % 2 * 0.7, 0, 0.9, 1.9, 1.4, c) end
	end,
	[5] = function(add) -- a giant throwing star
		for i = 0, 1 do
			add("Blade", 0, 0, 0, 1.3, 5, 0.3, chrome, { material = METAL, turn = CFrame.Angles(0, 0, i * math.pi / 2) })
			add("Edge", 0, 0, 0, 0.5, 5.2, 0.42, RED, { material = NEON, turn = CFrame.Angles(0, 0, i * math.pi / 2) })
		end
		add("Star", 0, 0, 0, 2.2, 2.2, 0.36, chrome, { material = METAL, turn = CFrame.Angles(0, 0, math.pi / 4) })
		add("StarHole", 0, 0, 0, 0.5, 0.9, 0.9, dark, { shape = TUBE, turn = FACING })
	end,
	[7] = function(add) -- a searchlight
		add("LampHead", 0, 3.4, 0, 2, 3, 3, dark, { shape = TUBE, turn = STANDING })
		add("Beam", 0, 0, 0, 5, 2.2, 2.2, RED, { shape = TUBE, turn = STANDING, material = NEON, transparency = 0.15 })
		add("Spot", 0, -2.4, 0, 0.2, 3.4, 3.4, rgb(255, 214, 160), { shape = TUBE, turn = STANDING, material = NEON, transparency = 0.3 })
	end,
	[8] = function(add) -- a satellite out of control
		add("Core", 0, 0, 0, 2.2, 3.4, 2.2, rgb(214, 176, 90), { material = METAL })
		for _, side in { -1, 1 } do
			add("Panel", side * 2.6, 0, 0, 2.8, 2, 0.2, rgb(40, 76, 190))
			add("PanelEdge", side * 2.6, 1.05, 0, 2.8, 0.2, 0.3, RED, { material = NEON })
		end
		add("Beacon", 0, 2.1, 0, 1.2, 1.2, 1.2, RED, { shape = BALL, material = NEON })
		add("Dish", 0, -2, 0, 0.4, 2.2, 2.2, white, { shape = TUBE, turn = STANDING })
	end,
}

-- Things on ropes. The part is a 3.6 ball; `length` is how far up the hook is.
Looks.swing = {
	[1] = function(add, length) -- a tire swing
		add("Rope", 0, length / 2 + 1, 0, 0.3, length - 2, 0.3, rgb(214, 180, 120))
		add("Tire", 0, 0, 0, 1.3, 3.8, 3.8, dark, { shape = TUBE, turn = FACING })
		add("TireStripe", 0, 0, 0, 1.4, 2.6, 2.6, RED, { shape = TUBE, turn = FACING, material = NEON })
		add("TireHole", 0, 0, 0, 1.5, 1.8, 1.8, rgb(16, 16, 24), { shape = TUBE, turn = FACING })
		add("Branch", 0, length, 0, 5, 1, 1, rgb(120, 82, 56), { shape = TUBE, material = WOOD })
	end,
	[2] = function(add, length) -- sneakers over a wire
		add("Wire", 0, length, 0, 14, 0.2, 0.2, dark)
		for _, side in { -1, 1 } do
			add("Lace", side * 0.3, length / 2 + 0.8, side * 0.9, 0.16, length - 1.6, 0.16, white)
			add("Sole", 0, -1.5, side * 1, 3.6, 0.6, 1.5, RED, { material = NEON })
			add("Shoe", -0.2, -0.7, side * 1, 3.2, 1.1, 1.4, white)
			add("Ankle", 0.7, 0.5, side * 1, 1.5, 1.5, 1.3, white)
			add("Panel", -0.2, -0.5, side * 1.75, 1, 0.7, 0.1, rgb(64, 156, 255))
		end
	end,
	[4] = function(add, length) -- an arcade claw with a prize
		add("Cable", 0, length / 2 + 1, 0, 0.4, length - 2, 0.4, dark)
		add("ClawHub", 0, 1.7, 0, 1.4, 2.2, 2.2, chrome, { shape = TUBE, turn = STANDING, material = METAL })
		for i = 1, 3 do add("Claw", math.cos(i * 2.094) * 1.5, 0, math.sin(i * 2.094) * 1.5, 0.5, 3.4, 0.5, chrome, { material = METAL }) end
		add("Prize", 0, -0.4, 0, 2.7, 2.7, 2.7, RED, { shape = BALL, material = NEON })
		add("Trolley", 0, length, 0, 4, 1.4, 2.4, gold)
	end,
	[5] = function(add, length) -- the log that rings the bell
		for _, side in { -1, 1 } do add("Rope", side * 1.4, length / 2 + 0.4, 0, 0.3, length - 0.8, 0.3, rgb(214, 180, 120)) end
		add("Log", 0, 0, 0, 5, 2.4, 2.4, rgb(140, 92, 56), { shape = TUBE, material = WOOD })
		for _, side in { -1, 1 } do add("LogBand", side * 1.9, 0, 0, 0.9, 2.6, 2.6, RED, { shape = TUBE, material = NEON }) end
		add("LogBeam", 0, length, 0, 6, 0.9, 0.9, rgb(190, 52, 48))
	end,
	[6] = function(add, length) -- a wrecking ball
		for i = 1, math.floor(length / 1.7) do add("Link", 0, i * 1.7, 0, 0.7, 1.9, 0.4, rgb(110, 104, 120), { material = METAL, turn = CFrame.Angles(0, i * 1.571, 0) }) end
		add("Wrecker", 0, 0, 0, 3.8, 3.8, 3.8, rgb(56, 52, 66), { shape = BALL, material = METAL })
		add("WreckerBand", 0, 0, 0, 0.9, 3.95, 3.95, RED, { shape = TUBE, turn = STANDING, material = NEON })
		add("Hook", 0, length, 0, 3, 1.4, 1.4, dark)
	end,
	[8] = function(add, length) -- a moon on a string of stars
		for i = 1, math.floor(length / 2) do add("StarLink", 0, i * 2, 0, 0.6, 0.6, 0.6, rgb(255, 240, 190), { shape = BALL, material = NEON }) end
		add("Moon", 0, 0, 0, 3.8, 3.8, 3.8, rgb(196, 190, 214), { shape = BALL, material = Enum.Material.Slate })
		add("MoonRing", 0, 0, 0, 0.3, 5.6, 5.6, RED, { shape = TUBE, turn = STANDING * CFrame.Angles(0, 0, 0.3), material = NEON })
		add("Hook", 0, length, 0, 1.6, 1.6, 1.6, rgb(255, 240, 190), { shape = BALL, material = NEON })
	end,
}

-- Things that roll at you. The part is `wide` across and 2 x radius tall.
Looks.roller = {
	[1] = function(add, wide, radius) -- a runaway trash can
		add("Can", 0, 0, 0, wide, radius * 2, radius * 2, rgb(116, 128, 140), { shape = TUBE, material = METAL })
		add("Lid", wide * 0.5, 0, 0, 0.5, radius * 2 + 0.3, radius * 2 + 0.3, rgb(74, 84, 98), { shape = TUBE, material = METAL })
		add("LidKnob", wide * 0.5 + 0.4, 0, 0, 0.5, 0.8, 0.8, dark, { shape = TUBE })
		for _, side in { -1, 1 } do add("CanBand", side * wide * 0.25, 0, 0, 0.5, radius * 2 + 0.16, radius * 2 + 0.16, RED, { shape = TUBE, material = NEON }) end
		for i = 0, 3 do add("Rib", 0, math.cos(i * 1.571) * radius, math.sin(i * 1.571) * radius, wide * 0.9, 0.24, 0.24, rgb(74, 84, 98)) end
	end,
	[3] = function(add, wide, radius) -- a doughnut the size of a car tire
		add("Dough", 0, 0, 0, wide, radius * 2, radius * 2, rgb(222, 164, 92), { shape = TUBE })
		add("Icing", 0, 0, 0, wide + 0.3, radius * 1.76, radius * 1.76, rgb(255, 120, 180), { shape = TUBE })
		add("Jam", 0, 0, 0, wide + 0.4, radius * 0.96, radius * 0.96, RED, { shape = TUBE, material = NEON })
		add("Hole", 0, 0, 0, wide + 0.5, radius * 0.6, radius * 0.6, rgb(40, 26, 40), { shape = TUBE })
		for i = 1, 8 do
			add("Sprinkle", 0, math.cos(i * 0.785) * radius * 0.68, math.sin(i * 0.785) * radius * 0.68, wide + 0.5, 0.24, 0.6, ({ gold, rgb(96, 240, 230), white })[i % 3 + 1], { turn = CFrame.Angles(i, 0, 0) })
		end
	end,
	[5] = function(add, wide, radius) -- a log
		add("Log", 0, 0, 0, wide, radius * 2, radius * 2, rgb(140, 92, 56), { shape = TUBE, material = WOOD })
		for _, side in { -1, 1 } do
			add("LogEnd", side * wide / 2, 0, 0, 0.2, radius * 1.7, radius * 1.7, rgb(226, 190, 130), { shape = TUBE })
			add("LogRing", side * wide / 2, 0, 0, 0.3, radius * 0.8, radius * 0.8, rgb(178, 124, 72), { shape = TUBE })
			add("LogBand", side * wide * 0.32, 0, 0, 0.6, radius * 2 + 0.14, radius * 2 + 0.14, RED, { shape = TUBE, material = NEON })
		end
		add("Twig", wide * 0.1, radius, 0, 0.4, 1, 0.4, rgb(112, 190, 96))
	end,
	[6] = function(add, wide, radius) -- a molten barrel
		add("Barrel", 0, 0, 0, wide, radius * 2, radius * 2, rgb(64, 56, 70), { shape = TUBE, material = METAL })
		for i = -1, 1 do add("Hoop", i * wide * 0.36, 0, 0, 0.5, radius * 2 + 0.2, radius * 2 + 0.2, i == 0 and RED or rgb(255, 150, 40), { shape = TUBE, material = NEON }) end
	end,
	[8] = function(add, wide, radius) -- an asteroid
		for i = -1, 1 do add("Rock", i * wide * 0.28, 0, 0, wide * 0.46, radius * (i == 0 and 2 or 1.7), radius * (i == 0 and 2 or 1.7), i == 0 and rgb(112, 92, 134) or rgb(86, 68, 110), { material = Enum.Material.Slate, shape = TUBE }) end
		for i = 1, 4 do add("Crack", 0, math.cos(i * 1.571) * radius * 0.96, math.sin(i * 1.571) * radius * 0.96, wide * 0.8, 0.4, 0.4, RED, { material = NEON, turn = CFrame.Angles(0, 0.2, 0) }) end
	end,
}

-- Platforms that move. The working part is the floor, 1.4 thick.
Looks.mover = {
	[2] = function(add, sx, sz) -- riding on the roof of a subway car
		add("Car", 0, -2.9, 0, sx - 0.4, 4.4, sz - 0.4, rgb(196, 204, 220), { material = METAL })
		add("CarStripe", 0, -4.2, 0, sx - 0.2, 0.7, sz - 0.2, rgb(255, 84, 170), { material = NEON })
		add("CarSkirt", 0, -5.5, 0, sx - 1, 0.9, sz - 1, dark)
		for _, side in { -1, 1 } do
			for i = -1, 1 do
				add("CarWindow", i * sx * 0.29, -2.5, side * (sz / 2 - 0.15), sx * 0.2, 1.7, 0.12, rgb(255, 226, 150), { material = NEON })
				add("CarWindow", side * (sx / 2 - 0.15), -2.5, i * sz * 0.29, 0.12, 1.7, sz * 0.2, rgb(255, 226, 150), { material = NEON })
			end
			add("Vent", side * sx * 0.28, 0.74, 0, sx * 0.16, 0.1, sz * 0.6, dark)
		end
	end,
	[3] = function(add, sx, sz) -- a glass elevator
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do add("Corner", x * (sx / 2 - 0.2), 5, z * (sz / 2 - 0.2), 0.4, 8.8, 0.4, gold, { material = METAL }) end
			add("Glass", x * (sx / 2 - 0.1), 3, 0, 0.1, 4.4, sz - 0.6, rgb(150, 220, 255), { transparency = 0.7 })
		end
		add("LiftRoof", 0, 9.6, 0, sx, 0.5, sz, gold, { material = METAL })
		add("LiftLight", 0, 9.2, 0, sx * 0.5, 0.2, sz * 0.5, rgb(255, 244, 210), { material = NEON })
		add("LiftBase", 0, -1.4, 0, sx * 0.7, 1.4, sz * 0.7, rgb(88, 78, 132))
	end,
	[4] = function(add, sx, sz) -- a pull-along skateboard
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				add("Wheel", x * sx * 0.34, -1.7, z * sz * 0.42, 1, 2.2, 2.2, rgb(255, 82, 66), { shape = TUBE, turn = FACING })
				add("Axle", x * sx * 0.34, -1.7, z * sz * 0.42, 1.1, 0.8, 0.8, white, { shape = TUBE, turn = FACING })
			end
			add("Grip", x * sx * 0.27, 0.72, 0, sx * 0.3, 0.08, sz * 0.8, rgb(64, 156, 255))
		end
	end,
	[5] = function(add, sx, sz) -- a paper kite
		add("KitePole", 0, 0.75, 0, sx, 0.12, 0.4, rgb(150, 44, 44))
		add("KitePole", 0, 0.75, 0, 0.4, 0.12, sz, rgb(150, 44, 44))
		for i = 1, 4 do add("KiteTail", 0, -1 - i * 1.3, 0, 1.8 - i * 0.3, 0.5, 0.3, i % 2 == 0 and white or rgb(190, 52, 48), { turn = CFrame.Angles(0, 0, 0.4 * (i % 2 * 2 - 1)) }) end
	end,
	[6] = function(add, sx, sz) -- a slab on chains
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do add("Chain", x * (sx / 2 - 0.4), 7.6, z * (sz / 2 - 0.4), 0.4, 14, 0.4, rgb(110, 104, 120), { material = METAL }) end
		end
		add("Underside", 0, -1.1, 0, sx * 0.86, 0.9, sz * 0.86, rgb(255, 150, 60), { material = NEON })
	end,
	[7] = function(add, sx, sz) -- a cloud ferry
		for i = 1, 6 do add("Puff", math.cos(i * 1.047) * sx * 0.4, -1.5, math.sin(i * 1.047) * sz * 0.4, 4.2, 2.6, 4.2, rgb(232, 240, 255)) end
		add("PuffGlow", 0, -1, 0, sx + 0.3, 0.3, sz + 0.3, rgb(96, 240, 230), { material = NEON })
	end,
	[8] = function(add, sx, sz) -- a flying saucer
		add("Saucer", 0, -1.4, 0, 1.4, sx * 1.36, sz * 1.36, rgb(150, 152, 184), { shape = TUBE, turn = STANDING, material = METAL })
		add("SaucerBelly", 0, -2.6, 0, 1.2, sx * 0.8, sz * 0.8, rgb(96, 98, 140), { shape = TUBE, turn = STANDING, material = METAL })
		add("Tractor", 0, -3.4, 0, 0.5, sx * 0.5, sz * 0.5, rgb(140, 255, 170), { shape = TUBE, turn = STANDING, material = NEON })
		for i = 1, 8 do add("SaucerLight", math.cos(i * 0.785) * sx * 0.62, -1.1, math.sin(i * 0.785) * sz * 0.62, 0.9, 0.9, 0.9, i % 2 == 0 and rgb(140, 255, 170) or rgb(255, 128, 214), { shape = BALL, material = NEON }) end
	end,
}

-- Platforms that give way. One stud thick.
Looks.crumble = {
	[3] = { color = rgb(226, 166, 84), dress = function(add, sx, sz) -- a waffle
		for i = -2, 2 do
			add("Ridge", i * sx * 0.22, 0.52, 0, 0.4, 0.14, sz, rgb(196, 130, 58))
			add("Ridge", 0, 0.52, i * sz * 0.22, sx, 0.14, 0.4, rgb(196, 130, 58))
		end
		add("Butter", sx * 0.14, 0.7, sz * 0.1, 1.5, 0.4, 1.5, rgb(255, 238, 150))
		add("Syrup", -sx * 0.2, 0.58, 0, sx * 0.24, 0.1, sz * 0.7, rgb(140, 70, 26))
	end },
	[5] = { color = rgb(214, 206, 150), dress = function(add, sx, sz) -- a tatami mat
		for _, side in { -1, 1 } do add("MatEdge", side * (sx / 2 - 0.3), 0.52, 0, 0.6, 0.08, sz, rgb(48, 90, 70)) end
		for i = -2, 2 do add("Weave", 0, 0.51, i * sz * 0.2, sx - 1.2, 0.04, 0.14, rgb(184, 176, 120)) end
	end },
	[6] = { color = rgb(74, 62, 72), dress = function(add, sx, sz) -- cooling lava crust
		for i, c in { { -0.2, 0.1, 0.7, 0.5 }, { 0.22, -0.16, 0.6, -0.7 }, { 0.05, 0.26, 0.5, 1.4 } } do
			add("LavaCrack", c[1] * sx, 0.5 + i * 0.01, c[2] * sz, 0.4, 0.06, c[3] * sz, rgb(255, 150, 40), { material = NEON, turn = CFrame.Angles(0, c[4], 0) })
		end
	end },
	[7] = { color = rgb(255, 226, 110), dress = function(add, sx, sz) -- a fallen star
		for i = 0, 2 do add("StarRay", 0, 0.52, 0, 0.9, 0.08, sz * 0.86, rgb(255, 250, 210), { material = NEON, turn = CFrame.Angles(0, i * 1.047, 0) }) end
		add("StarDust", 0, -1.6, 0, 0.8, 2.4, 0.8, rgb(255, 250, 210), { material = NEON, transparency = 0 })
	end },
	[8] = { color = rgb(104, 86, 128), dress = function(add, sx, sz) -- a crumbling asteroid
		add("Rock", 0.3, -1.3, -0.2, sx * 0.7, 1.8, sz * 0.7, rgb(78, 62, 102), { material = Enum.Material.Slate, turn = CFrame.Angles(0, 0.4, 0) })
		add("Crater", sx * 0.2, 0.5, sz * 0.12, 0.08, 1.9, 1.9, rgb(70, 54, 94), { shape = TUBE, turn = STANDING })
		add("Crater", -sx * 0.22, 0.5, -sz * 0.2, 0.08, 1.2, 1.2, rgb(70, 54, 94), { shape = TUBE, turn = STANDING })
	end },
}

-- Platforms that come and go. One stud thick.
Looks.blink = {
	[3] = function(add, sx, sz, color) -- a neon shop sign, lying flat
		add("Tubing", 0, 0.52, 0, sx * 0.7, 0.1, 0.5, white, { material = NEON })
		add("Tubing", 0, 0.52, 0, 0.5, 0.1, sz * 0.7, white, { material = NEON })
		add("SignBack", 0, -0.8, 0, sx * 0.9, 0.6, sz * 0.9, dark)
	end,
	[5] = function(add, sx, sz, color) -- a paper lantern
		for i = 1, 3 do add("LanternRib", 0, -0.4 - i * 1.1, 0, 0.9, sx * (1.02 - math.abs(i - 1.4) * 0.12), sz * (1.02 - math.abs(i - 1.4) * 0.12), i % 2 == 0 and rgb(255, 196, 120) or rgb(255, 160, 80), { shape = TUBE, turn = STANDING, material = NEON }) end
		add("LanternFoot", 0, -4.5, 0, 0.5, sx * 0.5, sz * 0.5, dark, { shape = TUBE, turn = STANDING })
		add("Tassel", 0, -5.8, 0, 0.4, 2.2, 0.4, rgb(190, 52, 48))
	end,
	[7] = function(add, sx, sz, color) -- an equalizer on a mixing desk
		for i = -1, 1 do
			add("Fader", i * sx * 0.28, 0.52, 0, sx * 0.1, 0.1, sz * 0.8, dark)
			add("Knob", i * sx * 0.28, 0.56, (i == 0 and 0.2 or -0.12) * sz, sx * 0.2, 0.16, sz * 0.14, white)
			for level = 1, 3 do add("Level", i * sx * 0.3, -0.7 - level * 0.9, 0, sx * 0.22, 0.6, sz * 0.7, color, { material = NEON }) end
		end
	end,
	[8] = function(add, sx, sz, color) -- a hologram
		add("Ring", 0, 0.52, 0, 0.08, sx * 0.8, sz * 0.8, white, { shape = TUBE, turn = STANDING, material = NEON })
		add("RingInner", 0, 0.53, 0, 0.1, sx * 0.64, sz * 0.64, color, { shape = TUBE, turn = STANDING, material = NEON })
		add("Emitter", 0, -2.4, 0, 0.6, 2, 2, rgb(96, 98, 140), { shape = TUBE, turn = STANDING })
	end,
}

-- Things to bounce on: color, ring color, and what goes around them.
Looks.bouncer = {
	[1] = { rgb(48, 96, 214), rgb(28, 30, 44), function(add, size) -- a backyard trampoline
		for i = 1, 6 do
			local x, z = math.cos(i * 1.047) * size * 0.5, math.sin(i * 1.047) * size * 0.5
			add("TrampolineLeg", x, -2, z, 0.35, 3.4, 0.35, chrome, { material = METAL })
			if i % 3 ~= 0 then add("NetPole", x, 2.4, z, 0.24, 4.6, 0.24, gold) end
		end
	end },
	[2] = { rgb(62, 62, 78), rgb(24, 24, 32), function(add, size) -- a subwoofer on its back
		add("Woofer", 0, 0.53, 0, 0.14, size - 4, size - 4, rgb(196, 200, 216), { shape = TUBE, turn = STANDING })
		add("Cabinet", 0, -2.52, 0, size + 0.8, 4, size + 0.8, rgb(30, 30, 40), { solid = true })
	end },
	[3] = { rgb(255, 120, 180), rgb(255, 206, 228), function(add, size) -- a giant gumdrop cushion
		add("Cushion", 0, -1.4, 0, 2, size + 0.8, size + 0.8, rgb(255, 150, 200), { shape = TUBE, turn = STANDING })
		for i = 1, 8 do add("Sugar", math.cos(i * 0.785) * size * 0.52, -1.2, math.sin(i * 0.785) * size * 0.52, 0.5, 0.5, 0.5, white, { shape = BALL }) end
	end },
	[5] = { rgb(150, 44, 44), rgb(250, 240, 214), function(add, size) -- a taiko drum
		add("DrumBody", 0, -2.4, 0, 3.8, size + 0.5, size + 0.5, rgb(150, 44, 44), { shape = TUBE, turn = STANDING })
		for i = 1, 10 do add("DrumStud", math.cos(i * 0.628) * (size / 2 + 0.3), -0.9, math.sin(i * 0.628) * (size / 2 + 0.3), 0.6, 0.6, 0.6, gold, { shape = BALL }) end
		add("DrumMark", 0, 0.54, 0, 0.1, size * 0.3, size * 0.3, dark, { shape = TUBE, turn = STANDING })
	end },
	[7] = { rgb(214, 226, 255), rgb(255, 255, 255), function(add, size) -- a springy cloud
		for i = 1, 7 do add("Puff", math.cos(i * 0.9) * size * 0.42, -1.5, math.sin(i * 0.9) * size * 0.42, size * 0.55, size * 0.4, size * 0.55, rgb(236, 244, 255), { shape = BALL }) end
	end },
	[8] = { rgb(186, 180, 206), rgb(206, 200, 226), function(add, size) -- a little moon
		add("MoonBody", 0, -size * 0.5, 0, size, size, size, rgb(168, 162, 190), { shape = BALL, material = Enum.Material.Slate })
		for _, c in { { 0.2, 0.1, 1.4 }, { -0.16, 0.2, 0.9 }, { -0.1, -0.22, 1.2 } } do add("Crater", c[1] * size, 0.54, c[2] * size, 0.1, c[3], c[3], rgb(140, 134, 164), { shape = TUBE, turn = STANDING }) end
	end },
}

-- Blasts that come up out of the floor: color of the blast, and the nozzle.
Looks.jet = {
	[1] = { rgb(120, 210, 255), function(add, wide) -- a lawn sprinkler
		add("Sprinkler", 0, 0.5, 0, 0.9, 0.7, 0.7, chrome, { shape = TUBE, turn = STANDING })
		add("SprinklerBar", 0, 0.95, 0, wide * 0.7, 0.24, 0.24, RED, { material = NEON })
	end },
	[2] = { rgb(226, 232, 244), function(add, wide) -- a steam vent
		add("Grate", 0, 0.14, 0, wide, 0.24, wide, dark, { material = METAL })
		for i = -1, 1 do add("GrateBar", i * wide * 0.28, 0.28, 0, 0.3, 0.1, wide * 0.8, RED, { material = NEON }) end
	end },
	[3] = { rgb(255, 130, 70), function(add, wide) -- soda with too much fizz
		add("Cup", 0, 0.6, 0, 1.2, wide * 0.9, wide * 0.9, white, { shape = TUBE, turn = STANDING })
		add("CupBand", 0, 0.6, 0, 0.5, wide * 0.94, wide * 0.94, RED, { shape = TUBE, turn = STANDING, material = NEON })
	end },
	[6] = { rgb(255, 120, 30), function(add, wide) -- a flame jet
		add("Burner", 0, 0.2, 0, 0.4, wide, wide, rgb(56, 52, 66), { shape = TUBE, turn = STANDING, material = METAL })
		add("BurnerRing", 0, 0.24, 0, 0.42, wide * 0.7, wide * 0.7, RED, { shape = TUBE, turn = STANDING, material = NEON })
	end },
	[7] = { rgb(255, 236, 120), function(add, wide) -- a lightning strike
		add("Rod", 0, 0.9, 0, 0.3, 1.8, 0.3, chrome, { material = METAL })
		add("RodTip", 0, 1.9, 0, 0.7, 0.7, 0.7, RED, { shape = BALL, material = NEON })
		add("Scorch", 0, 0.06, 0, 0.1, wide, wide, rgb(60, 56, 84), { shape = TUBE, turn = STANDING })
	end },
}

-- Little things standing about on the platforms.
Looks.prop = {
	mailbox = function(add)
		add("MailPost", 0, 1.2, 0, 0.3, 2.4, 0.3, rgb(120, 82, 56))
		add("MailBox", 0, 2.7, 0, 0.9, 0.9, 1.5, rgb(64, 120, 220))
		add("MailFlag", 0.5, 3.1, 0, 0.1, 0.8, 0.3, rgb(255, 176, 60))
	end,
	flamingo = function(add)
		add("Leg", 0, 0.9, 0, 0.16, 1.8, 0.16, dark)
		add("FlamingoBody", 0, 2, 0.1, 0.9, 0.9, 1.5, rgb(255, 130, 180), { shape = BALL })
		add("FlamingoNeck", 0, 2.9, -0.5, 0.24, 1.6, 0.24, rgb(255, 130, 180))
		add("FlamingoHead", 0, 3.7, -0.7, 0.5, 0.5, 0.6, rgb(255, 130, 180))
		add("FlamingoBeak", 0, 3.6, -1.1, 0.2, 0.24, 0.4, dark)
	end,
	mat = function(add)
		add("Mat", 0, 0.05, 0, 4, 0.1, 2.4, rgb(196, 130, 58), { material = Enum.Material.Fabric })
		add("MatStripe", 0, 0.08, 0, 3.4, 0.1, 0.3, rgb(120, 70, 40))
	end,
	hydrant = function(add)
		add("Hydrant", 0, 1, 0, 2, 1, 1, rgb(255, 196, 60), { shape = TUBE, turn = STANDING })
		add("HydrantCap", 0, 2.1, 0, 1.1, 1.1, 1.1, rgb(214, 150, 40), { shape = BALL })
		add("HydrantArm", 0, 1.3, 0, 1.7, 0.5, 0.5, rgb(214, 150, 40), { shape = TUBE })
	end,
	aircon = function(add)
		add("Aircon", 0, 1, 0, 2.6, 2, 2, rgb(170, 176, 190))
		add("AirconFan", 0, 2.04, 0, 0.1, 1.6, 1.6, dark, { shape = TUBE, turn = STANDING })
	end,
	laundry = function(add)
		for _, side in { -1, 1 } do add("LinePole", side * 5, 2.6, 0, 0.24, 5.2, 0.24, chrome) end
		add("Line", 0, 5, 0, 10, 0.1, 0.1, white)
		for i, c in { rgb(255, 120, 170), rgb(96, 200, 255), gold, white } do add("Washing", (i - 2.5) * 2.2, 4, 0, 1.5, 1.9, 0.12, c, { material = Enum.Material.Fabric }) end
	end,
	planter = function(add)
		add("Planter", 0, 0.8, 0, 1.8, 1.6, 1.8, white)
		add("Plant", 0, 2.3, 0, 2.2, 2.2, 2.2, rgb(74, 164, 84), { shape = BALL })
	end,
	soldier = function(add)
		add("SoldierLegs", 0, 0.8, 0, 0.9, 1.6, 0.7, rgb(40, 60, 130))
		add("SoldierCoat", 0, 2.2, 0, 1.2, 1.4, 0.8, rgb(64, 156, 255))
		add("SoldierHead", 0, 3.3, 0, 0.8, 0.8, 0.8, rgb(246, 206, 180))
		add("SoldierHat", 0, 4.3, 0, 0.9, 1.4, 0.9, dark)
	end,
	bamboo = function(add)
		for i, b in { { -0.6, 0, 7 }, { 0.5, 0.4, 9 }, { 0.1, -0.6, 5.6 } } do
			add("Bamboo", b[1], b[3] / 2, b[2], b[3], 0.5, 0.5, i == 2 and rgb(132, 206, 110) or rgb(98, 172, 84), { shape = TUBE, turn = STANDING })
			add("BambooLeaf", b[1] + 0.6, b[3] - 0.6, b[2], 1.8, 0.2, 0.6, rgb(74, 160, 84), { turn = CFrame.Angles(0, i * 2, 0.4) })
		end
	end,
	lantern = function(add)
		add("StoneFoot", 0, 0.4, 0, 1.4, 0.8, 1.4, rgb(120, 124, 130), { material = Enum.Material.Slate })
		add("StonePost", 0, 1.4, 0, 0.7, 1.6, 0.7, rgb(120, 124, 130), { material = Enum.Material.Slate })
		add("StoneLight", 0, 2.6, 0, 1.1, 0.9, 1.1, rgb(255, 196, 120), { material = NEON })
		add("StoneRoof", 0, 3.3, 0, 1.9, 0.5, 1.9, rgb(96, 100, 108), { material = Enum.Material.Slate })
	end,
	poles = function(add) -- under a small platform in the bamboo grove
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do add("Pole", x * 1.5, -8.4, z * 1.5, 13, 0.8, 0.8, rgb(112, 190, 96), { shape = TUBE, turn = STANDING }) end
		end
		add("PoleRope", 0, -4.4, 0, 4, 0.5, 4, rgb(214, 180, 120))
	end,
}

return Looks
