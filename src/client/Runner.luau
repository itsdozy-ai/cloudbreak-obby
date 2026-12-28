--!strict
-- Watches the local character: hazards, bouncers, crumbling platforms, falls,
-- and the instant trip back to the last checkpoint.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Course = require(script.Parent.Course)
local Feedback = require(script.Parent.Feedback)

local player = Players.LocalPlayer
local Runner = {}

local pads: { [number]: BasePart } = {}
local bouncers: { BasePart } = {}
local overlap = OverlapParams.new()
local respawnedAt = 0
local bouncedAt = 0
local onRespawn: () -> () = function() end

function Runner.start(respawned: () -> ())
	onRespawn = respawned
	for _, pad in CollectionService:GetTagged("Checkpoint") do
		pads[pad:GetAttribute("Stage") :: number] = pad :: BasePart
	end
	bouncers = CollectionService:GetTagged("Bouncer") :: any
	local watched = CollectionService:GetTagged("Hazard")
	for _, part in CollectionService:GetTagged("Crumble") do
		table.insert(watched, part)
	end
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = watched
end

function Runner.stage(): number
	return (player:GetAttribute("Stage") :: number?) or 1
end

function Runner.pad(stage: number): BasePart
	return pads[stage]
end

local function body(): (Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

-- Distance from the middle of the root part down to the soles.
local function legLength(humanoid: Humanoid, root: BasePart): number
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else 0
	return humanoid.HipHeight + root.Size.Y / 2 + legs
end

-- The player's middle, and how far below it their feet are.
function Runner.root(): (BasePart?, number)
	local humanoid, root = body()
	if humanoid and root then
		return root, legLength(humanoid, root)
	end
	return nil, 0
end

-- Point the camera down the course, so controller players need not swing it round.
function Runner.faceCourse()
	local pad = pads[Runner.stage()]
	local camera = workspace.CurrentCamera
	if pad and camera then
		local look = pad.CFrame.LookVector
		local target = pad.Position + Vector3.new(0, 5, 0)
		camera.CFrame = CFrame.lookAt(target - look * 13 + Vector3.new(0, 5, 0), target + look * 6)
	end
end

function Runner.toCheckpoint()
	local humanoid, root = body()
	local pad = pads[Runner.stage()]
	if not humanoid or not root or not pad then
		return
	end
	respawnedAt = os.clock()
	Course.restoreCrumbles()
	root.CFrame = pad.CFrame + Vector3.new(0, legLength(humanoid, root) + 0.3, 0)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	Runner.faceCourse()
	onRespawn()
end

function Runner.fail(remote: RemoteEvent)
	Feedback.play("Fall")
	remote:FireServer()
	Runner.toCheckpoint()
end

function Runner.step(fellRemote: RemoteEvent)
	local humanoid, root = body()
	local pad = pads[Runner.stage()]
	if not humanoid or not root or not pad or os.clock() - respawnedAt < 0.15 then
		return
	end
	local position = root.Position
	if position.Y < (pad:GetAttribute("FallY") :: number) then
		Runner.fail(fellRemote)
		return
	end

	-- A slightly slim box from just under the soles to about head height.
	local legs = legLength(humanoid, root)
	local low, high = position.Y - legs - 0.2, position.Y + 1.5
	local centre = Vector3.new(position.X, (low + high) / 2, position.Z)
	for _, part in workspace:GetPartBoundsInBox(CFrame.new(centre), Vector3.new(1.4, high - low, 1.4), overlap) do
		if Course.hurts(part) then
			Runner.fail(fellRemote)
			return
		elseif part.CanCollide and part:HasTag("Crumble") and position.Y - legs > part.Position.Y then
			Course.touchCrumble(part)
		end
	end

	local velocity = root.AssemblyLinearVelocity
	if velocity.Y <= 1 and os.clock() - bouncedAt > 0.25 then
		for _, bouncer in bouncers do
			local offset = position - bouncer.Position
			local feet = offset.Y - legs - 0.5 -- the bouncer is 1 stud thick
			local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
			if flat <= (bouncer:GetAttribute("Radius") :: number) and feet > -0.8 and feet < 0.4 then
				bouncedAt = os.clock()
				local height = bouncer:GetAttribute("Height") :: number
				humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.sqrt(2 * workspace.Gravity * height), velocity.Z)
				Feedback.play("Bounce")
				break
			end
		end
	end
end

return Runner
