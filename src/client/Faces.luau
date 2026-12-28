--!strict
-- Little moving portraits of everybody who talks, for the captions and for
-- picking who to play as.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local Faces = {}

type Mouth = { part: BasePart, size: Vector3 }

local crew = ReplicatedStorage:WaitForChild("Crew")
local frames: { [string]: any } = {}
local mouths: { [string]: Mouth } = {}
local current: string? = nil
local talkUntil = 0

-- `whole` shows them head to toe.
function Faces.portrait(name: string, size: UDim2, parent: Instance, whole: boolean?): any
	local camera = Instance.new("Camera")
	camera.FieldOfView = if whole then 30 else 34
	camera.CFrame = if whole
		then CFrame.lookAt(Vector3.new(2.6, 4.6, -12.6), Vector3.new(0, 3.05, 0))
		else CFrame.lookAt(Vector3.new(0.9, 5.15, -5), Vector3.new(0, 4.78, 0))
	local frame = Ui.create("ViewportFrame", {
		Name = name,
		Size = size,
		BackgroundColor3 = Ui.Raised,
		Ambient = Color3.fromRGB(196, 196, 204),
		LightColor = Color3.fromRGB(255, 246, 230),
		LightDirection = Vector3.new(-0.5, -0.8, 0.9),
		CurrentCamera = camera,
		Parent = parent,
	}, { Ui.corner(14) })
	camera.Parent = frame
	for _, part in (crew:FindFirstChild(Config.Figures[name] or name) :: Instance):GetChildren() do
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
	if not crew:FindFirstChild(Config.Figures[name] or name) then
		return
	end
	local frame = frames[name]
	if not frame then
		frame = Faces.portrait(name, UDim2.fromScale(1, 1), parent)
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
		local size = if open then mouth.size + Vector3.new(0, 0.12, 0.04) else mouth.size
		if mouth.part.Size ~= size then
			mouth.part.Size = size
		end
	end
end

return Faces
