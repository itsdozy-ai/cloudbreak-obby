--!strict
-- A person in a scene, moved entirely by code: the friends at the table and on
-- the run, the officers, the neighbor and the driver. Each has eleven joints.
-- `at` is where their feet are, and they face along its LookVector.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Figure = {}
Figure.__index = Figure

export type Pose = { [string]: CFrame }

local crew = ReplicatedStorage:WaitForChild("Crew")
local HIP = Vector3.new(0, 2.1, 0)
-- Where each limb turns, and what it hangs from.
local JOINTS = {
	{ "Body", HIP, "" },
	{ "Head", Vector3.new(0, 4.05, 0), "Body" },
	{ "ArmL", Vector3.new(-1.42, 3.85, 0), "Body" },
	{ "ArmR", Vector3.new(1.42, 3.85, 0), "Body" },
	{ "ForeL", Vector3.new(-1.42, 3.06, 0), "ArmL" },
	{ "ForeR", Vector3.new(1.42, 3.06, 0), "ArmR" },
	{ "LegL", Vector3.new(-0.52, 2.1, 0), "" },
	{ "LegR", Vector3.new(0.52, 2.1, 0), "" },
	{ "ShinL", Vector3.new(-0.52, 1.18, 0), "LegL" },
	{ "ShinR", Vector3.new(0.52, 1.18, 0), "LegR" },
} :: { { any } }
local PIVOT: { [string]: Vector3 } = {}
for _, joint in JOINTS do
	PIVOT[joint[1]] = joint[2]
end

local A = CFrame.Angles
local sin, cos, abs = math.sin, math.cos, math.abs
local STILL = CFrame.new()

---------------------------------------------------------------- ways to move
-- Each takes the time and a stride position, and gives a turn for every joint.
-- Positive turns swing limbs forward.

local Moves = {} :: { [string]: (t: number, stride: number) -> Pose }

function Moves.idle(t)
	return { Body = CFrame.new(0, sin(t * 2) * 0.03, 0), Head = A(sin(t * 0.9) * 0.05, sin(t * 0.6) * 0.25, 0),
		ArmL = A(sin(t * 2) * 0.05, 0, -0.08), ArmR = A(-sin(t * 2) * 0.05, 0, 0.08), ForeL = A(0.2, 0, 0), ForeR = A(0.2, 0, 0) }
end

function Moves.run(_, s)
	local swing = sin(s)
	return {
		Body = CFrame.new(0, abs(cos(s)) * 0.3 - 0.12, 0) * A(-0.22, swing * 0.12, 0), Head = A(0.16, -swing * 0.1, 0),
		ArmL = A(-swing * 1.25, 0, -0.12), ArmR = A(swing * 1.25, 0, 0.12), ForeL = A(1.6, 0, 0), ForeR = A(1.6, 0, 0),
		LegL = A(swing * 1.15, 0, 0), LegR = A(-swing * 1.15, 0, 0),
		ShinL = A(-0.35 - math.max(0, -cos(s)) * 1.35, 0, 0), ShinR = A(-0.35 - math.max(0, cos(s)) * 1.35, 0, 0),
	}
end

-- Running with a flashlight held out in front.
function Moves.chase(t, s)
	local pose = Moves.run(t, s)
	pose.ArmR = A(1.25 + sin(t * 3) * 0.12, 0, sin(t * 2.2) * 0.2)
	pose.ForeR = A(0.3, 0, 0)
	return pose
end

function Moves.walk(_, s)
	local swing = sin(s)
	return { Body = CFrame.new(0, abs(cos(s)) * 0.08 - 0.03, 0), Head = STILL,
		ArmL = A(-swing * 0.6, 0, -0.05), ArmR = A(swing * 0.6, 0, 0.05), ForeL = A(0.35, 0, 0), ForeR = A(0.35, 0, 0),
		LegL = A(swing * 0.6, 0, 0), LegR = A(-swing * 0.6, 0, 0), ShinL = A(-math.max(0, -cos(s)) * 0.7, 0, 0), ShinR = A(-math.max(0, cos(s)) * 0.7, 0, 0) }
end

function Moves.jump()
	return { Body = A(-0.1, 0, 0), Head = A(0.1, 0, 0), ArmL = A(2.5, 0, -0.4), ArmR = A(2.5, 0, 0.4), ForeL = A(0.4, 0, 0), ForeR = A(0.4, 0, 0),
		LegL = A(1.3, 0, 0), LegR = A(0.3, 0, 0), ShinL = A(-1.5, 0, 0), ShinR = A(-1.2, 0, 0) }
end

function Moves.slide()
	return { Body = CFrame.new(0, -1.5, 0.3) * A(1.05, 0, 0), Head = A(-0.6, 0, 0), ArmL = A(-0.7, 0, -0.5), ArmR = A(-0.7, 0, 0.5), ForeL = A(0.2, 0, 0), ForeR = A(0.2, 0, 0),
		LegL = CFrame.new(0, -1.5, 0.3) * A(1.5, 0, 0), LegR = CFrame.new(0, -1.5, 0.3) * A(1.35, 0, 0), ShinL = A(-0.1, 0, 0), ShinR = A(-0.7, 0, 0) }
end

function Moves.trip(t)
	return { Body = CFrame.new(0, -0.3, 0) * A(-0.85, sin(t * 20) * 0.1, 0), Head = A(0.6, 0, 0), ArmL = A(2.2 + sin(t * 22) * 0.6, 0, -0.6), ArmR = A(2.2 - sin(t * 22) * 0.6, 0, 0.6),
		LegL = A(0.9, 0, 0), LegR = A(-0.5, 0, 0), ShinL = A(-0.9, 0, 0), ShinR = A(-0.9, 0, 0) }
end

local function seated(t: number, lean: number): Pose
	return { Body = CFrame.new(0, 0.2 + sin(t * 1.8) * 0.02, 0) * A(lean, 0, 0), LegL = CFrame.new(0, 0.2, 0) * A(1.5, 0, -0.08), LegR = CFrame.new(0, 0.2, 0) * A(1.5, 0, 0.08),
		ShinL = A(-1.45, 0, 0), ShinR = A(-1.45, 0, 0) }
end

function Moves.sit(t)
	local pose = seated(t, 0)
	pose.Head = A(sin(t * 0.8) * 0.06, sin(t * 0.5) * 0.4, 0)
	pose.ArmL, pose.ArmR = A(0.7, 0, 0.1), A(0.7, 0, -0.1)
	pose.ForeL, pose.ForeR = A(0.6, 0, 0), A(0.6, 0, 0)
	return pose
end

-- Holding a hand of cards up in the left hand.
function Moves.cards(t)
	local pose = seated(t, -0.12)
	pose.Head = A(-0.22 + sin(t * 0.7) * 0.05, sin(t * 0.45) * 0.3, 0)
	pose.ArmL, pose.ForeL = A(0.55, 0, 0.12), A(1.25, 0, 0.3)
	pose.ArmR, pose.ForeR = A(0.6, 0, -0.1), A(0.9, 0, 0)
	return pose
end

function Moves.play(t)
	local pose = Moves.cards(t)
	pose.Body = CFrame.new(0, 0.2, 0) * A(-0.3, 0, 0)
	pose.ArmR, pose.ForeR = A(1.55, 0, -0.25), A(0.15, 0, 0)
	return pose
end

function Moves.shock(t)
	local pose = Moves.idle(t)
	pose.Body = CFrame.new(0, 0, 0) * A(0.1, 0, 0)
	pose.ArmL, pose.ArmR, pose.ForeL, pose.ForeR = A(1.2, 0, -0.5), A(1.2, 0, 0.5), A(1.5, 0, 0), A(1.5, 0, 0)
	return pose
end

function Moves.phone(t)
	return { Body = A(-0.06, sin(t * 0.8) * 0.12, 0), Head = A(-0.08, 0.15 + sin(t * 2.4) * 0.06, 0.14), ArmR = A(0.9, 0, 0.35), ForeR = A(2.15, 0, -0.35), ArmL = A(0.35 + sin(t * 5) * 0.12, 0, -0.1), ForeL = A(1.4 + sin(t * 5) * 0.3, 0, 0) }
end

function Moves.beam(t)
	return { Body = STILL, Head = STILL, ArmR = A(1.35 + sin(t * 1.7) * 0.1, 0, sin(t * 1.3) * 0.28), ForeR = A(0.2, 0, 0), ArmL = A(0.2, 0, -0.1), ForeL = A(0.3, 0, 0), LegL = A(0.15, 0, -0.06), LegR = A(-0.1, 0, 0.06) }
end

-- Bent over with hands on knees, out of breath.
function Moves.tired(t)
	local breath = sin(t * 5) * 0.06
	return { Body = CFrame.new(0, -0.15, 0.2) * A(-0.85 + breath, 0, 0), Head = A(0.5, 0, 0), ArmL = A(1.2, 0, 0.1), ArmR = A(1.2, 0, -0.1), ForeL = A(0.2, 0, 0), ForeR = A(0.2, 0, 0),
		LegL = A(0.4, 0, 0), LegR = A(0.4, 0, 0), ShinL = A(-0.6, 0, 0), ShinR = A(-0.6, 0, 0) }
end

function Moves.caught(t)
	local pose = Moves.idle(t)
	pose.ArmL, pose.ArmR, pose.ForeL, pose.ForeR = A(2.9, 0, -0.35), A(2.9, 0, 0.35), A(0.3, 0, 0), A(0.3, 0, 0)
	pose.Head = A(-0.2, 0, 0)
	return pose
end

function Moves.reach(t)
	local pose = seated(t, -0.42)
	pose.Head = A(0.3, 0, 0)
	pose.ArmL, pose.ForeL = A(0.7, 0, 0.1), A(0.7, 0, 0)
	return pose
end

function Moves.cheer(t)
	local pose = seated(t, 0)
	local bounce = abs(sin(t * 7))
	pose.Body = CFrame.new(0, 0.2 + bounce * 0.24, 0) * A(0.05, 0, sin(t * 7) * 0.08)
	pose.Head = A(0.22, 0, sin(t * 7) * 0.12)
	pose.ArmL, pose.ArmR = A(2.6 + bounce * 0.4, 0, -0.35), A(2.6 + bounce * 0.4, 0, 0.35)
	pose.ForeL, pose.ForeR = A(0.3, 0, 0), A(0.3, 0, 0)
	return pose
end

---------------------------------------------------------------- the figure

function Figure.new(name: string, parent: Instance): any
	local self = setmetatable({}, Figure) :: any
	self.name = name
	self.at = CFrame.new()
	self.move = "idle"
	self.stride = 0
	self.offset = math.random() * 10
	self.talkUntil = 0
	self.pose = {} :: Pose
	self.reaching = nil :: Vector3? -- somewhere for the right hand to go
	self.parts, self.joints, self.rests, self.places = {}, {}, {}, {}
	self.model = Instance.new("Model")
	self.model.Name = name
	for _, part in (crew:WaitForChild(name) :: Instance):GetChildren() do
		if part:IsA("BasePart") then
			local copy = part:Clone()
			copy.Parent = self.model
			self:add(copy, part:GetAttribute("Joint") :: string, part.CFrame)
			if part.Name == "Mouth" then
				self.mouth, self.mouthSize = copy, copy.Size
			end
		end
	end
	self.model.Parent = parent
	for _, joint in JOINTS do
		self.pose[joint[1]] = STILL
	end
	return self
end

-- Attaches another part. `rest` is where it sits when the figure stands at the
-- origin with its arms down.
function Figure:add(part: BasePart, joint: string, rest: CFrame)
	table.insert(self.parts, part)
	table.insert(self.joints, joint)
	table.insert(self.rests, CFrame.new(-PIVOT[joint]) * rest)
end

function Figure:remove(part: BasePart)
	local index = table.find(self.parts, part)
	if index then
		table.remove(self.parts, index)
		table.remove(self.joints, index)
		table.remove(self.rests, index)
		self.places = {}
	end
	part:Destroy()
end

function Figure:step(delta: number, quick: boolean?)
	local now = os.clock() + self.offset
	local goal = Moves[self.move](now, self.stride)
	local ease = if quick then 1 else 1 - math.exp(-delta * 14)
	local world: { [string]: CFrame } = {}
	local base = self.at * CFrame.new(HIP)
	for _, joint in JOINTS do
		local name, parentName = joint[1], joint[3]
		local turned = (self.pose[name] :: CFrame):Lerp(goal[name] or STILL, ease)
		self.pose[name] = turned
		local from = if parentName == "" then base * CFrame.new(joint[2] - HIP) else world[parentName] * CFrame.new(joint[2] - PIVOT[parentName])
		if self.reaching and name == "ArmR" then
			-- Point the whole arm at the target. Arms hang along -Y.
			local away = (self.reaching :: Vector3) - from.Position
			if away.Magnitude > 0.1 then
				local down = away.Unit
				local side = from.RightVector
				local back = side:Cross(-down).Unit
				world[name] = from:Lerp(CFrame.fromMatrix(from.Position, (-down):Cross(back), -down, back), self.reachShare or 1)
				continue
			end
		elseif self.reaching and name == "ForeR" then
			turned = STILL
		end
		world[name] = from * turned
	end
	local places = self.places
	for i, joint in self.joints do
		places[i] = world[joint] * self.rests[i]
	end
	workspace:BulkMoveTo(self.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	self.hand = world.ForeR * CFrame.new(0, -1, 0)
	if self.mouth then
		local open = os.clock() < self.talkUntil and math.floor(now * 9) % 2 == 0
		local size = if open then self.mouthSize + Vector3.new(0, 0.12, 0.04) else self.mouthSize
		if self.mouth.Size ~= size then
			self.mouth.Size = size
		end
	end
end

function Figure:destroy()
	self.model:Destroy()
	table.clear(self.parts)
end

return Figure
