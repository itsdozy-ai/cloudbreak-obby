--!strict
-- Turns players into Kyree, Damari, Mike or Raman. They get a plain Roblox body in the
-- right colors with the character's hair, face and clothes on top, so everybody
-- runs and jumps the same whoever they pick.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local crew = ReplicatedStorage:WaitForChild("Crew")

local Wardrobe = {}
Wardrobe.Own = "Own" -- the player's own avatar

local NECK, SHOULDERS = 4.05, 4 -- where the head and the body start and end in the looks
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

local function dress(character: Model, look: Instance)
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
	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if head and head:IsA("BasePart") then
		head.Transparency = 1
		for _, item in head:GetChildren() do
			if item:IsA("Decal") then
				item:Destroy()
			end
		end
	end
	local worn = Instance.new("Model")
	worn.Name = "CrewLook"
	for _, piece in look:GetChildren() do
		local joint = piece:GetAttribute("Joint")
		if piece:IsA("BasePart") and not piece:GetAttribute("Base") and (joint == "Head" or joint == "Body") then
			local onHead = joint == "Head"
			local limb = if onHead then head else torso
			if limb and limb:IsA("BasePart") then
				local copy = piece:Clone()
				copy.Anchored = false
				copy.CanCollide = false
				copy.CanQuery = false
				copy.Massless = true
				local weld = Instance.new("Weld")
				weld.Part0 = limb
				weld.Part1 = copy
				weld.C0 = if onHead
					then CFrame.new(0, -limb.Size.Y / 2 - NECK, 0) * piece.CFrame
					else CFrame.new(0, limb.Size.Y / 2 - SHOULDERS, 0) * piece.CFrame
				weld.Parent = copy
				copy.Parent = worn
			end
		end
	end
	worn.Parent = character
end

-- Spawns the player's character. Yields until it is there.
function Wardrobe.load(player: Player, name: string?)
	local look = if name and name ~= Wardrobe.Own then crew:FindFirstChild(name) else nil
	if look then
		local ok, problem = pcall(function()
			player:LoadCharacterWithHumanoidDescriptionAsync(plainBody(look))
			dress(player.Character :: Model, look)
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
