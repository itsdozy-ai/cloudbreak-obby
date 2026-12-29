--!strict
-- Three cruisers pull up, and three officers get out: two big ones and a long thin one.
-- They come slowly with their flashlights up, then they run. Every card at the table goes
-- up in the air, and so does everybody else.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lines = require(ReplicatedStorage.Shared.Lines)
local Cards = require(script.Parent.Cards)
local Feedback = require(script.Parent.Feedback)
local Figure = require(script.Parent.Figure)
local Hud = require(script.Parent.Hud)
local Spades = require(script.Parent.Table)
local Talk = require(script.Parent.Talk)
local Track = require(script.Parent.Track)

local Bust = {}

-- The lake path from where it meets the pier, back the way the cars come.
local WAY = { Vector3.new(-382, 0, -190), Vector3.new(-405, 0, -132), Vector3.new(-411, 0, -114), Vector3.new(-416, 0, -87), Vector3.new(-417, 0, -30) }
local STOPS = { 70, 95, 120 } -- how far back along it each car stops
local WALK, RUN = 4.8, 21 -- studs a second
local DECK = 36 -- cards in the air

-- A place `back` studs up the path and `side` studs to the right, facing the pier.
local function place(back: number, side: number, near: number): CFrame
	local i = 1
	while i < #WAY - 1 and back > (WAY[i + 1] - WAY[i]).Magnitude do
		back -= (WAY[i + 1] - WAY[i]).Magnitude
		i += 1
	end
	local from = (WAY[i + 1] - WAY[i]).Unit -- the last stretch goes on as far as anybody asks
	local turned = from
	-- Round the bends rather than snapping at them.
	local next = WAY[i + 2]
	if next then
		local left = (WAY[i + 1] - WAY[i]).Magnitude - back
		turned = from:Lerp((next - WAY[i + 1]).Unit, 0.5 * math.clamp(1 - left / 10, 0, 1)).Unit
	end
	if i > 1 then
		turned = turned:Lerp((WAY[i] - WAY[i - 1]).Unit, 0.5 * math.clamp(1 - back / 10, 0, 1)).Unit
	end
	local at = WAY[i] + from * back
	local across = (-turned):Cross(Vector3.yAxis) * side
	local x, z = at.X + across.X, at.Z + across.Z
	local feet = Vector3.new(x, Track.ground(x, z, near), z)
	return CFrame.lookAt(feet, feet - turned)
end

---------------------------------------------------------------- the cards in the air
type Loose = { part: BasePart, at: Vector3, speed: Vector3, spin: Vector3, turn: Vector3, sway: number, flat: boolean }

local function deck(parent: Instance): { Loose }
	local list = {}
	for i = 1, DECK do
		local part = Cards.part((i * 17 - 1) % 52 + 1, parent, 0.42)
		part.CFrame = CFrame.new(0, -500, 0)
		list[i] = { part = part, at = Vector3.zero, speed = Vector3.zero, spin = Vector3.zero, turn = Vector3.zero, sway = math.random() * 6, flat = false }
	end
	return list
end

-- Thrown up out of somebody's hands, all at slightly different times.
local function throw(list: { Loose }, hands: { Vector3 })
	for i, card in list do
		local from = hands[(i - 1) % #hands + 1]
		local round = math.random() * 2 * math.pi
		local out = math.random() * 3.6
		card.at = from + Vector3.new((math.random() - 0.5) * 0.5, math.random() * 0.5, (math.random() - 0.5) * 0.5)
		card.speed = Vector3.new(math.cos(round) * out, 11 + math.random() * 7, math.sin(round) * out)
		card.spin = Vector3.new((math.random() - 0.5) * 24, (math.random() - 0.5) * 9, (math.random() - 0.5) * 24)
		card.turn = Vector3.new(math.random(), math.random(), math.random()) * 6
	end
end

-- Up fast, then down slowly, rocking from side to side the way paper does.
local function flutter(list: { Loose }, delta: number, floor: number)
	local parts, places = {}, {}
	for i, card in list do
		if not card.flat then
			local speed = card.speed
			local up = speed.Y - 32 * delta
			local drag = math.exp(-delta * 1.1)
			if up < 0 then
				up = math.max(up, -3.4)
				card.spin *= math.exp(-delta * 1.6)
			end
			card.speed = Vector3.new(speed.X * drag, up, speed.Z * drag)
			card.sway += delta * 5
			local rock = if up < 0 then math.sin(card.sway) * 2.2 else 0
			card.at += (card.speed + Vector3.new(rock, 0, math.cos(card.sway * 0.8) * (if up < 0 then 1.3 else 0))) * delta
			card.turn += card.spin * delta
			local turn = CFrame.Angles(card.turn.X, card.turn.Y, card.turn.Z)
			if card.at.Y < floor + 0.05 then
				card.flat = true
				card.at = Vector3.new(card.at.X, floor + 0.03 + i * 0.002, card.at.Z)
				turn = CFrame.Angles(0, card.turn.Y, 0) * (if i % 3 == 0 then Cards.Flat * CFrame.Angles(0, math.pi, 0) else Cards.Flat)
			end
			table.insert(parts, card.part)
			table.insert(places, CFrame.new(card.at) * turn)
		end
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- the scene
-- Runs `each` every frame for so many seconds, with how long it has been.
local function during(seconds: number, each: (t: number, delta: number) -> ())
	local from = os.clock()
	local before = from
	while os.clock() - from < seconds do
		local now = os.clock()
		each(now - from, now - before)
		before = now
		task.wait()
	end
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Needs everybody in their seats. Returns the officers, ready to give chase.
function Bust.play(kit: any): { any }
	local gazebo: CFrame, friends = kit.gazebo, kit.friends()
	local near = gazebo.Position.Y
	local cars, spots = {}, {}
	for i, back in STOPS do
		cars[i] = kit.vehicle("Cruiser")
		kit.flash(i, cars[i])
		spots[i] = place(back, 0, near) + Vector3.new(0, 0.3, 0)
	end
	Talk.ready(Lines.Police)
	Talk.ready(Lines.Freeze)
	Talk.ready(Lines.Scatter)
	Feedback.play("Siren")
	Hud.lights(0.45)
	Spades.hold(9)
	local cops = kit.officers()

	-- In they come, one behind the other, and dip on their brakes.
	local first = spots[1]
	kit.shot(CFrame.lookAt((first * CFrame.new(5.4, 3.2, -22)).Position, (first * CFrame.new(0.5, 3, 20)).Position), CFrame.lookAt((first * CFrame.new(4.2, 2.8, -17)).Position, (first * CFrame.new(-0.5, 3, 12)).Position), 3, 58)
	kit.reveal()
	local ROLL = 2.5
	during(3, function(t)
		for i, car in cars do
			local share = math.clamp((t - (i - 1) * 0.16) / ROLL, 0, 1)
			local left = (1 - share) ^ 2.2
			local back = STOPS[i] + left * 96
			local dip = if share < 1 then smooth((share - 0.45) / 0.4) * 0.026 else math.max(0, 0.026 - (t - ROLL - (i - 1) * 0.16) * 0.14)
			kit.drive(car, (place(back, 0, near) + Vector3.new(0, 0.3, 0)) * CFrame.Angles(-dip, 0, 0), -left * 60)
		end
	end)

	-- A door, and a car that sits up straight again once a big one is out of it. He comes
	-- round the front, through his own headlights.
	local function out(i: number, t: number, slow: number, low: number)
		local cop, car = cops[i], spots[i]
		local share = smooth(t / 0.75)
		local far = math.max(0, t - 0.8) * 6
		cop.move = if t < 0.25 then "sit" elseif far > 0 then "stalk" else "beam"
		cop.stride = far * 2 * math.pi / (4.3 * cop.hip / 3)
		-- Out on the side away from the gazebo, then along the car and across in front of it.
		local spot, ahead = Vector3.new(-1.6 - share * 3.1, 0, 0.2), -Vector3.zAxis
		if far > 9.4 then
			spot, ahead = Vector3.new(-4.7 + (far - 9.4), 0, -9.2), Vector3.xAxis
		elseif far > 0 then
			spot = Vector3.new(-4.7, 0, 0.2 - far)
			ahead = Vector3.new(smooth((far - 7.4) / 2), 0, -1 + smooth((far - 7.4) / 2) * 0.99).Unit
		end
		local at = car * spot
		local feet = Vector3.new(at.X, Track.ground(at.X, at.Z, near) - (1 - smooth(t / slow)) * low, at.Z)
		cop.at = CFrame.lookAt(feet, feet + car:VectorToWorldSpace(ahead))
		local lift = if share < 1 then -0.3 * (1 - share) else math.exp(-(t - 0.75) * 4) * math.sin((t - 0.75) * 15) * 0.17
		if i ~= 2 then
			kit.drive(cars[i], car * CFrame.new(0, lift, 0) * CFrame.Angles(0, 0, -lift * 0.12), 0)
		end
	end
	local shown = { false, false, false }
	local function slam(i: number, t: number, after: number)
		if t > after and not shown[i] then
			shown[i] = true
			Feedback.play("Door")
		end
	end
	kit.shot(CFrame.lookAt((first * CFrame.new(9.5, 5.4, -13)).Position, (first * CFrame.new(-2.6, 4, 0)).Position), CFrame.lookAt((first * CFrame.new(7.4, 3.2, -15.5)).Position, (first * CFrame.new(-1.6, 3.2, -8.4)).Position), 2.6, 52)
	kit.fill((first * CFrame.new(5, 6, -16)).Position, 26, 0.9)
	during(3.5, function(t)
		out(1, t - 0.15, 0.75, 1.4)
		out(3, t - 0.5, 0.75, 1.4)
		slam(1, t, 0.9)
		slam(3, t, 1.3)
	end)
	local last = spots[2]
	local low = (last * CFrame.new(9.6, 2.3, -6)).Position
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(low, (last * CFrame.new(-3.6, 3.7 + smooth((t - 0.35) / 1.1) * 3, 0.3)).Position)
	end, 46)
	kit.fill((last * CFrame.new(3, 8, -5)).Position, 24, 0.8)
	during(1.9, function(t)
		out(2, math.min(0.78, t - 0.15), 0.75, 0)
		cops[2].at *= CFrame.new(0, -3.6 * (1 - smooth((t - 0.15) / 1.35)), 0) -- there is a lot of him
		slam(2, t, 1.5)
	end)

	-- Side by side down the path with their lights up, in no hurry at all.
	Feedback.play("Radio")
	local front = 58
	local across = { 0, 4.3, -4.3 }
	local behind = { 0, 2.2, 1.4 }
	local function march(delta: number, speed: number, move: string)
		front -= speed * delta
		for i, cop in cops do
			local long = cop.hip / 3 -- long legs take fewer steps
			cop.move = move
			cop.at = place(front + behind[i], across[i], near)
			cop.stride += if move == "stalk" then delta * speed * 2 * math.pi / (4.3 * long) else delta * 2 * math.pi * 2.1 / long
		end
	end
	march(0, WALK, "stalk")
	kit.watch(function(t: number): CFrame
		local eye = place(front - 11.5 + math.min(2.5, t * 0.5), 1.8 - t * 0.35, near).Position + Vector3.new(0, 2.9, 0)
		kit.fill(eye + Vector3.new(0, 3.5, 0), 24, 1)
		return CFrame.lookAt(eye, place(front, 0, near).Position + Vector3.new(0, 4.3, 0))
	end, 56)
	local talking = true
	task.spawn(function()
		task.wait(0.9)
		Talk.scene(Lines.Police)
		talking = false
	end)
	local before = os.clock()
	while talking do
		march(os.clock() - before, WALK, "stalk")
		before = os.clock()
		task.wait()
	end

	-- Four people who have just stopped chewing.
	for _, one in friends do
		one.move = "cards"
	end
	kit.fill(nil)
	kit.shot(CFrame.lookAt((gazebo * CFrame.new(4.6, 6.2, 5.4)).Position, (gazebo * CFrame.new(-0.4, 3, -0.4)).Position), CFrame.lookAt((gazebo * CFrame.new(4.1, 5.8, 4.8)).Position, (gazebo * CFrame.new(-0.4, 3.1, -0.4)).Position), 5, 54)
	local cards = deck(kit.stage)
	talking = true
	task.spawn(function()
		Talk.scene(Lines.Freeze)
		talking = false
	end)
	before = os.clock()
	while talking do
		march(os.clock() - before, if front > 34 then WALK else 0, "stalk")
		before = os.clock()
		task.wait()
	end

	-- And now they run.
	front = math.max(front, 46)
	march(0, RUN, "chase")
	kit.watch(function(): CFrame
		local eye = place(front - 11.5, -2.6, near).Position + Vector3.new(0, 2.7, 0)
		kit.fill(eye + Vector3.new(0, 3.5, 0), 24, 1)
		return CFrame.lookAt(eye, place(front, 0, near).Position + Vector3.new(0, 4, 0))
	end, 62)
	Feedback.play("Radio")
	task.spawn(Talk.scene, Lines.Charge)
	during(1.5, function(_, delta)
		march(delta, RUN, "chase")
	end)

	-- Every card in the air, and out of there.
	kit.fill(nil)
	kit.shot(CFrame.lookAt((gazebo * CFrame.new(5.2, 5.6, 5.2)).Position, (gazebo * CFrame.new(-0.6, 3.5, -0.6)).Position), CFrame.lookAt((gazebo * CFrame.new(5.6, 5.2, 5.6)).Position, (gazebo * CFrame.new(-0.6, 4.3, -0.6)).Position), 1.4, 72)
	local everybody = { kit.hero(), friends[1], friends[2], friends[3] }
	local began = os.clock()
	local hands = {}
	for i, one in everybody do
		one.tossSince = began
		one.move = "toss"
		hands[i] = (one.at * CFrame.new(0, 4.4, -1)).Position
	end
	local thrown = false
	task.spawn(Talk.scene, Lines.Scatter)
	local GO = 17
	during(2.9, function(t, delta)
		if t > Figure.TossRelease and not thrown then
			thrown = true
			Spades.hold(0)
			throw(cards, hands)
			Feedback.play("Shuffle")
			Feedback.play("Swish")
		end
		if thrown then
			flutter(cards, delta, near)
		end
		for i, one in everybody do
			-- Round the table to the way out, those nearest to it first.
			local round = ({ 0, 3, 2, 1 })[i]
			local start = if round == 3 then -math.pi / 2 elseif round == 2 then math.pi else round * math.pi / 2
			local up = Figure.tossShare(t)
			local gone = math.max(0, t - Figure.TossSeconds * 0.8 - ({ 0, 0.12, 0.3, 0.2 })[i]) * GO
			one.stride += delta * 2 * math.pi * 2.1
			local ring = 5
			local arc = math.abs(start) * ring
			local spot: Vector3, ahead: Vector3
			if gone < arc then
				local angle = start * (1 - gone / arc)
				spot = Vector3.new(math.sin(angle), 0, math.cos(angle)) * (4.1 + up * 0.9)
				ahead = Vector3.new(-math.cos(angle) * math.sign(start), 0, math.sin(angle) * math.sign(start))
			else
				spot, ahead = Vector3.new(0, 0, 4.1 + up * 0.9 + gone - arc), Vector3.zAxis
			end
			local seat = Spades.seat(i)
			local feet = gazebo * spot
			local x, z = feet.X, feet.Z
			feet = Vector3.new(x, if spot.Z > 7 then Track.ground(x, z, near) else near, z)
			local run = CFrame.lookAt(feet, feet + gazebo:VectorToWorldSpace(ahead))
			one.at = seat:Lerp(run, up)
		end
	end)
	kit.cut()
	for _, one in everybody do
		one.tossSince = nil
	end
	for _, card in cards do
		card.part:Destroy()
	end
	return cops
end

return Bust
