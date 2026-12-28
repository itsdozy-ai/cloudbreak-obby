--!strict
-- The run for the ride. You run by yourself; left and right change lanes and take
-- corners, and you jump or slide past whatever is in the way. Trip once and the
-- cops are right behind you. Trip again before you shake them and it is over.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Lines = require(ReplicatedStorage.Shared.Lines)
local Feedback = require(script.Parent.Feedback)
local Hud = require(script.Parent.Hud)
local Obstacles = require(script.Parent.Obstacles)
local Talk = require(script.Parent.Talk)
local Track = require(script.Parent.Track)

local Chase = {}

export type People = { you: any, friends: { any }, cops: { any } }
export type Result = { ok: boolean, reason: string, time: number, cards: number }

local C = Config.Chase
local ACTIONS = "ChaseMove"
local GRAVITY, LEAP = 82, 27
local CALL = 40 -- how far ahead of a corner it is called out, and you can take it
local SLIDE = 0.68
local PIER = 58 -- the first stretch is narrow
local SOUTH = Vector3.new(-0.39, 0, 0.92) -- the way the cops come from, down the lake path

type Card = { at: number, lane: number, up: number, part: BasePart, base: CFrame, taken: boolean }

local running = false
local people: People
local folder: Folder
local obstacles: { Obstacles.Obstacle } = {}
local cards: { Card } = {}
local turns: { Track.Turn } = {}
local finished: BindableEvent = Instance.new("BindableEvent")

local s, x, y, rise = 0, 0, 0, 0 -- how far along, how far right, how high, and rising how fast
local lane = 0
local slideUntil, jumpWanted = 0, 0
local stumble = 0 -- seconds left of recovering your feet
local danger = 0 -- seconds until the cops fall back
local gap = C.Gap
local safeUntil = 0
local elapsed, collected = 0, 0
local turnIndex, turned, hinted = 1, false, false
local taught: { [string]: number } = {}
local zone = 0
local heading = Vector3.new(0, 0, -1)
local eye: CFrame
local shake = 0
local nextShout = 0

local function press(what: string)
	if not running then
		return
	end
	local now = os.clock()
	if what == "Left" or what == "Right" then
		local side = if what == "Left" then -1 else 1
		local turn = turns[turnIndex]
		if turn and not turned and s > turn.at - CALL and side == turn.side then
			turned = true
			Feedback.play("Swish")
			Hud.hint("NICE", 0.35)
			return
		end
		local wanted = math.clamp(lane + side, -1, 1)
		if wanted ~= lane then
			lane = wanted
			Feedback.play("Swish")
		end
	elseif what == "Jump" then
		jumpWanted = now + 0.16
		slideUntil = 0
	elseif what == "Slide" then
		slideUntil = now + SLIDE
		if y > 0.2 then
			rise = -46
		end
		Feedback.play("Swish")
	end
end

local KEYS = {
	[Enum.KeyCode.A] = "Left", [Enum.KeyCode.Left] = "Left", [Enum.KeyCode.DPadLeft] = "Left", [Enum.KeyCode.ButtonL1] = "Left",
	[Enum.KeyCode.D] = "Right", [Enum.KeyCode.Right] = "Right", [Enum.KeyCode.DPadRight] = "Right", [Enum.KeyCode.ButtonR1] = "Right",
	[Enum.KeyCode.W] = "Jump", [Enum.KeyCode.Up] = "Jump", [Enum.KeyCode.Space] = "Jump", [Enum.KeyCode.ButtonA] = "Jump", [Enum.KeyCode.DPadUp] = "Jump",
	[Enum.KeyCode.S] = "Slide", [Enum.KeyCode.Down] = "Slide", [Enum.KeyCode.C] = "Slide", [Enum.KeyCode.ButtonB] = "Slide", [Enum.KeyCode.ButtonX] = "Slide", [Enum.KeyCode.DPadDown] = "Slide",
} :: { [Enum.KeyCode]: string }

-- One push of the stick or one swipe is one move.
local stickReady = true
local swipes: { [InputObject]: Vector3 } = {}
UserInputService.InputChanged:Connect(function(input)
	if not running then
		return
	end
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		local at = input.Position
		if math.max(math.abs(at.X), math.abs(at.Y)) < 0.35 then
			stickReady = true
		elseif stickReady and math.max(math.abs(at.X), math.abs(at.Y)) > 0.6 then
			stickReady = false
			press(if math.abs(at.X) > math.abs(at.Y) then (if at.X < 0 then "Left" else "Right") else (if at.Y > 0 then "Jump" else "Slide"))
		end
	elseif swipes[input] then
		local moved = input.Position - swipes[input]
		if moved.Magnitude > 34 then
			swipes[input] = nil
			press(if math.abs(moved.X) > math.abs(moved.Y) then (if moved.X < 0 then "Left" else "Right") else (if moved.Y < 0 then "Jump" else "Slide"))
		end
	end
end)
UserInputService.InputBegan:Connect(function(input)
	if running and input.UserInputType == Enum.UserInputType.Touch then
		swipes[input] = input.Position
	end
end)
UserInputService.InputEnded:Connect(function(input)
	swipes[input] = nil
end)

local function finish(ok: boolean, reason: string)
	if not running then
		return
	end
	running = false
	ContextActionService:UnbindAction(ACTIONS)
	Hud.meter(nil)
	Hud.lights(if ok then 0 else 0.8)
	Feedback.loop("Steps", 0)
	Feedback.loop("Heart", 0)
	finished:Fire({ ok = ok, reason = reason, time = elapsed, cards = collected } :: Result)
end

local function trip(reason: string)
	local now = os.clock()
	if now < safeUntil then
		return
	end
	safeUntil = now + 1.1
	Feedback.play("Trip")
	shake = 0.5
	if danger > 0 then
		finish(false, reason)
		return
	end
	stumble = 0.6
	danger = C.Recover
	Talk.chat(tostring(math.random(3)), Talk.pick(Lines.Run.Trip), 2, true)
end

local WHY = {
	Cruiser = "You ran into a cop car", Car = "You ran into a parked car", Goose = "The goose got you", Branch = "A branch got you", Tape = "You ran into the tape",
	GateArm = "The gate got you", Mower = "You ran into a mower", Statue = "You ran into a birdbath", Trash = "You ran into a trash can", Recycling = "You ran into a recycling bin",
} :: { [string]: string }

local TEACH = {
	low = { "JUMP!", "A or stick up to jump", "Space or W to jump", "Swipe up to jump" },
	high = { "SLIDE!", "B or stick down to slide", "S or Down to slide", "Swipe down to slide" },
	wall = { "MOVE OVER!", "Left stick to change lanes", "A and D to change lanes", "Swipe sideways to change lanes" },
} :: { [string]: { string } }

-- Checks what is under your feet and in your face right now.
local function meet(before: number)
	local reach = stumble > 0
	for _, o in obstacles do
		if not o.passed then
			local away = o.at - o.long - s
			if away < 40 and away > 28 and o.lanes[lane] and (taught[o.kind] or 0) < 2 then
				taught[o.kind] = (taught[o.kind] or 0) + 1
				local words = TEACH[o.kind]
				Hud.hint(words[1], 0.9)
				Hud.prompt(words[2], words[3], words[4], 2)
			end
			if o.name == "Goose" and not o.honked and away < 46 then
				o.honked = true
				Feedback.play("Honk")
				if math.random() < 0.5 then
					Talk.chat("Raman" == Talk.you and "1" or "Raman", Talk.pick(Lines.Run.Goose), 3)
				end
			end
			if s >= o.at - o.long and before <= o.at + o.long then
				local inLane = false
				for which in o.lanes do
					inLane = inLane or math.abs(x - which * C.Lane) < C.Lane * 0.55
				end
				local hit = inLane
				if o.kind == "low" then
					hit = inLane and y < o.tall * 0.72
				elseif o.kind == "high" then
					hit = inLane and os.clock() > slideUntil
				end
				if hit and not reach then
					o.passed = true
					trip(WHY[o.name] or "You tripped")
					return
				end
			end
			if s > o.at + o.long then
				o.passed = true
			end
		end
	end
	for _, card in cards do
		if not card.taken and math.abs(card.at - s) < 2.2 and math.abs(x - card.lane * C.Lane) < 2.2 and math.abs(y - card.up) < 3.4 then
			card.taken = true
			card.part.Transparency = 1
			for _, child in card.part:GetChildren() do
				child:Destroy()
			end
			collected += 1
			Feedback.play("Card")
		end
	end
end

local function corners()
	local turn = turns[turnIndex]
	if not turn then
		return
	end
	if not hinted and s > turn.at - CALL then
		hinted = true
		Hud.hint(if turn.side > 0 then "TURN RIGHT  >" else "<  TURN LEFT", 1.5)
		Feedback.play("Pop")
	end
	if s > turn.at + 3 then
		if not turned then
			trip("You missed the turn")
		end
		turnIndex += 1
		turned, hinted = false, false
	end
end

-- How fast legs turn over: about two strides a second, a little more when flat out.
local function pace(speed: number): number
	return 2 * math.pi * math.clamp(1.9 + (speed - C.StartSpeed) * 0.05, 1.2, 2.6)
end

-- Friends run just outside your lanes, a little ahead; the cops spread out behind.
local function flank(i: number, ahead: number): number
	local side = ({ -1, 1, -1 })[i]
	local wide = math.clamp((s + ahead - PIER) / 30, 0, 1)
	return side * (1.4 + wide * (6.2 + (i % 2) * 0.8))
end

-- Everybody goes round the car that blocks the road, on the side that is open.
local function around(at: number, side: number): number
	for _, o in obstacles do
		if o.name == "Cruiser" then
			local near = 1 - math.clamp((math.abs(o.at - at) - 8) / 22, 0, 1)
			if near > 0 and side * (if o.lanes[1] then 1 else -1) > 0 then
				near = near * near * (3 - 2 * near)
				return side + ((if o.lanes[1] then -6.6 else 6.6) - side) * near
			end
		end
	end
	return side
end

local function crowd(delta: number, speed: number)
	for i, friend in people.friends do
		local ahead = ({ 9, 15, 21 })[i] * (1 + math.sin(os.clock() * 0.4 + i) * 0.12) + math.max(0, PIER - s) * 0.12
		local at = math.min(Track.run.total - 2, s + ahead)
		local hop = 0
		for _, o in obstacles do
			local away = o.at - at
			if o.lanes[-1] and o.lanes[1] and math.abs(away) < 9 then
				if o.kind == "low" then
					hop = math.max(hop, 4.4 * (1 - (away / 9) ^ 2))
				elseif o.kind == "high" and math.abs(away) < 7 then
					hop = -1
				end
			end
		end
		friend.move = if hop < 0 then "slide" elseif hop > 0.5 then "jump" else "run"
		friend.stride += delta * pace(speed) * (0.97 + i * 0.02)
		friend.at = Track.at(Track.run, at, around(at, flank(i, ahead))) * CFrame.new(0, math.max(0, hop), 0)
		friend:step(delta)
	end
	for i, cop in people.cops do
		local at = s - gap - ({ 0, 5, 9 })[i]
		cop.move = "chase"
		cop.stride += delta * pace(speed) * (0.95 + i * 0.02)
		local side = ({ 0, -4.6, 4.6 })[i] * math.clamp((at - PIER) / 30, 0.25, 1)
		if at < PIER + 4 then
			-- They come up the lake path while you come down the pier.
			local corner = Track.at(Track.run, PIER + 4).Position + SOUTH * (PIER + 4 - at) + Vector3.new(({ 0, -4, 4 })[i], 0, 0)
			local feet = Vector3.new(corner.X, Track.ground(corner.X, corner.Z, corner.Y), corner.Z)
			cop.at = CFrame.lookAt(feet, feet - SOUTH)
		else
			cop.at = Track.at(Track.run, at, around(at, side + x * 0.5))
		end
		cop:step(delta)
	end
end

local ZONES = { { 0, "Lake" }, { 0.36, "Street" }, { 0.46, "Court" }, { 0.64, "Bridge" }, { 0.9, "Gate" } } :: { { any } }
local function chatter()
	local now = os.clock()
	local share = s / Track.run.total
	if ZONES[zone + 1] and share >= ZONES[zone + 1][1] then
		zone += 1
		Talk.chat(tostring(math.random(3)), Talk.pick(Lines.Run[ZONES[zone][2]]), 3)
		nextShout = now + 7
	elseif now > nextShout then
		nextShout = now + 9 + math.random() * 5
		Talk.chat("Officer", Talk.pick(Lines.Chasing), 3)
	end
end

function Chase.step(delta: number)
	-- Opening the Roblox menu stops the clock; nobody gets caught while they are away.
	if not running or GuiService.MenuIsOpen then
		return
	end
	elapsed += delta
	local now = os.clock()
	local share = s / Track.run.total
	local top = C.StartSpeed + (C.TopSpeed - C.StartSpeed) * share
	local speed = top * (if stumble > 0 then 0.5 else 1)
	stumble = math.max(0, stumble - delta)
	local before = s
	s += speed * delta

	-- Up and down
	if jumpWanted > now and y <= 0.05 then
		jumpWanted = 0
		rise = LEAP
		Feedback.play("Jump")
	end
	rise -= GRAVITY * delta
	y += rise * delta
	if y <= 0 then
		y, rise = 0, 0
	end
	-- Side to side. The pier is narrower than the paths.
	local narrow = math.clamp((s - PIER + 26) / 26, 0.42, 1)
	x += (lane * C.Lane * narrow - x) * math.min(1, delta * 13)

	-- How close they are
	if danger > 0 then
		danger -= delta
		if danger <= 0 then
			Talk.chat(tostring(math.random(3)), Talk.pick(Lines.Run.Clean), 3)
		end
	end
	local wanted = if danger > 0 then C.CloseGap + (1 - danger / C.Recover) ^ 3 * 14 else C.Gap
	gap += (wanted - gap) * math.min(1, delta * (if wanted < gap then 5 else 1.2))

	corners()
	if running then
		meet(before)
	end
	if not running then
		return -- caught, and the ending has already started moving people
	end
	chatter()

	local you = people.you
	you.move = if stumble > 0 then "trip" elseif now < slideUntil then "slide" elseif y > 0.4 then "jump" else "run"
	you.stride += delta * pace(speed)
	local ground = Track.at(Track.run, s, x)
	you.at = ground * CFrame.new(0, y, 0)
	you:step(delta)
	crowd(delta, speed)

	for _, card in cards do
		if not card.taken and card.at > s - 10 and card.at < s + 120 then
			card.part.CFrame = card.base * CFrame.Angles(0, now * 3 + card.at, 0) * CFrame.Angles(math.rad(78), 0, 0)
		end
	end
	for _, o in obstacles do
		if o.name == "Goose" and o.at > s - 5 and o.at < s + 70 then
			o.model:PivotTo(o.base * CFrame.new(math.sin(now * 3) * 0.7, math.abs(math.sin(now * 9)) * 0.3, 0) * CFrame.Angles(0, math.sin(now * 3) * 0.7 + math.pi, 0))
		end
	end

	-- The camera follows from behind and leans into corners.
	local facing = Track.heading(Track.run, math.min(Track.run.total, s + 5))
	heading = heading:Lerp(facing, math.min(1, delta * 5.5)).Unit
	local feet = ground.Position
	local side = heading:Cross(Vector3.yAxis)
	local from = feet - heading * 13.5 + Vector3.new(0, 8.6 + y * 0.35, 0) - side * x * 0.35
	local look = feet + heading * 13 + Vector3.new(0, 1.8, 0) - side * x * 0.3
	shake = math.max(0, shake - delta * 1.4)
	if shake > 0 and not GuiService.ReducedMotionEnabled then
		from += Vector3.new(math.noise(now * 22, 0) * shake * 1.6, math.noise(0, now * 22) * shake * 1.6, 0)
	end
	eye = CFrame.lookAt(from, look)

	local close = math.clamp(1 - (gap - C.CloseGap) / (C.Gap - C.CloseGap), 0, 1)
	Hud.lights(close * 0.8)
	Feedback.loop("Heart", if close > 0.25 then close * 0.8 else 0, 1.2)
	Feedback.loop("Steps", if y > 0.2 or now < slideUntil then 0.02 else 0.5, 1.3 + share * 0.5)
	Hud.meter(s / Track.run.total, 0.02 + gap / C.Gap * 0.1, collected)
	if running and s >= Track.run.total - 10 then
		finish(true, "")
	end
end

-- Clears whatever is standing near you, so the ending has room.
function Chase.tidy()
	for _, o in obstacles do
		if math.abs(o.at - s) < 32 then
			o.model:Destroy()
			o.passed = true
		end
	end
	for _, card in cards do
		if math.abs(card.at - s) < 32 then
			card.part.Transparency = 1
		end
	end
end

function Chase.eye(): CFrame
	return eye
end

-- Sets everything out, ready to go. The people should already exist.
function Chase.prepare(cast: People, parent: Instance)
	Chase.clear()
	people = cast
	folder = Instance.new("Folder")
	folder.Name = "Chase"
	folder.Parent = parent
	Track.measure(Track.run, C.Lane)
	turns = Track.turns(Track.run)
	local spots
	obstacles, spots = Obstacles.lay(turns, folder)
	cards = {}
	for _, spot in spots do
		local part = Instance.new("Part")
		part.Name = "LooseCard"
		part.Size = Vector3.new(1.1, 0.1, 1.5)
		part.Color = Color3.fromRGB(226, 218, 196)
		part.Material = Enum.Material.Neon
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		local base = Track.at(Track.run, spot.at, spot.lane * C.Lane) * CFrame.new(0, 2.2 + spot.up, 0)
		part.CFrame = base * CFrame.Angles(math.rad(78), 0, 0)
		part.Parent = folder
		table.insert(cards, { at = spot.at, lane = spot.lane, up = spot.up, part = part, base = base, taken = false })
	end
	s, x, y, rise, lane = 9, 0, 0, 0, 0
	slideUntil, jumpWanted, stumble, danger, gap, safeUntil, collected, elapsed = 0, 0, 0, 0, C.Gap, 0, 0, 0
	turnIndex, turned, hinted, zone, shake = 1, false, false, 0, 0
	heading = Track.heading(Track.run, s + 5)
	nextShout = os.clock() + 5
end

-- Runs the chase and waits for how it ends.
function Chase.go(): Result
	running = true
	Chase.step(0)
	ContextActionService:BindActionAtPriority(ACTIONS, function(_, state, input)
		if state == Enum.UserInputState.Begin then
			press(KEYS[input.KeyCode])
		end
		return Enum.ContextActionResult.Sink
	end, false, 3500, table.unpack((function()
		local keys = {}
		for key in KEYS do
			table.insert(keys, key)
		end
		return keys
	end)()))
	Talk.chat(tostring(math.random(3)), Talk.pick(Lines.Run.Start), 1, true)
	return finished.Event:Wait()
end

function Chase.clear()
	if folder then
		folder:Destroy()
	end
	obstacles, cards = {}, {}
end

return Chase
