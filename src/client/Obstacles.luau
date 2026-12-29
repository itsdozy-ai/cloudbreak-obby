--!strict
-- The things in the way during the chase, built from parts and placed along the
-- route. Each is one of three kinds: low (jump it), high (slide under it) or
-- wall (get out of its lane).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Shapes = require(ReplicatedStorage.Shared.Shapes)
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
	solids: { Solid }, -- what you can really bump into
	left: number, -- how far it reaches either way across the path
	right: number,
}
type Solid = { part: BasePart, half: Vector3, shape: string, place: CFrame, far: number }

local rgb = Color3.fromRGB
local LANE = Config.Chase.Lane
local M = Enum.Material

type Add = (x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, extra: { [string]: any }?) -> Part

-- Two lengths of tape that sag a little in the middle.
local function ribbons(add: Add)
	for _, up in { 3.55, 4.6 } do
		for _, side in { -1, 1 } do
			local ribbon = add(side * 3, up - 0.12, 0, 6.02, 0.42, 0.03, rgb(226, 184, 36), { Name = "Ribbon", Turn = CFrame.Angles(0, 0, side * 0.04), Material = M.Plastic })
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
end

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
	Barrier = function(add) -- two A-frame barricades with a lamp on each
		for _, side in { -1, 1 } do
			local middle = side * 3
			for _, up in { 2.05, 1.15 } do
				add(middle, up, 0.42, 5.8, 0.72, 0.12, rgb(232, 232, 228), { Material = M.Plastic })
				for i = -2, 2 do -- slanted orange stripes
					add(middle + i * 1.12, up, 0.49, 0.5, 0.78, 0.03, rgb(222, 98, 30), { Material = M.Plastic, Turn = CFrame.Angles(0, 0, side * -0.5) })
				end
			end
			for _, x in { middle - 2.5, middle + 2.5 } do
				for _, lean in { -1, 1 } do
					add(x, 1.25, lean * 0.36, 0.2, 2.6, 0.24, rgb(206, 208, 206), { Material = M.Metal, Turn = CFrame.Angles(lean * -0.26, 0, 0) })
				end
				add(x, 0.55, 0, 0.1, 0.12, 0.9, rgb(150, 152, 154), { Material = M.Metal })
			end
			add(middle + side * 2.2, 2.62, 0.2, 0.5, 0.4, 0.5, rgb(40, 42, 44), { Material = M.Plastic })
			add(middle + side * 2.2, 3, 0.2, 0.3, 0.66, 0.66, rgb(255, 176, 48), { Material = M.Neon, Shape = Enum.PartType.Cylinder, Turn = CFrame.Angles(0, math.pi / 2, 0) })
			add(middle + side * 2.2, 3, 0.2, 0.22, 0.84, 0.84, rgb(60, 48, 30), { Shape = Enum.PartType.Cylinder, Turn = CFrame.Angles(0, math.pi / 2, 0) })
			-- A sandbag over each foot.
			add(middle - side * 2.5, 0.3, 0.1, 1.1, 0.5, 1.5, rgb(150, 136, 106), { Material = M.Fabric, Turn = CFrame.Angles(0.05, 0.2, 0.08) })
		end
	end,
	Boxes = function(add) -- somebody is moving
		local function box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, turn: number, open: boolean?)
			local at = CFrame.new(x, y, z) * CFrame.Angles(0, turn, 0)
			local function bit(px: number, py: number, pz: number, sx: number, sy: number, sz: number, tone: Color3, lean: CFrame?)
				local p = at * CFrame.new(px, py, pz)
				add(p.X, p.Y, p.Z, sx, sy, sz, tone, { Material = M.Cardboard, Turn = p.Rotation * (lean or CFrame.new()) })
			end
			local dark = Color3.new(color.R * 0.72, color.G * 0.7, color.B * 0.66)
			bit(0, 0, 0, w, h, d, color)
			if open then
				bit(0, h / 2 + 0.01, 0, w - 0.12, 0.03, d - 0.12, rgb(52, 38, 26))
				for _, s in { -1, 1 } do
					bit(s * (w / 2 + 0.28), h / 2 + 0.12, 0, 0.66, 0.04, d, color, CFrame.Angles(0, 0, s * -0.7))
					bit(0, h / 2 + 0.2, s * (d / 2 + 0.2), w, 0.04, 0.66, color, CFrame.Angles(s * 0.95, 0, 0))
				end
			else
				bit(0, h / 2 + 0.01, 0, w, 0.02, 0.26, rgb(214, 190, 140))
				bit(0, h / 2 - 0.22, d / 2 + 0.01, 0.26, 0.44, 0.02, rgb(214, 190, 140))
				bit(0, h / 2 + 0.012, 0, w, 0.024, 0.03, dark)
			end
			-- A grip, a printed label and the up arrows.
			bit(0, h * 0.18, d / 2 + 0.012, 0.44, 0.15, 0.02, rgb(46, 34, 24))
			bit(-w * 0.28, -h * 0.18, d / 2 + 0.012, w * 0.24, h * 0.24, 0.02, rgb(236, 234, 226))
			for _, off in { 0.24, 0.36 } do
				bit(w * off, -h * 0.2, d / 2 + 0.012, 0.05, h * 0.2, 0.02, dark)
				bit(w * off, -h * 0.08, d / 2 + 0.013, 0.12, 0.12, 0.02, dark, CFrame.Angles(0, 0, math.pi / 4))
			end
		end
		box(-0.5, 0.8, 0, 2, 1.6, 1.8, rgb(178, 136, 92), 0.06)
		box(1.2, 0.6, 0.15, 1.4, 1.2, 1.4, rgb(166, 124, 82), -0.22, true)
		box(-0.4, 1.95, 0.05, 1.3, 0.7, 1.2, rgb(188, 146, 100), -0.14)
	end,
	BallRack = function(add)
		local steel = { Material = M.Metal, Shape = Enum.PartType.Cylinder }
		local function bar(x: number, y: number, z: number, long: number, thick: number, turn: CFrame?)
			local o = table.clone(steel) :: { [string]: any }
			o.Turn = turn
			add(x, y, z, long, thick, thick, rgb(66, 70, 80), o)
		end
		local up, back = CFrame.Angles(0, 0, math.pi / 2), CFrame.Angles(0, math.pi / 2, 0)
		for _, y in { 0.55, 1.15 } do
			for _, z in { -0.36, 0.36 } do
				bar(0, y, z, 6, 0.12)
			end
		end
		for _, x in { -2.95, 2.95 } do
			for _, z in { -0.55, 0.55 } do
				bar(x, 0.95, z, 1.6, 0.14, up)
				add(x, 0.12, z, 0.12, 0.26, 0.26, rgb(24, 24, 26), steel)
			end
			bar(x, 1.7, 0, 1.2, 0.12, back)
			bar(x, 0.5, 0, 1.2, 0.12, back)
		end
		for i = 0, 8 do
			local top = i < 5
			local x = if top then (i - 2) * 1.15 else (i - 6.5) * 1.2
			local at = CFrame.new(x, if top then 1.72 else 0.98, if top then 0 else 0.06) * CFrame.Angles(i * 1.3, i * 0.9, i * 0.5)
			if not top then
				at -= Vector3.new(0, 0.16, 0)
			end
			local size = if top then 1.06 else 0.8
			add(at.X, at.Y, at.Z, size, size, size, rgb(188, 92, 42), { Shape = Enum.PartType.Ball, Material = M.Fabric })
			for _, turn in { CFrame.new(), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, 0, math.pi / 2) } do -- the seams
				add(at.X, at.Y, at.Z, 0.035, size + 0.02, size + 0.02, rgb(26, 22, 20), { Shape = Enum.PartType.Cylinder, Turn = at.Rotation * turn })
			end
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
		local bark = rgb(84, 70, 58)
		local function limb(a: Vector3, b: Vector3, thick: number)
			local middle, along = (a + b) / 2, b - a
			add(middle.X, middle.Y, middle.Z, along.Magnitude + thick * 0.4, thick, thick, bark, { Shape = Enum.PartType.Cylinder, Material = M.Wood, Turn = CFrame.lookAt(Vector3.zero, along).Rotation * CFrame.Angles(0, math.pi / 2, 0) })
		end
		-- The trunk it broke from, and a limb that thins out over the path.
		limb(Vector3.new(-10.6, -1, 0), Vector3.new(-10.5, 9.4, 0.2), 1.8)
		local points = { Vector3.new(-10.4, 3.9, 0), Vector3.new(-6.6, 4.5, 0.3), Vector3.new(-2.2, 4.2, -0.2), Vector3.new(2.6, 4.45, 0.2), Vector3.new(8, 4.15, -0.3) }
		for i = 1, #points - 1 do
			limb(points[i], points[i + 1], 1 - i * 0.17)
		end
		for i, twig in { { -5, 5.7, 1.6 }, { -3.4, 5.4, -1.7 }, { 0.6, 5.7, 1.4 }, { 1.4, 5.3, -1.6 }, { 5, 5.6, 1 }, { 5.6, 4.9, -1.4 } } do
			limb(points[1 + (i + 1) // 2]:Lerp(points[2 + (i + 1) // 2], 0.3), Vector3.new(twig[1], twig[2], twig[3]), 0.22)
		end
		local ready = ReplicatedStorage:FindFirstChild("Models")
		local bush = ready and ready:FindFirstChild("BushA")
		for i = -5, 5 do
			local x, y, z = i * 1.5, 4.7 + (i % 3) * 0.3, (i % 4 - 1.5) * 0.5
			if bush then
				if i % 2 ~= 0 then
					for _, piece in bush:GetChildren() do
						if piece:IsA("BasePart") then
							local leaves = add(x, y, z, 1, 1, 1, piece.Color, { Transparency = 1 })
							local copy = piece:Clone()
							copy.Size = piece.Size * 0.62
							copy.CFrame = leaves.CFrame * CFrame.Angles(0, i * 1.7, 0) * CFrame.new(0, -0.9, 0) * CFrame.new(piece.CFrame.Position * 0.62) * piece.CFrame.Rotation
							copy.Parent = leaves
						end
					end
				end
			else
				for k = 1, 3 do
					local size = 0.95 + ((i * 7 + k * 3) % 5) * 0.16
					add(x + math.sin(i * 3 + k * 2) * 0.6, y + (k - 2) * 0.34, z + math.cos(i * 2 + k * 2) * 0.6, size, size, size, if (i + k) % 2 == 0 then rgb(58, 78, 44) else rgb(74, 94, 52), { Shape = Enum.PartType.Ball, Material = M.LeafyGrass, Turn = CFrame.Angles(i, i * 2 + k, 0) })
				end
			end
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
		ribbons(add)
	end,
	GateArm = function(add)
		local yellow, steel = rgb(196, 158, 44), rgb(150, 152, 156)
		add(-6.6, 0.12, 0, 2.2, 0.36, 2.2, rgb(150, 148, 142), { Material = M.Concrete })
		add(-6.6, 1.95, 0, 1.4, 3.5, 1.4, yellow, { Material = M.Metal })
		add(-6.6, 3.78, 0, 1.56, 0.18, 1.56, rgb(150, 118, 32), { Material = M.Metal })
		add(-6.6, 1.7, 0.72, 1.1, 2.3, 0.04, rgb(180, 144, 38), { Material = M.Metal })
		add(-6.24, 1.7, 0.77, 0.14, 0.3, 0.08, rgb(30, 30, 32), { Material = M.Metal })
		for i = 0, 3 do
			add(-6.6, 2.9 + i * 0.14, 0.75, 0.8, 0.05, 0.03, rgb(40, 34, 20))
		end
		add(-5.8, 3.7, 0, 0.5, 0.9, 0.9, steel, { Material = M.Metal, Shape = Enum.PartType.Cylinder })
		for i = 0, 8 do
			add(-5.4 + i * 1.4, 3.7, 0, 1.4, 0.44, 0.16, if i % 2 == 0 then rgb(168, 34, 34) else rgb(232, 232, 228), { Material = M.Metal })
		end
		for i = 0, 2 do
			add(-2.6 + i * 3.6, 3.7, 0.12, 0.24, 0.24, 0.06, rgb(236, 60, 40), { Material = M.Neon })
		end
		add(-6.6, 4.06, 0, 0.44, 0.44, 0.44, rgb(214, 66, 40), { Material = M.Neon, Shape = Enum.PartType.Ball })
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
	Mower = function(add) -- a lawn tractor, facing away
		local red, black, steel = rgb(146, 30, 28), rgb(26, 26, 29), rgb(132, 134, 138)
		local function tube(x: number, y: number, z: number, long: number, thick: number, color: Color3, turn: CFrame?)
			add(x, y, z, long, thick, thick, color, { Shape = Enum.PartType.Cylinder, Material = M.Metal, Turn = turn })
		end
		-- The hood, rounded off at the top, with a grille and lamps.
		add(0, 1.5, -1.35, 1.5, 0.9, 2, red, { Reflectance = 0.08 })
		add(0, 1.95, -1.35, 2, 1.16, 1.16, red, { Reflectance = 0.08, Shape = Enum.PartType.Cylinder, Turn = CFrame.Angles(0, math.pi / 2, 0) })
		for _, x in { -0.42, 0.42 } do
			add(x, 1.95, -1.35, 2, 0.9, 0.9, red, { Reflectance = 0.08, Shape = Enum.PartType.Cylinder, Turn = CFrame.Angles(0, math.pi / 2, 0) })
			add(x, 1.9, -2.37, 0.34, 0.2, 0.04, rgb(236, 230, 206), { Material = M.Glass })
		end
		for i = 0, 3 do
			add(0, 1.2 + i * 0.13, -2.37, 1.1, 0.06, 0.05, black)
			for _, s in { -1, 1 } do
				add(s * 0.76, 1.3 + i * 0.13, -1.5, 0.04, 0.06, 0.8, black)
			end
		end
		-- The dash, wheel and seat.
		add(0, 1.9, -0.2, 1.3, 1.1, 0.4, black, { Turn = CFrame.Angles(-0.25, 0, 0) })
		tube(0, 2.6, 0.02, 0.9, 0.12, steel, CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, 0.9))
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			local p = CFrame.new(0, 2.95, 0.3) * CFrame.Angles(0.65, 0, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0.5, 0, 0)
			add(p.X, p.Y, p.Z, 0.12, 0.12, 0.34, black, { Turn = p.Rotation })
		end
		add(0, 1.6, 1.15, 1.8, 0.66, 1.9, red, { Reflectance = 0.08 })
		add(0, 2.06, 1.05, 1.3, 0.3, 1.2, black, { Material = M.Leather })
		add(0, 2.7, 1.72, 1.3, 1.2, 0.3, black, { Material = M.Leather, Turn = CFrame.Angles(-0.16, 0, 0) })
		add(0, 1.7, 2.12, 0.9, 0.24, 0.05, rgb(170, 36, 30), { Material = M.Plastic })
		-- The deck that cuts, with its chute.
		add(0, 0.62, 0, 3, 0.36, 1.7, red)
		add(1.75, 0.6, 0.1, 0.7, 0.2, 0.9, black, { Turn = CFrame.Angles(0, 0, -0.3) })
		add(0, 1, 0, 1.7, 0.16, 1.5, rgb(48, 48, 52), { Material = M.DiamondPlate })
		-- Wheels: small in front, big behind, with treads.
		for _, wheel in { { 0.95, -1.75, 1.05, 0.4 }, { 1.05, 1.35, 1.6, 0.62 } } do
			for _, s in { -1, 1 } do
				local x, z, tall, wide = s * wheel[1], wheel[2], wheel[3], wheel[4]
				add(x, tall / 2, z, wide, tall, tall, rgb(22, 22, 24), { Shape = Enum.PartType.Cylinder, Material = M.Rubber })
				add(x, tall / 2, z, wide + 0.03, tall * 0.52, tall * 0.52, rgb(214, 206, 170), { Shape = Enum.PartType.Cylinder, Material = M.Metal })
				add(x, tall / 2, z, wide + 0.08, tall * 0.16, tall * 0.16, steel, { Shape = Enum.PartType.Cylinder, Material = M.Metal })
				for k = 0, 5 do
					add(x, tall / 2, z, wide * 0.94, tall + 0.05, 0.12, rgb(28, 28, 30), { Material = M.Rubber, Turn = CFrame.Angles(k * math.pi / 6, 0, 0) })
				end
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
	Barrier = { "Barrier" }, Boxes = { "Boxes" }, BallRack = { "BallRack" }, Mower = { "Mower" }, Branch = { "Limb" }, Tape = { "TapePosts" }, GateArm = { "GatePost" },
	Tires = { "Tires" }, Bags = { "Bags" }, Cones = { "Cones" }, Wheelbarrow = { "Wheelbarrow" },
	TireStack = { "TireStack" }, Drum = { "Drum" }, Birdbath = { "Birdbath" }, Grill = { "Grill" }, Cart = { "Cart" },
	Car = { "HatchRed", "HatchSilver", "SedanGray", "SedanWhite", "SuvBlack" },
} :: { [string]: { string } }

-- What to do about each one, how high it is, and how far it reaches either way.
local KIND = {
	Cooler = { "low", 1.7, 1.2 }, Bench = { "low", 1.7, 1.2 }, Log = { "low", 1.9, 1.2 }, Barrier = { "low", 2.4, 1 }, Boxes = { "low", 2, 1.2 }, BallRack = { "low", 2, 1 }, Goose = { "low", 2.4, 1.6 },
	Tires = { "low", 2, 1.2 }, Bags = { "low", 2.2, 1.4 }, Cones = { "low", 2.1, 1.3 }, Wheelbarrow = { "low", 2.2, 1.7 },
	TireStack = { "wall", 3.3, 1.2 }, Drum = { "wall", 3.5, 1.2 }, Birdbath = { "wall", 3.1, 1.5 }, Grill = { "wall", 3.1, 1 }, Cart = { "wall", 3.1, 1.7 },
	Branch = { "high", 3.4, 1.2 }, Tape = { "high", 3.1, 0.8 }, GateArm = { "high", 3.3, 0.8 },
	Trash = { "wall", 4, 1.6 }, Recycling = { "wall", 4, 1.6 }, Mower = { "wall", 3.4, 2.3 }, Statue = { "wall", 3.8, 1.9 }, Car = { "wall", 4, 6.6 }, Cruiser = { "wall", 5, 4.2 },
} :: { [string]: { any } }

-- What turns up in each part of the run. `until_` is a share of the way.
local ZONES = {
	{ until_ = 0.36, low = { "Cooler", "Goose", "Bench", "Tires", "Bags" }, across = { "Log" }, high = { "Branch", "Tape" }, wall = { "Trash", "Birdbath", "Mower", "Grill" } }, -- round the lake
	{ until_ = 0.47, low = { "Boxes", "Bags", "Tires" }, across = { "Barrier" }, high = { "GateArm", "Tape" }, wall = { "Car", "Trash", "Recycling", "Drum" } }, -- up the street
	{ until_ = 0.6, low = { "BallRack", "Cooler", "Wheelbarrow", "Bags" }, across = { "Barrier" }, high = { "Tape" }, wall = { "Trash", "Recycling", "Cart", "Grill" } }, -- the courts
	{ until_ = 0.86, low = { "Cones", "Goose", "Tires", "Wheelbarrow" }, across = { "Barrier" }, high = { "GateArm", "Tape" }, wall = { "Car", "TireStack", "Drum", "Mower" } }, -- between the lakes
	{ until_ = 1, low = { "Boxes", "Bench", "Cones", "Bags" }, across = { "Barrier" }, high = { "GateArm", "Tape" }, wall = { "Car", "Trash", "Drum", "Cart" } }, -- the front entrance
}

local function maker(model: Model, base: CFrame): Add
	return function(px, py, pz, sx, sy, sz, color, extra)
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
	end
end

-- Whether there is something to show for it yet: its model, or a plain one of parts.
local function stocked(name: string): boolean
	local ready = ReplicatedStorage:FindFirstChild("Models")
	return Builders[name] ~= nil or (ready ~= nil and LOOKS[name] ~= nil and ready:FindFirstChild(LOOKS[name][1]) ~= nil)
end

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
		-- Unseen solids that follow the model closely are what you can bump into.
		for _, solid in Shapes[look.Name] or {} do
			local part = Instance.new("Part")
			part.Name = "Solid"
			part.Shape = (Enum.PartType :: any)[solid[1]]
			part.Size, part.CFrame = solid[2], base * solid[3]
			part.Transparency, part.CastShadow = 1, false
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Parent = model
		end
		if name == "Tape" then
			ribbons(maker(model, base))
		end
		model.WorldPivot = base
		model.Parent = parent
		return model, base
	end
	Builders[name](maker(model, base))
	model.WorldPivot = base -- at its feet, not its middle
	model.Parent = parent
	return model, base
end

-- The parts of an obstacle that can stop you. Leaves, paint and anything flat on the
-- ground do not count.
local function solids(name: string, model: Model, base: CFrame): { Solid }
	local found: { Solid } = {}
	local traced = model:FindFirstChild("Solid") ~= nil
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and (if traced then part.Name == "Solid" or part.Name == "Ribbon" else part.Transparency < 1) then
			local size = part.Size
			local soft = name == "Branch" and not traced and part.Material ~= M.Wood
			local up = part.CFrame:VectorToObjectSpace(Vector3.yAxis)
			local top = base:PointToObjectSpace(part.CFrame.Position).Y + (math.abs(up.X) * size.X + math.abs(up.Y) * size.Y + math.abs(up.Z) * size.Z) / 2
			if not soft and top > 0.6 and math.max(size.X, size.Y, size.Z) > 0.3 then
				table.insert(found, { part = part, half = size / 2, shape = if part:IsA("Part") then part.Shape.Name else "Block", place = part.CFrame, far = size.Magnitude / 2 })
			end
		end
	end
	return found
end

-- How far the solid parts reach across the path, left and right of `base`.
local function reach(list: { Solid }, base: CFrame): (number, number)
	local left, right = 0, 0
	for _, solid in list do
		local frame = base:ToObjectSpace(solid.part.CFrame)
		local x, half = frame.Position.X, solid.half
		local wide = math.abs(frame.RightVector.X) * half.X + math.abs(frame.UpVector.X) * half.Y + math.abs(frame.LookVector.X) * half.Z
		left, right = math.min(left, x - wide), math.max(right, x + wide)
	end
	return left, right
end

local BODY = 0.42 -- how wide you are from the middle; a little slimmer than you look
-- Whether somebody `tall` studs high standing at `feet` is touching it. This looks at
-- the shapes themselves where they are right now, so what you see is what you hit.
function Obstacles.touches(o: Obstacle, feet: Vector3, tall: number): boolean
	local steps = math.max(1, math.ceil((tall - BODY * 2) / 0.8))
	local middle = feet + Vector3.new(0, tall / 2, 0)
	for _, solid in o.solids do
		local place, half = if o.name == "Goose" then solid.part.CFrame else solid.place, solid.half -- the goose will not keep still
		if (place.Position - middle).Magnitude > solid.far + tall / 2 + BODY then
			continue
		end
		for i = 0, steps do
			local p = place:PointToObjectSpace(feet + Vector3.new(0, 0.2 + BODY + (tall - 0.2 - BODY * 2) * i / steps, 0))
			local away: number
			if solid.shape == "Ball" then
				away = p.Magnitude - half.X
			elseif solid.shape == "Cylinder" then
				away = Vector2.new(math.max(math.abs(p.X) - half.X, 0), math.max(math.sqrt(p.Y * p.Y + p.Z * p.Z) - half.Y, 0)).Magnitude
			else
				away = Vector3.new(math.max(math.abs(p.X) - half.X, 0), math.max(math.abs(p.Y) - half.Y, 0), math.max(math.abs(p.Z) - half.Z, 0)).Magnitude
			end
			if away < BODY then
				return true
			end
		end
	end
	return false
end

local function choose(from: { string }): string
	local there = {}
	for _, name in from do
		if stocked(name) then
			table.insert(there, name)
		end
	end
	return there[math.random(#there)]
end

local BEFORE, AFTER = 32, 54 -- kept clear on the way into a corner and out of it
local ROOM = 2 -- how much is left open either side of the way through

export type Spot = { at: number, lane: number, up: number, special: string? }

-- Lays out a whole run: obstacles with room to react, always with a way through,
-- and cards to pick up along the good line.
function Obstacles.lay(turns: { Track.Turn }, parent: Instance): ({ Obstacle }, { Spot })
	local list: { Obstacle }, spots: { Spot } = {}, {}
	local total = Track.run.total
	-- `free` is the lane to leave open. Whatever sticks out into it is moved over.
	local function put(name: string, at: number, lanes: { number }, free: number?)
		local covers, middle = {}, 0
		for _, lane in lanes do
			covers[lane] = true
			middle += lane / #lanes
		end
		local model, base = build(name, at, middle * LANE, parent)
		local hard = solids(name, model, base)
		local left, right = reach(hard, base)
		if free then
			local over = if free * LANE > middle * LANE then (middle * LANE + right) - (free * LANE - ROOM) else (free * LANE + ROOM) - (middle * LANE + left)
			if over > 0 then
				local push = base.RightVector * (if free * LANE > middle * LANE then -over else over)
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") then
						part.CFrame += push
					end
				end
				for _, solid in hard do
					solid.place = solid.part.CFrame
				end
				base += push
				model.WorldPivot = base
			end
		end
		local x = middle * LANE + (base.Position - Track.at(Track.run, at, middle * LANE).Position):Dot(base.RightVector)
		table.insert(list, { at = at, lanes = covers, kind = KIND[name][1], tall = KIND[name][2], long = KIND[name][3], name = name, model = model, base = base, passed = false, solids = hard, left = x + left, right = x + right })
	end
	local function clear(at: number): number
		for _, turn in turns do
			if at > turn.at - BEFORE and at < turn.at + AFTER then
				return turn.at + AFTER
			end
		end
		return at
	end

	local at = 122
	local last = ""
	local parked = false
	while true do
		at = clear(clear(clear(at)))
		if at > total - 50 then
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
		if share > 0.72 and not parked then
			-- One cruiser tries to block the road between the lakes.
			parked = true
			kind = "roadblock"
			free = if math.random() < 0.5 then -1 else 1
			put("Cruiser", at, { 0, -free }, free)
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
					put(choose(zone.wall), at, { lane }, free)
				end
			end
		else
			kind = "mix"
			local wall = if free == 0 then 1 else -free
			put(choose(zone.wall), at, { wall }, free)
			put(choose(zone.low), at + 1, { free })
			up = 3
		end
		last = kind
		for i = -1, 1 do
			table.insert(spots, { at = at + i * 4.6, lane = free, up = if up > 0 then up - math.abs(i) * 0.9 else 0 })
		end
		local speed = Config.Chase.StartSpeed + (Config.Chase.TopSpeed - Config.Chase.StartSpeed) * share
		at += speed * (1.7 - share * 0.3) + math.random() * 8
	end
	-- A line of cards sweeps round the inside of every corner, showing the way.
	for _, turn in turns do
		for i = 0, 3 do
			table.insert(spots, { at = turn.at + 6 + i * 8, lane = turn.side * (1 - i * 0.55), up = 0 })
		end
	end
	table.sort(spots, function(a, b)
		return a.at < b.at
	end)
	-- One of each card at most, spread over the whole way.
	local kept: { Spot } = {}
	local many = math.min(52, #spots)
	for i = 1, many do
		kept[i] = spots[math.floor((i - 0.5) * #spots / many) + 1]
	end
	-- And a few special ones, off the easy line.
	for i, special in { "Joker", "Gold", "Goose", "Joker", "Gold" } do
		local from = 300 + (i - 1) * (total - 420) / 5
		local place = from + math.random() * 160
		for _, o in list do
			if math.abs(o.at - place) < 14 then
				place = o.at + 16
			end
		end
		table.insert(kept, { at = place, lane = math.random(-1, 1), up = math.random(0, 1) * 2.6, special = special })
	end
	return list, kept
end

return Obstacles
