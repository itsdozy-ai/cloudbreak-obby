--!strict
-- The getaway in the ride: out of Lakeside, down the road out of town with the cops
-- behind throwing red donuts, over the tracks just ahead of a train, and into the
-- garage at the safe house. You do the steering.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Highway = require(ReplicatedStorage.Shared.Highway)
local Lines = require(ReplicatedStorage.Shared.Lines)
local Feedback = require(script.Parent.Feedback)
local Hud = require(script.Parent.Hud)
local Talk = require(script.Parent.Talk)
local Track = require(script.Parent.Track)
local Voice = require(script.Parent.Voice)

local Drive = {}

local START, LAST = 300, 3440 -- where you take the wheel, and where the last of the trouble is
local SLOW, FAST = 60, 80 -- studs a second at the start and at the end
local EDGE = 13.8 -- how far to either side you can go
local HITS = 4 -- this many and it is over
local LANES = { -12, 0, 12 }
local WORKS = { 1960, 2230 } -- where the right lane is dug up
local CLOSE = 21 -- how far back the first police car sits
local TRAIN = 66 -- how fast the train goes
local GREEN, RED = Color3.fromRGB(126, 206, 122), Color3.fromRGB(214, 58, 52)
local TRAFFIC = { "SedanWhite", "HatchBlue", "TruckRed", "SedanGray", "SuvGreen", "HatchSilver", "TruckWhite", "SedanBlack", "HatchRed", "TruckNavy" }

type Car = { model: Model, s: number, x: number, speed: number, yaw: number, rolled: number, half: number, long: number, passed: boolean, knocked: number, side: number }
type Donut = { hub: BasePart, parts: { BasePart }, rest: { CFrame }, live: boolean, s: number, x: number, vx: number, age: number, spin: number, close: number, from: number, near: boolean }
type Bit = { part: BasePart, at: Vector3, speed: Vector3, spin: Vector3, life: number }
type Loose = { parts: { BasePart }, rest: { CFrame }, s: number, x: number, at: CFrame, speed: Vector3?, age: number }

local kit: any
local van: Model, driver: any, crew: { any }, cops: { any }
local seats: { { any } } = {}
local wheel: CFrame, real = CFrame.new(), false
local world: Folder? = nil -- the road out of town, while we are on it
local props: Folder

---------------------------------------------------------------- places and cars
-- A spot on the road out of town, facing along it.
local function road(s: number, side: number?, up: number?): CFrame
	local x, y, z, turn = Highway.at(s, side)
	local _, low = Highway.at(s - 6)
	local _, high = Highway.at(s + 6)
	return CFrame.new(x, y + (up or 0), z) * CFrame.Angles(0, -turn, 0) * CFrame.Angles(math.atan2(high - low, 12), 0, 0)
end

-- Moves the ride with everybody in it.
local here = CFrame.new()
local function carry(to: CFrame, rolled: number)
	here = to
	kit.drive(van, to, rolled)
	driver.at = to * wheel
	for _, one in seats do
		one[1].at = to * (one[2] :: CFrame)
	end
end

local function open()
	if not world then
		world = ReplicatedStorage:WaitForChild("Highway") :: Folder;
		(world :: Folder).Parent = workspace
	end
end

-- Lines while something else goes on. `each` runs every frame until they are done.
local skipping = false
local function talk(lines: { Lines.Line }, each: ((t: number, delta: number) -> ())?)
	local going = true
	task.spawn(function()
		Talk.scene(lines)
		going = false
	end)
	local from = os.clock()
	local last = from
	while going and not skipping do
		if each then
			each(os.clock() - from, os.clock() - last)
		end
		last = os.clock()
		task.wait()
	end
end

local function during(seconds: number, each: ((t: number, delta: number) -> ())?)
	local from = os.clock()
	local last = from
	while os.clock() - from < seconds and not skipping do
		if each then
			each(os.clock() - from, os.clock() - last)
		end
		last = os.clock()
		task.wait()
	end
end

-- The camera in the open side of the ride, so everybody is in the picture.
local function inside()
	kit.peel(van, true)
	kit.watch(function(t: number): CFrame
		local drift = math.sin(t * 0.3)
		if real then
			return CFrame.lookAt((here * CFrame.new(5.5 - math.min(0.5, t * 0.05), 4.7, 3 + drift * 0.25)).Position, (here * CFrame.new(-0.6, 3.85, 3)).Position)
		end
		return CFrame.lookAt((here * CFrame.new(11.6 - math.min(1.4, t * 0.12), 6.1, 3.1 + drift * 0.5)).Position, (here * CFrame.new(0, 4.4, 3.1)).Position)
	end, if real then 66 else 52)
end

---------------------------------------------------------------- donuts
local donuts: { Donut } = {}
local bits: { Bit } = {}

local function piece(name: string, size: Vector3, color: Color3, parent: Instance, shape: Enum.PartType?, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size, part.Color, part.Material = size, color, material or Enum.Material.SmoothPlastic
	if shape then
		part.Shape = shape
	end
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.CFrame = CFrame.new(0, -500, 0)
	part.Parent = parent
	return part
end

-- A ring of dough with red icing dripping over the edge, and sprinkles.
local SPRINKLES = { Color3.fromRGB(255, 240, 120), Color3.fromRGB(250, 250, 250), Color3.fromRGB(120, 210, 255), Color3.fromRGB(255, 170, 60), Color3.fromRGB(150, 240, 140) }
local function bake(): Donut
	local model = Instance.new("Model")
	model.Name = "Donut"
	local hub = piece("Hub", Vector3.new(0.4, 0.4, 0.4), Color3.new(1, 0, 0), model)
	hub.Transparency = 1
	local parts: { BasePart }, rest = { hub }, { CFrame.new() }
	local function add(part: BasePart, at: CFrame)
		table.insert(parts, part)
		table.insert(rest, at)
	end
	local count, wide = 14, 1.42
	for i = 0, count - 1 do
		local round = CFrame.Angles(0, i / count * 2 * math.pi, 0)
		local long = 2 * math.pi * wide / count
		-- (A cylinder lies along its own X.)
		add(piece("Dough", Vector3.new(long * 1.3, 1.36, 1.36), Color3.fromRGB(212 - i % 3 * 5, 150 - i % 3 * 5, 86), model, Enum.PartType.Cylinder, Enum.Material.Sandstone), round * CFrame.new(0, 0, wide))
		local icing = piece("Icing", Vector3.new(long * 1.3, 1.3, 1.44), Color3.fromRGB(214, 26, 38), model, Enum.PartType.Cylinder)
		icing.Reflectance = 0.06
		add(icing, round * CFrame.new(0, 0.18, wide))
		if i % 2 == 0 then
			add(piece("Drip", Vector3.new(0.5, 0.62, 0.5), Color3.fromRGB(206, 22, 34), model, Enum.PartType.Ball), round * CFrame.Angles(0, 0.16, 0) * CFrame.new(0, -0.08 - i % 4 * 0.06, wide + 0.52))
		end
		local lean = math.noise(i * 1.7, 3.1) * 1.6
		add(piece("Sprinkle", Vector3.new(0.42, 0.13, 0.13), SPRINKLES[i % #SPRINKLES + 1], model, Enum.PartType.Cylinder), round * CFrame.new(0.1, 0.82 - math.abs(lean) * 0.12, wide + lean * 0.3) * CFrame.Angles(0, i * 1.3, 0))
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(255, 70, 60), 13, 1.6, false
	glow.Parent = hub
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(-1.5, 0, 0), Vector3.new(1.5, 0, 0)
	a.Parent, b.Parent = hub, hub
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 80, 70))
	trail.Transparency = NumberSequence.new(0.55, 1)
	trail.Lifetime, trail.LightEmission = 0.32, 0.6
	trail.Enabled = false
	trail.Parent = hub
	model.Parent = props
	return { hub = hub, parts = parts, rest = rest, live = false, s = 0, x = 0, vx = 0, age = 0, spin = 0, close = 0, from = 1, near = false }
end

local function put(donut: Donut, at: CFrame)
	local places = table.create(#donut.parts)
	for i, own in donut.rest do
		places[i] = at * own
	end
	workspace:BulkMoveTo(donut.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function away(donut: Donut)
	donut.live = false;
	(donut.hub:FindFirstChildOfClass("Trail") :: Trail).Enabled = false
	put(donut, CFrame.new(0, -500, 0))
end

local function burst(at: Vector3, along: Vector3, count: number, colors: { Color3 }, size: number)
	for i = 1, count do
		local wide = size * (0.6 + math.random() * 0.8)
		local part = piece("Bit", Vector3.new(wide, wide * 0.6, wide), colors[i % #colors + 1], props, nil, Enum.Material.Sandstone)
		local round = i / count * 2 * math.pi
		table.insert(bits, { part = part, at = at, speed = along + Vector3.new(math.cos(round) * (5 + math.random() * 10), 8 + math.random() * 13, math.sin(round) * (5 + math.random() * 10)), spin = Vector3.new(math.random() * 9, math.random() * 9, 0), life = 1.2 })
	end
end

local function fly(delta: number)
	for i = #bits, 1, -1 do
		local bit = bits[i]
		bit.life -= delta
		bit.speed -= Vector3.new(0, 52 * delta, 0)
		bit.at += bit.speed * delta
		if bit.life <= 0 then
			bit.part:Destroy()
			table.remove(bits, i)
		else
			local turn = bit.spin * (1.2 - bit.life)
			bit.part.CFrame = CFrame.new(bit.at) * CFrame.Angles(turn.X, turn.Y, 0)
		end
	end
end

---------------------------------------------------------------- things in the way
local traffic: { Car } = {}
local loose: { Loose } = {}

local function spawn(index: number, s: number, lane: number, speed: number): Car
	local model = kit.vehicle(TRAFFIC[index % #TRAFFIC + 1])
	model.Name = "Traffic"
	for _, side in { -1, 1 } do
		local lamp = piece("Tail", Vector3.new(0.8, 0.42, 0.14), Color3.fromRGB(255, 40, 36), model, nil, Enum.Material.Neon)
		lamp.CFrame = CFrame.new(side * 2.1, 3, if string.find(TRAFFIC[index % #TRAFFIC + 1], "Truck") then 8.5 else 6.6)
		lamp:SetAttribute("Rest", lamp.CFrame)
		if side == 1 then
			local glow = Instance.new("PointLight")
			glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(255, 60, 50), 12, 1.2, false
			glow.Parent = lamp
		end
	end
	return { model = model, s = s, x = LANES[lane], speed = speed, yaw = 0, rolled = 0, half = 3.1, long = 7, passed = false, knocked = 0, side = if lane == 1 or (lane == 2 and index % 2 == 0) then -1 else 1 }
end

-- Drums and cones that fly when you clip them, and the arrow board that does not.
local function works()
	local function set(name: string, s: number, x: number, list: { { any } })
		local thing: Loose = { parts = {}, rest = {}, s = s, x = x, at = road(s, x), speed = nil, age = 0 }
		for _, p in list do
			local part = piece(name, p[1], p[2], props, p[4], p[5])
			table.insert(thing.parts, part)
			table.insert(thing.rest, p[3])
			part.CFrame = thing.at * p[3]
			part.CastShadow = true
		end
		table.insert(loose, thing)
	end
	local ORANGE, WHITE, BLACK = Color3.fromRGB(238, 96, 24), Color3.fromRGB(240, 240, 234), Color3.fromRGB(30, 30, 32)
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local round = Enum.PartType.Cylinder
	for i = 0, 13 do
		local s = WORKS[1] + i * 20
		local x = if i < 5 then 18 - i * 2.6 else 6.6
		local drum = { { Vector3.new(0.4, 2.5, 2.5), BLACK, CFrame.new(0, 0.2, 0) * up, round, Enum.Material.Rubber } }
		for k = 0, 4 do
			table.insert(drum, { Vector3.new(0.66, 1.9 - k * 0.06, 1.9 - k * 0.06), if k % 2 == 0 then ORANGE else WHITE, CFrame.new(0, 0.7 + k * 0.64, 0) * up, round, Enum.Material.Plastic })
		end
		table.insert(drum, { Vector3.new(0.2, 1.3, 1.3), ORANGE, CFrame.new(0, 3.7, 0) * up, round, Enum.Material.Plastic })
		if i % 2 == 0 then
			table.insert(drum, { Vector3.new(0.3, 0.7, 0.7), Color3.fromRGB(255, 176, 46), CFrame.new(0, 4.3, 0), round, Enum.Material.Neon })
		end
		set("Drum", s, x, drum)
	end
	-- The trailer with the arrow.
	local at = road(WORKS[1] + 128, 12.6)
	local board = Instance.new("Model")
	board.Name = "ArrowBoard"
	local function add(size: Vector3, color: Color3, place: CFrame, material: Enum.Material?, shape: Enum.PartType?)
		local part = piece("Board", size, color, board, shape, material)
		part.CFrame, part.CastShadow = at * place, true
	end
	add(Vector3.new(6.4, 0.5, 8), Color3.fromRGB(226, 128, 30), CFrame.new(0, 1.7, 0), Enum.Material.Metal)
	add(Vector3.new(3.6, 2.4, 3.6), Color3.fromRGB(232, 136, 34), CFrame.new(0, 3.1, -1), Enum.Material.Metal)
	add(Vector3.new(0.5, 6, 0.5), Color3.fromRGB(70, 72, 76), CFrame.new(0, 5, 1.6), Enum.Material.Metal)
	add(Vector3.new(8.6, 4.6, 0.4), Color3.fromRGB(18, 18, 20), CFrame.new(0, 8.6, 2), Enum.Material.Metal)
	for _, x in { -3.3, 3.3 } do
		add(Vector3.new(0.9, 2.2, 2.2), BLACK, CFrame.new(x, 1.1, 0), Enum.Material.Rubber, round)
	end
	-- An arrow to the left, in lamps.
	for _, p in { { -3, 0 }, { -2, 0.9 }, { -2, -0.9 }, { -1.1, 1.7 }, { -1.1, -1.7 }, { -1.8, 0 }, { -0.6, 0 }, { 0.6, 0 }, { 1.8, 0 }, { 3, 0 } } do
		add(Vector3.new(0.2, 0.62, 0.62), Color3.fromRGB(255, 190, 60), CFrame.new(p[1], 8.6 + p[2], 2.24) * CFrame.Angles(0, math.pi / 2, 0), Enum.Material.Neon, round)
	end
	board.Parent = props
end

local function shove(delta: number)
	for _, thing in loose do
		local speed = thing.speed
		if speed then
			thing.age += delta
			thing.speed = speed - Vector3.new(0, 60 * delta, 0)
			local spin = CFrame.Angles(-thing.age * 7, 0, thing.age * 4)
			thing.at += speed * delta
			local places = {}
			for i, own in thing.rest do
				places[i] = if thing.age > 1.6 then CFrame.new(0, -500, 0) else thing.at * spin * own
			end
			workspace:BulkMoveTo(thing.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
			if thing.age > 1.6 then
				thing.speed = nil
				thing.s = -1000
			end
		end
	end
end

---------------------------------------------------------------- steering
local held: { [any]: number } = {}
local stick = 0
local steering = false
local KEYS = {
	[Enum.KeyCode.A] = -1, [Enum.KeyCode.Left] = -1, [Enum.KeyCode.DPadLeft] = -1, [Enum.KeyCode.ButtonL1] = -1, [Enum.KeyCode.ButtonL2] = -1,
	[Enum.KeyCode.D] = 1, [Enum.KeyCode.Right] = 1, [Enum.KeyCode.DPadRight] = 1, [Enum.KeyCode.ButtonR1] = 1, [Enum.KeyCode.ButtonR2] = 1,
} :: { [Enum.KeyCode]: number }

local function halfway(input: InputObject): number
	return if input.Position.X < workspace.CurrentCamera.ViewportSize.X / 2 then -1 else 1
end
UserInputService.InputChanged:Connect(function(input)
	if not steering then
		return
	end
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		local x = input.Position.X
		stick = if math.abs(x) > 0.18 then math.clamp((math.abs(x) - 0.18) / 0.62, 0, 1) * math.sign(x) else 0
	elseif held[input] then
		held[input] = halfway(input)
	end
end)
UserInputService.InputBegan:Connect(function(input)
	if steering and input.UserInputType == Enum.UserInputType.Touch then
		held[input] = halfway(input)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	held[input] = nil
end)

local function takeWheel(on: boolean)
	steering = on
	stick = 0
	table.clear(held)
	if on then
		ContextActionService:BindActionAtPriority("Steer", function(_, state, input)
			held[input.KeyCode] = if state == Enum.UserInputState.Begin then KEYS[input.KeyCode] else nil
			return Enum.ContextActionResult.Sink
		end, false, 3500, table.unpack((function()
			local keys = {}
			for key in KEYS do
				table.insert(keys, key)
			end
			return keys
		end)()))
	else
		ContextActionService:UnbindAction("Steer")
	end
end

local function wheelTurn(): number
	local sum = stick
	for _, way in held do
		sum += way
	end
	return math.clamp(sum, -1, 1)
end

---------------------------------------------------------------- the railroad
local arms: { { part: BasePart, rest: CFrame, hinge: Vector3, side: number } } = {}
local lamps: { { BasePart } } = { {}, {} }
local cars: { { model: Model, base: CFrame, long: number, back: number, shown: boolean } } = {}

local function railroad()
	table.clear(arms)
	lamps = { {}, {} }
	for _, signal in ((world :: Folder):FindFirstChild("Railroad") :: Instance):GetChildren() do
		local hinge = signal:GetAttribute("Hinge") :: Vector3?
		if hinge then
			for _, part in signal:GetChildren() do
				if part:IsA("BasePart") then
					if part.Name == "Arm" then
						local rest = part:GetAttribute("Rest") :: CFrame? or part.CFrame
						part:SetAttribute("Rest", rest)
						table.insert(arms, { part = part, rest = rest, hinge = hinge, side = signal:GetAttribute("Side") :: number })
					elseif part.Name == "LampA" then
						table.insert(lamps[1], part)
					elseif part.Name == "LampB" then
						table.insert(lamps[2], part)
					end
				end
			end
		end
	end
end

-- 1 is straight up, 0 is across the road.
local function lift(up: number)
	local parts, places = {}, {}
	for i, arm in arms do
		-- The road runs level and straight here, so the arm turns about the way you drive.
		local along = road(Highway.Cross).LookVector
		local turn = CFrame.fromAxisAngle(along, arm.side * up * 1.35)
		parts[i] = arm.part
		places[i] = CFrame.new(arm.hinge) * turn * CFrame.new(-arm.hinge) * arm.rest
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function blink(on: number) -- 0 for neither
	for i, list in lamps do
		for _, lamp in list do
			lamp.Material = if i == on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			lamp.Color = if i == on then Color3.fromRGB(255, 50, 44) else Color3.fromRGB(80, 18, 16)
			local glow = lamp:FindFirstChildOfClass("PointLight")
			if glow then
				glow.Enabled = i == on
			end
		end
	end
end

local function couple()
	local kinds = (world :: Folder):FindFirstChild("Train") :: Instance
	local back = 0
	for _, name in { "Engine", "Engine", "Boxcar", "Tanker", "Stack", "Hopper", "Stack", "Boxcar", "Tanker" } do
		local model = (kinds:FindFirstChild(name) :: Model):Clone()
		local base, long = model:GetAttribute("Base") :: CFrame, model:GetAttribute("Long") :: number
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				part:SetAttribute("Rest", base:ToObjectSpace(part.CFrame))
			end
		end
		model.Parent = props
		table.insert(cars, { model = model, base = base, long = long, back = back + long / 2, shown = false })
		back += long + 2.4
	end
end

-- The front of the train is `front` studs to the right of the middle of the road, and
-- it is on its way to the left.
local function train(front: number)
	local cross = road(Highway.Cross, 0, 0.34)
	for _, one in cars do
		local middle = front + one.back
		local shown = math.abs(middle) < Highway.Portal + one.long / 2
		if shown or one.shown then
			one.shown = shown
			kit.drive(one.model, if shown then cross * CFrame.new(middle, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) else CFrame.new(0, -450, 0), 0)
		end
	end
end

---------------------------------------------------------------- the chase
local first = true
local function clear()
	for _, list in { traffic } :: { { Car } } do
		for _, car in list do
			car.model:Destroy()
		end
		table.clear(list)
	end
	table.clear(donuts)
	table.clear(bits)
	table.clear(loose)
	table.clear(cars)
	if props then
		props:Destroy()
	end
end

-- True if you got away.
function Drive.chase(): boolean
	clear()
	skipping = false
	open()
	props = Instance.new("Folder")
	props.Name = "Drive"
	props.Parent = kit.stage
	for _ = 1, 5 do
		table.insert(donuts, bake())
	end
	works()
	railroad()
	couple()
	lift(1)
	blink(0)
	local calm = GuiService.ReducedMotionEnabled
	local cruisers: { Car } = {}
	for i = 1, 3 do
		local model = kit.vehicle("Cruiser")
		model.Name = "Cruiser"
		model.Parent = props
		kit.flash(i, model)
		cruisers[i] = { model = model, s = START - ({ CLOSE, CLOSE + 7, 150 })[i], x = ({ -9, 9, 0 })[i], speed = SLOW, yaw = 0, rolled = 0, half = 3, long = 6, passed = false, knocked = 0, side = 1 }
	end
	kit.peel(van, false)
	for i, cop in cops do
		cop.at = CFrame.new(0, -500 - i, 0)
	end
	for _, one in seats do
		one[1].move = "sit"
	end

	local s, x, vx, speed, rolled = START, 0, 0, SLOW, 0
	local hits, spun, safe = 0, 0, 0 -- how often you were hit, how long you still spin, and how long nothing can touch you
	local clock, thrown, nextThrow, nextRow, row, openLane = 0, 0, 3.4, 1.2, 0, 2
	local shake, dodged, chatAt = 0, 0, 5
	local eye, target = CFrame.new(), Vector3.zero
	local stage, front, hop, rolling = "drive", 400, 0, true
	local told = { works = false, train = false }

	local function say(lines: { string }, rest: number?)
		if clock > chatAt then
			chatAt = clock + (rest or 4)
			Talk.chat(tostring(math.random(3)), Talk.pick(lines), 1)
		end
	end
	local function hurt(line: string, why: { string })
		if clock < safe then
			return
		end
		hits += 1
		safe, spun, shake = clock + 2.1, 0.95, 0.6
		speed *= 0.62
		Feedback.play("Crash")
		Hud.hint(line, 1)
		chatAt = 0
		say(why, 3)
	end

	-- Moves the ride and the police cars to where they are now.
	local function place()
		local yaw = -vx / math.max(speed, 30) * 0.9
		if spun > 0 and not calm then
			yaw += (1 - (spun / 0.95)) ^ 0.7 * 2 * math.pi
		end
		carry(road(s, x, 0.1 + hop) * CFrame.Angles(if hop > 0 then 0.05 else 0, yaw, 0) * CFrame.Angles(0, 0, vx * 0.0032), rolled / 1.35)
		for _, car in cruisers do
			kit.drive(car.model, road(car.s, car.x, 0.05) * CFrame.Angles(0, car.yaw, 0), car.rolled)
		end
	end
	place()
	eye = road(s - 8, x + 17, 5)
	target = road(s + 4, x, 3).Position
	kit.watch(function(): CFrame
		return CFrame.lookAt(eye.Position, target)
	end, 70)
	kit.reveal()
	Feedback.loop("Engine", 0.32, 0.9)
	Feedback.loop("Sirens", 0.2)
	Hud.lights(0.3)
	Hud.meter(0, nil, 0, "Safe house", "Hits: 0 of " .. HITS)
	takeWheel(true)
	Hud.prompt("Left stick: steer    Dodge the red donuts", "A D: steer    Dodge the red donuts", "Hold the left or right side to steer. Dodge the red donuts", 5)

	local last = os.clock()
	local result: boolean? = nil
	while result == nil do
		task.wait()
		local delta = math.min(os.clock() - last, 0.1)
		last = os.clock()
		if GuiService.MenuIsOpen then
			continue -- the clock stops while the Roblox menu is up
		end
		if stage == "train" and s > Highway.Cross - 62 and s < Highway.Cross + 34 and not calm then
			delta *= 0.42 -- savor it
		end
		clock += delta
		local share = math.clamp((s - START) / (Highway.Cross - START), 0, 1)

		-- Your car.
		local top = SLOW + (FAST - SLOW) * share
		speed += math.clamp(top - speed, -40 * delta, 26 * delta)
		s += speed * delta
		rolled += speed * delta
		spun = math.max(0, spun - delta)
		local turn = if spun > 0.3 then 0 else wheelTurn()
		if stage == "train" then
			turn = math.clamp(-x / 5, -1, 1) -- the driver takes this one
		end
		vx += math.clamp(turn * 25 - vx, -110 * delta, 110 * delta)
		x += vx * delta
		if math.abs(x) > EDGE then
			x, vx = math.clamp(x, -EDGE, EDGE), 0
		end

		-- Other people on the road.
		nextRow -= delta
		local ahead = s + 330
		if nextRow <= 0 and stage == "drive" then
			nextRow = 4.6 - share * 1.5
			row += 1
			local slow = 36 + row % 3 * 2
			local meet = s + 330 * speed / (speed - slow)
			if meet < LAST then
				openLane = math.clamp(openLane + math.random(-1, 1), 1, 3)
				local digging = meet > WORKS[1] - 160 and s < WORKS[2] + 60
				local free = openLane
				if digging then
					free = math.random(2) -- the right lane is no use here
				end
				local both = not digging and math.random() < 0.15 + share * 0.75
				local block = math.random(2)
				local n = 0
				for lane = 1, 3 do
					if lane ~= free and not (digging and lane == 3) then
						n += 1
						if both or digging or n == block then
							table.insert(traffic, spawn(row * 3 + lane, ahead + (if both and n == 2 then 9 else 0), lane, slow))
						end
					end
				end
			end
		end
		for i = #traffic, 1, -1 do
			local car = traffic[i]
			local gap = car.s - s
			if car.knocked > 0 then
				car.knocked -= delta
				car.yaw += delta * 5 * car.side
				car.speed = math.max(0, car.speed - 30 * delta)
			elseif car.passed then
				-- They pull over for the sirens.
				car.speed = math.max(0, car.speed - 14 * delta)
				car.yaw += (0 - car.yaw % (2 * math.pi)) * math.min(1, delta * 4)
			end
			if car.passed then
				car.x += math.clamp(car.side * 25 - car.x, -11 * delta, 11 * delta) * math.min(1, car.speed / 12)
			elseif gap < -9 then
				car.passed = true
			end
			car.s += car.speed * delta
			car.rolled += car.speed * delta
			if gap < -150 then
				car.model:Destroy()
				table.remove(traffic, i)
			else
				kit.drive(car.model, road(car.s, car.x, 0.02) * CFrame.Angles(0, car.yaw, 0), car.rolled)
				if not car.passed and math.abs(gap) < car.long + 6.2 and math.abs(car.x - x) < car.half + 2.9 and clock >= safe then
					car.knocked, car.passed = 0.9, true
					car.side = if car.x ~= x then math.sign(car.x - x) else 1
					car.speed += 14
					hurt("WATCH THE ROAD", Lines.Road.Bump)
				end
			end
		end

		-- The dug-up lane.
		for _, thing in loose do
			if not thing.speed and math.abs(thing.s - s) < 7.6 and math.abs(thing.x - x) < 4.2 then
				local forward = road(s).LookVector
				thing.speed = forward * speed * 1.05 + Vector3.new(0, 16 + math.random() * 9, 0) + road(s).RightVector * (if thing.x > x then 12 else -12)
				thing.at = road(thing.s, thing.x)
				speed *= 0.95
				shake = math.max(shake, 0.2)
				Feedback.play("Thud")
			end
		end
		if math.abs(WORKS[1] + 128 - s) < 11 and math.abs(12.6 - x) < 5.8 then
			hurt("LANE CLOSED", Lines.Road.Bump)
		end
		if not told.works and s > WORKS[1] - 210 then
			told.works = true
			chatAt = 0
			say(Lines.Road.Works, 3)
			Hud.hint("RIGHT LANE CLOSED", 1.6)
		end

		-- The police.
		local gap = CLOSE - (if clock < safe then 6 else 0)
		local wanted = if x < -4.5 then { x + 8.5, x + 18 } elseif x > 4.5 then { x - 18, x - 8.5 } else { -10, 10 }
		for i, car in cruisers do
			local old = car.x
			if stage == "train" then
				-- They stop short of the tracks, all crooked.
				local stop = Highway.Cross - ({ 32, 38, 52 })[i]
				local left = math.max(0, stop - car.s)
				car.speed = math.min(car.speed + 40 * delta, speed, math.sqrt(left * 64))
				car.x += math.clamp(({ -9, 9.5, 0.5 })[i] - car.x, -10 * delta, 10 * delta)
				car.yaw = ({ 0.5, -0.62, 0.3 })[i] * math.clamp(1 - left / 34, 0, 1)
			else
				local behind = if i == 3 then 130 - share * 60 else gap + (i - 1) * 7
				car.speed = speed + math.clamp((s - behind - car.s) * 1.6, -26, 26)
				local to = if i == 3 then 0 else wanted[i]
				local rate = 9
				for _, other in traffic do
					local between = other.s - car.s
					if between > -9 and between < 40 and math.abs(other.x - to) < 7.6 then
						to = other.x + (if to >= other.x then 8.4 else -8.4)
						rate = 26
					end
				end
				car.x += math.clamp(math.clamp(to, -16.4, 16.4) - car.x, -rate * delta, rate * delta)
				car.yaw += (-(car.x - old) / math.max(delta, 0.001) / 70 - car.yaw) * math.min(1, delta * 8)
			end
			car.s += car.speed * delta
			car.rolled += car.speed * delta
		end

		-- What they throw.
		nextThrow -= delta
		if nextThrow <= 0 and stage == "drive" and s < LAST then
			nextThrow = 3.3 - share * 1.6
			for _, donut in donuts do
				if not donut.live then
					thrown += 1
					local from = (thrown - 1) % 2 + 1
					donut.live, donut.near = true, false
					donut.age, donut.from, donut.close = 0, from, 14 + share * 5
					donut.s, donut.x, donut.vx, donut.spin = cruisers[from].s, cruisers[from].x, 0, 0;
					(donut.hub:FindFirstChildOfClass("Trail") :: Trail).Enabled = true
					Feedback.play("Swish")
					if thrown == 1 then
						chatAt = 0
						say(Lines.Road.First, 4)
					else
						say(Lines.Road.Toss, 5)
					end
					break
				end
			end
		end
		for _, donut in donuts do
			if donut.live then
				donut.age += delta
				donut.spin += delta * 9
				local up: number
				if donut.age < 0.5 then
					-- It comes up off the light bar first, so you see it coming.
					local source = cruisers[donut.from]
					donut.s, donut.x = source.s - 1 + donut.age * 14, source.x
					up = 5.4 + math.sin(donut.age / 0.5 * math.pi / 2) * 2.6
				else
					local behind = s - donut.s
					donut.s += (speed + donut.close) * delta
					local best = 8 + share * 3
					if behind > 9.5 then
						donut.vx = math.clamp((x - donut.x) * 3, -best, best)
					else
						donut.vx *= 1 - math.min(1, delta * 8) -- too late to turn now
					end
					donut.x += donut.vx * delta
					up = 1.5 + 6.5 * math.max(0, 1 - (donut.age - 0.5) / 0.55) ^ 2
					if math.abs(behind) < 7.9 and math.abs(donut.x - x) < 4.3 and clock >= safe then
						burst((road(donut.s, donut.x, 2)).Position, road(s).LookVector * speed * 0.8, 16, { Color3.fromRGB(214, 26, 38), Color3.fromRGB(212, 150, 86), SPRINKLES[1], Color3.fromRGB(214, 26, 38) }, 0.7)
						Feedback.play("Splat")
						away(donut)
						hurt("DONUT!", Lines.Road.Splat)
						continue
					elseif behind < -8 and not donut.near then
						donut.near = true
						if math.abs(donut.x - x) < 9 then
							dodged += 1
							say(Lines.Road.Dodge, 4)
						end
					elseif behind < -34 then
						burst((road(donut.s, donut.x, 1)).Position, road(s).LookVector * speed * 0.5, 9, { Color3.fromRGB(214, 26, 38), Color3.fromRGB(212, 150, 86) }, 0.5)
						away(donut)
						continue
					end
				end
				put(donut, road(donut.s, donut.x, up) * CFrame.Angles(0.24, 0, 0.1) * CFrame.Angles(0, donut.spin, 0))
			end
		end

		-- The train.
		if s > Highway.Cross - 420 then
			blink(math.floor(clock * 1.7) % 2 + 1)
			if not told.train then
				told.train = true
				Feedback.play("Horn")
				Feedback.loop("Rails", 0.45)
				task.spawn(Talk.scene, Lines.Train)
				Hud.hint("TRAIN!", 1.6)
			end
			lift(1 - math.clamp((s - (Highway.Cross - 110)) / 116, 0, 1))
		end
		if stage == "drive" and s > Highway.Cross - 260 then
			stage = "train"
			takeWheel(false)
			Hud.meter(nil)
			for _, donut in donuts do
				if donut.live then
					away(donut)
				end
			end
		end
		if stage == "train" then
			-- It just misses the back of the car, whatever speed you got here at.
			if s < Highway.Cross + 15 then
				front = 21 + (Highway.Cross + 15 - s) * 0.85
			else
				front -= TRAIN * delta
			end
			if front < Highway.Portal + 40 then
				train(front)
			end
			local over = (s - (Highway.Cross - 10)) / 34
			hop = if over > 0 and over < 1 then math.sin(over * math.pi) * 1.9 else 0
			if s > Highway.Cross + 74 then
				result = true
			end
		end

		-- Everything goes where it belongs.
		place()
		fly(delta)
		shove(delta)
		shake = math.max(0, shake - delta)
		local rattle = if calm then 0 else shake * 1.6
		if stage == "train" and s > Highway.Cross - 170 then
			-- From beside the road on the far side, with the train coming in from the back.
			local spot = road(Highway.Cross + 44, -23, 6.4)
			eye = CFrame.new(spot.Position)
			target = here.Position:Lerp(road(Highway.Cross, 26, 6).Position, 0.42)
		else
			-- Swings out from beside the car to high up behind it.
			local out = math.clamp((clock - 0.5) / 2.1, 0, 1)
			out = out * out * (3 - 2 * out)
			local over = road(s - (8 + 33 * out), x * (1 - 0.3 * out) + 17 * (1 - out), 5 + 10.5 * out)
			eye = over * CFrame.new(math.noise(clock * 14, 1) * rattle, math.noise(clock * 14, 7) * rattle, 0)
			target = road(s + 4 + 18 * out, x * (1 - 0.22 * out), 3).Position
		end
		Feedback.loop("Engine", 0.32, 0.75 + speed / 130 + math.abs(vx) * 0.004)
		if stage == "drive" then
			Hud.meter(share, (s - cruisers[1].s) / (Highway.Cross - START), nil, "Safe house", string.format("Hits: %d of %d", hits, HITS))
		end
		if hits >= HITS then
			result = false
		end
	end
	takeWheel(false)
	Hud.meter(nil)
	Feedback.loop("Engine", 0)

	if not result then
		-- Round it goes, and they box it in.
		Feedback.play("Swerve")
		Hud.lights(0.8)
		local from = os.clock()
		local base, face = s, x
		local spin = 0
		Talk.stop()
		while os.clock() - from < 1.5 do
			local t = math.min(1, (os.clock() - from) / 1.4)
			local ease = 1 - (1 - t) ^ 2
			s = base + ease * 46
			spin = if calm then 0.5 * ease else ease * (2 * math.pi + 1.2)
			carry(road(s, face, 0.1) * CFrame.Angles(0, spin, 0), (rolled + ease * 46) / 1.35)
			for i, car in cruisers do
				local to = road(base + 46 + ({ -21, -13, 17 })[i], math.clamp(face + ({ -8, 11, -3 })[i], -17, 17), 0.05) * CFrame.Angles(0, ({ -0.6, 0.9, 2.5 })[i], 0)
				kit.drive(car.model, road(car.s, car.x, 0.05):Lerp(to, ease), car.rolled + ease * 50)
			end
			fly(1 / 60)
			eye = eye:Lerp(road(base + 46 - 34, face + 15, 13), 0.06)
			target = target:Lerp(here.Position + Vector3.new(0, 5, 0), 0.12)
			task.wait()
		end
		Feedback.loop("Sirens", 0)
		Feedback.play("Oof")
		Hud.big("MISSION FAILED", "The donuts got you", RED)
		Talk.scene({ Lines.Busted[math.random(#Lines.Busted)] })
		task.wait(0.8)
		Hud.big(nil)
		Hud.lights(0)
		return false -- everything stays where it is behind the menu
	end

	-- The cops, stuck on the wrong side of a very long train.
	first = false
	Feedback.loop("Sirens", 0)
	Hud.lights(0)
	local back = road(Highway.Cross - 78, -5, 7.4)
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(back.Position + Vector3.new(0, t * 0.12, 0), road(Highway.Cross - 14, 2.5, 5.4).Position)
	end, 58)
	for i, cop in cops do
		cop.at = road(Highway.Cross - ({ 40, 34, 46 })[i], ({ -2.5, 3.4, 6.4 })[i]) * CFrame.Angles(0, ({ -0.5, 0.1, 0.5 })[i], 0)
		cop.move = "tired"
	end
	local stopped = os.clock()
	local rest = false
	task.spawn(function()
		while rolling do
			local delta = task.wait()
			front -= TRAIN * math.min(delta, 0.1)
			train(front)
			blink(math.floor(os.clock() * 1.7) % 2 + 1)
			s += 62 * delta
			rolled += 62 * delta
			carry(road(s, x, 0.1), rolled / 1.35)
			for i, car in cruisers do
				local stop = Highway.Cross - ({ 32, 38, 52 })[i]
				car.s = math.min(stop, car.s + 30 * delta)
				kit.drive(car.model, road(car.s, car.x, 0.05) * CFrame.Angles(0, ({ 0.5, -0.62, 0.3 })[i], 0), car.rolled)
			end
			if front < -Highway.Portal - 620 then
				rolling = false
			end
		end
		rest = true
	end)
	Talk.scene(Lines.Beat)
	while os.clock() - stopped < 3.2 do
		task.wait()
	end

	-- And the ride, on its way. The train is still going by behind it.
	s = Highway.Cross + 70
	local post = road(Highway.Cross + 190, -9, 4.6)
	kit.watch(function(): CFrame
		return CFrame.lookAt(post.Position, here.Position + Vector3.new(0, 7, 0)) -- keeps the car under the words
	end, 56)
	Feedback.play("Win")
	Hud.big("MISSION SUCCESSFUL", if hits == 0 then "Not one donut touched you" else string.format("You dodged %d donuts", dodged), GREEN)
	task.wait(3.4)
	Hud.big(nil)
	kit.cut()
	rolling = false
	while not rest do
		task.wait()
	end
	Feedback.loop("Rails", 0)
	for i, car in cruisers do
		kit.flash(i, nil)
		car.model:Destroy()
	end
	for _, cop in cops do
		cop.at = CFrame.new(0, -500, 0)
	end
	return true
end

---------------------------------------------------------------- before and after
-- The door has just shut. Away they go, and somebody has an idea.
function Drive.leave(shared: any, ride: Model, atWheel: any, everybody: { any }, police: { any })
	kit, van, driver, crew, cops = shared, ride, atWheel, everybody, police
	skipping, first = false, true
	local function fact(name: string): any
		return van:GetAttribute(name)
	end
	wheel, real = CFrame.new(fact("Driver")), fact("Hinge") ~= nil
	local side, rows, floor = fact("Side") :: number, fact("Rows") :: Vector2, fact("Floor") :: number
	seats = {
		{ crew[1], CFrame.new(-side, floor, rows.X) * CFrame.Angles(0, math.pi, 0) }, { crew[2], CFrame.new(side, floor, rows.X) * CFrame.Angles(0, math.pi, 0) },
		{ crew[3], CFrame.new(-side, floor, rows.Y) }, { crew[4], CFrame.new(side, floor, rows.Y) },
	}
	for _, one in seats do
		one[1].move = "sit"
		one[1].low = fact("Low") == true
	end
	Talk.ready(Lines.Flee)
	local s, speed, moving = 0, 0, true
	local function roll(delta: number)
		speed = math.min(26, speed + delta * 13)
		s = math.min(Track.drive.total - 1, s + speed * delta)
		local at = Track.at(Track.drive, s)
		carry(CFrame.new(at.X, Track.ground(at.X, at.Z, at.Y) + 0.1, at.Z) * at.Rotation, s / 1.35)
	end
	roll(0)
	local begin = here
	task.spawn(function()
		local last = os.clock()
		while moving do
			task.wait()
			if moving then
				roll(os.clock() - last)
			end
			last = os.clock()
		end
	end)
	for i, cop in cops do
		cop.at = begin * CFrame.new(3 + ({ 0, 4, -4 })[i], 0, 14 + i * 3)
		cop.move = "tired"
	end
	local post = (begin * CFrame.new(9, 6.4, 31)).Position
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(post + Vector3.new(0, t * 0.8, 0), here.Position + Vector3.new(0, 4, 0))
	end, 60)
	during(2.4)
	kit.cut()
	Hud.skip(function()
		skipping = true
		Talk.stop()
	end)
	inside()
	kit.reveal()
	talk(Lines.Flee)
	Hud.skip(nil)
	Talk.stop()
	kit.cut()
	moving = false
	skipping = false
	open()
	task.wait() -- the road out of town is big, so give it a moment in the dark
end

-- Rolls the garage door: 0 is shut, 1 is up under the ceiling.
local function garage(share: number)
	local door = ((world :: Folder):FindFirstChild("GarageDoor", true) :: Instance)
	local foot = door:GetAttribute("Foot") :: CFrame
	local parts, places = {}, {}
	for _, part in door:GetChildren() do
		if part:IsA("BasePart") then
			local row = part:GetAttribute("Row") :: number
			local own = (row + 0.5) * 2.06
			local rest = part:GetAttribute("Rest") :: CFrame? or (foot * CFrame.new(0, own, 0)):ToObjectSpace(part.CFrame)
			part:SetAttribute("Rest", rest)
			local way = own + share * 10.3
			local at = if way <= 10.3 then CFrame.new(0, way, 0) else CFrame.new(0, 10.5, way - 10.3) * CFrame.Angles(math.pi / 2, 0, 0)
			table.insert(parts, part)
			table.insert(places, foot * at * rest)
		end
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Safe in the car, then safe in the house.
function Drive.home()
	skipping = false
	garage(0)
	Talk.ready(Lines.Safe)
	local s, rolled, moving = 4200, 0, true
	carry(road(s, 0, 0.1), 0)
	task.spawn(function()
		local last = os.clock()
		while moving do
			task.wait()
			if moving then
				local delta = os.clock() - last
				s = math.min(4900, s + 34 * delta)
				rolled += 34 * delta
				carry(road(s, 0, 0.1), rolled / 1.35)
			end
			last = os.clock()
		end
	end)
	inside()
	kit.reveal()
	Talk.scene(Lines.Safe)
	for _, name in { Talk.you, table.unpack(Talk.others) } do
		Voice.prepare(name, Lines.Yay, true)
	end
	kit.dap(crew[1], crew[3])
	kit.dap(crew[2], crew[4])
	task.spawn(kit.dap, crew[1], crew[3])
	kit.dap(crew[2], crew[4])
	task.wait(0.15)
	for _, one in crew do
		one.move = "cheer"
		one.talkUntil = os.clock() + 2.4
	end
	Feedback.play("Cheer")
	Hud.say("Everybody", Lines.Yay, Color3.fromRGB(255, 209, 82), 2.4)
	Voice.chorus({ Talk.you, table.unpack(Talk.others) }, Lines.Yay)
	task.wait(2.8)
	for _, one in crew do
		one.move = "sit"
	end
	Talk.scene(Lines.After)

	-- Off the road, up the drive and into the garage.
	Talk.ready(Lines.Hide)
	kit.cut()
	moving = false
	kit.peel(van, false)
	local foot = ((world :: Folder):FindFirstChild("GarageDoor", true) :: Instance):GetAttribute("Foot") :: CFrame
	local frame = foot * CFrame.new(18.1, -0.4, 16) -- the plot, with the road off its front
	local way: { Vector3 } = {}
	do
		-- (The house stands on the right, so forward on the road is to the right here.)
		local places = { Vector3.new(-92, 0.4, -60), Vector3.new(-58, 0.4, -60), Vector3.new(-36, 0.4, -56.5), Vector3.new(-23.5, 0.3, -46), Vector3.new(-18.4, 0.2, -34), Vector3.new(-18, 0.25, -18), Vector3.new(-18, 0.4, -4) }
		for i = 1, #places - 1 do
			local a, b = places[i], places[i + 1]
			local before, after = places[i - 1] or a * 2 - b, places[i + 2] or b * 2 - a
			for k = 0, 9 do
				local t = k / 10
				table.insert(way, (a * 2 + (b - before) * t + (before * 2 - a * 5 + b * 4 - after) * t * t + (a * 3 - before - b * 3 + after) * t * t * t) / 2)
			end
		end
		table.insert(way, places[#places])
	end
	local along, i, speed = 0, 1, 26
	local gone = 0
	local function creep(delta: number): number
		local left = 0
		for k = i, #way - 1 do
			left += (way[k + 1] - way[k]).Magnitude
		end
		left -= along
		speed = math.min(speed, math.max(1.5, math.sqrt(math.max(0, left) * 15)))
		along += speed * delta
		gone += speed * delta
		while i < #way and along >= (way[i + 1] - way[i]).Magnitude do
			along -= (way[i + 1] - way[i]).Magnitude
			i += 1
		end
		if i >= #way then
			i, along = #way - 1, (way[#way] - way[#way - 1]).Magnitude
			left = 0
		end
		local at = way[i] + (way[i + 1] - way[i]).Unit * along
		local a, b = (way[i + 1] - way[i]).Unit, (way[math.min(#way, i + 2)] - way[math.min(#way - 1, i + 1)]).Unit
		local face = a:Lerp(b, along / (way[i + 1] - way[i]).Magnitude) * Vector3.new(1, 0, 1)
		carry(frame * CFrame.lookAt(at, at + face), gone / 1.35)
		return left
	end
	creep(0)
	local yard = frame * Vector3.new(14, 9, -58)
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(yard, (frame * Vector3.new(-16, 5, -22)):Lerp(here.Position, 0.45))
	end, 62)
	kit.reveal()
	task.spawn(Talk.scene, Lines.Hide)
	Feedback.play("Garage")
	during(6.4, function(t, delta)
		garage(math.clamp((t - 0.3) / 2.2, 0, 1))
		creep(delta)
	end)
	Feedback.play("Garage")
	during(2, function(t)
		garage(1 - math.clamp(t / 1.7, 0, 1))
	end)
	garage(0)

	-- They come right past.
	local patrol = kit.vehicle("Cruiser")
	patrol.Name = "Cruiser"
	kit.flash(1, patrol)
	local low = frame * Vector3.new(4, 3.4, -30)
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(low, frame * Vector3.new(-14 + t * 5, 3, -64))
	end, 60)
	local from = os.clock()
	talk(Lines.Patrol, function(t)
		kit.drive(patrol, road(Highway.House[1] - 34 + t * 11, 9, 0.05), t * 11)
	end)
	during(math.max(0, 5 - (os.clock() - from)), function()
		local t = os.clock() - from
		kit.drive(patrol, road(Highway.House[1] - 34 + t * 11, 9, 0.05), t * 11)
	end)
	kit.cut()
	kit.flash(1, nil)
	patrol:Destroy()

	-- Inside.
	Talk.ready(Lines.Home)
	local base = ((world :: Folder):FindFirstChild("SafeRoom") :: Instance):GetAttribute("Base") :: CFrame
	local spots = {
		base * CFrame.new(-7.1, 0, -0.45) * CFrame.Angles(0, math.rad(-66), 0), base * CFrame.new(-2.5, 0, 3.55),
		base * CFrame.new(7.1, 0, -0.45) * CFrame.Angles(0, math.rad(66), 0), base * CFrame.new(1.5, 0, 3.55),
	}
	for k, one in crew do
		one.at, one.move, one.low = spots[k], "sit", true
	end
	driver.at = CFrame.new(0, -500, 0)
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(base * Vector3.new(math.sin(t * 0.12) * 1.2, 4.9, -9.6 + math.min(1.4, t * 0.1)), base * Vector3.new(0, 2.35, 2.4))
	end, 56)
	kit.reveal()
	Talk.scene(Lines.Home)
	task.wait(0.4)
end

-- Puts the road away and tidies up.
function Drive.finish()
	takeWheel(false)
	clear()
	for i = 1, 3 do
		kit.flash(i, nil)
	end
	for _, name in { "Engine", "Sirens", "Rails" } do
		Feedback.loop(name, 0)
	end
	if world then
		(world :: Folder).Parent = ReplicatedStorage
		world = nil
	end
	van:Destroy()
	kit.dismiss(driver)
end

-- Whether they have been over the tracks yet.
function Drive.trying(): boolean
	return first
end

return Drive
