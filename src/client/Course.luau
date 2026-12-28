--!strict
-- Animates everything on the course that moves. This runs on each player's own
-- device from the shared server clock, which keeps motion smooth on any
-- connection and identical for everyone.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Motion = require(ReplicatedStorage.Shared.Motion)

local Course = {}

type Mover = { part: BasePart, origin: CFrame, offset: Vector3, period: number, phase: number, roll: number }
type Spinner = { part: BasePart, origin: CFrame, speed: number }
type Turntable = { part: BasePart, at: CFrame, turned: CFrame, speed: number }
type Swinger = { part: BasePart, pivot: CFrame, length: number, degrees: number, period: number, phase: number }
type Roller = { part: BasePart, origin: CFrame, travel: Vector3, axis: Vector3, length: number, radius: number, speed: number, phase: number }
type Jet = { part: BasePart, period: number, onTime: number, phase: number, spray: ParticleEmitter, on: boolean }
type Blinker = { part: BasePart, skin: { BasePart }, period: number, onTime: number, phase: number }
type Arrow = { part: BasePart, origin: CFrame, travel: Vector3, length: number, speed: number, phase: number }
type Crumbler = { part: BasePart, skin: { BasePart }, delay: number, back: number, touchedAt: number? }

local movers: { Mover } = {}
local spinners: { Spinner } = {}
local turntables: { Turntable } = {}
local swingers: { Swinger } = {}
local rollers: { Roller } = {}
local jets: { Jet } = {}
local resting: { [BasePart]: boolean } = {} -- jets that are off right now
local blinkers: { Blinker } = {}
local arrows: { Arrow } = {}
local crumblers: { [BasePart]: Crumbler } = {}

local OFF = 0.85 -- how see-through a platform is while it is not solid

local function each(tag: string, add: (part: any) -> ())
	for _, part in CollectionService:GetTagged(tag) do
		add(part)
	end
end

-- Obstacles are dressed up with parts welded inside them.
local function skinOf(part: BasePart): { BasePart }
	local skin = {}
	for _, piece in part:GetChildren() do
		if piece:IsA("BasePart") then
			table.insert(skin, piece)
		end
	end
	return skin
end

local function fade(part: BasePart, skin: { BasePart }, transparency: number)
	if part.Transparency ~= transparency then
		part.Transparency = transparency
		for _, piece in skin do
			piece.Transparency = transparency
		end
	end
end

function Course.start()
	each("Mover", function(part)
		table.insert(movers, {
			part = part,
			origin = part.CFrame,
			offset = part:GetAttribute("Offset"),
			period = part:GetAttribute("Period"),
			phase = part:GetAttribute("Phase"),
			roll = part:GetAttribute("Roll") or 0,
		})
	end)
	each("Turntable", function(part)
		local at = CFrame.new(part.CFrame.Position)
		local speed = part:GetAttribute("Speed")
		table.insert(turntables, { part = part, at = at, turned = at:Inverse() * part.CFrame, speed = speed })
		-- An anchored part with a spin carries whatever stands on it.
		part.AssemblyAngularVelocity = Vector3.new(0, math.rad(speed), 0)
	end)
	each("Swinger", function(part)
		local length = part:GetAttribute("Length")
		table.insert(swingers, {
			part = part,
			pivot = part.CFrame * CFrame.new(0, length, 0),
			length = length,
			degrees = part:GetAttribute("Degrees"),
			period = part:GetAttribute("Period"),
			phase = part:GetAttribute("Phase"),
		})
	end)
	each("Roller", function(part)
		local travel: Vector3 = part:GetAttribute("Travel")
		table.insert(rollers, {
			part = part,
			origin = part.CFrame,
			travel = travel,
			axis = part.CFrame:VectorToObjectSpace(Vector3.yAxis:Cross(travel.Unit)),
			length = travel.Magnitude,
			radius = part:GetAttribute("Radius"),
			speed = part:GetAttribute("Speed"),
			phase = part:GetAttribute("Phase"),
		})
	end)
	each("Jet", function(part)
		local color = part.Color
		local spray = Instance.new("ParticleEmitter")
		spray.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5), color)
		spray.Size = NumberSequence.new(1.6, 0.4)
		spray.Transparency = NumberSequence.new(0.2, 1)
		spray.LightEmission = 0.5
		spray.Lifetime = NumberRange.new(0.3, 0.5)
		spray.Speed = NumberRange.new(14, 22)
		spray.SpreadAngle = Vector2.new(14, 14)
		spray.EmissionDirection = Enum.NormalId.Top
		spray.Rate = 40
		spray.Enabled = false
		spray.Parent = part
		part.Transparency = 1
		resting[part] = true
		table.insert(jets, {
			part = part,
			period = part:GetAttribute("Period"),
			onTime = part:GetAttribute("OnTime"),
			phase = part:GetAttribute("Phase"),
			spray = spray,
			on = false,
		})
	end)
	each("Spinner", function(part)
		table.insert(spinners, { part = part, origin = part.CFrame, speed = part:GetAttribute("Speed") })
	end)
	each("Blink", function(part)
		table.insert(blinkers, {
			part = part,
			skin = skinOf(part),
			period = part:GetAttribute("Period"),
			onTime = part:GetAttribute("OnTime"),
			phase = part:GetAttribute("Phase"),
		})
	end)
	each("Arrow", function(part)
		local travel: Vector3 = part:GetAttribute("Travel")
		table.insert(arrows, {
			part = part,
			origin = part.CFrame,
			travel = travel,
			length = travel.Magnitude,
			speed = part:GetAttribute("Speed"),
			phase = part:GetAttribute("Phase"),
		})
	end)
	each("Crumble", function(part)
		crumblers[part] = { part = part, skin = skinOf(part), delay = part:GetAttribute("Delay"), back = part:GetAttribute("Return"), touchedAt = nil }
	end)
	each("Conveyor", function(part)
		-- An anchored part with a velocity carries whatever stands on it.
		part.AssemblyLinearVelocity = part:GetAttribute("Velocity")
	end)
end

-- A boss level's bridge turns solid when its boss is beaten.
function Course.setBridges(stage: number, beaten: number)
	for _, bridge in CollectionService:GetTagged("Bridge") do
		local of = bridge:GetAttribute("Stage") :: number
		local open = of < stage or of == beaten
		bridge.CanCollide = open
		bridge.Transparency = if open then 0 else 0.85
	end
end

function Course.touchCrumble(part: BasePart)
	local crumbler = crumblers[part]
	if crumbler and not crumbler.touchedAt then
		crumbler.touchedAt = os.clock()
	end
end

-- Would touching this hurt right now? Jets only do while they are on.
function Course.hurts(part: BasePart): boolean
	return part:HasTag("Hazard") and not resting[part]
end

local function restore(crumbler: Crumbler)
	crumbler.touchedAt = nil
	crumbler.part.CanCollide = true
	fade(crumbler.part, crumbler.skin, 0)
end

-- After a fall the path ahead is whole again, so nobody waits for it.
function Course.restoreCrumbles()
	for _, crumbler in crumblers do
		restore(crumbler)
	end
end

function Course.step(now: number)
	for _, m in movers do
		local progress, rate = Motion.slide(now, m.period, m.phase)
		local place = m.origin + m.offset * progress
		m.part.CFrame = if m.roll == 0 then place else place * CFrame.Angles(0, 0, Motion.spin(now, m.roll))
		m.part.AssemblyLinearVelocity = m.offset * rate
	end
	for _, s in spinners do
		s.part.CFrame = s.origin * CFrame.Angles(0, Motion.spin(now, s.speed), 0)
	end
	for _, d in turntables do
		d.part.CFrame = d.at * CFrame.Angles(0, Motion.spin(now, d.speed), 0) * d.turned
	end
	for _, w in swingers do
		w.part.CFrame = w.pivot * CFrame.Angles(0, 0, Motion.swing(now, w.period, w.degrees, w.phase)) * CFrame.new(0, -w.length, 0)
	end
	for _, r in rollers do
		local along, height = Motion.roll(now, r.length, r.speed, r.phase)
		r.part.CFrame = (r.origin + r.travel * along + Vector3.new(0, height, 0)) * CFrame.fromAxisAngle(r.axis, along * r.length / r.radius)
	end
	for _, j in jets do
		local on, left = Motion.blink(now, j.period, j.onTime, j.phase)
		if on ~= j.on then
			j.on = on
			resting[j.part] = not on
			j.part.Transparency = if on then 0.35 else 1
			j.spray.Rate = if on then 40 else 12
		end
		-- It splutters for a moment before it goes off, as a warning.
		j.spray.Enabled = on or left < 0.8
	end
	for _, a in arrows do
		a.part.CFrame = a.origin + a.travel * (Motion.loop(now, a.length, a.speed, a.phase) - 0.5)
	end
	for _, b in blinkers do
		local on, left = Motion.blink(now, b.period, b.onTime, b.phase)
		b.part.CanCollide = on
		-- Fades over its last moments as a warning.
		fade(b.part, b.skin, if on then math.clamp(1 - left / 0.8, 0, 1) * 0.6 else OFF)
	end
	local clock = os.clock()
	for _, c in crumblers do
		local touchedAt = c.touchedAt
		if touchedAt then
			local age = clock - touchedAt
			if age < c.delay then
				fade(c.part, c.skin, age / c.delay * 0.6)
			elseif age < c.delay + c.back then
				c.part.CanCollide = false
				fade(c.part, c.skin, 1)
			else
				restore(c)
			end
		end
	end
end

return Course
