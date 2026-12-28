--!strict
-- The things in the way during the chase, built from parts and placed along the
-- route. Each is one of three kinds: low (jump it), high (slide under it) or
-- wall (get out of its lane).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Track = require(script.Parent.Track)

local Obstacles = {}

export type Obstacle = {
	at: number,
	lanes: { [number]: boolean },
	kind: string,
	tall: number,
	long: number, -- how far it reaches ahead of and behind its middle
	name: string,
	model: Model,
	base: CFrame,
	passed: boolean,
	honked: boolean?,
}

local rgb = Color3.fromRGB
local LANE = Config.Chase.Lane
local M = Enum.Material

type Add = (x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, extra: { [string]: any }?) -> Part

-- Each builder is given a frame on the ground facing the way you run.
local Builders: { [string]: (add: Add) -> () } = {
	Cooler = function(add)
		add(0, 0.8, 0, 2.8, 1.6, 1.8, rgb(158, 40, 38), { Material = M.Plastic })
		add(0, 1.7, 0, 2.9, 0.26, 1.9, rgb(228, 228, 224), { Material = M.Plastic })
		for _, x in { -1.5, 1.5 } do
			add(x, 1.15, 0, 0.16, 0.16, 0.8, rgb(228, 228, 224))
		end
	end,
	Bench = function(add)
		add(0, 1.5, 0, 6.4, 0.3, 1.8, rgb(150, 112, 80), { Material = M.WoodPlanks })
		for _, x in { -2.6, 2.6 } do
			add(x, 0.7, 0, 0.4, 1.4, 1.6, rgb(44, 48, 52))
		end
	end,
	Log = function(add)
		add(0, 0.95, 0, 12, 1.9, 1.9, rgb(98, 72, 52), { Shape = Enum.PartType.Cylinder, Material = M.Wood })
		add(-6.02, 0.95, 0, 0.1, 1.6, 1.6, rgb(196, 160, 116), { Shape = Enum.PartType.Cylinder })
		add(6.02, 0.95, 0, 0.1, 1.6, 1.6, rgb(196, 160, 116), { Shape = Enum.PartType.Cylinder })
		add(2.4, 2.1, 0.2, 0.5, 1.2, 0.5, rgb(98, 72, 52), { Material = M.Wood })
		add(-2.8, 1.9, -0.3, 1.4, 0.5, 1.2, rgb(74, 116, 52), { Material = M.LeafyGrass })
	end,
	Barrier = function(add)
		for i = 0, 5 do
			add(-5 + i * 2, 2, 0, 2, 0.8, 0.3, if i % 2 == 0 then rgb(214, 100, 34) else rgb(234, 234, 230), { Material = M.Plastic })
			add(-5 + i * 2, 1, 0, 2, 0.6, 0.3, if i % 2 == 1 then rgb(214, 100, 34) else rgb(234, 234, 230), { Material = M.Plastic })
		end
		for _, x in { -5.4, 0, 5.4 } do
			add(x, 1.2, 0, 0.3, 2.4, 1.6, rgb(230, 230, 230))
			add(x, 2.7, 0, 0.6, 0.6, 0.6, rgb(255, 180, 40), { Material = M.Neon, Shape = Enum.PartType.Ball })
		end
	end,
	Boxes = function(add)
		add(-0.5, 0.8, 0, 2, 1.6, 1.8, rgb(196, 152, 104), { Material = M.Cardboard })
		add(1.1, 0.6, 0.2, 1.4, 1.2, 1.4, rgb(184, 140, 94), { Material = M.Cardboard })
		add(-0.4, 1.9, 0.1, 1.3, 0.7, 1.2, rgb(204, 162, 114), { Material = M.Cardboard })
		add(-0.5, 0.8, -0.92, 0.3, 1.6, 0.05, rgb(226, 206, 160))
	end,
	BallRack = function(add)
		add(0, 1, 0, 6, 0.2, 1.2, rgb(60, 64, 74), { Material = M.Metal })
		for _, x in { -2.8, 2.8 } do
			add(x, 0.6, 0, 0.2, 1.2, 1.2, rgb(60, 64, 74), { Material = M.Metal })
		end
		for i = -2, 2 do
			add(i * 1.15, 1.6, 0, 1.1, 1.1, 1.1, rgb(222, 112, 48), { Shape = Enum.PartType.Ball })
		end
	end,
	Goose = function(add)
		add(0, 1.2, 0, 1.4, 1.2, 2.2, rgb(136, 116, 96), { Name = "Goose" })
		add(0, 1.4, 1.2, 0.9, 0.5, 0.8, rgb(240, 240, 236))
		add(0, 2.4, -1, 0.4, 1.8, 0.4, rgb(26, 26, 30))
		add(0, 3.3, -1.2, 0.6, 0.5, 0.8, rgb(26, 26, 30))
		add(0, 3.15, -1.15, 0.66, 0.24, 0.4, rgb(244, 244, 240))
		add(0, 3.25, -1.75, 0.3, 0.2, 0.4, rgb(16, 16, 18))
		for _, side in { -1, 1 } do
			add(side * 0.9, 1.6, 0.1, 0.24, 1, 1.9, rgb(112, 94, 78), { Turn = CFrame.Angles(0, 0, side * -0.7) })
			add(side * 0.34, 0.3, 0, 0.14, 0.7, 0.14, rgb(30, 30, 32))
			add(side * 0.34, 0.06, -0.2, 0.44, 0.1, 0.6, rgb(30, 30, 32))
		end
	end,
	Branch = function(add)
		add(-1, 4.1, 0, 18, 0.8, 0.8, rgb(88, 74, 62), { Shape = Enum.PartType.Cylinder, Material = M.Wood, Turn = CFrame.Angles(0, 0, 0.05) })
		add(-10.6, 4, 0, 11, 1.8, 1.8, rgb(82, 68, 56), { Shape = Enum.PartType.Cylinder, Material = M.Wood, Turn = CFrame.Angles(0, 0, math.pi / 2) })
		add(1.5, 4.7, -0.6, 5, 0.34, 0.34, rgb(88, 74, 62), { Shape = Enum.PartType.Cylinder, Material = M.Wood, Turn = CFrame.Angles(0, 0.6, 0.3) })
		for i = -5, 5 do
			local size = 1.5 + (i * 7 % 5) * 0.22
			add(i * 1.45, 4.55 + (i % 3) * 0.32, (i % 4 - 1.5) * 0.5, size * 1.2, size, size, if i % 2 == 0 then rgb(66, 88, 50) else rgb(78, 100, 56), { Shape = Enum.PartType.Ball, Material = M.LeafyGrass, Turn = CFrame.Angles(i, i * 2, 0) })
		end
	end,
	Tape = function(add)
		for _, x in { -6, 6 } do
			add(x, 2.5, 0, 5, 0.3, 0.3, rgb(206, 98, 34), { Shape = Enum.PartType.Cylinder, Turn = CFrame.Angles(0, 0, math.pi / 2), Material = M.Plastic })
			add(x, 0.14, 0, 0.28, 1.7, 1.7, rgb(28, 28, 30), { Shape = Enum.PartType.Cylinder, Turn = CFrame.Angles(0, 0, math.pi / 2), Material = M.Rubber })
			for _, up in { 3.1, 4 } do
				add(x, up, 0, 0.24, 0.32, 0.32, rgb(232, 232, 228), { Shape = Enum.PartType.Cylinder, Turn = CFrame.Angles(0, 0, math.pi / 2) })
			end
		end
		-- Two ribbons that sag a little in the middle.
		for _, up in { 3.55, 4.6 } do
			for _, side in { -1, 1 } do
				local ribbon = add(side * 3, up - 0.12, 0, 6.02, 0.42, 0.03, rgb(226, 184, 36), { Turn = CFrame.Angles(0, 0, side * 0.04), Material = M.Plastic })
				local face = Instance.new("SurfaceGui")
				face.Face = Enum.NormalId.Back -- the side you run at
				face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				face.PixelsPerStud = 50
				face.LightInfluence = 0.5
				local words = Instance.new("TextLabel")
				words.Size = UDim2.fromScale(1, 1)
				words.BackgroundTransparency = 1
				words.Text = "POLICE LINE  DO NOT CROSS"
				words.TextColor3 = rgb(18, 18, 20)
				words.TextSize = 19
				words.FontFace = Font.fromEnum(Enum.Font.GothamBlack)
				words.Parent = face
				face.Parent = ribbon
			end
		end
	end,
	GateArm = function(add)
		add(-6.6, 1.9, 0, 1.4, 3.8, 1.4, rgb(196, 158, 44), { Material = M.Metal })
		for i = 0, 8 do
			add(-5.4 + i * 1.4, 3.7, 0, 1.4, 0.6, 0.4, if i % 2 == 0 then rgb(168, 34, 34) else rgb(232, 232, 228))
		end
		add(-6.6, 4, 0, 0.4, 0.4, 0.4, rgb(214, 66, 40), { Material = M.Neon, Shape = Enum.PartType.Ball })
	end,
	Trash = function(add)
		add(0, 1.9, 0, 2.6, 3.6, 2.4, rgb(38, 62, 48), { Material = M.Plastic })
		add(0, 3.9, 0, 2.8, 0.4, 2.7, rgb(30, 48, 38), { Material = M.Plastic })
		add(0, 3.4, 1.3, 2.4, 0.3, 0.3, rgb(30, 58, 44))
		add(0.9, 0.4, 0, 0.3, 0.8, 0.8, rgb(24, 24, 28))
		add(-0.2, 4.4, 0.2, 1.4, 1, 1.4, rgb(30, 30, 36), { Shape = Enum.PartType.Ball })
	end,
	Recycling = function(add)
		add(0, 1.9, 0, 2.6, 3.6, 2.4, rgb(32, 74, 132), { Material = M.Plastic })
		add(0, 3.9, 0, 2.8, 0.4, 2.7, rgb(26, 60, 108), { Material = M.Plastic })
		add(0, 2.2, -1.22, 1.2, 1.2, 0.05, rgb(240, 244, 250))
	end,
	Mower = function(add)
		add(0, 1, 0, 2.8, 1, 3.8, rgb(150, 34, 32), { Reflectance = 0.08 })
		add(0, 1.9, 0.6, 1.8, 0.8, 1.6, rgb(28, 28, 32))
		add(0, 2.9, 1.3, 1.8, 1.6, 0.4, rgb(28, 28, 32))
		add(0, 2.8, -0.7, 1.2, 0.2, 1.2, rgb(28, 28, 32))
		add(0, 2.2, -0.9, 0.2, 1.4, 0.2, rgb(60, 60, 66))
		for _, x in { -1.4, 1.4 } do
			for _, z in { -1.3, 1.3 } do
				add(x, 0.7, z, 0.6, 1.4, 1.4, rgb(22, 22, 26), { Shape = Enum.PartType.Cylinder })
			end
		end
	end,
	Statue = function(add) -- a concrete birdbath
		local stone = rgb(158, 154, 146)
		local up = CFrame.Angles(0, 0, math.pi / 2)
		add(0, 0.2, 0, 0.4, 2.4, 2.4, stone, { Material = M.Concrete, Shape = Enum.PartType.Cylinder, Turn = up })
		add(0, 1.5, 0, 2.4, 0.9, 0.9, stone, { Material = M.Concrete, Shape = Enum.PartType.Cylinder, Turn = up })
		add(0, 0.6, 0, 0.5, 1.4, 1.4, stone, { Material = M.Concrete, Shape = Enum.PartType.Cylinder, Turn = up })
		add(0, 2.85, 0, 0.4, 2.3, 2.3, stone, { Material = M.Concrete, Shape = Enum.PartType.Cylinder, Turn = up })
		add(0, 3.2, 0, 0.4, 3.4, 3.4, stone, { Material = M.Concrete, Shape = Enum.PartType.Cylinder, Turn = up })
		add(0, 3.41, 0, 0.03, 2.9, 2.9, rgb(44, 74, 88), { Material = M.Glass, Shape = Enum.PartType.Cylinder, Turn = up })
	end,
	Car = function(add)
		local paint, glass, dark = rgb(112, 22, 24), rgb(24, 28, 34), rgb(26, 27, 30)
		add(0, 1.72, 0, 5.3, 1.3, 12.6, paint, { Reflectance = 0.1 })
		add(0, 2.5, 2.2, 5.1, 0.5, 8, paint, { Reflectance = 0.1 })
		add(0, 1.9, -6.4, 5, 0.9, 0.5, paint, { Reflectance = 0.1 })
		add(0, 2.42, -4.1, 4.9, 0.36, 4.4, paint, { Reflectance = 0.1, Turn = CFrame.Angles(-0.05, 0, 0) })
		add(0, 3.32, 0.7, 4.5, 1.2, 4, glass, { Material = M.Glass })
		add(0, 3.1, -2.1, 4.4, 0.12, 2.3, glass, { Material = M.Glass, Turn = CFrame.Angles(0.55, 0, 0) })
		add(0, 3.1, 3.5, 4.4, 0.12, 2.2, glass, { Material = M.Glass, Turn = CFrame.Angles(-0.58, 0, 0) })
		add(0, 3.98, 0.75, 4.4, 0.16, 4.3, paint, { Reflectance = 0.1 })
		add(0, 1.1, 6.5, 5.2, 0.7, 0.5, dark)
		add(0, 1.1, -6.6, 5.2, 0.7, 0.5, dark)
		add(0, 1.7, 6.33, 1.2, 0.5, 0.05, rgb(226, 228, 230))
		for _, x in { -1, 1 } do
			for _, z in { -1.3, 0.85, 2.7 } do
				add(x * 2.24, 3.34, z, 0.08, 1.24, 0.24, paint)
			end
			add(x * 2.66, 2.98, -1.9, 0.5, 0.36, 0.26, paint)
			add(x * 2, 2.1, 6.32, 1, 0.42, 0.1, rgb(196, 40, 36), { Material = M.Neon }) -- parked with its hazards on
			for _, z in { -4.1, 4.1 } do
				add(x * 2.42, 1.26, z, 0.52, 2.5, 2.5, rgb(16, 16, 18), { Shape = Enum.PartType.Cylinder })
				add(x * 2.42, 1.03, z, 0.62, 2.05, 2.05, rgb(22, 22, 24), { Shape = Enum.PartType.Cylinder, Material = M.Rubber })
				add(x * 2.42, 1.03, z, 0.66, 1.2, 1.2, rgb(150, 154, 160), { Shape = Enum.PartType.Cylinder, Material = M.Metal })
			end
		end
	end,
}

-- The detailed models that stand in for these, once the server has them.
local LOOKS = {
	Cooler = { "Cooler" }, Bench = { "Bench" }, Log = { "Log" }, Goose = { "Goose" }, Trash = { "Trash" }, Recycling = { "Recycling" },
	Car = { "HatchRed", "HatchSilver", "SedanGray", "SedanWhite", "SuvBlack" },
} :: { [string]: { string } }

-- What to do about each one, how high it is, and how far it reaches either way.
local KIND = {
	Cooler = { "low", 1.7, 1.2 }, Bench = { "low", 1.7, 1.2 }, Log = { "low", 1.9, 1.2 }, Barrier = { "low", 2.4, 1 }, Boxes = { "low", 2, 1.2 }, BallRack = { "low", 2, 1 }, Goose = { "low", 2.4, 1.6 },
	Branch = { "high", 3.4, 1.2 }, Tape = { "high", 3.1, 0.8 }, GateArm = { "high", 3.3, 0.8 },
	Trash = { "wall", 4, 1.6 }, Recycling = { "wall", 4, 1.6 }, Mower = { "wall", 3.4, 2.3 }, Statue = { "wall", 3.8, 1.9 }, Car = { "wall", 4, 6.6 }, Cruiser = { "wall", 5, 4.2 },
} :: { [string]: { any } }

-- What turns up in each part of the run. `until_` is a share of the way.
local ZONES = {
	{ until_ = 0.36, low = { "Cooler", "Goose", "Bench" }, across = { "Log" }, high = { "Branch", "Tape" }, wall = { "Trash", "Statue", "Mower" } }, -- round the lake
	{ until_ = 0.47, low = { "Boxes", "Cooler" }, across = { "Barrier" }, high = { "GateArm", "Tape" }, wall = { "Car", "Trash", "Recycling" } }, -- up the street
	{ until_ = 0.6, low = { "BallRack", "Boxes", "Cooler" }, across = { "Barrier" }, high = { "Tape" }, wall = { "Trash", "Recycling" } }, -- the courts
	{ until_ = 0.86, low = { "Boxes", "Goose", "Cooler" }, across = { "Barrier" }, high = { "GateArm", "Tape" }, wall = { "Car", "Recycling", "Mower" } }, -- between the lakes
	{ until_ = 1, low = { "Boxes", "Bench" }, across = { "Barrier" }, high = { "GateArm", "Tape" }, wall = { "Car", "Trash" } }, -- the front entrance
}

local function build(name: string, at: number, x: number, parent: Instance): (Model, CFrame)
	local base = Track.at(Track.run, at, x)
	if name == "Cruiser" then
		local model = (ReplicatedStorage:WaitForChild("Rides"):WaitForChild("Cruiser") :: Model):Clone()
		-- Nose out into the road, with its lane-side end short of the open lane.
		local side = if x < 0 then -1 else 1
		local across = base * CFrame.new(side * 3.9, 0, 0) * CFrame.Angles(0, math.rad(74), 0)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CFrame = across * part.CFrame
				part.CanCollide = false
			end
		end
		model.Parent = parent
		return model, base
	end
	local model = Instance.new("Model")
	model.Name = name
	local ready = ReplicatedStorage:FindFirstChild("Models")
	local looks = LOOKS[name]
	local look = ready and looks and ready:FindFirstChild(looks[math.random(#looks)])
	if look then
		for _, part in look:GetChildren() do
			if part:IsA("BasePart") then
				local copy = part:Clone()
				copy.CFrame = base * part.CFrame
				copy.Parent = model
			end
		end
		model.WorldPivot = base
		model.Parent = parent
		return model, base
	end
	Builders[name](function(px, py, pz, sx, sy, sz, color, extra)
		local part = Instance.new("Part")
		part.Size = Vector3.new(sx, sy, sz)
		part.Color = color
		part.Material = M.SmoothPlastic
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		local turn = CFrame.new()
		for key, value in (extra or {}) :: { [string]: any } do
			if key == "Turn" then
				turn = value
			else
				(part :: any)[key] = value
			end
		end
		part.CFrame = base * CFrame.new(px, py, pz) * turn
		part.Parent = model
		return part
	end)
	model.WorldPivot = base -- at its feet, not its middle
	model.Parent = parent
	return model, base
end

local function choose(from: { string }): string
	return from[math.random(#from)]
end

-- Lays out a whole run: obstacles with room to react, always with a way through,
-- and cards to pick up along the good line.
function Obstacles.lay(turns: { Track.Turn }, parent: Instance): ({ Obstacle }, { { at: number, lane: number, up: number } })
	local list: { Obstacle }, cards = {}, {}
	local total = Track.run.total
	local function put(name: string, at: number, lanes: { number })
		local covers, middle = {}, 0
		for _, lane in lanes do
			covers[lane] = true
			middle += lane / #lanes
		end
		local model, base = build(name, at, middle * LANE, parent)
		table.insert(list, { at = at, lanes = covers, kind = KIND[name][1], tall = KIND[name][2], long = KIND[name][3], name = name, model = model, base = base, passed = false })
	end
	local function clear(at: number): number
		for _, turn in turns do
			-- Clear of the stretch where a push sideways means taking the corner.
			if at > turn.at - 48 and at < turn.at + 24 then
				return turn.at + 24
			end
		end
		return at
	end

	local at = 84
	local last = ""
	local parked = false
	while true do
		at = clear(clear(at))
		if at > total - 46 then
			break
		end
		local share = at / total
		local zone = ZONES[#ZONES]
		for _, z in ZONES do
			if share <= z.until_ then
				zone = z
				break
			end
		end
		local roll = math.random()
		local free = math.random(-1, 1)
		local up = 0
		local kind: string
		if share > 0.68 and not parked then
			-- One cruiser tries to block the road between the lakes.
			parked = true
			kind = "roadblock"
			free = if math.random() < 0.5 then -1 else 1
			put("Cruiser", at, { 0, -free })
		elseif roll < 0.26 and last ~= "high" then
			kind = "high"
			put(choose(zone.high), at, { -1, 0, 1 })
		elseif roll < 0.46 and last ~= "across" then
			kind = "across"
			up = 3
			put(choose(zone.across), at, { -1, 0, 1 })
		elseif roll < 0.74 then
			kind = "pair"
			for lane = -1, 1 do
				if lane ~= free then
					put(choose(zone.wall), at + math.random(-2, 2), { lane })
				end
			end
		else
			kind = "mix"
			put(choose(zone.wall), at, { if free == 0 then 1 else -free })
			put(choose(zone.low), at + 1, { free })
			up = 3
		end
		last = kind
		if #cards < 52 then -- a full deck
			for i = -1, 1 do
				table.insert(cards, { at = at + i * 4.6, lane = free, up = if up > 0 then up - math.abs(i) * 0.9 else 0 })
			end
		end
		local speed = Config.Chase.StartSpeed + (Config.Chase.TopSpeed - Config.Chase.StartSpeed) * share
		at += speed * (1.42 - share * 0.22) + math.random() * 10
	end
	return list, cards
end

return Obstacles
