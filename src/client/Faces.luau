--!strict
-- Little moving portraits of everybody who talks, for the captions and for
-- picking a character.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local Faces = {}

type Pose = { parts: { BasePart }, eye: CFrame }
type Mouth = { part: BasePart, size: Vector3 }

local poses: { [string]: Pose } = {}
local frames: { [string]: any } = {}
local mouths: { [string]: Mouth } = {}
local current: string? = nil
local talkUntil = 0

-- Copies the parts now, because some of these people are about to move.
local function pose(name: string, model: Instance, eye: CFrame, wanted: (part: BasePart) -> boolean)
	local parts = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and wanted(part) then
			table.insert(parts, part:Clone())
		end
	end
	poses[name] = { parts = parts, eye = eye }
end

local function looking(base: CFrame, size: number, height: number): CFrame
	local from = base * CFrame.new(0.9 * size, (height + 0.25) * size, -4.6 * size)
	local at = base * CFrame.new(0, (height - 0.1) * size, 0)
	return CFrame.lookAt(Vector3.new(from.X, from.Y, from.Z), Vector3.new(at.X, at.Y, at.Z))
end

function Faces.start()
	local crew = ReplicatedStorage:WaitForChild("Crew")
	for _, hero in Config.Heroes do
		pose(hero.Name, crew:WaitForChild(hero.Name), looking(CFrame.new(), 1, 4.85), function()
			return true
		end)
	end
	for _, neighbour in CollectionService:GetTagged("Neighbour") do
		local stand = CFrame.new(neighbour:GetAttribute("At") :: Vector3) * CFrame.Angles(0, neighbour:GetAttribute("Turn") :: number, 0)
		pose(neighbour.Name, neighbour, looking(stand, neighbour:GetAttribute("Scale") :: number, 4.85), function()
			return true
		end)
	end
	pose(Config.Villain.Name, CollectionService:GetTagged("Villain")[1], looking(CFrame.new(0, -2.35, 1.2), 1.72, 4.6), function(part)
		return part:GetAttribute("Pilot") == true and part:GetAttribute("Joint") ~= "Chute"
	end)
end

-- A portrait of its own, to put wherever it is wanted.
function Faces.portrait(name: string, size: number, parent: Instance): any
	local look = poses[name]
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = look.eye
	local frame = Ui.create("ViewportFrame", {
		Name = name,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Ui.Raised,
		Ambient = Color3.fromRGB(190, 190, 200),
		LightColor = Color3.fromRGB(255, 246, 230),
		LightDirection = Vector3.new(-0.4, -1, 0.7),
		CurrentCamera = camera,
		Parent = parent,
	}, { Ui.corner(14), Ui.create("UIStroke", { Color = Color3.fromRGB(8, 8, 14), Thickness = 4 }) })
	camera.Parent = frame
	for _, part in look.parts do
		part:Clone().Parent = frame
	end
	return frame
end

-- The caption's portrait. Each is built the first time it is needed.
function Faces.show(name: string, seconds: number, parent: Instance)
	local old = current and frames[current]
	if old then
		old.Visible = false
	end
	current = nil
	if not poses[name] then
		return
	end
	local frame = frames[name]
	if not frame then
		frame = Faces.portrait(name, 108, parent)
		frames[name] = frame
		local mouth = frame:FindFirstChild("Mouth")
		if mouth and mouth:IsA("BasePart") then
			mouths[name] = { part = mouth, size = mouth.Size }
		end
	end
	frame.Visible = true
	current = name
	talkUntil = os.clock() + seconds
end

-- Mouths move while people are talking.
function Faces.step()
	local mouth = current and mouths[current]
	if mouth then
		local open = os.clock() < talkUntil and math.floor(os.clock() * 9) % 2 == 0
		local size = if open then mouth.size + Vector3.new(-0.08, 0.16, 0) else mouth.size
		if mouth.part.Size ~= size then
			mouth.part.Size = size
		end
	end
end

return Faces
