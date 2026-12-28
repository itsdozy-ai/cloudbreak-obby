--!strict
-- The Draco in the player's hands: pointing the arms where the shots go,
-- recoil, muzzle flash and spent cases. Armory.luau on the server hands it out.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Flair = require(script.Parent.Flair)

local Gun = {}

local AIM_SECONDS = 0.7 -- arms stay up this long after a shot

local clock = 0
local direction = Vector3.new(0, 0, -1)
local aimUntil = -1
local kick = { Right = 0, Left = 0 }
local flashUntil = { Right = 0, Left = 0 }
local flashes: { [string]: BasePart } = {}

local function held(side: string): Instance?
	local character = Players.LocalPlayer.Character
	return character and character:FindFirstChild(if side == "Right" then "Draco" else "DracoLeft")
end

-- The end of the barrel, if that gun is in hand.
function Gun.muzzle(side: string, root: BasePart): Vector3
	local gun = held(side)
	local tip = gun and gun:FindFirstChild("Muzzle")
	if tip and tip:IsA("BasePart") and (tip.CFrame.Position - root.CFrame.Position).Magnitude < 9 then
		return tip.CFrame.Position
	end
	local place = root.CFrame * CFrame.new(if side == "Right" then 1.4 else -1.4, 0.6, -2)
	return Vector3.new(place.X, place.Y, place.Z)
end

function Gun.start()
	for _, side in { "Right", "Left" } do
		local flash = Instance.new("Part")
		flash.Name = "MuzzleFlash"
		flash.Shape = Enum.PartType.Ball
		flash.Material = Enum.Material.Neon
		flash.Color = Color3.fromRGB(255, 224, 130)
		flash.Anchored = true
		flash.CanCollide = false
		flash.CanTouch = false
		flash.CanQuery = false
		flash.CastShadow = false
		flash.Transparency = 1
		flash.Parent = workspace
		local light = Instance.new("PointLight")
		light.Color = flash.Color
		light.Range = 14
		light.Brightness = 3
		light.Enabled = false
		light.Parent = flash
		flashes[side] = flash
	end
end

function Gun.fired(side: string, from: Vector3, toward: Vector3, root: BasePart)
	direction = toward
	aimUntil = clock + AIM_SECONDS
	kick[side] = 1
	Flair.shell(from - toward * 1.6, (if side == "Right" then 1 else -1) * root.CFrame.RightVector)
	if GuiService.ReducedMotionEnabled then
		return
	end
	flashUntil[side] = clock + 0.04
	local flash = flashes[side]
	local size = 0.9 + math.random() * 0.7
	flash.Size = Vector3.new(size, size, size)
	flash.CFrame = CFrame.new(from + toward * 0.4)
	flash.Transparency = 0.1
	local light = flash:FindFirstChildOfClass("PointLight")
	if light then
		light.Enabled = true
	end
end

function Gun.step(delta: number)
	clock += delta
	for side, flash in flashes do
		kick[side] = math.max(0, kick[side] - delta * 11)
		if flash.Transparency < 1 and clock > flashUntil[side] then
			flash.Transparency = 1
			local light = flash:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = false
			end
		end
	end
end

local function joint(limb: Instance?, name: string): any
	local found = limb and limb:FindFirstChild(name)
	if found and (found:IsA("Motor6D") or found:IsA("AnimationConstraint")) then
		return found
	end
	return nil
end

-- Runs after Roblox has posed the character, and lifts the arms to aim.
function Gun.pose()
	local character = Players.LocalPlayer.Character
	local torso = character and character:FindFirstChild("UpperTorso")
	if clock > aimUntil or not character or not torso or not torso:IsA("BasePart") then
		return
	end
	local way = torso.CFrame:VectorToObjectSpace(direction)
	way = Vector3.new(way.X, way.Y, math.min(way.Z, 0.2)) -- an arm does not bend through the back
	if way.Magnitude < 0.1 then
		return
	end
	for _, side in { "Right", "Left" } do
		if not held(side) then
			continue
		end
		local shoulder = joint(character:FindFirstChild(side .. "UpperArm"), side .. "Shoulder")
		if shoulder then
			-- The hand hangs along -Y, so point -Y at the target with the thumb up.
			local aim = (way.Unit + Vector3.new(0, kick[side] * 0.12, 0)).Unit
			local thumb = Vector3.new(0, 1, 0) - aim * aim.Y
			if thumb.Magnitude < 0.05 then
				thumb = Vector3.new(0, 0, 1)
			end
			local back = -thumb.Unit
			shoulder.Transform = CFrame.fromMatrix(Vector3.zero, (-aim):Cross(back), -aim, back)
			for limb, name in { LowerArm = "Elbow", Hand = "Wrist" } do
				local other = joint(character:FindFirstChild(side .. limb), side .. name)
				if other then
					other.Transform = CFrame.new()
				end
			end
		end
	end
end

return Gun
