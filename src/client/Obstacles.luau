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
		add(0, 0.8, 0, 2.8, 1.6, 1.8, rgb(206, 52, 48))
		add(0, 1.75, 0, 2.9, 0.3, 1.9, rgb(245, 245, 245))
		add(0, 1.2, -0.95, 1, 0.3, 0.1, rgb(245, 245, 245))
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
			add(-5 + i * 2, 2, 0, 2, 0.8, 0.3, if i % 2 == 0 then rgb(255, 130, 40) else rgb(248, 248, 248))
			add(-5 + i * 2, 1, 0, 2, 0.6, 0.3, if i % 2 == 1 then rgb(255, 130, 40) else rgb(248, 248, 248))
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
		add(0, 4.1, 0, 14, 0.9, 0.9, rgb(88, 66, 50), { Shape = Enum.PartType.Cylinder, Material = M.Wood, Turn = CFrame.Angles(0, 0, 0.05) })
		add(-7.4, 3, 0, 1.6, 7.4, 1.6, rgb(80, 60, 46), { Material = M.Wood })
		for i = -3, 3 do
			add(i * 1.9, 4.6 + (i % 2) * 0.5, (i % 3 - 1) * 0.5, 2.4, 2, 2.2, if i % 2 == 0 then rgb(74, 108, 54) else rgb(92, 122, 58), { Shape = Enum.PartType.Ball, Material = M.LeafyGrass })
		end
	end,
	Tape = function(add)
		for _, x in { -6, 6 } do
			add(x, 2.6, 0, 0.5, 5.2, 0.5, rgb(255, 130, 40))
			add(x, 0.2, 0, 1.6, 0.4, 1.6, rgb(34, 34, 38))
		end
		for i = 0, 9 do
			add(-5.4 + i * 1.2, 3.5, 0, 1.2, 0.7, 0.08, if i % 2 == 0 then rgb(255, 214, 50) else rgb(24, 24, 28), { Material = M.Neon })
			add(-5.4 + i * 1.2, 4.6, 0, 1.2, 0.5, 0.08, if i % 2 == 1 then rgb(255, 214, 50) else rgb(24, 24, 28))
		end
	end,
	GateArm = function(add)
		add(-6.6, 1.9, 0, 1.4, 3.8, 1.4, rgb(240, 196, 60))
		for i = 0, 8 do
			add(-5.4 + i * 1.4, 3.7, 0, 1.4, 0.6, 0.4, if i % 2 == 0 then rgb(226, 48, 48) else rgb(248, 248, 248))
		end
		add(-6.6, 4.1, 0, 0.7, 0.6, 0.7, rgb(255, 90, 50), { Material = M.Neon })
	end,
	Trash = function(add)
		add(0, 1.9, 0, 2.6, 3.6, 2.4, rgb(44, 84, 62))
		add(0, 3.9, 0, 2.8, 0.4, 2.7, rgb(36, 70, 52))
		add(0, 3.4, 1.3, 2.4, 0.3, 0.3, rgb(30, 58, 44))
		add(0.9, 0.4, 0, 0.3, 0.8, 0.8, rgb(24, 24, 28))
		add(-0.2, 4.4, 0.2, 1.4, 1, 1.4, rgb(30, 30, 36), { Shape = Enum.PartType.Ball })
	end,
	Recycling = function(add)
		add(0, 1.9, 0, 2.6, 3.6, 2.4, rgb(48, 104, 178))
		add(0, 3.9, 0, 2.8, 0.4, 2.7, rgb(38, 86, 150))
		add(0, 2.2, -1.22, 1.2, 1.2, 0.05, rgb(240, 244, 250))
	end,
	Mower = function(add)
		add(0, 1, 0, 2.8, 1, 3.8, rgb(206, 50, 44))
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
	Statue = function(add)
		add(0, 0.6, 0, 3, 1.2, 3, rgb(168, 164, 158), { Material = M.Concrete })
		add(0, 2, 0, 1.6, 1.8, 1.6, rgb(180, 176, 170), { Material = M.Concrete })
		add(0, 3.4, 0, 3.4, 0.7, 3.4, rgb(168, 164, 158), { Material = M.Concrete })
		add(0, 3.7, 0, 2.8, 0.2, 2.8, rgb(90, 180, 220))
	end,
	Car = function(add)
		add(0, 1.7, 0, 5, 1.7, 11, rgb(178, 44, 48), { Material = M.Metal })
		add(0, 3.2, 0.4, 4.4, 1.5, 5.6, rgb(26, 32, 44), { Material = M.Glass })
		add(0, 4, 0.4, 4.2, 0.2, 4.6, rgb(178, 44, 48), { Material = M.Metal })
		for _, x in { -1, 1 } do
			add(x * 1.8, 1.9, 5.52, 1, 0.5, 0.1, rgb(255, 60, 50), { Material = M.Neon })
			for _, z in { -3.6, 3.6 } do
				add(x * 2.3, 1, z, 0.8, 2, 2, rgb(20, 20, 24), { Shape = Enum.PartType.Cylinder })
			end
		end
	end,
}

local KIND = {
	Cooler = { "low", 1.9 }, Bench = { "low", 1.7 }, Log = { "low", 1.9 }, Barrier = { "low", 2.4 }, Boxes = { "low", 2 }, BallRack = { "low", 2 }, Goose = { "low", 2.4 },
	Branch = { "high", 3.4 }, Tape = { "high", 3.1 }, GateArm = { "high", 3.3 },
	Trash = { "wall", 4 }, Recycling = { "wall", 4 }, Mower = { "wall", 3.4 }, Statue = { "wall", 3.8 }, Car = { "wall", 4 }, Cruiser = { "wall", 5 },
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
		table.insert(list, { at = at, lanes = covers, kind = KIND[name][1], tall = KIND[name][2], name = name, model = model, base = base, passed = false })
	end
	local function clear(at: number): number
		for _, turn in turns do
			if at > turn.at - 34 and at < turn.at + 18 then
				return turn.at + 18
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
