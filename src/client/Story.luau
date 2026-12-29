--!strict
-- The night from start to finish: hanging out at the gazebo, spades, the snitch,
-- the run, and the ride home. Everything here plays on this player's screen only.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Lines = require(ReplicatedStorage.Shared.Lines)
local Body = require(script.Parent.Body)
local Bust = require(script.Parent.Bust)
local Chase = require(script.Parent.Chase)
local Feedback = require(script.Parent.Feedback)
local Figure = require(script.Parent.Figure)
local Hud = require(script.Parent.Hud)
local Music = require(script.Parent.Music)
local Opening = require(script.Parent.Opening)
local Panel = require(script.Parent.Panel)
local Snack = require(script.Parent.Snack)
local Spades = require(script.Parent.Table)
local Talk = require(script.Parent.Talk)
local Track = require(script.Parent.Track)
local Ui = require(script.Parent.Ui)
local Voice = require(script.Parent.Voice)

local Story = {}

local GREEN, RED = Color3.fromRGB(126, 206, 122), Color3.fromRGB(214, 58, 52)

local stage: Folder -- everything made for the scenes
local remotes: any
local gazebo: CFrame
local people: { any } = {} -- everybody who moves this frame
local friends: { any } = {}
local chasing = false
local view: ((t: number) -> CFrame)? = nil -- where a scene wants the camera
local viewSince = 0
local lens = 70
local sitPrompt: ProximityPrompt
local marker: any, markerText: any
local grade: ColorCorrectionEffect
local sat: BindableEvent = Instance.new("BindableEvent")
local answered: BindableEvent = Instance.new("BindableEvent")
local flashing: { { red: BasePart, blue: BasePart } } = {}
local busy = false
local finishedOnce = false

---------------------------------------------------------------- the camera
local function look(from: Vector3, at: Vector3): CFrame
	return CFrame.lookAt(from, at)
end

-- A shot that drifts from one place to another.
local function shot(from: CFrame, to: CFrame?, seconds: number?, wide: number?)
	viewSince = os.clock()
	lens = wide or 60
	view = function(t)
		if not to then
			return from
		end
		local share = math.clamp(t / (seconds or 4), 0, 1)
		return from:Lerp(to, share * share * (3 - 2 * share))
	end
end

local function cut()
	Hud.fade(1, 0.25)
end
local function reveal()
	task.spawn(Hud.fade, 0, 0.35)
end

---------------------------------------------------------------- the cast
local function bring(name: string, at: CFrame, move: string): any
	local figure = Figure.new(name, stage)
	figure.at = at
	figure.move = move
	Talk.figures[name] = figure
	table.insert(people, figure)
	figure:step(0, true)
	return figure
end

local function dismiss(figure: any)
	local index = table.find(people, figure)
	if index then
		table.remove(people, index)
	end
	if Talk.figures[figure.name] == figure then
		Talk.figures[figure.name] = nil
	end
	figure:destroy()
end

-- A flashlight that really shines, with a beam you can see.
local function torch(figure: any)
	local bulb = figure.model:FindFirstChild("Bulb")
	if not bulb then
		return
	end
	local down = figure:underside(bulb) -- out of the front of the flashlight
	local spot = Instance.new("SpotLight")
	spot.Face = down
	spot.Shadows = true
	spot.Angle, spot.Range, spot.Brightness, spot.Color = 46, 60, 5, Color3.fromRGB(255, 246, 214)
	spot.Parent = bulb
	local near, far = Instance.new("Attachment"), Instance.new("Attachment")
	far.CFrame = CFrame.new(Vector3.FromNormalId(down) * 30)
	near.Parent, far.Parent = bulb, bulb
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = near, far
	beam.Width0, beam.Width1 = 0.4, 13
	beam.FaceCamera = true
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 246, 214))
	beam.Transparency = NumberSequence.new(0.78, 1)
	beam.Segments = 1
	beam.Parent = bulb
end

local function officers(): { any }
	local list = {}
	for i, name in { "OfficerA", "OfficerB", "OfficerC" } do
		local cop = bring(name, CFrame.new(0, -500, 0), "beam")
		torch(cop)
		if i == 1 then
			Talk.figures.Officer = cop
		end
		list[i] = cop
	end
	return list
end

local function vehicle(name: string): Model
	local model = (ReplicatedStorage:WaitForChild("Rides"):WaitForChild(name) :: Model):Clone()
	-- Remember where each part sits, so the whole thing can be moved as one.
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part:SetAttribute("Rest", part.CFrame)
			part.CanCollide = false
		end
	end
	model.Parent = stage
	return model
end

-- `rolled` is how far it has gone, for wheels that turn.
local function drive(model: Model, to: CFrame, rolled: number?)
	local parts, places = {}, {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			local place = to * (part:GetAttribute("Rest") :: CFrame)
			table.insert(places, if part:GetAttribute("Spins") then place * CFrame.Angles(-(rolled or 0), 0, 0) else place)
		end
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Opens the ride's door: 0 is shut, 1 is wide open. A real one swings, a van's slides.
local function door(van: Model, open: number)
	local hinge = van:GetAttribute("Hinge") :: Vector3?
	for _, part in van:GetChildren() do
		if part:IsA("BasePart") and (part:GetAttribute("Swings") or part:GetAttribute("Slides")) then
			local shut = part:GetAttribute("Shut") :: CFrame? or part:GetAttribute("Rest") :: CFrame
			part:SetAttribute("Shut", shut)
			if hinge then
				part:SetAttribute("Rest", CFrame.new(hinge) * CFrame.Angles(0, open * 1.15, 0) * CFrame.new(-hinge) * shut)
			else
				part:SetAttribute("Rest", CFrame.new(0.3 * math.min(1, open * 6), 0, 5.4 * open) * shut)
			end
		end
	end
end

-- Takes the near side off a car so the camera can look in, or puts it back.
local function peel(van: Model, off: boolean)
	for _, part in van:GetChildren() do
		if part:IsA("BasePart") and part:GetAttribute("Shell") then
			local solid = part:GetAttribute("Solid") :: number? or part.Transparency
			part:SetAttribute("Solid", solid)
			part.Transparency = if off then 1 else solid
			for _, child in part:GetChildren() do
				if child:IsA("SurfaceGui") then
					child.Enabled = not off
				end
			end
		end
	end
end

local function level(x: number, z: number, near: number): Vector3
	return Vector3.new(x, Track.ground(x, z, near), z)
end

-- What the bigger scenes, each in a module of its own, need from here.
local hero: any = nil -- you, sitting with the others
local kit: any = {
	shot = shot, cut = cut, reveal = reveal, bring = bring, dismiss = dismiss, officers = officers, vehicle = vehicle, drive = drive, door = door, peel = peel,
	-- A camera that works out where it is every frame.
	watch = function(where: (t: number) -> CFrame, wide: number)
		viewSince = os.clock()
		lens = wide
		view = where
	end,
	flash = function(i: number, car: Model)
		flashing[i] = { red = car:FindFirstChild("Red") :: BasePart, blue = car:FindFirstChild("Blue") :: BasePart }
	end,
	-- A soft light from beside the camera, so faces show in the dark. nil puts it out.
	fill = function(at: Vector3?, range: number?, power: number?)
		local lamp = stage:FindFirstChild("Fill") :: Part?
		if not at then
			if lamp then
				lamp:Destroy()
			end
			return
		end
		if not lamp then
			local made = Instance.new("Part")
			made.Name = "Fill"
			made.Size, made.Transparency = Vector3.one, 1
			made.Anchored, made.CanCollide, made.CanQuery, made.CastShadow = true, false, false, false
			local light = Instance.new("PointLight")
			light.Color, light.Shadows = Color3.fromRGB(214, 222, 255), false
			light.Parent = made
			made.Parent = stage
			lamp = made
		end
		local glow = (lamp :: Part):FindFirstChildOfClass("PointLight") :: PointLight
		glow.Range, glow.Brightness = range or 24, power or 1;
		(lamp :: Part).CFrame = CFrame.new(at)
	end,
	friends = function(): { any }
		return friends
	end,
	hero = function(): any
		return hero
	end,
}

---------------------------------------------------------------- hanging out
local function seatFriends()
	for _, friend in friends do
		dismiss(friend)
	end
	friends = {}
	for i, name in Talk.others do
		friends[i] = bring(name, gazebo, "sit")
	end
	Spades.sit(friends)
end

local sitPanel: any, losePanel: any, winPanel: any
local function ask(panel: any, fallback: string): string
	local answer: string? = nil
	panel.closed = function()
		answered:Fire(answer or fallback)
	end
	panel.choose = function(value: string)
		answer = value
		panel:hide()
	end
	panel:show()
	return answered.Event:Wait()
end

-- Waits for the player to walk up and sit down.
local walkedUp = false
local function hang(): string
	view = nil
	-- The first time, you walk over from where you came in.
	Body.back(if walkedUp then gazebo * CFrame.new(0, 3.2, 13) else nil)
	walkedUp = true
	Talk.setYou(Talk.you)
	seatFriends()
	Hud.objective("Sit down with the crew")
	marker.Enabled = true
	sitPrompt.Enabled = true
	local arrived = false
	local waiting = true
	task.spawn(function()
		while waiting do
			local away = Body.near(gazebo.Position)
			if away < 70 and not arrived then
				arrived = true
				Talk.scene(Lines.Arrive)
			elseif away < 90 then
				local who = Talk.others[math.random(3)]
				Talk.chat(who, Talk.pick(Lines.Waiting[who]), 9)
			end
			task.wait(1)
		end
	end)
	local choice = "story"
	repeat
		sat.Event:Wait()
		choice = if finishedOnce then ask(sitPanel, "cancel") else "story"
	until choice ~= "cancel"
	waiting = false
	Talk.stop()
	marker.Enabled = false
	sitPrompt.Enabled = false
	Hud.objective(nil)
	Body.leave()
	return choice
end

local function seatYou()
	if not hero then
		hero = bring(Talk.you, Spades.seat(1), "sit")
	end
	Spades.you(hero)
end
local function leaveSeat()
	Spades.you(nil)
	if hero then
		dismiss(hero)
		hero = nil
	end
end

-- Close in, from the corner between you and the friend on your right, so all four of
-- you are in the picture.
local function atTable()
	local eye, middle = (gazebo * CFrame.new(5, 6.1, 5)).Position, (gazebo * CFrame.new(-0.5, 2.75, -0.5)).Position
	shot(look(eye + (eye - middle).Unit * 0.8, middle), look(eye, middle), 5, 54)
end

-- Raman passes a bag round before the cards are dealt.
local function snack()
	local giver = Talk.figures.Raman
	if not giver then
		return
	end
	Talk.ready(Lines.Snack)
	local bag = Snack.bag(giver)
	local middle = (gazebo * CFrame.new(0, 3.5, 0)).Position
	local going = true
	task.spawn(function()
		local since = os.clock()
		while going and giver.model.Parent do
			giver.reaching = middle + Vector3.new(0, math.sin(os.clock() * 1.6) * 0.08, 0)
			giver.reachShare = math.min(1, (os.clock() - since) / 0.5) * 0.92
			task.wait()
		end
	end)
	-- The others help themselves, one after another.
	local others = {}
	for _, figure in { friends[1], friends[2], friends[3], hero } do
		if figure ~= giver then
			table.insert(others, figure)
		end
	end
	for i, figure in others do
		task.delay(3.4 + i * 1.9, function()
			if going and figure.model.Parent then
				Snack.take(figure, middle)
			end
		end)
	end
	Talk.scene(Lines.Snack)
	going = false
	Snack.done(giver, bag, others)
end

---------------------------------------------------------------- out of nowhere
local window: Folder?
-- A window that is not on any real building, up out of the way of the map.
local function neighborWindow(): (CFrame, () -> ())
	local home = CFrame.new(0, 900, 0)
	local folder = Instance.new("Folder")
	folder.Name = "Window"
	local function add(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Size, part.CFrame, part.Color = Vector3.new(sx, sy, sz), home * CFrame.new(x, y, z), color
		part.Material = material or Enum.Material.SmoothPlastic
		part.Anchored, part.CanCollide = true, false
		part.Parent = folder
		return part
	end
	local rgb = Color3.fromRGB
	local siding, trim = rgb(110, 132, 152), rgb(238, 238, 234)
	add(-13, 5, 0, 18, 26, 1, siding, Enum.Material.WoodPlanks)
	add(13, 5, 0, 18, 26, 1, siding, Enum.Material.WoodPlanks)
	add(0, 14, 0, 8, 10, 1, siding, Enum.Material.WoodPlanks)
	add(0, -4, 0, 8, 10, 1, siding, Enum.Material.WoodPlanks)
	add(-4.2, 5, -0.4, 0.8, 9, 1, trim)
	add(4.2, 5, -0.4, 0.8, 9, 1, trim)
	add(0, 9.3, -0.4, 9.2, 0.8, 1, trim)
	add(0, 1, -0.7, 10, 0.6, 1.8, trim)
	local wall = add(0, 5, 7, 14, 14, 0.5, rgb(34, 30, 40))
	add(-3.1, 5, 0.9, 2, 8.4, 0.3, rgb(150, 70, 84), Enum.Material.Fabric)
	add(3.1, 5, 0.9, 2, 8.4, 0.3, rgb(150, 70, 84), Enum.Material.Fabric)
	add(2.8, 3.4, 5, 0.3, 5, 0.3, rgb(90, 80, 70))
	for row = 0, 15 do -- the edges of the boards
		local y = -7 + row * 1.5
		for _, x in if y > 0.5 and y < 9.8 then { -13, 13 } else { 0 } do
			add(x, y, -0.52, if x == 0 then 44 else 17.4, 0.12, 0.06, rgb(84, 104, 122))
		end
	end
	for _, side in { -1, 1 } do
		add(side * 6.1, 5, -0.7, 2.6, 8.8, 0.3, rgb(44, 52, 66))
		for slat = 0, 8 do
			add(side * 6.1, 1.4 + slat * 0.9, -0.9, 2.1, 0.5, 0.16, rgb(58, 68, 84))
		end
	end
	add(0, 0, -1.4, 8.6, 1.2, 1.5, rgb(122, 84, 58), Enum.Material.WoodPlanks)
	for i = 0, 8 do
		add(-3.8 + i * 0.95, 0.9, -1.4, 0.8, 0.9, 0.9, rgb(70, 112, 58), Enum.Material.LeafyGrass)
		add(-3.8 + i * 0.95, 1.5, -1.5, 0.5, 0.5, 0.5, if i % 2 == 0 then rgb(232, 84, 96) else rgb(250, 206, 92))
	end
	local shade = add(2.8, 6.4, 5, 2, 1.6, 2, rgb(60, 56, 54))
	folder.Parent = stage
	window = folder
	return home, function()
		wall.Color = rgb(232, 196, 140)
		shade.Color = rgb(255, 232, 176)
		shade.Material = Enum.Material.Neon
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color = 26, 2.4, rgb(255, 214, 150)
		light.Parent = shade
		Feedback.play("Switch")
	end
end

local function snitch()
	-- Somebody's light comes on.
	Talk.ready(Lines.Snitch)
	cut()
	local home, lightUp = neighborWindow()
	local neighbor = bring("Neighbor", home * CFrame.new(0, 0.6, 3.2), "idle")
	shot(look(home * Vector3.new(-5, 7, -19), home * Vector3.new(0, 5, 0)), look(home * Vector3.new(-1.6, 6, -10), home * Vector3.new(0.2, 5, 2)), 6, 50)
	reveal()
	task.wait(0.8)
	lightUp()
	neighbor.move = "phone"
	task.wait(0.7)
	Talk.scene(Lines.Snitch)

	-- Back at the gazebo.
	Talk.ready(Lines.Notice)
	cut()
	dismiss(neighbor)
	if window then
		window:Destroy()
	end
	for _, friend in friends do
		friend.move = "sit"
	end
	seatYou()
	shot(look((gazebo * CFrame.new(-5.4, 6.3, 5.6)).Position, (gazebo * CFrame.new(0.5, 2.8, -0.5)).Position), look((gazebo * CFrame.new(-4.7, 6, 5)).Position, (gazebo * CFrame.new(0.5, 2.9, -0.5)).Position), 6, 54)
	reveal()
	Talk.scene(Lines.Notice)

	cut()
	local cops = Bust.play(kit)
	leaveSeat()
	return cops
end

local function clearCars()
	table.clear(flashing)
	for _, item in stage:GetChildren() do
		if item.Name == "Cruiser" or item.Name == "Ride" then
			item:Destroy()
		end
	end
end

---------------------------------------------------------------- how it ends
local function caught(result: Chase.Result, you: any, cops: { any })
	-- The cops catch up and crowd round, and the color drains away.
	Feedback.play("Oof")
	TweenService:Create(grade, TweenInfo.new(0.8), { Saturation = -0.75, Contrast = 0.25 }):Play()
	you.move = "caught"
	local at = you.at
	for i, cop in cops do
		local spot = at * CFrame.Angles(0, ({ 2.5, 3.8, 3.14 })[i], 0) * CFrame.new(0, 0, -5.8)
		local feet = level(spot.X, spot.Z, at.Y)
		cop.at = look(feet, Vector3.new(at.X, feet.Y, at.Z))
		cop.move = "beam"
	end
	for i, friend in friends do
		friend.move = "caught"
		friend.at = at * CFrame.new(({ -4.2, 4.2, 7.4 })[i], 0, ({ 0.6, 0.4, 1.4 })[i])
	end
	Chase.tidy()
	viewSince = os.clock()
	lens = 56
	-- From in front, down the way you were running, where nothing is in the way.
	view = function(t)
		local turn = at * CFrame.Angles(0, -0.24 + math.min(0.5, t * 0.07), 0)
		return look((turn * CFrame.new(0, 6, -16)).Position, at.Position + Vector3.new(0, 8, 0)) -- faces sit below the words
	end
	Hud.big("MISSION FAILED", result.reason, RED)
	Talk.scene({ Lines.Caught[math.random(#Lines.Caught)] })
	task.wait(1)
end

-- Two people reach out and slap hands in the middle.
local function dap(a: any, b: any)
	local function between(): Vector3
		return (a.headAt :: Vector3):Lerp(b.headAt, 0.5) - Vector3.new(0, 1.15, 0)
	end
	local middle = between()
	a.move, b.move = "reach", "reach"
	local from = os.clock()
	local hit = false
	while os.clock() - from < 0.75 do
		local t = (os.clock() - from) / 0.75
		local share = math.sin(math.min(1, t * 1.25) * math.pi) ^ 0.6
		a.reachShare, b.reachShare = share, share
		-- They ride along, so the meeting place does too.
		middle = between()
		a.reaching, b.reaching = middle, middle
		if t > 0.38 and not hit then
			hit = true
			Feedback.play("Dap")
			local spark = Instance.new("Part")
			spark.Shape = Enum.PartType.Ball
			spark.Size = Vector3.new(0.3, 0.3, 0.3)
			spark.Color, spark.Material = Color3.fromRGB(255, 236, 160), Enum.Material.Neon
			spark.Anchored, spark.CanCollide = true, false
			spark.CFrame = CFrame.new(middle)
			spark.Parent = stage
			TweenService:Create(spark, TweenInfo.new(0.2), { Size = Vector3.new(1.5, 1.5, 1.5), Transparency = 1 }):Play()
			task.delay(0.25, function()
				spark:Destroy()
			end)
		end
		task.wait()
	end
	a.reaching, b.reaching = nil, nil
	a.move, b.move = "sit", "sit"
end

local function ride(result: Chase.Result, you: any, cops: { any })
	-- The van is waiting at the front entrance with its door open.
	Hud.lights(0)
	Talk.ready(Lines.GetIn)
	Talk.ready(Lines.Safe)
	local start = Track.at(Track.drive, 0)
	start = CFrame.new(start.X, Track.ground(start.X, start.Z, start.Y), start.Z) * start.Rotation
	local van = vehicle("Ride")
	drive(van, start)
	local function fact(name: string): any
		return van:GetAttribute(name)
	end
	local wheel, curb, step = CFrame.new(fact("Driver")), fact("Curb") :: Vector3, fact("Step") :: Vector3
	local driver = bring("Driver", start * wheel, "drive")
	door(van, 1)
	drive(van, start)
	if fact("Hinge") then
		-- The door opens forward, so look in from behind it.
		shot(look((start * CFrame.new(17, 5.5, 15)).Position, (start * CFrame.new(2, 3.6, 2)).Position), look((start * CFrame.new(13.5, 5, 10)).Position, (start * CFrame.new(1.5, 3.8, 1.8)).Position), 5, 58)
	else
		shot(look((start * CFrame.new(15, 6, -8)).Position, (start * CFrame.new(3, 4, 4)).Position), look((start * CFrame.new(18, 5, 2)).Position, (start * CFrame.new(3, 4, 3)).Position), 5, 62)
	end
	-- Everybody piles in, one after another.
	local crew = { friends[1], friends[2], friends[3], you }
	task.spawn(function()
		Talk.scene(Lines.GetIn)
	end)
	local from = os.clock()
	local done = { false, false, false, false }
	local last = from
	while os.clock() - from < 2.9 do
		local beat = (os.clock() - last) * 13 -- how far legs turn since the last frame
		last = os.clock()
		for i, one in crew do
			local t = (os.clock() - from - (i - 1) * 0.45) / 1.35
			if t < 1 then
				local path = (start * CFrame.new(7.4, 0, 30)).Position:Lerp(start * curb, math.clamp(t / 0.86, 0, 1))
				if t > 0.86 then
					path = (start * curb):Lerp(start * step, (t - 0.86) / 0.14)
				end
				local ahead = if t > 0.86 then start * Vector3.new(0, 0, step.Z) else start * (curb - Vector3.zAxis)
				-- Up onto the seat at the end, so heads clear the roof.
				one.move = if t > 0.9 then "sit" else "run"
				one.stride += beat
				local flat = Vector3.new(ahead.X, path.Y, ahead.Z)
				one.at = if (flat - path).Magnitude > 0.2 then look(path, flat) else one.at
			elseif not done[i] then
				done[i] = true
				one.at = CFrame.new(0, -500, 0)
				Feedback.play("Swish")
			end
		end
		for i, cop in cops do
			local t = math.clamp((os.clock() - from - 1.2) / 2.4, 0, 1)
			cop.move = "chase"
			cop.stride += beat
			cop.at = start * CFrame.new(5 + ({ 0, 3.5, -3 })[i], 0, 62 - t * 38 + i * 3)
		end
		task.wait()
	end
	Feedback.play("Door")
	local shutting = os.clock()
	while os.clock() - shutting < 0.28 do
		door(van, 1 - (os.clock() - shutting) / 0.28)
		drive(van, start)
		task.wait()
	end
	door(van, 0)
	drive(van, start)
	Feedback.play("Peel")

	-- And off it goes. From here the van keeps driving behind the talking.
	local side, rows, floor = fact("Side") :: number, fact("Rows") :: Vector2, fact("Floor") :: number
	local seats = { { friends[1], -side, rows.X, math.pi }, { friends[2], side, rows.X, math.pi }, { friends[3], -side, rows.Y, 0 }, { you, side, rows.Y, 0 } }
	local moving = true
	local here = start
	task.spawn(function()
		local s, speed = 0, 0
		local before = os.clock()
		while moving do
			local delta = os.clock() - before
			before = os.clock()
			speed = math.min(25, speed + delta * 12)
			s = math.min(Track.drive.total - 1, s + speed * delta)
			local at = Track.at(Track.drive, s)
			here = CFrame.new(at.X, Track.ground(at.X, at.Z, at.Y) + 0.1, at.Z) * at.Rotation
			drive(van, here, s / 1.5)
			driver.at = here * wheel
			for _, one in seats do
				one[1].at = here * CFrame.new(one[2], floor, one[3]) * CFrame.Angles(0, one[4], 0)
			end
			task.wait()
		end
	end)
	for _, one in seats do
		one[1].move = "sit"
		one[1].low = fact("Low") == true
	end
	for i, cop in cops do
		cop.at = start * CFrame.new(3 + ({ 0, 4, -4 })[i], 0, 14 + i * 3)
		cop.move = "tired"
	end
	viewSince = os.clock()
	lens = 60
	local post = (start * CFrame.new(9, 6.4, 31)).Position
	view = function()
		return look(post, here.Position + Vector3.new(0, 7.5, 0)) -- keeps the van under the words
	end
	Feedback.play("Win")
	Hud.big("MISSION SUCCESSFUL", string.format("Got away in %d seconds with %d cards", math.floor(result.time), result.cards), GREEN)
	task.wait(3.6)
	Hud.big(nil)

	-- Inside: the near wall comes off so we can see everybody.
	cut()
	peel(van, true)
	viewSince = os.clock()
	local real = fact("Hinge") ~= nil
	lens = if real then 66 else 52
	view = function(t)
		local drift = math.sin(t * 0.3)
		if real then
			-- Right by the open side, so all you see is the inside of the car.
			return look((here * CFrame.new(5.5 - math.min(0.5, t * 0.05), 4.7, 3 + drift * 0.25)).Position, (here * CFrame.new(-0.6, 3.85, 3)).Position)
		end
		return look((here * CFrame.new(11.6 - math.min(1.4, t * 0.12), 6.1, 3.1 + drift * 0.5)).Position, (here * CFrame.new(0, 4.4, 3.1)).Position)
	end
	reveal()
	Talk.scene(Lines.Safe)
	for _, name in { Talk.you, table.unpack(Talk.others) } do
		Voice.prepare(name, Lines.Yay, true)
	end
	dap(friends[1], friends[3])
	dap(friends[2], you)
	task.spawn(dap, friends[1], friends[3])
	dap(friends[2], you)
	task.wait(0.15)
	for _, one in seats do
		one[1].move = "cheer"
		one[1].talkUntil = os.clock() + 2.4
	end
	Feedback.play("Cheer")
	Hud.say("Everybody", Lines.Yay, Ui.Gold, 2.4)
	Voice.chorus({ Talk.you, table.unpack(Talk.others) }, Lines.Yay)
	task.wait(2.8)
	for _, one in seats do
		one[1].move = "sit"
	end
	Talk.scene(Lines.After)
	moving = false
	dismiss(driver)
end

-- The run itself, again and again until you get away or walk off.
local function run(cops: { any }?)
	local again = true
	while again do
		cut()
		Body.leave()
		if not cops then
			cops = officers()
		end
		for _, friend in friends do
			friend.reaching = nil
		end
		local you = bring(Talk.you, gazebo, "run")
		Chase.prepare({ you = you, friends = friends, cops = cops }, stage)
		TweenService:Create(grade, TweenInfo.new(0.1), { Saturation = 0, Contrast = 0.1 }):Play()
		Music.chase(true)
		remotes.RunStarted:FireServer()
		chasing = true
		view = nil
		task.spawn(Hud.fade, 0, 0.3)
		Hud.prompt("Left stick: move and turn    A: jump    B: slide", "A D: move and turn    Space: jump    S: slide", "Swipe to move, turn, jump and slide", 5)
		local result = Chase.go()
		shot(Chase.eye(), nil, nil, 74)
		chasing = false
		clearCars()
		Talk.stop()
		if result.ok then
			remotes.Escaped:FireServer(result.time, result.cards)
			cut()
			Chase.clear()
			reveal()
			ride(result, you, cops)
			finishedOnce = true
			winPanel.detail.Text = string.format("Got away in %d seconds with %d cards.", math.floor(result.time), result.cards)
			again = ask(winPanel, "back") == "again"
		else
			caught(result, you, cops)
			Hud.big(nil)
			again = ask(losePanel, "back") == "again"
		end
		Hud.big(nil)
		Hud.lights(0)
		Music.chase(false)
		cut()
		Chase.clear()
		clearCars()
		dismiss(you)
		for _, cop in cops :: { any } do
			dismiss(cop)
		end
		Talk.figures.Officer = nil
		cops = nil
	end
	TweenService:Create(grade, TweenInfo.new(0.3), { Saturation = 0, Contrast = 0.1 }):Play()
end

---------------------------------------------------------------- running it all
-- The drive in and the walk down to the lake. Everybody is in their seats afterwards.
local function arrive()
	busy = true
	Body.leave()
	for _, friend in friends do
		dismiss(friend)
	end
	friends = {}
	leaveSeat()
	Opening.play(kit)
	seatFriends()
	seatYou()
end

local function night()
	-- The lake at night, until you have picked who you are.
	busy = true
	Body.leave()
	Opening.park(kit)
	shot(look((gazebo * CFrame.new(-30, 12, 44)).Position, (gazebo * CFrame.new(0, 5, 0)).Position), look((gazebo * CFrame.new(26, 10, 46)).Position, (gazebo * CFrame.new(0, 5, 0)).Position), 60, 50)
	while type(Players.LocalPlayer:GetAttribute("Hero")) ~= "string" do
		task.wait(0.1)
	end
	Figure.ready(12)
	cut()
	arrive()
	local seated = true
	while true do
		local choice: string
		if seated then
			atTable()
			reveal()
			choice = if finishedOnce then ask(sitPanel, "cancel") else "story"
			if choice == "cancel" then
				cut()
				leaveSeat()
				reveal()
			end
		end
		if not seated or choice == "cancel" then
			busy = false
			choice = hang()
			busy = true
			if choice == "story" and finishedOnce then
				cut()
				arrive()
			end
		end
		seated = false
		cut()
		if choice == "run" then
			leaveSeat()
			run()
		else
			seatYou()
			atTable()
			reveal()
			if choice == "story" then
				Talk.scene(Lines.Sat)
				snack()
			end
			local ended = Spades.play(if choice == "story" then 3 else nil, if choice == "story" then "Skip to the run" else "Get up")
			Talk.stop()
			if choice == "story" then
				if ended == "leave" then
					leaveSeat()
					run()
				else
					run(snitch())
				end
			else
				cut()
				leaveSeat()
			end
		end
		reveal()
	end
end

-- True while the player is walking around, not in a scene.
function Story.free(): boolean
	return not busy
end

-- Somebody new to play as.
function Story.recast(name: string)
	Talk.setYou(name)
	if not busy and gazebo and #friends > 0 then
		seatFriends()
	end
end

function Story.begin(root: Frame, playerGui: Instance, folder: any, escapedBefore: boolean)
	remotes = folder
	finishedOnce = escapedBefore
	stage = Instance.new("Folder")
	stage.Name = "Stage"
	stage.Parent = workspace
	local place = workspace:WaitForChild("Map"):WaitForChild("Gazebo")
	local floor = place:GetAttribute("Frame") :: Vector3
	gazebo = CFrame.lookAt(floor, floor + (place:GetAttribute("Out") :: Vector3))
	grade = Lighting:FindFirstChild("Grade") :: ColorCorrectionEffect
	Spades.setup(gazebo, root, stage)
	kit.stage, kit.gazebo = stage, gazebo

	local seat = Instance.new("Part")
	seat.Name = "YourSeat"
	seat.Size, seat.Transparency = Vector3.new(1, 1, 1), 1
	seat.Anchored, seat.CanCollide, seat.CanQuery = true, false, false
	seat.CFrame = gazebo * CFrame.new(0, 2.4, 4.1)
	seat.Parent = stage
	sitPrompt = Instance.new("ProximityPrompt")
	sitPrompt.ActionText, sitPrompt.ObjectText = "Sit down", "Spades"
	sitPrompt.KeyboardKeyCode, sitPrompt.GamepadKeyCode = Enum.KeyCode.E, Enum.KeyCode.ButtonX
	sitPrompt.MaxActivationDistance, sitPrompt.RequiresLineOfSight = 13, false
	sitPrompt.Enabled = false
	sitPrompt.Parent = seat
	sitPrompt.Triggered:Connect(function()
		if not busy and not Panel.busy() then
			sat:Fire()
		end
	end)
	marker = Ui.create("BillboardGui", { Name = "Marker", ResetOnSpawn = false, Size = UDim2.fromOffset(160, 74), StudsOffsetWorldSpace = Vector3.new(0, 15, 0), AlwaysOnTop = true, Enabled = false, Adornee = seat, Parent = playerGui }, {
		Ui.create("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.06), Size = UDim2.fromOffset(24, 24), Rotation = 45, BackgroundColor3 = Ui.Gold, BorderSizePixel = 0 }),
	})
	markerText = Ui.text({ Name = "Away", Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), TextSize = 22, TextStrokeTransparency = 0.4, Parent = marker })

	sitPanel = Panel.new(root, "Pull up a seat")
	sitPanel:button("Play the whole story", function()
		sitPanel.choose("story")
	end)
	sitPanel:button("Skip to the run", function()
		sitPanel.choose("run")
	end)
	sitPanel:button("Just play spades", function()
		sitPanel.choose("cards")
	end)
	sitPanel:button("Never mind", function()
		sitPanel.choose("cancel")
	end)
	losePanel = Panel.new(root, "Mission failed")
	losePanel:button("Try again", function()
		losePanel.choose("again")
	end)
	losePanel:button("Back to the gazebo", function()
		losePanel.choose("back")
	end)
	winPanel = Panel.new(root, "Mission successful")
	winPanel.detail = winPanel:text("", 30)
	winPanel:button("Back to the gazebo", function()
		winPanel.choose("back")
	end)
	winPanel:button("Run it again", function()
		winPanel.choose("again")
	end)
	task.spawn(night)
end

function Story.step(delta: number)
	if chasing then
		Chase.step(delta) -- moves its own people
	end
	for _, figure in people do
		if not chasing then
			figure:step(delta)
		end
	end
	Spades.step()
	Body.step(delta)
	local now = os.clock()
	if marker.Enabled then
		markerText.Text = string.format("%d studs", math.floor(Body.near(gazebo.Position)))
	end
	local side = math.floor(now * 1.6) % 2 == 0
	for _, bar in flashing do
		for part, on in { [bar.red] = side, [bar.blue] = not side } do
			part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = on
			end
		end
	end
	local camera = workspace.CurrentCamera
	if chasing or view then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = if chasing then Chase.eye() else (view :: any)(now - viewSince)
		camera.FieldOfView = if chasing then 74 else lens
	elseif camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
	end
end

return Story
