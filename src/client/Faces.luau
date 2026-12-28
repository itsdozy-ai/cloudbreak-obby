--!strict
-- Little moving portraits of everybody who talks, for the captions and for
-- picking who to play as.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Figure = require(script.Parent.Figure)
local Ui = require(script.Parent.Ui)

local Faces = {}

-- The faces somebody can pull, and the one showing.
type Talker = { faces: { [string]: { BasePart } }, now: string }

local WORDS = { "Ah", "Ee", "Oh", "Rest", "Ah", "Oh", "Ee", "Ah", "Rest", "Ee" }

local frames: { [string]: any } = {}
local talkers: { [string]: Talker } = {}
local current: string? = nil
local talkUntil = 0

-- `whole` shows them head to toe.
function Faces.portrait(name: string, size: UDim2, parent: Instance, whole: boolean?): (any, Talker)
	local look = Figure.look(Config.Figures[name] or name)
	assert(look, "Nobody called " .. name)
	local camera = Instance.new("Camera")
	camera.FieldOfView = if whole then 30 else 26
	local neck = look:GetAttribute("Head") :: Vector3
	camera.CFrame = if whole
		then CFrame.lookAt(Vector3.new(2.6, neck.Y * 0.8, -12.8), Vector3.new(0, neck.Y * 0.6, 0))
		else CFrame.lookAt(Vector3.new(0.7, neck.Y + 0.62, -3.5), Vector3.new(0, neck.Y + 0.36, 0))
	local frame = Ui.create("ViewportFrame", {
		Name = name,
		Size = size,
		BackgroundColor3 = Ui.Raised,
		Ambient = Color3.fromRGB(150, 150, 156),
		LightColor = Color3.fromRGB(255, 244, 226),
		LightDirection = Vector3.new(-0.6, -0.7, 0.9),
		CurrentCamera = camera,
		Parent = parent,
	}, { Ui.corner(6) })
	camera.Parent = frame
	local talker: Talker = { faces = {}, now = "Rest" }
	for _, part in look:GetChildren() do
		if part:IsA("BasePart") and not part:GetAttribute("Fist") and not part:GetAttribute("Sit") then
			local copy = part:Clone()
			local face = part:GetAttribute("Face") :: string?
			if face then
				copy.Transparency = if face == "Rest" then 0 else 1
				talker.faces[face] = talker.faces[face] or {}
				table.insert(talker.faces[face], copy)
			end
			copy.Parent = frame
		end
	end
	return frame, talker
end

-- The caption's portrait. Each is built the first time it is needed.
function Faces.show(name: string, seconds: number, parent: Instance)
	local old = current and frames[current]
	if old then
		old.Visible = false
	end
	current = nil
	if not Figure.look(Config.Figures[name] or name) then
		return
	end
	local frame = frames[name]
	if not frame then
		frame, talkers[name] = Faces.portrait(name, UDim2.fromScale(1, 1), parent)
		frames[name] = frame
	end
	frame.Visible = true
	current = name
	talkUntil = os.clock() + seconds
end

-- Mouths move while people are talking.
function Faces.step()
	local talker = current and talkers[current]
	if not talker then
		return
	end
	local now = os.clock()
	if talker.faces.Rest then
		local face = if now < talkUntil then WORDS[math.floor(now * 8.5) % #WORDS + 1] elseif now % 3.4 < 0.13 then "Blink" else "Rest"
		if face ~= talker.now and talker.faces[face] then
			for _, part in talker.faces[talker.now] do
				part.Transparency = 1
			end
			for _, part in talker.faces[face] do
				part.Transparency = 0
			end
			talker.now = face
		end
	end
end

return Faces
