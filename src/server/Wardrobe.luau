--!strict
-- Turns players into Kyree, Damari, Mike or Raman. They get a plain Roblox body in the
-- right colors, so everybody runs and jumps the same whoever they pick, and the
-- character is drawn over it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local crew = ReplicatedStorage:WaitForChild("Crew")

local Wardrobe = {}
Wardrobe.Own = "Own" -- the player's own avatar

-- Which color each limb takes. Older Roblox bodies have whole arms and legs.
local PAINT = {
	UpperTorso = "Shirt", LowerTorso = "Shirt", Torso = "Shirt",
	LeftUpperArm = "Sleeve", RightUpperArm = "Sleeve", ["Left Arm"] = "Forearm", ["Right Arm"] = "Forearm",
	LeftLowerArm = "Forearm", RightLowerArm = "Forearm", LeftHand = "Skin", RightHand = "Skin",
	LeftUpperLeg = "Pants", RightUpperLeg = "Pants", LeftLowerLeg = "Pants", RightLowerLeg = "Pants", ["Left Leg"] = "Pants", ["Right Leg"] = "Pants",
	LeftFoot = "Shoe", RightFoot = "Shoe",
}

function Wardrobe.has(name: string): boolean
	return name == Wardrobe.Own or crew:FindFirstChild(name) ~= nil
end

local function plainBody(look: Instance): HumanoidDescription
	local body = Instance.new("HumanoidDescription")
	body.BodyTypeScale = 0
	body.ProportionScale = 0
	body.HeadColor = look:GetAttribute("Skin") :: Color3
	body.TorsoColor = look:GetAttribute("Shirt") :: Color3
	body.LeftArmColor = look:GetAttribute("Forearm") :: Color3
	body.RightArmColor = look:GetAttribute("Forearm") :: Color3
	body.LeftLegColor = look:GetAttribute("Pants") :: Color3
	body.RightLegColor = look:GetAttribute("Pants") :: Color3
	return body
end

-- Every player's game draws the character over this body (see Body.luau).
local function paint(character: Model, look: Instance)
	local colors = character:FindFirstChildOfClass("BodyColors")
	if colors then
		colors:Destroy() -- or it paints over the sleeves
	end
	for limb, color in PAINT do
		local part = character:FindFirstChild(limb)
		if part and part:IsA("BasePart") then
			part.Color = look:GetAttribute(color) :: Color3
		end
	end
end

-- Spawns the player's character. Yields until it is there.
function Wardrobe.load(player: Player, name: string?)
	local look = if name and name ~= Wardrobe.Own then crew:FindFirstChild(name) else nil
	if look then
		local ok, problem = pcall(function()
			player:LoadCharacterWithHumanoidDescriptionAsync(plainBody(look))
			paint(player.Character :: Model, look)
		end)
		if ok then
			return
		end
		warn("Could not dress", player.Name, problem)
		if player.Character then
			return
		end
	end
	player:LoadCharacterAsync()
end

return Wardrobe
