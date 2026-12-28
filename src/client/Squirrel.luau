--!strict
-- The squirrel's plane: where it is and how it flies. Fight.luau decides where
-- it should go and when it shoots.

local CollectionService = game:GetService("CollectionService")

local Squirrel = {}

type Piece = { part: BasePart, rest: CFrame, joint: string?, index: number, color: Color3 }

local model: Instance
local pieces: { Piece } = {}
local parts: { BasePart } = {}
local muzzles: { Piece } = {}
local frame = CFrame.new()
local bank, aimBlend, flashUntil = 0, 0, 0
local flashing = false
local lastFlash = -10
local smoke: ParticleEmitter
local fire: ParticleEmitter
local glow: PointLight

Squirrel.position = Vector3.zero
Squirrel.velocity = Vector3.zero
Squirrel.shown = true

function Squirrel.start()
	model = CollectionService:GetTagged("SquirrelPlane")[1]
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local piece: Piece = {
				part = part,
				rest = part.CFrame,
				joint = part:GetAttribute("Joint") :: string?,
				index = (part:GetAttribute("Index") :: number?) or 0,
				color = part.Color,
			}
			table.insert(pieces, piece)
			table.insert(parts, part)
			if piece.joint == "Muzzle" then
				table.insert(muzzles, piece)
			end
			if part.Name == "Cowl" then
				smoke = Instance.new("ParticleEmitter")
				smoke.Enabled = false
				smoke.Color = ColorSequence.new(Color3.fromRGB(70, 66, 74))
				smoke.Size = NumberSequence.new(2.6)
				smoke.Transparency = NumberSequence.new(0.35)
				smoke.Lifetime = NumberRange.new(0.8, 1.4)
				smoke.Speed = NumberRange.new(1, 3)
				smoke.Rate = 30
				smoke.Parent = part
			elseif part.Name == "Fuselage" then
				-- The aura he gets when he powers up.
				fire = Instance.new("ParticleEmitter")
				fire.Name = "Aura"
				fire.Enabled = false
				fire.Texture = "rbxasset://textures/particles/fire_main.dds"
				fire.Color = ColorSequence.new(Color3.fromRGB(255, 120, 60), Color3.fromRGB(214, 60, 255))
				fire.Size = NumberSequence.new(7, 1.5)
				fire.Transparency = NumberSequence.new(0.45, 1)
				fire.LightEmission = 0.9
				fire.Lifetime = NumberRange.new(0.35, 0.6)
				fire.Speed = NumberRange.new(4, 9)
				fire.Rate = 45
				fire.Parent = part
				glow = Instance.new("PointLight")
				glow.Color = Color3.fromRGB(255, 90, 80)
				glow.Range = 26
				glow.Brightness = 4
				glow.Enabled = false
				glow.Parent = part
			elseif part.Name == "WingTop" then
				-- Streaks off the wing tips.
				for _, side in { -1, 1 } do
					local near, far = Instance.new("Attachment"), Instance.new("Attachment")
					near.CFrame = CFrame.new(side * 6.9, 0, 0.6)
					far.CFrame = CFrame.new(side * 6.5, 0, 0.6)
					near.Parent, far.Parent = part, part
					local trail = Instance.new("Trail")
					trail.Attachment0, trail.Attachment1 = near, far
					trail.Color = ColorSequence.new(Color3.fromRGB(255, 120, 110), Color3.fromRGB(190, 90, 255))
					trail.Transparency = NumberSequence.new(0.2, 1)
					trail.LightEmission = 1
					trail.Lifetime = 0.5
					trail.Parent = part
				end
			end
		end
	end
	Squirrel.show(false)
end

function Squirrel.show(shown: boolean)
	if Squirrel.shown ~= shown then
		Squirrel.shown = shown
		model.Parent = if shown then workspace else nil
		smoke.Enabled = false
	end
end

-- Jump to a place without flying there.
function Squirrel.place(position: Vector3)
	Squirrel.position = position
	Squirrel.velocity = Vector3.zero
end

function Squirrel.smoking(on: boolean)
	smoke.Enabled = on
end

function Squirrel.aura(on: boolean)
	fire.Enabled = on
	glow.Enabled = on
end

-- A blink when he is hit. However fast the shots land, he blinks at most twice
-- a second, because quick flashing can set off seizures.
function Squirrel.flash(now: number)
	if now - lastFlash > 0.5 then
		lastFlash = now
		flashUntil = now + 0.1
	end
end

function Squirrel.muzzle(side: number): Vector3
	local place = frame * muzzles[side].rest
	return Vector3.new(place.X, place.Y, place.Z)
end

-- Steer towards a point. `charge` (0 to 1) swells the guns before a shot, and
-- turns the nose to face the player.
function Squirrel.fly(target: Vector3, watching: Vector3, charge: number, clock: number, real: number, delta: number, haste: number, tumble: number)
	local want = (target - Squirrel.position) * haste
	if want.Magnitude > 90 then
		want = want.Unit * 90
	end
	local old = Squirrel.velocity
	Squirrel.velocity = old:Lerp(want, math.min(1, delta * 4))
	Squirrel.position += Squirrel.velocity * delta

	-- Look along the flight path when moving, and at the player when aiming.
	aimBlend += ((if charge > 0 then 1 else 0.25) - aimBlend) * math.min(1, delta * 5)
	local toPlayer = watching - Squirrel.position
	toPlayer = if toPlayer.Magnitude > 1 then toPlayer.Unit else Vector3.new(0, 0, -1)
	local ahead = if Squirrel.velocity.Magnitude > 4 then Squirrel.velocity.Unit else toPlayer
	local look = ahead * (1 - aimBlend) + toPlayer * aimBlend
	if look.Magnitude < 0.1 or math.abs(look.Unit.Y) > 0.95 then
		look = Vector3.new(toPlayer.X, 0, toPlayer.Z + 0.01)
	end
	local level = CFrame.lookAt(Squirrel.position, Squirrel.position + look)
	local turning = level:VectorToObjectSpace(Squirrel.velocity - old).X / math.max(delta, 1 / 240)
	bank += (math.clamp(turning / 90, -0.7, 0.7) - bank) * math.min(1, delta * 4)
	frame = level * CFrame.Angles(tumble * 0.4, 0, -bank + tumble * 5)

	local lit = real < flashUntil
	if lit ~= flashing then
		flashing = lit
		for _, piece in pieces do
			piece.part.Color = if lit then piece.color:Lerp(Color3.new(1, 1, 1), 0.7) else piece.color
		end
	end

	local places = table.create(#pieces)
	for i, piece in pieces do
		local rest = piece.rest
		if piece.joint == "Propeller" then
			rest *= CFrame.Angles(0, 0, clock * 34)
		elseif piece.joint == "Scarf" then
			local wave = math.sin(clock * 11 - piece.index * 1.1) * 0.28 * piece.index
			rest *= CFrame.new(wave * 0.7, wave * 0.5, 0)
		elseif piece.joint == "Muzzle" then
			local size = 0.7 + charge * 1.1
			piece.part.Size = Vector3.new(size, size, size)
		end
		places[i] = frame * rest
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return Squirrel
