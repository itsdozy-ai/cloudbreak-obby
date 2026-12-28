--!strict
-- Animates everything on the course that moves. This runs on each player's own
-- device from the shared server clock, which keeps motion smooth on any
-- connection and identical for everyone.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Motion = require(ReplicatedStorage.Shared.Motion)

local Course = {}

type Mover = { part: BasePart, origin: CFrame, offset: Vector3, period: number, phase: number }
type Spinner = { part: BasePart, origin: CFrame, speed: number }
type Blinker = { part: BasePart, period: number, onTime: number, phase: number }
type Arrow = { part: BasePart, origin: CFrame, travel: Vector3, length: number, speed: number, phase: number }
type Crumbler = { part: BasePart, delay: number, back: number, touchedAt: number? }

local movers: { Mover } = {}
local spinners: { Spinner } = {}
local blinkers: { Blinker } = {}
local arrows: { Arrow } = {}
local crumblers: { [BasePart]: Crumbler } = {}

local OFF = 0.85 -- how see-through a platform is while it is not solid

local function each(tag: string, add: (part: any) -> ())
	for _, part in CollectionService:GetTagged(tag) do
		add(part)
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
		})
	end)
	each("Spinner", function(part)
		table.insert(spinners, { part = part, origin = part.CFrame, speed = part:GetAttribute("Speed") })
	end)
	each("Blink", function(part)
		table.insert(blinkers, {
			part = part,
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
		crumblers[part] = { part = part, delay = part:GetAttribute("Delay"), back = part:GetAttribute("Return"), touchedAt = nil }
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

local function restore(crumbler: Crumbler)
	crumbler.touchedAt = nil
	crumbler.part.CanCollide = true
	crumbler.part.Transparency = 0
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
		m.part.CFrame = m.origin + m.offset * progress
		m.part.AssemblyLinearVelocity = m.offset * rate
	end
	for _, s in spinners do
		s.part.CFrame = s.origin * CFrame.Angles(0, Motion.spin(now, s.speed), 0)
	end
	for _, a in arrows do
		a.part.CFrame = a.origin + a.travel * (Motion.loop(now, a.length, a.speed, a.phase) - 0.5)
	end
	for _, b in blinkers do
		local on, left = Motion.blink(now, b.period, b.onTime, b.phase)
		b.part.CanCollide = on
		-- Fades over its last moments as a warning.
		b.part.Transparency = if on then math.clamp(1 - left / 0.8, 0, 1) * 0.6 else OFF
	end
	local clock = os.clock()
	for _, c in crumblers do
		local touchedAt = c.touchedAt
		if touchedAt then
			local age = clock - touchedAt
			if age < c.delay then
				c.part.Transparency = age / c.delay * 0.6
			elseif age < c.delay + c.back then
				c.part.CanCollide = false
				c.part.Transparency = 1
			else
				restore(c)
			end
		end
	end
end

return Course
