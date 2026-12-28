--!strict
-- The people players walk around as. When the detailed models are in, everybody
-- is drawn as one, over the top of their plain Roblox body. While a scene plays
-- the player's own character steps aside: it stays where it is, unseen, with its
-- controls off. Other players hide too, so everybody's story is their own.

local Players = game:GetService("Players")

local Figure = require(script.Parent.Figure)

local Body = {}

local player = Players.LocalPlayer
local away = false
local drawn: { [Player]: any } = {} -- the figure each player is drawn as
local crowd = Instance.new("Folder")
crowd.Name = "Walkers"
crowd.Parent = workspace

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

-- Shows or hides somebody's Roblox body. The name over their head goes with it.
local function show(character: Model, amount: number, named: boolean)
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = amount
		elseif item:IsA("SurfaceGui") then
			item.Enabled = amount == 0
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = if named then Enum.HumanoidDisplayDistanceType.Viewer else Enum.HumanoidDisplayDistanceType.None
		end
	end
end

local function undraw(who: Player)
	if drawn[who] then
		drawn[who]:destroy()
		drawn[who] = nil
	end
end

-- Moves the figure somebody is drawn as along with their body.
local function follow(who: Player, character: Model, delta: number): boolean
	local hero = who:GetAttribute("Hero")
	local body = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if type(hero) ~= "string" or not body or not body:IsA("BasePart") or not humanoid then
		undraw(who)
		return false
	end
	local figure = drawn[who]
	if not figure or figure.name ~= hero or not figure.real then
		undraw(who)
		local look, real = Figure.look(hero)
		if not look or not real then
			return false
		end
		figure = Figure.new(hero, crowd)
		drawn[who] = figure
	end
	local velocity = body.AssemblyLinearVelocity
	local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
	local state = humanoid:GetState()
	figure.at = body.CFrame * CFrame.new(0, -body.Size.Y / 2 - humanoid.HipHeight, 0)
	if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then
		figure.move = "jump"
	elseif speed < 0.8 then
		figure.move = "idle"
	elseif speed < 11 then
		figure.move = "walk"
		figure.stride += delta * speed * 2 * math.pi / 4.4
	else
		figure.move = "jog"
		figure.stride += delta * speed * 2 * math.pi / 9.5
	end
	figure:step(delta)
	return true
end

function Body.leave()
	away = true
	controls(false)
	local part = root()
	if part then
		part.Anchored = true
	end
	Body.step(0)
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
	for _, other in Players:GetPlayers() do
		if other.Character then
			show(other.Character, 0, true)
		end
	end
	controls(true)
end

function Body.away(): boolean
	return away
end

-- New characters, and Roblox's own camera, can undo the hiding, so it is done
-- again every frame.
function Body.step(delta: number)
	for who in drawn do
		if away or who.Parent ~= Players or not who.Character then
			undraw(who)
		end
	end
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if character then
			if away then
				show(character, 1, false)
			elseif follow(other, character, delta) then
				show(character, 1, true)
				if other == player then
					-- Not in the way when the camera is right up close.
					local camera = workspace.CurrentCamera
					local near = (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1.4
					drawn[other].model.Parent = if near then nil else crowd
				end
			end
		end
	end
end

function Body.near(place: Vector3): number
	local part = root()
	return if part then (part.Position - place).Magnitude else math.huge
end

return Body
