--!strict
-- The run for the ride. You run by yourself and follow the path round its corners; you
-- can go anywhere across it, and jump or slide past whatever is in the way. Trip once and the
-- cops are right behind you. Trip again before you shake them and it is over.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Lines = require(ReplicatedStorage.Shared.Lines)
local Cards = require(script.Parent.Cards)
local Feedback = require(script.Parent.Feedback)
local Figure = require(script.Parent.Figure)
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
local AIRTIME = 2 * LEAP / GRAVITY
local CALL = 44 -- how far ahead of a corner it is called out
local WIDE = 4.7 -- how far out you can go either way
local ACROSS = 15 -- how fast you go sideways, in studs a second
local TALL, LOW = 5.1, 2.3 -- how high you are, running and sliding
local SLIDE = 0.68
local PIER = 58 -- the first stretch is narrow
local SOUTH = Vector3.new(-0.39, 0, 0.92) -- the way the cops come from, down the lake path

type Card = { at: number, lane: number, up: number, part: BasePart, base: CFrame, taken: boolean, number: number, special: string? }

local running = false
local people: People
local folder: Folder
local obstacles: { Obstacles.Obstacle } = {}
local cards: { Card } = {}

-- What is drawn on a card stays in sight when the card itself is clear, so it goes too.
local function hide(card: BasePart)
	card.Transparency = 1
	card:ClearAllChildren()
end
local turns: { Track.Turn } = {}
local finished: BindableEvent = Instance.new("BindableEvent")

local s, x, y, rise = 0, 0, 0, 0 -- how far along, how far right, how high, and rising how fast
local aim = 0 -- how far right you are heading for
local held = { Left = false, Right = false }
local push = 0 -- the stick, from -1 to 1
local feetWere: Vector3? = nil
local slideUntil, jumpWanted = 0, 0
local stumble = 0 -- seconds left of recovering your feet
local danger = 0 -- seconds until the cops fall back
local gap = C.Gap
local safeUntil = 0
local elapsed, collected = 0, 0
local turnIndex, hinted = 1, false
local taught: { [string]: number } = {}
local zone = 0
local heading = Vector3.new(0, 0, -1)
local eye: CFrame
local shake = 0
local nextShout = 0

-- Kyree always loses his footing coming out of the same corner, the one with a hill
-- right beside it, and goes down on the grass. It costs nobody the run.
local CLUMSY, CORNER, BANK = "Kyree", 2, 7.2
local LANDS = 0.85 -- seconds in when he hits the ground
local WATCH = 14 -- the cops stop this far off, to look
local slip: number? = nil -- seconds since his feet went
local slipped, landed = false, false
local slipFrom = 0 -- how far right he was
local lead = 0 -- how far your friends got ahead, or he fell behind
type Clod = { part: BasePart, at: Vector3, speed: Vector3, life: number }
local clods: { Clod } = {}

local function ease(t: number, a: number, b: number): number
	local share = math.clamp((t - a) / (b - a), 0, 1)
	return share * share * (3 - 2 * share)
end

-- How far onto the bank he is, from 0 to 1.
local function onBank(t: number): number
	return ease(t, 0.2, 0.95) * (1 - ease(t, 1.75, Figure.SlipSeconds))
end

-- The grass under somebody on the bank, and which way is up from it.
local function lie(at: CFrame, share: number): (CFrame, Vector3)
	local function high(x2: number, z2: number): Vector3
		local p = (at * CFrame.new(x2, 0, z2)).Position
		return Vector3.new(p.X, Track.ground(p.X, p.Z, at.Y), p.Z)
	end
	local up = (high(0, 1.4) - high(0, -1.4)):Cross(high(1.4, 0) - high(-1.4, 0)).Unit
	return at + Vector3.new(0, (high(0, 0).Y - at.Y) * math.min(1, share * 2), 0), if up.Y < 0 then -up else up
end

-- Bits of grass and dirt that fly up where he lands.
local function splash(at: Vector3)
	for i = 1, 16 do
		local part = Instance.new("Part")
		local size = 0.1 + math.random() * 0.2
		part.Size = Vector3.new(size, size * 0.7, size * 1.3)
		part.Color = if i % 3 == 0 then Color3.fromRGB(92, 72, 48) else Color3.fromRGB(74 + i * 2, 112, 48)
		part.Material = if i % 3 == 0 then Enum.Material.Ground else Enum.Material.Grass
		part.Anchored, part.CanCollide, part.CanQuery, part.CastShadow = true, false, false, false
		part.Parent = folder
		local round = i / 16 * 2 * math.pi
		table.insert(clods, { part = part, at = at, speed = Vector3.new(math.cos(round) * (2 + math.random() * 5), 6 + math.random() * 8, math.sin(round) * (2 + math.random() * 5)), life = 1.1 })
	end
end

local function press(what: string)
	if not running then
		return
	end
	local now = os.clock()
	if what == "Left" or what == "Right" then
		-- One swipe is one lane over.
		aim = math.clamp(aim + (if what == "Left" then -C.Lane else C.Lane), -WIDE, WIDE)
		Feedback.play("Swish")
	elseif slip and people.you.name == CLUMSY then
		return -- too busy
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

-- Pushing the stick sideways steers, as far as you push it. Up and down, and swipes,
-- are one move each.
local stickReady = true
local swipes: { [InputObject]: Vector3 } = {}
UserInputService.InputChanged:Connect(function(input)
	if not running then
		return
	end
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		local at = input.Position
		push = if math.abs(at.X) > 0.22 then math.clamp((math.abs(at.X) - 0.22) / 0.6, 0, 1) * math.sign(at.X) else 0
		if math.abs(at.Y) < 0.4 then
			stickReady = true
		elseif stickReady and math.abs(at.Y) > 0.7 and math.abs(at.Y) > math.abs(at.X) then
			stickReady = false
			press(if at.Y > 0 then "Jump" else "Slide")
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
	safeUntil = now + 1.7
	Feedback.play("Trip")
	Hud.hint(string.upper(reason), 1.1)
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
	Barrier = "The barrier got you", Boxes = "You tripped on somebody's boxes", BallRack = "You ran into the ball rack", Cooler = "You tripped on a cooler", Log = "You tripped on a log", Bench = "You tripped on a bench",
	Tires = "You tripped on some tires", Bags = "You tripped on trash bags", Cones = "You tripped on a cone", Wheelbarrow = "You tripped on a wheelbarrow",
	TireStack = "You ran into a stack of tires", Drum = "You ran into a barrel", Birdbath = "You ran into a birdbath", Grill = "You ran into a grill", Cart = "You ran into a shopping cart",
} :: { [string]: string }

local TEACH = {
	low = { "JUMP!", "A or stick up to jump", "Space or W to jump", "Swipe up to jump" },
	high = { "SLIDE!", "B or stick down to slide", "S or Down to slide", "Swipe down to slide" },
	wall = { "MOVE OVER!", "Left stick to go round it", "Hold A or D to go round it", "Swipe sideways to go round it" },
} :: { [string]: { string } }

-- Checks what you are touching, all the way from where your feet were to where they are.
local function meet(feet: Vector3)
	local was = feetWere or feet
	feetWere = feet
	local tall = if os.clock() < slideUntil then LOW else TALL
	for _, o in obstacles do
		local away = o.at - s
		if not o.passed then
			if away < 44 and away > 30 and x > o.left - 1 and x < o.right + 1 and (taught[o.kind] or 0) < 2 then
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
			if math.abs(away) < o.long + 5 and stumble <= 0 and os.clock() > safeUntil then
				local steps = math.max(1, math.ceil((feet - was).Magnitude / 0.5))
				for i = 1, steps do
					if Obstacles.touches(o, was:Lerp(feet, i / steps), tall) then
						o.passed = true
						trip(WHY[o.name] or "You tripped")
						return
					end
				end
			end
			if away < -o.long - 5 then
				o.passed = true
			end
		end
	end
	for _, card in cards do
		if not card.taken and math.abs(card.at - s) < 2.2 and math.abs(x - card.lane * C.Lane) < 2.2 and math.abs(y - card.up) < 3.4 then
			card.taken = true
			hide(card.part)
			collected += if card.special == "Gold" then 5 elseif card.special == "Goose" then 3 else 1
			Feedback.play("Card")
			Hud.card(card.number, card.special)
			if card.special == "Joker" then
				-- The joker trips up the cops: they fall right back.
				Feedback.play("Pop")
				danger = 0
				gap = math.max(gap, C.Gap * 1.5)
				Hud.hint("JOKER! COPS FALL BACK", 1.2)
			elseif card.special == "Goose" then
				Feedback.play("Honk")
			elseif card.special then
				Feedback.play("Pop")
			end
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
		Hud.hint(if turn.side > 0 then "RIGHT TURN  >" else "<  LEFT TURN", 1.1)
	end
	if s > turn.at + 3 then
		turnIndex += 1
		hinted = false
	end
end

-- How fast legs turn over: about two strides a second, a little more when flat out.
local function pace(speed: number): number
	return 2 * math.pi * math.clamp(1.9 + (speed - C.StartSpeed) * 0.05, 1.2, 2.6)
end

-- Beside the path the land goes up and down by itself. This puts somebody on it, without
-- a jolt where the path stops.
local function settle(figure: any, at: CFrame, delta: number): CFrame
	local high = Track.ground(at.X, at.Z, at.Y)
	local was = figure.high or high
	figure.high = if math.abs(was - high) > 4 then high else was + (high - was) * math.min(1, delta * 16)
	return at + Vector3.new(0, figure.high - at.Y, 0)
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
		local clumsy = friend.name == CLUMSY
		local ahead = ({ 9, 15, 21 })[i] * (1 + math.sin(os.clock() * 0.4 + i) * 0.12) + math.max(0, PIER - s) * 0.12
		if people.you.name == CLUMSY then
			ahead += lead -- they get away from you while you are down
		elseif clumsy then
			ahead -= lead
		end
		local at = math.min(Track.run.total - 2, s + ahead)
		if clumsy and slip then
			local out = onBank(slip)
			local bank, up = lie(Track.at(Track.run, at, slipFrom + (BANK - slipFrom) * out), out)
			friend.move, friend.slope, friend.slipSince = "slip", up, os.clock() - slip
			friend.stride += delta * pace(speed)
			friend.at = bank
			friend:step(delta)
			continue
		end
		local hop = 0
		friend.leap = nil
		for _, o in obstacles do
			local away = o.at - at
			if o.lanes[-1] and o.lanes[1] and math.abs(away) < 9 then
				if o.kind == "low" then
					hop = math.max(hop, 3.3 * (1 - (away / 9) ^ 2))
					friend.leap = (9 - away) / 18
				elseif o.kind == "high" and math.abs(away) < 7 then
					hop = -1
				end
			end
		end
		friend.move = if hop < 0 then "slide" elseif hop > 0.4 then "jump" else "run"
		friend.stride += delta * pace(speed) * (0.97 + i * 0.02)
		friend.at = settle(friend, Track.at(Track.run, at, around(at, flank(i, ahead))), delta) * CFrame.new(0, math.max(0, hop), 0)
		friend:step(delta)
	end
	for i, cop in people.cops do
		local at = s - gap - ({ 0, 5, 9 })[i]
		-- Even they stop to look when somebody goes down like that.
		local staring = slip ~= nil and people.you.name == CLUMSY and gap <= WATCH + 0.5 and slip < 2.1
		cop.move = if staring then "beam" else "chase"
		cop.stride += if staring then 0 else delta * pace(speed) * (0.95 + i * 0.02)
		local side = ({ 0, -4.6, 4.6 })[i] * math.clamp((at - PIER) / 30, 0.25, 1)
		if at < PIER + 4 then
			-- They come up the lake path while you come down the pier.
			local corner = Track.at(Track.run, PIER + 4).Position + SOUTH * (PIER + 4 - at) + Vector3.new(({ 0, -4, 4 })[i], 0, 0)
			local feet = Vector3.new(corner.X, Track.ground(corner.X, corner.Z, corner.Y), corner.Z)
			cop.at = CFrame.lookAt(feet, feet - SOUTH)
		else
			cop.at = settle(cop, Track.at(Track.run, at, around(at, side + x * 0.5)), delta)
		end
		cop:step(delta)
	end
end

local told = false -- about the car with no gas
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
	local mine = people.you.name == CLUMSY
	local lost = 0
	if slip then
		slip += delta
		lost = top * (1 - Figure.slipSpeed(slip)) * delta
		if mine then
			speed = top * Figure.slipSpeed(slip)
			safeUntil, stumble = math.max(safeUntil, now + 1.2), 0
			gap = math.max(math.min(gap, WATCH), gap - lost)
		end
		lead = math.min(if mine then 24 else 30, lead + lost * (if mine then 0.7 else 0.55))
		if slip > LANDS and not landed then
			landed = true
			Feedback.play("Flop")
			local who = if mine then people.you else nil
			for _, friend in people.friends do
				who = if friend.name == CLUMSY then friend else who
			end
			if who then
				splash(who.at.Position + Vector3.new(0, 0.3, 0))
			end
			if mine then
				shake = 0.35
			end
		end
		if slip >= Figure.SlipSeconds then
			slip = nil
			if mine then
				aim = slipFrom
			end
		end
	else
		lead = math.max(0, lead - delta * 7) -- everybody ends up back together
	end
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
	local steer = if push ~= 0 then push else (if held.Right then 1 else 0) - (if held.Left then 1 else 0)
	aim = math.clamp(aim + steer * ACROSS * delta, -WIDE, WIDE)
	x += (aim * narrow - x) * math.min(1, delta * 14)
	if not slipped and turns[CORNER] and y <= 0.05 and danger <= 0 then
		local at = s
		if not mine then
			for i, friend in people.friends do
				at = if friend.name == CLUMSY then s + ({ 9, 15, 21 })[i] else at
			end
		end
		if at > turns[CORNER].at + 4 then
			slipped, landed, slip = true, false, 0
			slipFrom = if mine then x else 2
			slideUntil, jumpWanted = 0, 0
			Feedback.play("Slip")
			Hud.hint("WHOOPS!", 1)
			task.spawn(Talk.scene, if mine then Lines.Slip else Lines.SlipFriend)
			for _, friend in people.friends do
				friend.slipSide = 1
			end
			people.you.slipSide = 1
		end
	end
	local out = if slip and mine then onBank(slip) else 0
	if slip and mine then
		x = slipFrom + (BANK - slipFrom) * out
	end

	-- How close they are
	if danger > 0 then
		danger -= delta
		if danger <= 0 then
			Talk.chat(tostring(math.random(3)), Talk.pick(Lines.Run.Clean), 3)
		end
	end
	local wanted = if slip and mine then gap elseif danger > 0 then C.CloseGap + (1 - danger / C.Recover) ^ 3 * 14 else C.Gap
	gap += (wanted - gap) * math.min(1, delta * (if wanted < gap then 5 else 1.2))

	corners()
	local ground = Track.at(Track.run, s, x)
	local up: Vector3? = nil
	if out > 0 then
		ground, up = lie(ground, out)
	end
	meet(ground.Position + Vector3.new(0, y, 0))
	if not running then
		return -- caught, and the ending has already started moving people
	end
	chatter()

	local you = people.you
	you.move = if slip and mine then "slip" elseif stumble > 0 then "trip" elseif now < slideUntil then "slide" elseif y > 0.4 then "jump" else "run"
	you.stride += delta * pace(speed)
	you.leap = if y > 0 then math.clamp((LEAP - rise) / GRAVITY / AIRTIME, 0, 1) else nil
	you.at = ground * CFrame.new(0, y, 0) * CFrame.Angles(0, if slip and mine then 0 else -(aim * narrow - x) * 0.16, 0) -- turned the way you are going
	if slip and mine then
		you.slope, you.slipSince = up, now - slip
	end
	you:step(delta)
	crowd(delta, speed)

	for _, card in cards do
		if not card.taken and card.at > s - 10 and card.at < s + 120 then
			card.part.CFrame = card.base * CFrame.Angles(0, now * 3 + card.at, 0) * CFrame.Angles(math.rad(-12), 0, 0)
		end
	end
	for _, o in obstacles do
		if o.name == "Goose" and o.at > s - 5 and o.at < s + 70 then
			o.model:PivotTo(o.base * CFrame.new(math.sin(now * 3) * 0.7, math.abs(math.sin(now * 9)) * 0.3, 0) * CFrame.Angles(0, math.sin(now * 3) * 0.7 + math.pi, 0))
		end
	end

	for i = #clods, 1, -1 do
		local clod = clods[i]
		clod.life -= delta
		clod.speed -= Vector3.new(0, 34 * delta, 0)
		clod.at += clod.speed * delta
		clod.part.CFrame = CFrame.new(clod.at) * CFrame.Angles(clod.life * 9 + i, i, clod.life * 7)
		if clod.life <= 0 then
			clod.part:Destroy()
			table.remove(clods, i)
		end
	end

	-- The camera follows from behind and leans into corners.
	local facing = Track.heading(Track.run, math.min(Track.run.total, s + 5))
	heading = heading:Lerp(facing, math.min(1, delta * 5.5)).Unit
	local feet = ground.Position
	local side = heading:Cross(Vector3.yAxis)
	local from = feet - heading * 13.5 + Vector3.new(0, 8.6 + y * 0.35, 0) - side * x * 0.35
	local look = feet + heading * 13 + Vector3.new(0, 1.8, 0) - side * x * 0.3
	if slip and mine then
		-- In for a good look at it, from the path.
		local close = ease(slip, 0.05, 0.7) * (1 - ease(slip, 1.95, Figure.SlipSeconds))
		from = from:Lerp(feet - heading * 7.5 - side * 5 + Vector3.new(0, 4, 0), close)
		look = look:Lerp(feet + heading * 1.5 + Vector3.new(0, 1.7, 0), close)
	end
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
			hide(card.part)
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
	for i, spot in spots do
		local number = (i * 23 - 1) % 52 + 1 -- every card of the deck once
		local part = Cards.loose(number, folder, spot.special, i)
		part.Name = "LooseCard"
		local base = Track.at(Track.run, spot.at, spot.lane * C.Lane) * CFrame.new(0, 2.2 + spot.up, 0)
		part.CFrame = base * CFrame.Angles(math.rad(-12), 0, 0)
		table.insert(cards, { at = spot.at, lane = spot.lane, up = spot.up, part = part, base = base, taken = false, number = number, special = spot.special })
	end
	s, x, y, rise, aim, push = 9, 0, 0, 0, 0, 0
	held.Left, held.Right, feetWere = false, false, nil
	slideUntil, jumpWanted, stumble, danger, gap, safeUntil, collected, elapsed = 0, 0, 0, 0, C.Gap, 0, 0, 0
	turnIndex, hinted, zone, shake = 1, false, 0, 0
	slip, slipped, landed, lead = nil, false, false, 0
	table.clear(clods)
	heading = Track.heading(Track.run, s + 5)
	nextShout = os.clock() + 5
end

-- Runs the chase and waits for how it ends.
function Chase.go(): Result
	running = true
	Chase.step(0)
	ContextActionService:BindActionAtPriority(ACTIONS, function(_, state, input)
		local what = KEYS[input.KeyCode]
		if what == "Left" or what == "Right" then
			held[what] = state == Enum.UserInputState.Begin -- as long as you hold it
		elseif state == Enum.UserInputState.Begin then
			press(what)
		end
		return Enum.ContextActionResult.Sink
	end, false, 3500, table.unpack((function()
		local keys = {}
		for key in KEYS do
			table.insert(keys, key)
		end
		return keys
	end)()))
	if not told then
		told = true
		task.spawn(Talk.scene, { { if Talk.you == "Damari" then "Mike" else "Damari", Lines.Gas[1] }, { "Raman", Lines.Gas[2] } })
	else
		Talk.chat(tostring(math.random(3)), Talk.pick(Lines.Run.Start), 1, true)
	end
	return finished.Event:Wait()
end

function Chase.clear()
	if folder then
		folder:Destroy()
	end
	obstacles, cards = {}, {}
end

return Chase
