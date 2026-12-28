--!strict
-- Puts the Draco in a player's hand, and the Katana on their back, once they have unlocked them. The server does
-- this so everyone in the game can see it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Powers = require(ReplicatedStorage.Shared.Powers)

local template = ReplicatedStorage:WaitForChild("Draco") :: Tool
local sword = ReplicatedStorage:WaitForChild("Katana") :: Model
local GOLD = Color3.fromRGB(255, 200, 60)
-- Where the grip sits when a rig has no grip attachment of its own.
local GRIP = CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0)

local Armory = {}

local function build(gold: boolean): Tool
	local tool = template:Clone()
	if gold then
		for _, part in tool:GetChildren() do
			if part:IsA("BasePart") and part:GetAttribute("Metal") then
				part.Color = GOLD
				part.Reflectance = 0.25
			end
		end
	end
	return tool
end

function Armory.equip(character: Model?, stage: number)
	if not character then
		return
	end
	local guns = if stage > Config.StageCount then 0 else Powers.guns(stage)
	local gold = Powers.unlocked("Gold", stage)
	local katana = guns > 0 and Powers.unlocked("Katana", stage)
	local look = guns .. (if gold then " gold" else "") .. if katana then " katana" else ""
	if character:GetAttribute("Armed") == look then
		return
	end
	character:SetAttribute("Armed", look)
	for _, name in { "Draco", "DracoLeft", "Katana" } do
		local old = character:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	if guns >= 1 then
		build(gold).Parent = character -- a tool inside a character is held in the right hand
	end
	local back = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if katana and back and back:IsA("BasePart") then
		local worn = sword:Clone()
		local sheath = worn:FindFirstChild("Sheath") :: BasePart
		local strap = Instance.new("Weld")
		strap.Name = "Strap"
		strap.Part0 = back
		strap.Part1 = sheath
		strap.C0 = CFrame.new(0, 0, back.Size.Z / 2 + 0.25) * CFrame.Angles(0, 0, math.rad(-38))
		strap.Parent = sheath
		worn.Parent = character
	end
	local hand = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
	if guns >= 2 and hand and hand:IsA("BasePart") then
		local left = Instance.new("Model")
		left.Name = "DracoLeft"
		local spare = build(gold)
		local handle = spare:FindFirstChild("Handle") :: BasePart
		for _, item in spare:GetChildren() do
			item.Parent = left
		end
		spare:Destroy()
		local grip = hand:FindFirstChild("LeftGripAttachment")
		local weld = Instance.new("Weld")
		weld.Name = "LeftGrip"
		weld.Part0 = hand
		weld.Part1 = handle
		weld.C0 = if grip and grip:IsA("Attachment") then grip.CFrame else if hand.Name == "Left Arm" then GRIP + Vector3.new(0, -0.85, 0) else GRIP
		weld.Parent = handle
		left.Parent = character
	end
end

return Armory
