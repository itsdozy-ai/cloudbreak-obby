--!strict
-- A person in a scene, moved entirely by code: the friends at the table and on
-- the run, the officers, the neighbor and the driver. Each has fifteen joints.
-- `at` is where their feet are, and they face along its LookVector.
--
-- Looks come from ReplicatedStorage.Models once the server has loaded them, and
-- from the ones made of rounded parts in Crew until then.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Motions = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Motions")) :: any

local Figure = {}
Figure.__index = Figure

export type Pose = { [string]: CFrame }
type Item = { part: BasePart, joint: string, rest: CFrame, face: string?, fist: boolean?, open: boolean?, eye: boolean?, sit: boolean?, stand: boolean?, fine: boolean?, clear: number }

local crew = ReplicatedStorage:WaitForChild("Crew")

-- What each joint hangs from. Legs turn on their own: a bent back does not move them.
local JOINTS = {
	{ "Body", "" }, { "Chest", "Body" }, { "Head", "Chest" },
	{ "ArmL", "Chest" }, { "ArmR", "Chest" }, { "ForeL", "ArmL" }, { "ForeR", "ArmR" }, { "HandL", "ForeL" }, { "HandR", "ForeR" },
	{ "LegL", "" }, { "LegR", "" }, { "ShinL", "LegL" }, { "ShinR", "LegR" }, { "FootL", "ShinL" }, { "FootR", "ShinR" },
} :: { { string } }
local A = CFrame.Angles
local sin, abs = math.sin, math.abs
local STILL = CFrame.new()

---------------------------------------------------------------- captured motion
type Clip = { turns: { [string]: { CFrame } }, root: { Vector3 }, times: { number } }
local STEPS: number = Motions.Steps
local TURN = 2 * math.pi

-- Reads a motion. Mirrored, left and right trade places.
local function load(name: string, mirror: boolean): Clip
	local data = Motions[name]
	local side = if mirror then -1 else 1
	local turns: { [string]: { CFrame } } = {}
	local count = if data.Times then #data.Times else STEPS
	for index, joint: string in Motions.Joints do
		local list = data.Turns[index]
		local made = table.create(count)
		for key = 1, count do
			local turn = Vector3.new(list[key * 3 - 2], list[key * 3 - 1] * side, list[key * 3] * side) / 1000
			made[key] = if turn.Magnitude > 1e-4 then CFrame.fromAxisAngle(turn.Unit, turn.Magnitude) else STILL
		end
		if mirror then
			joint = if string.sub(joint, -1) == "L" then string.sub(joint, 1, -2) .. "R" elseif string.sub(joint, -1) == "R" then string.sub(joint, 1, -2) .. "L" else joint
		end
		turns[joint] = made
	end
	local root = table.create(count)
	for key = 1, count do
		root[key] = if data.Root then Vector3.new(data.Root[key * 3 - 2] * side, data.Root[key * 3 - 1], data.Root[key * 3]) else Vector3.new(0, data.Bounce[key], 0)
	end
	return { turns = turns, root = root, times = data.Times or {} }
end

local strides: { [string]: Clip } = { Run = load("Run", false), Jog = load("Jog", false), Walk = load("Walk", false) }
local leaps = { [true] = load("Leap", true), [false] = load("Leap", false) }
local tumbles = { [true] = load("Tumble", true), [false] = load("Tumble", false) }

local function between(clip: Clip, i: number, after: number, share: number, hip: number): Pose
	local pose: Pose = {}
	for joint, list in clip.turns do
		pose[joint] = list[i]:Lerp(list[after], share)
	end
	pose.Root = CFrame.new(clip.root[i]:Lerp(clip.root[after], share) * hip)
	return pose
end

-- The pose at a point in a stride, where a whole stride is a full turn. It starts
-- with the left leg furthest forward.
local function stride(name: string, s: number, hip: number): Pose
	local place = (s / TURN) % 1 * STEPS
	local i = math.floor(place) % STEPS + 1
	return between(strides[name], i, i % STEPS + 1, place % 1, hip)
end

-- The pose at a time in a motion that is played once.
local function moment(clip: Clip, t: number, hip: number): Pose
	local times = clip.times
	local i = 1
	while i < #times - 1 and times[i + 1] <= t do
		i += 1
	end
	return between(clip, i, i + 1, math.clamp((t - times[i]) / (times[i + 1] - times[i]), 0, 1), hip)
end

-- 0 before `a`, 1 after `b` and an even curve between them.
local function ease(t: number, a: number, b: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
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

-- Nobody runs quite like anybody else.
local function owned(pose: Pose, s: number, body: any): Pose
	local own = body.own
	local beat = math.cos(s)
	pose.ArmL = A(own.X * 0.16 * beat, 0, -own.Y * 0.09) * pose.ArmL
	pose.ArmR = A(-own.X * 0.16 * beat, 0, own.Y * 0.09) * pose.ArmR
	pose.Chest = A(own.Z * 0.07, own.Y * 0.07 * beat, 0) * pose.Chest
	pose.Head = A(-own.Z * 0.05, 0, own.X * 0.05 * beat) * pose.Head
	return pose
end

function Moves.run(_, s, body)
	return owned(stride("Run", s, body.hip), s, body)
end

function Moves.jog(_, s, body)
	return owned(stride("Jog", s, body.hip), s, body)
end

function Moves.walk(_, s, body)
	return stride("Walk", s, body.hip)
end

-- Running with a flashlight held out in front.
function Moves.chase(t, s, body)
	local pose = owned(stride("Jog", s, body.hip), s, body)
	pose.ArmR = A(1.12 + sin(t * 3) * 0.1, 0, sin(t * 2.2) * 0.14)
	pose.ForeR = A(0.42, 0, 0)
	pose.HandR = STILL
	return pose
end

-- A running leap: off one foot, the other knee up and over, down on that one.
local LEAP = 0.62
local LANDED = TURN * 0.36 -- where in a stride that leaves them
function Moves.jump(_, _, body)
	-- With nobody saying how far through it is, it waits in the air to come down.
	local share = body.leap or math.min((os.clock() - body.since) / LEAP, 0.74)
	return moment(leaps[body.mirror], math.clamp(share, 0, 1), body.hip)
end

-- Feet first and leaning back, one leg out and the other tucked under its knee.
function Moves.slide(t, _, body)
	local shake = sin(t * 47) * 0.014 + sin(t * 31) * 0.012
	return { Root = CFrame.new(0, body.hip * 0.13 - body.hip, body.hip * 0.08), Body = A(1.02, 0.05, 0.03), Chest = A(0.34, 0.08, 0.03), Head = A(-0.92 - shake, 0, 0.05),
		ArmL = A(-0.35 + shake * 5, 0, -1.05), ForeL = A(0.7, 0, 0), ArmR = A(-0.1 + shake * 4, 0, 0.62), ForeR = A(0.55, 0, 0),
		LegL = A(1.6 + shake, 0, -0.04), ShinL = A(-0.16, 0, 0), FootL = A(0.12, 0, 0), LegR = A(0, -0.42, 0) * A(1.56 + shake, -1.62, 0), ShinR = A(-1.95, 0, 0), FootR = A(-0.6, 0, 0) }
end

-- Kyree's big moment. His feet spin on the spot with his arms going round, both
-- fly up, he lands on the seat of his trousers, slides along with his legs in the
-- air, looks to see who saw that, and scrambles off on hands and feet at a sprint.
local SPIN = 0.42
local SLIP = SPIN + Motions.Tumble.Times[#Motions.Tumble.Times]
local UP_AGAIN = 0.3 * TURN -- where in a stride the scramble lets go
Figure.SlipSeconds = SLIP

function Moves.slip(t, s, body)
	local now = os.clock() - (body.slipSince or body.since)
	if now >= SLIP then
		return Moves.run(t, s, body)
	end
	local side = if body.mirror then -1 else 1
	local pose: Pose
	if now < SPIN + 0.1 then
		local spin = body.spinning + (now * 3.2 + now * now * 6) * TURN
		pose = stride("Run", spin, body.hip)
		local round = now * TURN * 2.7
		pose.ArmL, pose.ArmR = A(1.2 - round, 0, -0.45), A(1.2 + math.pi - round, 0, 0.45)
		pose.ForeL, pose.ForeR, pose.HandL, pose.HandR = A(0.3, 0, 0), A(0.3, 0, 0), STILL, STILL
		local rock = ease(now, 0, SPIN)
		back(pose, -0.35 + rock * 0.6, 0, sin(now * 21) * 0.13)
		pose.Head = A(-0.3 * rock, 0, -sin(now * 21) * 0.08)
	end
	if now > SPIN then
		local fall = moment(tumbles[side < 0], now - SPIN, body.hip)
		local share = ease(now, SPIN, SPIN + 0.1)
		if share < 1 then
			for joint, turn in fall do
				fall[joint] = (pose[joint] or STILL):Lerp(turn, share)
			end
		end
		pose = fall
	end
	return pose
end

-- How much of their running speed somebody slipping has: they skid to a stop, sit
-- there, and are back at full speed by the end.
function Figure.slipSpeed(t: number): number
	local skid = 1 - 0.55 * ease(t, 0, SPIN) - 0.45 * ease(t, SPIN + 0.3, SPIN + 0.95)
	return math.max(skid, ease(t, SPIN + 1.42, SLIP - 0.1))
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

-- Cards go up in the air with both arms, and up they get to run for it.
local TOSS = 0.9
Figure.TossSeconds = TOSS
Figure.TossRelease = 0.27 -- when the cards leave the hands

-- How far somebody has got from their seat to standing and facing the way they will run.
function Figure.tossShare(t: number): number
	return ease(t, 0.3, 0.8)
end

function Moves.toss(t, s, body)
	local now = os.clock() - (body.tossSince or body.since)
	if now >= TOSS then
		return Moves.run(t, s, body)
	end
	local dip, fling, rise, go = ease(now, 0, 0.11), ease(now, 0.1, 0.27), ease(now, 0.24, 0.58), ease(now, 0.6, TOSS)
	local fallen = ease(now, 0.4, 0.75)
	-- Feet stay on the floor under the knees while the hips come up over them.
	local sat = body.seat + body.thigh
	local high = sat + (body.hip - sat) * rise
	local leg = math.acos(math.clamp((high - body.knee) / body.upper, 0, 1))
	local pose = back({ Root = CFrame.new(0, high - body.hip + sin(math.clamp((now - 0.3) / 0.35, 0, 1) * math.pi) * body.hip * 0.05, 0),
		Head = A(-0.24 - dip * 0.12 + fling * 0.62 - fallen * 0.2, 0, sin(now * 26) * 0.05 * fling),
		LegL = A(leg, 0, -0.14), LegR = A(leg, 0, 0.12), ShinL = A(-leg, 0, 0.1), ShinR = A(-leg - 0.05, 0, -0.06), FootL = A(0, 0, 0.04), FootR = A(0.05, 0, -0.06),
	}, -0.16 - dip * 0.2 + fling * 0.42 - sin(rise * math.pi) * 0.5, 0, 0)
	local up = 0.6 - dip * 0.2 + fling * 2.15 - fallen * 1.5
	local bent = 1.25 + dip * 0.2 - fling * 1.15 + fallen * 0.9
	pose.ArmL, pose.ArmR = A(up, 0, 0.06 - fling * 0.5 + fallen * 0.2), A(up + 0.12 * fling, 0, -0.04 + fling * 0.5 - fallen * 0.2)
	pose.ForeL, pose.ForeR = A(bent, 0, 0.25 * (1 - fling)), A(bent - 0.1, 0, -0.25 * (1 - fling))
	pose.HandL, pose.HandR = A(0.5 * fling * (1 - fallen), 0, 0), A(0.5 * fling * (1 - fallen), 0, 0)
	if go > 0 then
		for joint, turn in Moves.run(t, s, body) do
			pose[joint] = (pose[joint] or STILL):Lerp(turn, go)
		end
	end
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

-- Coming closer, slow and heavy, with the light held up at the shoulder.
function Moves.stalk(t, s, body)
	local pose = stride("Walk", s, body.hip)
	local beat = math.cos(s)
	-- The weight rolls over onto whichever foot is down.
	pose.Body = A(0.05, 0, -beat * 0.05) * pose.Body
	pose.Chest = A(0.02 + abs(beat) * 0.03, 0, beat * 0.075) * pose.Chest
	pose.Head = A(-0.06, sin(t * 0.9) * 0.3, 0)
	pose.ArmR, pose.ForeR, pose.HandR = A(0.8 + sin(t * 1.7) * 0.05, 0, 0.16 + sin(t * 0.9) * 0.16), A(0.72, 0, -0.1), STILL
	pose.ArmL = A(-0.1, 0, -0.16) * pose.ArmL
	pose.LegL, pose.LegR = pose.LegL * A(0, 0, -0.05), pose.LegR * A(0, 0, 0.05)
	pose.FootL, pose.FootR = pose.FootL * A(0, 0, 0.05), pose.FootR * A(0, 0, -0.05)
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
local GRIPS = { run = "LR", jog = "LR", chase = "LR", cards = "L", play = "L", phone = "R", beam = "R", stalk = "R", cheer = "LR", drive = "LR" } :: { [string]: string }
local MOODS = { shock = "Shock", trip = "Shock", slip = "Shock", toss = "Shock", slide = "Ee", stalk = "Mad", caught = "Shock", cheer = "Ee", chase = "Mad" } :: { [string]: string }
local CALM = { walk = 0.7, idle = 1, sit = 1, cards = 0.75, beam = 0.8, phone = 0.3, drive = 0.2 } :: { [string]: number }
local SEATED = { sit = true, cards = true, play = true, drive = true, cheer = true, reach = true } :: { [string]: boolean }
-- How long each takes to melt into from another move; the rest take a fifth of a second.
local MELT = { jump = 0.1, slip = 0.1, toss = 0.08 } :: { [string]: number }
-- The ones that go down to the ground or come up from it, and how firmly they are
-- held to it. Either way nothing of anybody goes under it.
local DOWN = { slide = 1, slip = 0, toss = 0, jump = 0 } :: { [string]: number }
local WORDS = { "Ah", "Ee", "Oh", "Rest", "Ah", "Oh", "Ee", "Ah", "Rest", "Ee" }

---------------------------------------------------------------- the figure

-- The model somebody is drawn from.
function Figure.look(name: string): Instance?
	local models = ReplicatedStorage:FindFirstChild("Models")
	local detailed = models and models:FindFirstChild(name)
	return if detailed and detailed:GetAttribute("Body") then detailed else crew:FindFirstChild(name)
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
	self.changed, self.since, self.before = 0, 0, ""
	self.melt = 0.2
	self.own = Vector3.new(math.random(), math.random(), math.random()) * 2 - Vector3.one -- how they differ from other runners
	self.mirror = false -- leaping off the other foot, or slipping to the other side
	self.lag = 0 -- added to `stride`, so a run goes on from the foot they came down on
	self.spinning = 0
	self.leap = nil :: number? -- how far through a jump, from 0 to 1
	self.slipSince, self.tossSince = nil :: number?, nil :: number? -- when those started, by os.clock
	self.slipSide = 1 -- which way they go down: 1 is to their right and -1 to their left
	self.slope = nil :: Vector3? -- which way is up from the grass they slip on, when it is not level
	self.reaching = nil :: Vector3? -- somewhere for the right hand to go
	self.reachShare = 1
	self.watching = nil :: any -- another figure to look at
	self.gaze = Vector2.zero
	self.seat = 1.5 -- how high the thing they sit on is (the seamless laps in models/figure.py are made for this)
	self.low = false -- under a low roof, so arms stay down
	self.items = {} :: { Item }
	self.parts, self.joints, self.rests, self.places = {}, {}, {}, {}
	self.solid = {} :: { [BasePart]: boolean } -- the pieces of the body itself, not what it carries
	self.face, self.grip, self.down = "", "", false
	self.blinkAt = os.clock() + math.random() * 4

	local look = Figure.look(name)
	assert(look, "Nobody called " .. name)
	self.look = look
	self.far, self.lookedAt = false, 0 -- too far away for small details, and when that was last checked
	self.pivot = {}
	for _, joint in JOINTS do
		self.pivot[joint[1]] = look:GetAttribute(joint[1]) :: Vector3
	end
	local pivot = self.pivot
	self.hip = pivot.Body.Y
	self.knee = pivot.ShinL.Y
	self.upper = (pivot.LegL - pivot.ShinL).Magnitude
	self.thigh = self.hip * 0.09
	self.faces, self.fists = {}, false

	self.model = Instance.new("Model")
	self.model.Name = name
	for _, part in look:GetChildren() do
		if part:IsA("BasePart") then
			local copy = part:Clone()
			local joint = part:GetAttribute("Joint") :: string
			local face, fist = part:GetAttribute("Face") :: string?, part:GetAttribute("Fist") == true
			if face then
				self.faces[face] = true
			end
			self.fists = self.fists or fist
			copy.Parent = self.model
			self.solid[copy] = joint ~= "Seat" and not face and part:GetAttribute("Fine") ~= true
			table.insert(self.items, { part = copy, joint = joint, rest = CFrame.new(-pivot[if joint == "Seat" then "Body" else joint]) * part.CFrame, face = face, fist = fist,
				open = not fist and (part.Name == "SkinHandL" or part.Name == "SkinHandR"), eye = part:GetAttribute("Eye") == true,
				sit = part:GetAttribute("Sit") == true, stand = part:GetAttribute("Stand") == true,
				fine = part:GetAttribute("Fine") == true, clear = if face or fist then 0 else part.Transparency })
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
		show = show and not (item.fine and self.far)
		if item.face or item.fist or item.open or item.sit or item.stand or item.fine then
			local clear = if show then item.clear else 1
			if item.part.Transparency ~= clear then
				item.part.Transparency = clear
			end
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
	table.insert(self.items, { part = part, joint = joint, rest = CFrame.new(-self.pivot[joint]) * rest, clear = 0 })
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

-- Moves somebody up to where nothing of them is under the ground they are on, or
-- `held` (0 to 1) of the way down to where something touches it. Pieces count as
-- boxes with well rounded corners.
local ROUND = 0.36
function Figure:settle(world: { [string]: CFrame }, at: CFrame, held: number)
	local up, lowest = at.UpVector, math.huge
	for i, joint in self.joints do
		local part = self.parts[i]
		if self.solid[part] then
			local place = world[joint] * self.rests[i]
			local size = part.Size * place:VectorToObjectSpace(up)
			local deep = size.Magnitude * ROUND + (abs(size.X) + abs(size.Y) + abs(size.Z)) * (0.5 - ROUND)
			lowest = math.min(lowest, (place.Position - at.Position):Dot(up) - deep)
		end
	end
	if lowest > 0 then
		lowest *= held
	end
	if lowest ~= 0 and abs(lowest) < 9 then
		for joint, place in world do
			world[joint] = place - up * lowest
		end
	end
end

function Figure:step(delta: number, quick: boolean?)
	local clock = os.clock()
	local now = clock + self.offset
	if self.moving ~= self.move then
		self.from = if self.moving == "" then {} else table.clone(self.pose)
		self.changed = if self.moving == "" or quick then 0 else clock
		if self.moving == "jump" or self.moving == "slip" then
			-- The run goes on from the foot that is down.
			self.lag = (if self.moving == "jump" then LANDED else UP_AGAIN) + (if self.mirror then math.pi else 0) - self.stride
		end
		self.melt = MELT[self.move] or if self.moving == "jump" or self.moving == "slip" then 0.12 else 0.2
		self.before, self.moving, self.since = self.moving, self.move, clock
		if self.move == "jump" then
			self.mirror = math.cos(self.stride + self.lag) < 0
		elseif self.move == "slip" then
			self.mirror = self.slipSide > 0
			self.spinning = self.stride + self.lag
		end
	end
	local pace = self.stride + self.lag
	local slipped = if self.move == "slip" then clock - (self.slipSince or self.since) else 0
	if slipped >= SLIP then
		-- Still told to slip after getting up: that is running.
		pace = UP_AGAIN + (if self.mirror then math.pi else 0) + (slipped - SLIP) * TURN * 2.2
		self.lag = pace - self.stride
	end
	local goal = (Moves[self.move] or Moves.idle)(now, pace, self)
	-- One move melts into the next.
	local mix = math.clamp((clock - self.changed) / self.melt, 0, 1)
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
	local at = self.at
	local slope = self.slope
	if slope and self.move == "slip" then
		-- Lying down they follow the lie of the land.
		at = at:Lerp(swing(at, Vector3.yAxis, slope.Unit), ease(slipped, SPIN + 0.1, SPIN + 0.45) * (1 - ease(slipped, SPIN + 1.5, SLIP)))
	end
	local base = at * turned("Root") * CFrame.new(pivot.Body)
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
	if DOWN[self.move] then
		self:settle(world, at, DOWN[self.move] * mix)
	elseif mix < 1 and DOWN[self.before] then
		self:settle(world, at, 0)
	end
	if self.reaching then
		self:grab(world, self.reaching, self.reachShare or 1)
	end
	self.headAt = (world.Head * CFrame.new(0, 0.4, 0)).Position

	-- Faces: talking, blinking and moods.
	local talking = clock < self.talkUntil
	local face = MOODS[self.move] or "Rest"
	if slipped > SPIN + 1.42 then
		face = "Ee"
	elseif slipped > SPIN + 0.95 then
		face = "Oh"
	end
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
	local tossed = if self.move == "toss" then clock - (self.tossSince or self.since) else TOSS
	if tossed < 0.2 then
		grip = "L"
	elseif tossed >= TOSS and self.move == "toss" then
		grip = "LR"
	end
	local down = SEATED[self.move] == true or tossed < 0.34
	local far = self.far
	if clock > self.lookedAt + 0.4 then
		self.lookedAt = clock
		local away = (workspace.CurrentCamera.CFrame.Position - self.at.Position).Magnitude
		far = away > (if far then 40 else 46)
	end
	if face ~= self.face or grip ~= self.grip or down ~= self.down or far ~= self.far then
		self.face, self.grip, self.down, self.far = face, grip, down, far
		self:refresh()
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
