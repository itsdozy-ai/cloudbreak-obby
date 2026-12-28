--!strict
-- The player's own character steps aside while a scene plays: it stays where it
-- is, unseen, with its controls off. Other players' characters hide too, so
-- everybody's story is their own.

local Players = game:GetService("Players")

local Body = {}

local player = Players.LocalPlayer
local away = false

local function controls(on: boolean)
	pcall(function()
		local module: any = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)
		local all = (require(module) :: any):GetControls()
		if on then
			all:Enable()
		else
			all:Disable()
		end
	end)
end

local function root(): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function show(amount: number)
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if character then
			for _, item in character:GetDescendants() do
				if item:IsA("BasePart") or item:IsA("Decal") then
					item.LocalTransparencyModifier = amount
				elseif item:IsA("SurfaceGui") then
					item.Enabled = amount == 0
				elseif item:IsA("Humanoid") then
					item.DisplayDistanceType = if amount == 0 then Enum.HumanoidDisplayDistanceType.Viewer else Enum.HumanoidDisplayDistanceType.None
				end
			end
		end
	end
end

function Body.leave()
	away = true
	controls(false)
	local part = root()
	if part then
		part.Anchored = true
	end
	show(1)
end

-- Comes back, standing at `place` if one is given.
function Body.back(place: CFrame?)
	away = false
	local part = root()
	if part then
		if place then
			part.CFrame = place
		end
		part.AssemblyLinearVelocity = Vector3.zero
		part.Anchored = false
	end
	show(0)
	controls(true)
end

function Body.away(): boolean
	return away
end

-- New characters, and Roblox's own camera, can undo the hiding.
function Body.step()
	if away then
		show(1)
	end
end

function Body.near(place: Vector3): number
	local part = root()
	return if part then (part.Position - place).Magnitude else math.huge
end

return Body
