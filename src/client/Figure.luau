--!strict
-- A person in a scene, moved entirely by code: the friends at the table and on
-- the run, the officers, the neighbor and the driver. Each has fifteen joints.
-- `at` is where their feet are, and they face along its LookVector.
--
-- Looks come from ReplicatedStorage.Models once the server has loaded them, and
-- from the plain part-built ones in Crew until then.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Motions = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Motions")) :: any

local Figure = {}
Figure.__index = Figure

export type Pose = { [string]: CFrame }
type Item = { part: BasePart, joint: string, rest: CFrame, face: string?, fist: boolean?, open: boolean?, eye: boolean?, sit: boolean?, stand: boolean? }

local crew = ReplicatedStorage:WaitForChild("Crew")

-- What each joint hangs from. Legs turn on their own: a bent back does not move them.
local JOINTS = {
	{ "Body", "" }, { "Chest", "Body" }, { "Head", "Chest" },
	{ "ArmL", "Chest" }, { "ArmR", "Chest" }, { "ForeL", "ArmL" }, { "ForeR", "ArmR" }, { "HandL", "ForeL" }, { "HandR", "ForeR" },
	{ "LegL", "" }, { "LegR", "" }, { "ShinL", "LegL" }, { "ShinR", "LegR" }, { "FootL", "ShinL" }, { "FootR", "ShinR" },
} :: { { string } }
-- Where the joints are on a part-built figure.
local PLAIN = {
	Body = Vector3.new(0, 2.1, 0), Chest = Vector3.new(0, 2.5, 0), Head = Vector3.new(0, 4.05, 0),
	ArmL = Vector3.new(-1.42, 3.85, 0), ArmR = Vector3.new(1.42, 3.85, 0), ForeL = Vector3.new(-1.42, 3.06, 0), ForeR = Vector3.new(1.42, 3.06, 0),
	HandL = Vector3.new(-1.42, 2.3, 0), HandR = Vector3.new(1.42, 2.3, 0),
	LegL = Vector3.new(-0.52, 2.1, 0), LegR = Vector3.new(0.52, 2.1, 0), ShinL = Vector3.new(-0.52, 1.18, 0), ShinR = Vector3.new(0.52, 1.18, 0),
	FootL = Vector3.new(-0.52, 0.2, 0), FootR = Vector3.new(0.52, 0.2, 0),
} :: { [string]: Vector3 }

local A = CFrame.Angles
local sin, abs = math.sin, math.abs
local STILL = CFrame.new()

---------------------------------------------------------------- captured motion
local STEPS: number = Motions.Steps
local strides: { [string]: { turns: { [string]: { CFrame } }, bounce: { number } } } = {}
for _, name in { "Run", "Jog", "Walk" } do
	local turns: { [string]: { CFrame } } = {}
	for index, joint in Motions.Joints do
		local list = Motions[name].Turns[index]
		local made = table.create(STEPS)
		for step = 1, STEPS do
			local turn = Vector3.new(list[step * 3 - 2], list[step * 3 - 1], list[step * 3]) / 1000
			made[step] = if turn.Magnitude > 1e-4 then CFrame.fromAxisAngle(turn.Unit, turn.Magnitude) else STILL
		end
		turns[joint] = made
	end
	strides[name] = { turns = turns, bounce = Motions[name].Bounce }
end

-- The pose at a point in a stride, where a whole stride is a full turn.
local function stride(name: string, s: number, hip: number): Pose
	local motion = strides[name]
	local place = (s / (2 * math.pi)) % 1 * STEPS
	local i = math.floor(place) % STEPS + 1
	local share = place % 1
	local after = i % STEPS + 1
	local pose: Pose = {}
	for joint, list in motion.turns do
		pose[joint] = list[i]:Lerp(list[after], share)
	end
	pose.Root = CFrame.new(0, (motion.bounce[i] + (motion.bounce[after] - motion.bounce[i]) * share) * hip, 0)
	return pose
end

---------------------------------------------------------------- ways to move
-- Each takes the time, a stride position and the figure, and gives a turn for
-- every joint that is not at rest. Positive turns swing limbs forward.

local Moves = {} :: { [string]: (t: number, s: number, body: any) -> Pose }

-- Leans the back: the hips take a third of it and the chest the rest.
local function back(pose: Pose, lean: number, twist: number, tilt: number): Pose
	pose.Body = A(lean * 0.35, twist * 0.35, tilt * 0.35)
	pose.Chest = A(lean * 0.65, twist * 0.65, tilt * 0.65)
	return pose
end

function Moves.idle(t)
	-- Weight shifts slowly from one leg to the other.
	local sway = sin(t * 0.55)
	local breath = sin(t * 1.9)
	return back({
		Root = CFrame.new(sway * 0.05, -0.02 - abs(sway) * 0.015, 0),
		Head = A(sin(t * 0.7) * 0.05, sin(t * 0.43) * 0.22, -sway * 0.03),
		ArmL = A(0.05 + breath * 0.02, 0, -0.03), ArmR = A(0.02 - breath * 0.02, 0, 0.03), ForeL = A(0.24 + breath * 0.02, 0, 0), ForeR = A(0.2, 0, 0),
		LegL = A(0.03, 0, -sway * 0.022), LegR = A(-0.03, 0, -sway * 0.022), ShinL = A(-0.05 - math.max(0, -sway) * 0.1, 0, 0), ShinR = A(-0.05 - math.max(0, sway) * 0.1, 0, 0),
		FootL = A(0.02, 0, sway * 0.022), FootR = A(0.08, 0, sway * 0.022),
	}, -0.02 + breath * 0.012, sin(t * 0.31) * 0.08, sway * 0.05)
end

function Moves.run(_, s, body)
	return stride("Run", s, body.hip)
end

function Moves.jog(_, s, body)
	return stride("Jog", s, body.hip)
end

function Moves.walk(_, s, body)
	return stride("Walk", s, body.hip)
end

-- Running with a flashlight held out in front.
function Moves.chase(t, s, body)
	local pose = stride("Jog", s, body.hip)
	pose.ArmR = A(1.12 + sin(t * 3) * 0.1, 0, sin(t * 2.2) * 0.14)
	pose.ForeR = A(0.42, 0, 0)
	pose.HandR = STILL
	return pose
end

function Moves.jump(_, _, body)
	return back({ Root = CFrame.new(0, body.hip * 0.04, 0), Head = A(0.12, 0, 0), ArmL = A(1.5, 0, -0.35), ArmR = A(0.4, 0, 0.45), ForeL = A(1.1, 0, 0), ForeR = A(1.2, 0, 0),
		LegL = A(1.35, 0, 0), LegR = A(-0.25, 0, 0), ShinL = A(-1.35, 0, 0), ShinR = A(-1.0, 0, 0), FootL = A(-0.1, 0, 0), FootR = A(-0.6, 0, 0) }, -0.25, -0.2, 0)
end

-- Down on one hip with the front leg out, like stealing second base.
function Moves.slide(_, _, body)
	return back({ Root = CFrame.new(0, body.thigh * 1.15 - body.hip, 0.2), Head = A(-0.75, 0, 0), ArmL = A(-0.9, 0, -0.5), ArmR = A(0.9, 0, 0.7), ForeL = A(0.4, 0, 0), ForeR = A(0.7, 0, 0),
		LegL = A(1.52, 0, -0.06), LegR = A(1.75, 0, 0.25), ShinL = A(-0.06, 0, 0), ShinR = A(-1.55, 0, 0), FootL = A(0.25, 0, 0), FootR = A(-0.4, 0, 0) }, 1.0, 0.15, 0.1)
end

function Moves.trip(t, _, body)
	return back({ Root = CFrame.new(0, -body.hip * 0.13, 0), Head = A(0.6, 0, 0), ArmL = A(1.9 + sin(t * 20) * 0.5, 0, -0.6), ArmR = A(1.7 - sin(t * 20) * 0.5, 0, 0.6), ForeL = A(0.5, 0, 0), ForeR = A(0.5, 0, 0),
		LegL = A(1.1, 0, 0), LegR = A(-0.45, 0, 0), ShinL = A(-1.0, 0, 0), ShinR = A(-0.9, 0, 0), FootR = A(-0.5, 0, 0) }, -0.8, sin(t * 18) * 0.1, 0.06)
end

-- Sitting on something `body.seat` high with both feet on the floor.
local function seated(t: number, body: any, lean: number, twist: number?): Pose
	local high = body.seat + body.thigh
	local drop = math.asin(math.clamp((high - body.knee) / body.upper, -0.5, 0.75))
	local leg = math.pi / 2 - drop
	return back({ Root = CFrame.new(0, high - body.hip, 0), LegL = A(leg, 0, -0.16), LegR = A(leg - 0.05, 0, 0.12), ShinL = A(-leg + 0.04, 0, 0.1), ShinR = A(-leg - 0.1, 0, -0.06),
		FootL = A(-0.04, 0, 0.06), FootR = A(0.15, 0, -0.06) }, lean + sin(t * 1.8) * 0.012, twist or 0, 0)
end

function Moves.sit(t, _, body)
	local pose = seated(t, body, -0.1, sin(t * 0.33) * 0.08)
	pose.Head = A(sin(t * 0.8) * 0.05, sin(t * 0.5) * 0.2, 0)
	-- Hands rest on the thighs.
	pose.ArmL, pose.ArmR = A(0.5, 0, 0.02), A(0.46, 0, -0.02)
	pose.ForeL, pose.ForeR = A(0.72, 0, 0.12), A(0.78, 0, -0.12)
	pose.HandL, pose.HandR = A(-0.2, 0, 0), A(-0.2, 0, 0)
	return pose
end

-- At the wheel, hands at ten and two.
function Moves.drive(t, _, body)
	local pose = seated(t, body, -0.04)
	pose.Head = A(-0.04, sin(t * 0.4) * 0.12, 0)
	local steer = sin(t * 0.9) * 0.05
	pose.ArmL, pose.ArmR = A(0.62 + steer, 0, -0.06), A(0.62 - steer, 0, 0.06)
	pose.ForeL, pose.ForeR = A(0.78, 0, 0.1), A(0.78, 0, -0.1)
	return pose
end

-- Holding a hand of cards up in the left hand.
function Moves.cards(t, _, body)
	local pose = seated(t, body, -0.16)
	pose.Head = A(-0.24 + sin(t * 0.7) * 0.04, sin(t * 0.45) * 0.12, 0)
	pose.ArmL, pose.ForeL = A(0.55, 0, 0.08), A(1.32 + sin(t * 0.9) * 0.03, 0, 0.32)
	pose.ArmR, pose.ForeR = A(0.62, 0, -0.04), A(0.82, 0, -0.25)
	return pose
end

function Moves.play(t, s, body)
	local pose = Moves.cards(t, s, body)
	back(pose, -0.34, 0.16, 0)
	pose.ArmR, pose.ForeR = A(1.3, 0, -0.12), A(0.25, 0, -0.1)
	pose.HandR = A(-0.35, 0, 0)
	return pose
end

function Moves.shock(t, s, body)
	local pose = Moves.idle(t, s, body)
	back(pose, 0.12, sin(t * 9) * 0.02, 0)
	pose.ArmL, pose.ArmR, pose.ForeL, pose.ForeR = A(0.75, 0, -0.35), A(0.65, 0, 0.35), A(1.5, 0, 0.1), A(1.6, 0, -0.1)
	pose.HandL, pose.HandR = A(-0.6, 0, 0), A(-0.6, 0, 0)
	pose.LegL, pose.ShinL = A(0.22, 0, -0.06), A(-0.3, 0, 0)
	pose.LegR, pose.ShinR = A(-0.16, 0, 0.06), A(-0.12, 0, 0)
	return pose
end

function Moves.phone(t, s, body)
	local pose = Moves.idle(t, s, body)
	back(pose, -0.05, sin(t * 0.8) * 0.12, 0)
	pose.Head = A(-0.05 + sin(t * 3.1) * 0.03, -0.12 + sin(t * 2.4) * 0.05, -0.12)
	pose.ArmR, pose.ForeR, pose.HandR = A(0.75, 0, 0.42), A(2.25, 0, -0.42), A(0.05, 0, 0)
	pose.ArmL, pose.ForeL = A(0.4 + sin(t * 4.2) * 0.1, 0, -0.12), A(1.35 + sin(t * 4.2) * 0.28, 0, 0.1)
	return pose
end

function Moves.beam(t, s, body)
	local pose = Moves.idle(t, s, body)
	pose.ArmR, pose.ForeR = A(1.18 + sin(t * 1.7) * 0.07, 0, sin(t * 1.3) * 0.2), A(0.32, 0, 0)
	pose.ArmL, pose.ForeL = A(0.1, 0, -0.1), A(1.05, 0, 0.35) -- the other hand by the belt
	pose.LegL, pose.LegR = A(0.12, 0, -0.1), A(-0.08, 0, 0.1)
	pose.FootL, pose.FootR = A(-0.06, 0, 0.1), A(0.12, 0, -0.1)
	return pose
end

-- Bent over with hands on knees, out of breath.
function Moves.tired(t, _, body)
	local breath = sin(t * 5) * 0.05
	return back({ Root = CFrame.new(0, -body.hip * 0.07, body.hip * 0.1), Head = A(0.45, 0, 0), ArmL = A(1.05 - breath, 0, 0.02), ArmR = A(1.05 - breath, 0, -0.02), ForeL = A(0.16, 0, 0), ForeR = A(0.16, 0, 0), HandL = A(-0.4, 0, 0), HandR = A(-0.4, 0, 0),
		LegL = A(0.42, 0, -0.08), LegR = A(0.42, 0, 0.08), ShinL = A(-0.62, 0, 0.04), ShinR = A(-0.62, 0, -0.04), FootL = A(0.2, 0, 0), FootR = A(0.2, 0, 0) }, -0.95 + breath, 0, 0)
end

function Moves.caught(t, s, body)
	local pose = Moves.idle(t, s, body)
	pose.ArmL, pose.ArmR, pose.ForeL, pose.ForeR = A(1.75, 0, -0.75), A(1.75, 0, 0.75), A(1.35, 0, 0.35), A(1.35, 0, -0.35)
	pose.Head = A(-0.16 + sin(t * 1.3) * 0.04, 0, 0)
	return pose
end

function Moves.reach(t, _, body)
	local pose = seated(t, body, -0.45)
	pose.Head = A(0.3, 0, 0)
	pose.ArmL, pose.ForeL = A(0.55, 0, 0.05), A(0.8, 0, 0.1)
	return pose
end

function Moves.cheer(t, _, body)
	local bounce = abs(sin(t * 6))
	local pose = seated(t, body, 0.04)
	pose.Root = (pose.Root :: CFrame) * CFrame.new(0, bounce * 0.12, 0)
	pose.Chest = (pose.Chest :: CFrame) * A(0, 0, sin(t * 6) * 0.07)
	pose.Head = A(0.2, 0, sin(t * 6) * 0.1)
	if body.low then
		-- Under a car's roof: fists pumping in front of the shoulders.
		pose.ArmL, pose.ArmR = A(0.95 + bounce * 0.35, 0, -0.22), A(1.05 + bounce * 0.35, 0, 0.22)
		pose.ForeL, pose.ForeR = A(1.75 - bounce * 0.3, 0, 0), A(1.7 - bounce * 0.3, 0, 0)
		return pose
	end
	pose.ArmL, pose.ArmR = A(2.5 + bounce * 0.3, 0, -0.35), A(2.6 + bounce * 0.3, 0, 0.35)
	pose.ForeL, pose.ForeR = A(0.5 - bounce * 0.3, 0, 0), A(0.5 - bounce * 0.3, 0, 0)
	return pose
end

-- Moves in which hands are closed, faces that go with them, and moves calm
-- enough that people look at whoever is talking.
local GRIPS = { run = "LR", jog = "LR", chase = "LR", cards = "L", play = "L", phone = "R", beam = "R", trip = "", slide = "", cheer = "LR", drive = "LR" } :: { [string]: string }
local MOODS = { shock = "Shock", trip = "Shock", caught = "Shock", cheer = "Ee", chase = "Mad" } :: { [string]: string }
local CALM = { idle = 1, sit = 1, cards = 0.75, beam = 0.8, phone = 0.3, drive = 0.2 } :: { [string]: number }
local SEATED = { sit = true, cards = true, play = true, drive = true, cheer = true, reach = true } :: { [string]: boolean }
local WORDS = { "Ah", "Ee", "Oh", "Rest", "Ah", "Oh", "Ee", "Ah", "Rest", "Ee" }

---------------------------------------------------------------- the figure

-- The model somebody is drawn from, and whether it is a real one.
function Figure.look(name: string): (Instance?, boolean)
	local models = ReplicatedStorage:FindFirstChild("Models")
	local real = models and models:FindFirstChild(name)
	if real and real:GetAttribute("Body") then
		return real, true
	end
	return crew:FindFirstChild(name), false
end

-- Waits for the server to have finished loading looks, but not forever.
function Figure.ready(patience: number)
	local since = os.clock()
	while not ReplicatedStorage:GetAttribute("ModelsReady") and os.clock() - since < patience do
		task.wait(0.1)
	end
end

function Figure.new(name: string, parent: Instance): any
	local self = setmetatable({}, Figure) :: any
	self.name = name
	self.at = CFrame.new()
	self.move = "idle"
	self.stride = 0
	self.offset = math.random() * 10
	self.talkUntil = 0
	self.pose = {} :: Pose
	self.from = {} :: Pose -- where a change of move started from
	self.moving = "" -- the move being shown, and since when
	self.changed = 0
	self.reaching = nil :: Vector3? -- somewhere for the right hand to go
	self.reachShare = 1
	self.watching = nil :: any -- another figure to look at
	self.gaze = Vector2.zero
	self.seat = 1.5 -- how high the thing they sit on is (the seamless laps in models/figure.py are made for this)
	self.low = false -- under a low roof, so arms stay down
	self.items = {} :: { Item }
	self.parts, self.joints, self.rests, self.places = {}, {}, {}, {}
	self.face, self.grip, self.down = "", "", false
	self.blinkAt = os.clock() + math.random() * 4

	local look, real = Figure.look(name)
	assert(look, "Nobody called " .. name)
	self.real = real
	self.pivot = if real then {} else PLAIN
	if real then
		for _, joint in JOINTS do
			self.pivot[joint[1]] = look:GetAttribute(joint[1]) :: Vector3
		end
	end
	local pivot = self.pivot
	self.hip = pivot.Body.Y
	self.knee = pivot.ShinL.Y
	self.upper = (pivot.LegL - pivot.ShinL).Magnitude
	self.thigh = if real then self.hip * 0.09 else 0.43
	self.faces, self.fists = {}, false

	self.model = Instance.new("Model")
	self.model.Name = name
	for _, part in look:GetChildren() do
		if part:IsA("BasePart") then
			local copy = part:Clone()
			local joint = part:GetAttribute("Joint") :: string
			if not real and joint == "Body" then
				joint = "Chest" -- part-built people have one piece for hips and chest
			end
			local face, fist = part:GetAttribute("Face") :: string?, part:GetAttribute("Fist") == true
			if face then
				self.faces[face] = true
			end
			self.fists = self.fists or fist
			copy.Parent = self.model
			table.insert(self.items, { part = copy, joint = joint, rest = CFrame.new(-pivot[if joint == "Seat" then "Body" else joint]) * part.CFrame, face = face, fist = fist,
				open = not fist and (part.Name == "SkinHandL" or part.Name == "SkinHandR"), eye = part:GetAttribute("Eye") == true,
				sit = part:GetAttribute("Sit") == true, stand = part:GetAttribute("Stand") == true })
			if part.Name == "Mouth" then
				self.mouth, self.mouthSize = copy, copy.Size
			end
		end
	end
	self:refresh()
	self.model.Parent = parent
	return self
end

-- Works out which pieces show, for the face being pulled and hands open or shut.
function Figure:refresh()
	table.clear(self.parts)
	table.clear(self.joints)
	table.clear(self.rests)
	table.clear(self.places)
	for _, item: Item in self.items do
		local show = true
		if item.face then
			show = item.face == self.face
		elseif self.fists and (item.fist or item.open) then
			local closed = string.find(self.grip, string.sub(item.joint, -1), 1, true) ~= nil
			show = closed == (item.fist == true)
		elseif item.sit or item.stand then
			show = self.down == (item.sit == true)
		end
		if item.face or item.fist or item.open or item.sit or item.stand then
			item.part.Transparency = if show then 0 else 1
		end
		if show then
			table.insert(self.parts, item.part)
			table.insert(self.joints, item.joint)
			table.insert(self.rests, item.rest)
		end
	end
end

-- Attaches another part. `rest` is where it sits when the figure stands at the
-- origin with its arms down.
function Figure:add(part: BasePart, joint: string, rest: CFrame)
	table.insert(self.items, { part = part, joint = joint, rest = CFrame.new(-self.pivot[joint]) * rest })
	self:refresh()
end

function Figure:remove(part: BasePart)
	for index, item: Item in self.items do
		if item.part == part then
			table.remove(self.items, index)
			self:refresh()
			break
		end
	end
	part:Destroy()
end

-- Which way a part faces down at rest, for things that shine out of the hand.
function Figure:underside(part: BasePart): Enum.NormalId
	local best, lowest = Enum.NormalId.Bottom, 1
	for _, item: Item in self.items do
		if item.part == part then
			for _, side in Enum.NormalId:GetEnumItems() do
				local y = item.rest:VectorToWorldSpace(Vector3.FromNormalId(side)).Y
				if y < lowest then
					best, lowest = side, y
				end
			end
		end
	end
	return best
end

-- Turns a frame so that something pointing along `was` points along `want`.
local function swing(frame: CFrame, was: Vector3, want: Vector3): CFrame
	local now = frame:VectorToWorldSpace(was)
	local axis = now:Cross(want)
	if axis.Magnitude < 1e-4 then
		return frame
	end
	local angle = math.atan2(axis.Magnitude, now:Dot(want))
	return CFrame.new(frame.Position) * CFrame.fromAxisAngle(axis.Unit, angle) * frame.Rotation
end

-- Bends the right arm so the hand gets to a place, elbow down and out.
function Figure:grab(world: { [string]: CFrame }, target: Vector3, share: number)
	local pivot = self.pivot
	local arm, fore = world.ArmR, world.ForeR
	local upper, lower = pivot.ForeR - pivot.ArmR, pivot.HandR - pivot.ForeR
	local a, b = upper.Magnitude, lower.Magnitude + 0.28
	local away = target - arm.Position
	local far = math.clamp(away.Magnitude, 0.3, (a + b) * 0.995)
	local ahead = away.Unit
	local down = world.Chest:VectorToWorldSpace(Vector3.new(0.45, -1, 0.1))
	down = (down - ahead * down:Dot(ahead)).Unit
	local bend = math.acos(math.clamp((a * a + far * far - b * b) / (2 * a * far), -1, 1))
	local elbow = arm.Position + (ahead * math.cos(bend) + down * math.sin(bend)) * a
	local newArm = swing(arm, upper.Unit, (elbow - arm.Position).Unit)
	local newFore = swing(CFrame.new(elbow) * newArm.Rotation, lower.Unit, (arm.Position + ahead * far - elbow).Unit)
	world.ArmR = arm:Lerp(newArm, share)
	world.ForeR = CFrame.new((world.ArmR * CFrame.new(upper)).Position) * fore.Rotation:Lerp(newFore.Rotation, share)
	world.HandR = world.ForeR * CFrame.new(lower)
end

function Figure:step(delta: number, quick: boolean?)
	local clock = os.clock()
	local now = clock + self.offset
	if self.moving ~= self.move then
		self.from = if self.moving == "" then {} else table.clone(self.pose)
		self.changed = if self.moving == "" or quick then 0 else clock
		self.moving = self.move
	end
	local goal = (Moves[self.move] or Moves.idle)(now, self.stride, self)
	-- One move melts into the next over a fifth of a second.
	local mix = math.clamp((clock - self.changed) / 0.2, 0, 1)
	mix = mix * mix * (3 - 2 * mix)
	local function turned(name: string): CFrame
		local want = goal[name] or STILL
		if mix < 1 then
			want = (self.from[name] or STILL):Lerp(want, mix)
		end
		self.pose[name] = want
		return want
	end

	local pivot = self.pivot
	local world: { [string]: CFrame } = {}
	local base = self.at * turned("Root") * CFrame.new(pivot.Body)
	world.Seat = base -- laps that are one piece from the waist down
	-- Eyes and head go to whoever is talking.
	local gaze = Vector2.zero
	local other = self.watching
	local calm = CALM[self.move]
	if other and calm and other ~= self and other.headAt and self.headAt then
		local to = self.at:VectorToObjectSpace(other.headAt - self.headAt)
		gaze = Vector2.new(math.clamp(math.atan2(-to.X, -to.Z), -1.15, 1.15), math.clamp(math.atan2(to.Y, Vector2.new(to.X, to.Z).Magnitude), -0.4, 0.4)) * calm
	end
	self.gaze = self.gaze:Lerp(gaze, 1 - math.exp(-delta * 5))
	for _, joint in JOINTS do
		local name, parentName = joint[1], joint[2]
		local from = if parentName == "" then base * CFrame.new(pivot[name] - pivot.Body) else world[parentName] * CFrame.new(pivot[name] - pivot[parentName])
		local turn = turned(name)
		if name == "Chest" then
			turn *= A(0, self.gaze.X * 0.22, 0)
		elseif name == "Head" then
			turn = A(0, self.gaze.X * 0.7, 0) * A(self.gaze.Y * 0.8, 0, 0) * turn
		end
		world[name] = from * turn
	end
	if self.reaching then
		self:grab(world, self.reaching, self.reachShare or 1)
	end
	self.headAt = (world.Head * CFrame.new(0, 0.4, 0)).Position

	-- Faces: talking, blinking and moods.
	local talking = clock < self.talkUntil
	if self.real then
		local face = MOODS[self.move] or "Rest"
		if talking then
			face = WORDS[math.floor(now * 8.5) % #WORDS + 1]
		elseif clock > self.blinkAt then
			if clock > self.blinkAt + 0.13 then
				self.blinkAt = clock + 1.6 + math.random() * 4
			elseif face == "Rest" then
				face = "Blink"
			end
		end
		if not self.faces[face] then
			face = "Rest"
		end
		local grip = if self.reaching then "" else GRIPS[self.move] or ""
		local down = SEATED[self.move] == true
		if face ~= self.face or grip ~= self.grip or down ~= self.down then
			self.face, self.grip, self.down = face, grip, down
			self:refresh()
		end
	elseif self.mouth then
		local size = if talking and math.floor(now * 9) % 2 == 0 then self.mouthSize + Vector3.new(0, 0.12, 0.04) else self.mouthSize
		if self.mouth.Size ~= size then
			self.mouth.Size = size
		end
	end

	local places, rests = self.places, self.rests
	for i, joint in self.joints do
		places[i] = world[joint] * rests[i]
	end
	workspace:BulkMoveTo(self.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

function Figure:destroy()
	self.model:Destroy()
	table.clear(self.items)
	table.clear(self.parts)
end

return Figure
