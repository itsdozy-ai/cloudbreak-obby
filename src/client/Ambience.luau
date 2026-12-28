--!strict
-- Shifts the sky, light and checkpoint colours as the player climbs.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local Ambience = {}
local currentZone = 0

function Ambience.setZone(zone: number, instant: boolean)
	if zone == currentZone then
		return
	end
	currentZone = zone
	local look = Config.Zones[zone]
	local info = TweenInfo.new(if instant then 0 else 3, Enum.EasingStyle.Sine)
	TweenService:Create(Lighting, info, { ClockTime = look.ClockTime, OutdoorAmbient = look.Ambient, Ambient = look.Ambient }):Play()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		TweenService:Create(atmosphere, info, { Color = look.Haze, Decay = look.Haze, Density = look.Density }):Play()
	end
end

function Ambience.markCheckpoints(stage: number)
	for _, marker in CollectionService:GetTagged("Marker") do
		if marker:IsA("BasePart") then
			local reached = (marker:GetAttribute("Stage") :: number) <= stage
			marker.Material = if reached then Enum.Material.Neon else Enum.Material.SmoothPlastic
			marker.Color = if reached then marker:GetAttribute("Accent") :: Color3 else Color3.fromRGB(150, 154, 170)
		end
	end
end

-- A shooting star every few seconds, far out past the course.
local star: BasePart? = nil
local starFrom, starWay = Vector3.zero, Vector3.zero
local starAge, starWait = 0, 3

function Ambience.step(delta: number)
	if not star then
		local part = Instance.new("Part")
		part.Name = "ShootingStar"
		part.Size = Vector3.new(1.6, 1.6, 70)
		part.Material = Enum.Material.Neon
		part.Color = Color3.fromRGB(226, 236, 255)
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Transparency = 1
		part.Parent = workspace
		star = part
	end
	local part = star :: BasePart
	if starWait > 0 then
		starWait -= delta
		if starWait <= 0 then
			local eye = workspace.CurrentCamera.CFrame.Position
			local turn = math.random() * 2 * math.pi
			starFrom = eye + Vector3.new(math.cos(turn) * 620, 240 + math.random() * 200, math.sin(turn) * 620)
			starWay = Vector3.new(-math.sin(turn), -0.35, math.cos(turn)) * (if math.random() < 0.5 then 300 else -300)
			starWay = Vector3.new(starWay.X, -math.abs(starWay.Y), starWay.Z)
			starAge = 0
		end
		return
	end
	starAge += delta
	if starAge > 1.3 then
		part.Transparency = 1
		starWait = 3 + math.random() * 5
		return
	end
	local place = starFrom + starWay * starAge
	part.CFrame = CFrame.lookAt(place, place + starWay)
	part.Transparency = math.abs(starAge / 1.3 - 0.35) * 1.4
end

local emitters: { ParticleEmitter } = {}

function Ambience.celebrate()
	if GuiService.ReducedMotionEnabled then
		return
	end
	if #emitters == 0 then
		for _, source in CollectionService:GetTagged("Confetti") do
			for _, zone in Config.Zones do
				local emitter = Instance.new("ParticleEmitter")
				emitter.Enabled = false
				emitter.Color = ColorSequence.new(zone.Accent)
				emitter.Size = NumberSequence.new(0.7)
				emitter.Lifetime = NumberRange.new(3, 5)
				emitter.Speed = NumberRange.new(2, 6)
				emitter.SpreadAngle = Vector2.new(180, 180)
				emitter.Acceleration = Vector3.new(0, -9, 0)
				emitter.RotSpeed = NumberRange.new(-180, 180)
				emitter.Parent = source
				table.insert(emitters, emitter)
			end
		end
	end
	for _, emitter in emitters do
		emitter:Emit(60)
	end
end

return Ambience
