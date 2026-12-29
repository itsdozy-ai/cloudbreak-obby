--!strict
-- How the night starts: the four of them drive in talking, park, walk down along the
-- lake together and sit down at the gazebo. It can be skipped at any time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Lines = require(ReplicatedStorage.Shared.Lines)
local Feedback = require(script.Parent.Feedback)
local Hud = require(script.Parent.Hud)
local Talk = require(script.Parent.Talk)
local Track = require(script.Parent.Track)

local Opening = {}

local CREW = { "Kyree", "Damari", "Mike", "Raman" }
local RAISED = 0.1 -- of the car over the road
-- Up the street on the far side of the lake, and over to the curb where the path starts.
local IN = {
	Vector2.new(-236, 298), Vector2.new(-263, 257), Vector2.new(-291, 217), Vector2.new(-308, 197), Vector2.new(-325, 179),
	Vector2.new(-339, 163), Vector2.new(-350, 151.5), Vector2.new(-362, 143.5),
}
-- From there down round the end of the lake and out to the gazebo.
local WALK = {
	Vector2.new(-347, 137), Vector2.new(-339, 124), Vector2.new(-331, 107), Vector2.new(-323, 90), Vector2.new(-318, 71), Vector2.new(-311, 54),
	Vector2.new(-301, 38), Vector2.new(-293, 20), Vector2.new(-296, 2), Vector2.new(-311, -7), Vector2.new(-330, -9), Vector2.new(-349, -10),
	Vector2.new(-368, -13), Vector2.new(-384, -22), Vector2.new(-398, -36), Vector2.new(-406, -53), Vector2.new(-412, -71), Vector2.new(-416, -90),
	Vector2.new(-412, -108), Vector2.new(-406, -126), Vector2.new(-399, -144), Vector2.new(-392, -162), Vector2.new(-384, -179), Vector2.new(-377, -188),
	Vector2.new(-362, -179), Vector2.new(-344.5, -169.9),
}
local STROLL = 5.2 -- studs a second

local skipping = false
local home: Model? = nil -- the car they came in, which stays where they left it

local function rideIn(): Track.Line
	return Track.through(IN, 38)
end

-- The car, `s` studs along a line, heading back along it if `back`.
local function spot(line: Track.Line, s: number, side: number, back: boolean): CFrame
	local at = Track.at(line, math.clamp(s, 0.5, line.total - 0.5), side)
	local feet = Vector3.new(at.X, Track.ground(at.X, at.Z, at.Y) + RAISED, at.Z)
	return CFrame.new(feet) * at.Rotation * CFrame.Angles(0, if back then math.pi else 0, 0)
end

local function lights(car: Model, on: boolean)
	for _, item in car:GetDescendants() do
		if item:IsA("Light") or item:IsA("Beam") then
			item.Enabled = on
		elseif item:IsA("BasePart") and (string.sub(item.Name, 1, 9) == "Headlight" or string.sub(item.Name, 1, 9) == "Taillight") then
			item.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		end
	end
end

-- Leaves their car standing in its space.
function Opening.park(kit: any)
	if home then
		home:Destroy()
	end
	local car = kit.vehicle("Ride")
	car.Name = "Own"
	local line = rideIn()
	kit.drive(car, spot(line, line.total, 0, false), 0)
	lights(car, false)
	home = car
end

local function during(seconds: number, each: ((t: number, delta: number) -> ())?)
	local from = os.clock()
	local before = from
	while not skipping and os.clock() - from < seconds do
		if each then
			each(os.clock() - from, os.clock() - before)
		end
		before = os.clock()
		task.wait()
	end
end

-- Plays some lines while `each` runs every frame.
local function talk(lines: { Lines.Line }, each: ((t: number, delta: number) -> ())?, before: ((line: Lines.Line) -> ())?)
	for _, line in lines do
		if skipping then
			return
		end
		if before then
			before(line)
		end
		local going = true
		task.spawn(function()
			Talk.scene({ line })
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
end

local function show(kit: any)
	if home then
		home:Destroy()
		home = nil
	end
	local gazebo: CFrame = kit.gazebo
	local cast: { [string]: any } = {}
	for _, name in CREW do
		cast[name] = kit.bring(name, CFrame.new(0, -500, 0), "sit")
	end
	Talk.ready(Lines.Cruise)
	local car = kit.vehicle("Ride")
	car.Name = "Own"
	local function fact(name: string): any
		return car:GetAttribute(name)
	end
	local wheel = fact("Driver") :: Vector3
	local floor, rows, side = fact("Floor") :: number, fact("Rows") :: Vector2, fact("Side") :: number
	local seats = { Raman = wheel, Kyree = Vector3.new(-wheel.X, wheel.Y, wheel.Z), Damari = Vector3.new(-side, floor, rows.Y), Mike = Vector3.new(side, floor, rows.Y) }
	for name, figure in cast do
		figure.move = if name == "Raman" then "drive" else "sit"
		figure.low = fact("Low") == true
	end

	-- It drives by itself for as long as they are in it.
	local line, s, speed, wanted, back, lane = Track.drive, 560, 24, 24, true, -5
	local here = spot(line, s, lane, back)
	local rolled = 0
	local driving = true
	local function roll(delta: number)
		speed += math.clamp(wanted - speed, -11 * delta, 8 * delta)
		s += speed * delta * (if back then -1 else 1)
		rolled += speed * delta
		here = spot(line, s, lane, back)
		kit.drive(car, here, rolled / 1.4)
		for name, figure in cast do
			figure.at = here * CFrame.new(seats[name])
		end
	end
	roll(0)
	task.spawn(function()
		local before = os.clock()
		while driving do
			task.wait()
			if driving then
				roll(os.clock() - before)
			end
			before = os.clock()
		end
	end)

	-- Coming up the road.
	local post = Track.at(Track.drive, 478, 13)
	local eye = Vector3.new(post.X, Track.ground(post.X, post.Z, post.Y) + 4.6, post.Z)
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(eye, here.Position + Vector3.new(0, 3.4 + t * 0.2, 0))
	end, 52)
	kit.reveal()
	Hud.big("CRAZY STORY", "Lakeside. Centreville, Virginia.", nil)
	during(3.4)
	Hud.big(nil)

	-- Inside with them. The camera is on whichever half is talking.
	local half = ""
	wanted = 16
	kit.peel(car, true)
	local glass = car:FindFirstChild("Glass") :: BasePart?
	local tint = if glass then glass.Transparency else 0
	talk(Lines.Cruise, function()
		kit.fill((here * CFrame.new(0.4, floor + 3.7, if half == "Front" then wheel.Z - 2 else rows.Y - 2.6)).Position, 9, 0.7)
	end, function(said)
		if said[3] == half then
			return
		end
		half = said[3]
		if glass then
			glass.Transparency = if half == "Front" then 1 else tint
		end
		if half == "Front" then
			kit.watch(function(t: number): CFrame
				return (here * CFrame.lookAt(Vector3.new(0.5 - t * 0.02, floor + 3.65, wheel.Z - 2.7), Vector3.new(0, floor + 2.95, wheel.Z + 1.4)))
			end, 72)
		else
			kit.watch(function(t: number): CFrame
				return (here * CFrame.lookAt(Vector3.new(3.4, floor + 3.5, rows.Y - 3.9 + t * 0.04), Vector3.new(-0.4, floor + 2.75, rows.Y)))
			end, 62)
		end
	end)
	kit.fill(nil)
	if skipping then
		driving = false
		return
	end

	-- In past the sign.
	Talk.ready(Lines.Parked)
	kit.cut()
	kit.peel(car, false)
	if glass then
		glass.Transparency = tint
	end
	s, speed, wanted = 118, 21, 21
	eye = Vector3.new(332, Track.ground(332, 558, 38) + 10, 558)
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(eye - Vector3.new(t * 0.5, 0, 0), Vector3.new(289, eye.Y - 4, 568))
	end, 58)
	kit.reveal()
	during(3.9)

	-- And into a space, without a care.
	line = rideIn()
	s, speed, wanted, back, lane = math.max(1, line.total - 74), 20, 20, false, 0
	here = spot(line, s, lane, back)
	eye = Vector3.new(-384, Track.ground(-384, 156, 34) + 4.2, 156)
	kit.watch(function(): CFrame
		return CFrame.lookAt(eye, here.Position + Vector3.new(0, 2.6, 0))
	end, 54)
	during(5, function()
		local left = line.total - 0.5 - s
		wanted = if left < 0.3 then 0 else math.min(20, math.max(1.6, math.sqrt(left * 13)))
		speed = math.min(speed, wanted + 0.5)
	end)
	driving = false
	if skipping then
		return
	end
	Feedback.play("Switch")
	lights(car, false)
	during(0.6)
	-- They stand on the curb and look at how it is parked.
	for i, name in CREW do
		local spots = { Vector3.new(7, 0, -0.4), Vector3.new(7.2, 0, 2.3), Vector3.new(6.3, 0, 5), Vector3.new(6.1, 0, -3.2) }
		local place, toward = here * spots[i], here * Vector3.new(({ 15, 14, 9, 11 })[i], 0, ({ 1, -1, -3, 4 })[i])
		local feet = Vector3.new(place.X, Track.ground(place.X, place.Z, here.Y), place.Z)
		cast[name].move, cast[name].low = "idle", false
		cast[name].at = CFrame.lookAt(feet, Vector3.new(toward.X, feet.Y, toward.Z))
	end
	eye = here * Vector3.new(17.5, 0, 2.5)
	eye = Vector3.new(eye.X, Track.ground(eye.X, eye.Z, here.Y) + 5, eye.Z)
	kit.fill(eye, 26, 1)
	kit.watch(function(t: number): CFrame
		return CFrame.lookAt(eye - Vector3.new(0, t * 0.05, 0), here * Vector3.new(4.6, 3.1, 1))
	end, 54)
	talk(Lines.Parked)
	kit.fill(nil)

	-- Down by the lake together, on foot.
	kit.cut()
	Opening.park(kit)
	car:Destroy()
	for name, figure in cast do
		figure.move, figure.low = "walk", false
		figure.stride = math.random() * 6
		if name == "Raman" then
			figure.stride = cast.Kyree.stride + 2
		end
	end
	local path = Track.through(WALK, 35)
	local at = 0
	local function group(delta: number, narrow: boolean)
		at += STROLL * delta
		for i, name in { "Kyree", "Damari", "Mike", "Raman" } do
			local figure = cast[name]
			local across = if narrow then ({ 0.95, -0.95, -0.9, 0.95 })[i] else ({ 0.95, -0.95, -2.8, 2.9 })[i]
			local behind = if narrow then ({ 0, 0.3, 2.9, 3.1 })[i] else ({ 0, 0.3, 1.2, 0.9 })[i]
			local place = Track.at(path, at - behind, across)
			local feet = Vector3.new(place.X, Track.ground(place.X, place.Z, place.Y), place.Z)
			figure.stride += delta * STROLL * 2 * math.pi / 4.4
			figure.at = CFrame.new(feet) * place.Rotation
		end
	end
	local function middle(): Vector3
		return (cast.Kyree.at.Position + cast.Damari.at.Position + cast.Mike.at.Position + cast.Raman.at.Position) / 4 + Vector3.new(0, 3.7, 0)
	end
	for take, lines in Lines.Walk do
		if skipping then
			return
		end
		Talk.ready(lines)
		at = ({ 72, 228, path.total - 47 })[take]
		group(0, take == 3)
		if take == 1 then -- walking at the camera, with the car behind them
			kit.watch(function(t: number): CFrame
				local ahead = Track.at(path, at + 11.5, 2.4 - t * 0.2)
				return CFrame.lookAt(Vector3.new(ahead.X, Track.ground(ahead.X, ahead.Z, ahead.Y) + 4.5, ahead.Z), middle())
			end, 50)
		elseif take == 2 then -- from the land side, with the lake behind them
			local along = Track.at(path, at)
			local land = if (gazebo.Position - along.Position):Dot(along.RightVector) > 0 then -1 else 1
			kit.watch(function(): CFrame
				local by = Track.at(path, at + 5, land * 10.5)
				return CFrame.lookAt(Vector3.new(by.X, Track.ground(by.X, by.Z, by.Y) + 4.4, by.Z), middle())
			end, 52)
		else -- out over the water to the lights
			local by = Track.at(path, path.total - 76, -1)
			local from = Vector3.new(by.X, Track.ground(by.X, by.Z, by.Y) + 5.6, by.Z)
			kit.watch(function(t: number): CFrame
				return CFrame.lookAt(from + Vector3.new(0, t * 0.12, 0), middle():Lerp(gazebo.Position + Vector3.new(0, 5, 0), 0.28))
			end, 54)
		end
		if take == 1 then
			kit.reveal()
		end
		local function on(_: number, delta: number)
			group(delta, take == 3)
			if take < 3 then
				kit.fill(workspace.CurrentCamera.CFrame.Position, 24, 0.9)
			end
		end
		during(0.5, on)
		talk(lines, on)
		during(0.4, on)
		kit.fill(nil)
	end
end

-- Plays it all. The screen is dark afterwards, and nobody from it is left standing.
function Opening.play(kit: any)
	skipping = false
	Hud.skip(function()
		skipping = true
		Talk.stop()
	end)
	local ok, problem = pcall(show, kit)
	if not ok then
		warn("The opening stopped:", problem)
	end
	Hud.skip(nil)
	Hud.big(nil)
	kit.fill(nil)
	kit.cut()
	Talk.stop()
	for _, name in CREW do
		local figure = Talk.figures[name]
		if figure then
			kit.dismiss(figure)
		end
	end
	for _, item in kit.stage:GetChildren() do
		if item.Name == "Own" and item ~= home then
			item:Destroy()
		end
	end
	Opening.park(kit)
end

return Opening
