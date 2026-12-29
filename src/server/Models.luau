--!strict
-- Brings in the detailed people, cars, trees and street things, which are private
-- models on the game owner's account (see models/README.md), and puts them where the
-- plain part-built ones stand. Anything that does not load stays part-built.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local packs = require(script.Parent.Packs) :: { Pack }

local Models = {}

type Piece = {
	Id: string, Group: string, Name: string, Middle: { number }, Size: { number }, Shift: { number }, Block: string?,
	Color: { number }?, Material: string?, Joint: string?, Face: string?, Fist: boolean?, Eye: boolean?, Sit: boolean?, Stand: boolean?, Spins: boolean?, Shell: boolean?, Swings: boolean?, Beam: boolean?, Reflectance: number?, Transparency: number?,
}
type Pack = { Id: number, Name: string, Joints: { [string]: { number } }?, Pieces: { Piece } }

local function vector(list: { number }): Vector3
	return Vector3.new(list[1], list[2], list[3])
end

-- The 24 ways an upload could have been turned.
local TURNS: { CFrame } = {}
for _, right in Enum.NormalId:GetEnumItems() do
	for _, up in Enum.NormalId:GetEnumItems() do
		local x, y = Vector3.FromNormalId(right), Vector3.FromNormalId(up)
		if math.abs(x:Dot(y)) < 0.5 then
			table.insert(TURNS, CFrame.fromMatrix(Vector3.zero, x, y))
		end
	end
end

-- Works out how an upload was turned and scaled by where its pieces ended up.
-- Returns the turn and the scale, or nothing if the pieces do not line up.
function Models.fit(pairs_: { { is: Vector3, was: Vector3 } }): (CFrame?, number)
	local is, was = Vector3.zero, Vector3.zero
	for _, p in pairs_ do
		is += p.is / #pairs_
		was += p.was / #pairs_
	end
	local top, bottom = 0, 0
	for _, p in pairs_ do
		top += (p.is - is).Magnitude ^ 2
		bottom += (p.was - was).Magnitude ^ 2
	end
	if bottom < 1e-6 or top < 1e-9 then
		return nil, 1
	end
	local scale = math.sqrt(top / bottom)
	local best, least = nil :: CFrame?, math.huge
	for _, turn in TURNS do
		local off = 0
		for _, p in pairs_ do
			off += ((p.is - is) / scale - turn * (p.was - was)).Magnitude ^ 2
		end
		if off < least then
			best, least = turn, off
		end
	end
	if least > bottom * 0.0025 then
		return nil, scale
	end
	return best, scale
end

-- Light thrown down the road ahead.
local function headlight(part: BasePart)
	local light = Instance.new("SpotLight")
	light.Color, light.Brightness, light.Range, light.Angle = Color3.fromRGB(255, 240, 214), 3, 48, 62
	light.Face, light.Shadows = Enum.NormalId.Front, false
	light.Parent = part
end

local function finish(part: BasePart, piece: Piece)
	part.Name = piece.Name
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	if piece.Color then
		part.Color = Color3.fromRGB(piece.Color[1], piece.Color[2], piece.Color[3])
	end
	part.Material = (Enum.Material :: any)[piece.Material or "SmoothPlastic"]
	part.Reflectance = piece.Reflectance or 0
	part.Transparency = piece.Transparency or 0
	part.CastShadow = piece.Face == nil and piece.Eye ~= true and piece.Material ~= "Neon"
	part:SetAttribute("Joint", piece.Joint)
	part:SetAttribute("Face", piece.Face)
	part:SetAttribute("Fist", piece.Fist)
	part:SetAttribute("Eye", piece.Eye)
	part:SetAttribute("Sit", piece.Sit)
	part:SetAttribute("Stand", piece.Stand)
	part:SetAttribute("Spins", piece.Spins)
	part:SetAttribute("Shell", piece.Shell)
	part:SetAttribute("Swings", piece.Swings)
	if piece.Beam then
		headlight(part)
	end
end

-- Turns one upload into finished models, by name.
function Models.assemble(tree: Instance, pack: Pack): { [string]: Model }
	local found: { [string]: BasePart } = {}
	for _, item in tree:GetDescendants() do
		if item:IsA("MeshPart") then
			found[item.Name] = item
		end
	end
	local points, missing = {}, 0
	for _, piece in pack.Pieces do
		local part = found[piece.Id]
		if part then
			table.insert(points, { is = part.Position, was = vector(piece.Middle) + vector(piece.Shift) })
		elseif not piece.Block then
			missing += 1
		end
	end
	if #points < 2 or missing > 0 then
		error(string.format("%d pieces found, %d missing", #points, missing))
	end
	local turn, scale = Models.fit(points)
	if not turn then
		error("the pieces do not line up")
	end
	local made: { [string]: Model } = {}
	for _, piece in pack.Pieces do
		local model = made[piece.Group]
		if not model then
			model = Instance.new("Model")
			model.Name = piece.Group
			for joint, at in pack.Joints or {} do
				model:SetAttribute(joint, vector(at))
			end
			made[piece.Group] = model
		end
		local part: BasePart
		local middle = CFrame.new(vector(piece.Middle))
		if piece.Block then
			local plain = Instance.new("Part")
			local size = vector(piece.Size)
			if piece.Block == "Cylinder" then
				plain.Shape = Enum.PartType.Cylinder
				plain.Size = Vector3.new(size.Y, size.X, size.Z)
				plain.CFrame = middle * CFrame.Angles(0, 0, math.pi / 2)
			else
				plain.Size = size
				plain.CFrame = middle
			end
			part = plain
		else
			part = found[piece.Id]:Clone()
			part.Size /= scale
			part.CFrame = middle * turn:Inverse() * found[piece.Id].CFrame.Rotation
		end
		finish(part, piece)
		part.Parent = model
	end
	return made
end

local function stretch(part: BasePart, by: Vector3)
	-- The part may be turned, so the stretch is worked out along its own sides.
	local own = part.CFrame.Rotation:Inverse() * by
	part.Size *= Vector3.new(math.abs(own.X), math.abs(own.Y), math.abs(own.Z))
end

-- Puts detailed models where the part-built ones are. What people can bump into
-- stays, unseen, and so do the lights.
local function redress(map: Instance, models: Instance)
	local items = {}
	for _, item in map:GetDescendants() do
		if item:GetAttribute("Look") then
			table.insert(items, item)
		end
	end
	for index, item in items do
		if index % 60 == 0 then
			task.wait() -- a little at a time, so the server keeps up
		end
		local model = models:FindFirstChild(item:GetAttribute("Look") :: string)
		if model then
			local base = item:GetAttribute("Base") :: CFrame
			local by = (item:GetAttribute("Stretch") :: Vector3?) or Vector3.one
			local leaves = item:GetAttribute("Leaves") :: Color3?
			for _, old in item:GetDescendants() do
				if old:IsA("BasePart") then
					if old.CanCollide or old:FindFirstChildOfClass("PointLight") then
						old.Transparency = 1
						old.CastShadow = false
					else
						old:Destroy()
					end
				end
			end
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					local copy = part:Clone()
					if by ~= Vector3.one then
						stretch(copy, by)
					end
					copy.CFrame = base * CFrame.new(part.Position * by) * part.CFrame.Rotation
					if leaves then
						local shade = ({ Leaves = 0.95, Lit = 1.25, Heart = 0.72 })[part.Name]
						if shade then
							copy.Color = Color3.new(math.min(1, leaves.R * shade), math.min(1, leaves.G * shade), math.min(1, leaves.B * shade))
						end
					end
					copy.Parent = item
				end
			end
		end
	end
end

-- The police car keeps its light bar and lettering, over a real car.
local function cruiser(models: Instance)
	local plain = ReplicatedStorage:WaitForChild("Rides"):WaitForChild("Cruiser") :: Model
	local real = models:FindFirstChild("HatchPolice")
	if not real then
		return
	end
	local roof, wide = 0, 0
	for _, part in real:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Body" then
			local across, up = part.CFrame:VectorToObjectSpace(Vector3.xAxis), part.CFrame:VectorToObjectSpace(Vector3.yAxis)
			local half = part.Size / 2
			roof = part.Position.Y + math.abs(up.X) * half.X + math.abs(up.Y) * half.Y + math.abs(up.Z) * half.Z
			wide = math.abs(across.X) * half.X + math.abs(across.Y) * half.Y + math.abs(across.Z) * half.Z
		end
	end
	for _, part in plain:GetChildren() do
		if part:IsA("BasePart") then
			if part.Name == "Red" or part.Name == "Blue" then
				part.CFrame = CFrame.new(part.Position.X, roof + 0.22, 0.6)
			elseif string.sub(part.Name, 1, 3) == "Bar" then
				part.CFrame = CFrame.new(part.Position.X, roof + 0.22 + part.Position.Y - 4.3, 0.6)
			elseif part.Name == "Headlight" then
				part.Transparency = 1 -- the real car has its own lamps; this one only throws the light
			elseif part.Name == "Badge" then
				part.Transparency = 1
				part.CFrame = CFrame.new(math.sign(part.Position.X) * (wide * 0.86), 1.9, 0.4)
			else
				part:Destroy()
			end
		end
	end
	for _, part in real:GetChildren() do
		part:Clone().Parent = plain
	end
end

-- The ride becomes a real car with a cabin inside. Its dome light stays.
local function ride(models: Instance)
	local plain = ReplicatedStorage:WaitForChild("Rides"):WaitForChild("Ride") :: Model
	local shell, cabin = models:FindFirstChild("SuvRide"), models:FindFirstChild("Cabin")
	if not shell or not cabin then
		return
	end
	for _, part in plain:GetChildren() do
		if part.Name == "Dome" and part:IsA("BasePart") then
			part.Transparency = 1
			part.CFrame = CFrame.new(0, 5.5, 3)
		else
			part:Destroy()
		end
	end
	for _, model in { shell, cabin } do
		for _, part in model:GetChildren() do
			part:Clone().Parent = plain
		end
	end
	-- A soft light by the open side, so faces read against the dark windows.
	local fill = Instance.new("Part")
	fill.Name = "Fill"
	fill.Size, fill.Transparency = Vector3.new(0.2, 0.2, 0.2), 1
	fill.Anchored, fill.CanCollide, fill.CanQuery, fill.CanTouch, fill.CastShadow = true, false, false, false, false
	fill.CFrame = CFrame.new(3.4, 4.7, 3)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(255, 226, 200), 11, 0.9, false
	glow.Parent = fill
	fill.Parent = plain
	-- Where people sit and step in (see course/rides.luau).
	plain:SetAttribute("Floor", 1.3)
	plain:SetAttribute("Low", true)
	plain:SetAttribute("Driver", Vector3.new(-1.5, 1.3, -1.55))
	plain:SetAttribute("Rows", Vector2.new(0.66, 5.3))
	plain:SetAttribute("Side", 1.5)
	plain:SetAttribute("Curb", Vector3.new(5.6, 0, 2.7))
	plain:SetAttribute("Step", Vector3.new(2.6, 1.3, 2.2))
	plain:SetAttribute("Hinge", Vector3.new(3.05, 0, 0.12))
end

-- Loads everything. Yields until it is done; says so on ReplicatedStorage.
function Models.load(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Models"
	local left = #packs
	for _, pack in packs do
		task.spawn(function()
			for attempt = 1, 4 do
				local ok, problem = pcall(function()
					for name, model in Models.assemble(InsertService:LoadAsset(pack.Id), pack) do
						model.Name = name
						model.Parent = folder
					end
				end)
				if ok then
					break
				end
				warn("The", pack.Name, "models did not load:", problem)
				task.wait(attempt * 2)
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait(0.1)
	end
	folder.Parent = ReplicatedStorage
	if #packs > 0 then
		local ok, problem = pcall(function()
			cruiser(folder)
			ride(folder)
			redress(map, folder)
			redress(ReplicatedStorage:WaitForChild("Highway"), folder)
		end)
		if not ok then
			warn("Not everything was swapped for its model:", problem)
		end
	end
	ReplicatedStorage:SetAttribute("ModelsReady", true)
end

return Models
