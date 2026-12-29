-- Builds the neighborhood from world.json, which holds the survey of the real
-- place at 3 studs to the metre: ground heights, lakes, paths, roads, buildings,
-- trees and parked cars. Run through build.sh.
--
-- Map data: Overture Maps Foundation and OpenStreetMap contributors (ODbL).
-- Heights, buildings' sizes and trees: USGS 3D Elevation Program lidar.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Kit = require("./kit")
local People = require("./people")
local Rides = require("./rides")

local Vector3, CFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance
local rgb, shade, M, part, within, post, strip = Kit.rgb, Kit.shade, Kit.M, Kit.part, Kit.within, Kit.post, Kit.strip
local world = serde.decode("json", fs.readFile("course/world.json"))
local rng = Kit.random(77)
local Homes = require("./homes")(rng)
local Details = require("./details")
local CurbMaker = require("./curbs")
local Street = require("./street")
local Curbs
-- Seats by the water between the lakes: how far along the way out, and on which side.
local NOOKS = { { 1690, 1 }, { 1742, -1 }, { 1830, -1 }, { 1850, 1 }, { 1900, -1 } }

local LEFT, TOP = -645, -855 -- the map's north-west corner
local function V(x, y, z) return Vector3.new(x, y, z) end

---------------------------------------------------------------- the ground
local function digit(s, i)
	local n = string.byte(s, i)
	return n > 92 and n - 36 or n - 35
end
local function height(col, row)
	local line = world.H[math.clamp(row, 0, #world.H - 1) + 1]
	local i = math.clamp(col, 0, #line // 2 - 1) * 2 + 1
	return (digit(line, i) * 90 + digit(line, i + 1)) / 20 - 40
end
local function ground(x, z)
	local a, b = (x - LEFT) / 8, (z - TOP) / 8
	local i, j = math.floor(a), math.floor(b)
	local u, v = a - i, b - j
	return (height(i, j) * (1 - u) + height(i + 1, j) * u) * (1 - v) + (height(i, j + 1) * (1 - u) + height(i + 1, j + 1) * u) * v
end
local covers = {}
for row, line in world.M do
	covers[row] = {}
	for count, kind in string.gmatch(line, "(%d*)(%a)") do
		for _ = 1, tonumber(count) or 1 do table.insert(covers[row], kind) end
	end
end
-- The sign at the front stands on an island in the middle of the road, with a lane past it
-- on either side.
for row = 1, #covers do
	for column = 1, #covers[row] do
		local x, z = LEFT + (column - 0.5) * 4, TOP + (row - 0.5) * 4
		if x > 196 and x < 306 and z > 537 + math.max(0, 214 - x) * 0.35 and z < 552 then covers[row][column] = "b" end
		if x > 226 and x < 308 and math.abs(z - 562) < 11.4 * math.min(1, 0.35 + (x - 226) / 30, 0.45 + (308 - x) / 10) then covers[row][column] = "a" end
	end
end
-- The strip between the two roads starts a little later, clear of where people run.
for _, p in world.route do
	if p[1] > -20 and p[1] < 20 and p[3] > 446 and p[3] < 492 then
		for row = 326, 336 do
			for column = 155, 167 do
				local x, z = LEFT + (column - 0.5) * 4, TOP + (row - 0.5) * 4
				if (x - p[1]) ^ 2 + (z - p[3]) ^ 2 < 9.5 ^ 2 then covers[row][column] = "b" end
			end
		end
	end
end
local function cover(x, z)
	local row = covers[math.floor((z - TOP) / 4) + 1]
	return row and row[math.floor((x - LEFT) / 4) + 1] or "a"
end

local map = Kit.group("Map", nil, "Folder")
local floor = Kit.group("Ground", map, "Folder") -- everything you can run on
local scenery = Kit.group("Scenery", map, "Folder")
local lights = Kit.group("Lamps", map, "Folder")

---------------------------------------------------------------- paths
local ASPHALT, TAN, WOOD, DARKWOOD = rgb(96, 96, 100), rgb(196, 170, 134), rgb(126, 98, 76), rgb(94, 74, 60)
local routeAt = {}
for _, p in world.route do table.insert(routeAt, V(p[1], p[2], p[3])) end
local function fromRoute(x, z)
	local best = math.huge
	for _, p in routeAt do best = math.min(best, (p.X - x) ^ 2 + (p.Z - z) ^ 2) end
	return math.sqrt(best)
end
-- How near a spot is to where people run, where cars drive in and out at the front, to the
-- way the police walk in, and to the path the crew stroll along at the start.
local room = {}
do
	local function line(points, last)
		local list, along = {}, 0
		for _, p in points do
			local at = V(p[1], 0, p[#p])
			if #list > 0 then along += (at - list[#list]).Magnitude end
			table.insert(list, at)
			if last and along > last then break end
		end
		-- In runs of twelve pieces, so far away ones can be passed over in one go.
		local runs = {}
		for first = 1, #list - 1, 12 do
			local last, reach = math.min(#list, first + 12), 0
			local middle = (list[first] + list[last]) / 2
			for i = first, last do reach = math.max(reach, (list[i] - middle).Magnitude) end
			table.insert(runs, { first, last - 1, middle.X, middle.Z, reach })
		end
		return function(x, z)
			local best = math.huge
			for _, run in runs do
				if math.sqrt((run[3] - x) ^ 2 + (run[4] - z) ^ 2) - run[5] < best then
					for i = run[1], run[2] do
						local a, b = list[i], list[i + 1]
						local dx, dz = b.X - a.X, b.Z - a.Z
						local t = math.clamp(((x - a.X) * dx + (z - a.Z) * dz) / math.max(1e-6, dx * dx + dz * dz), 0, 1)
						best = math.min(best, math.sqrt((a.X + dx * t - x) ^ 2 + (a.Z + dz * t - z) ^ 2))
					end
				end
			end
			return best
		end
	end
	room.route = line(world.route)
	room.drive = line(world.drive, 610)
	room.police = line({ { -382, -190 }, { -405, -132 }, { -411, -114 }, { -416, -87 }, { -417, -30 } })
	for _, path in world.paths do
		for _, p in path do
			if (p[1] + 296) ^ 2 + (p[3] - 2) ^ 2 < 100 then room.stroll = line(path) end
		end
	end
end
-- How far two pieces of path must overlap where the way bends here, and no further, so
-- no ends stick up where it only goes over a rise.
local function lap(line, i)
	local a, b, c = line[i - 1], line[i], line[i + 1]
	if not a or not c then return 0.7 end
	local turn = math.abs(math.atan2(c[1] - b[1], c[3] - b[3]) - math.atan2(b[1] - a[1], b[3] - a[3]))
	if turn > math.pi then turn = 2 * math.pi - turn end
	return math.clamp(3.7 * math.tan(math.min(turn, 2) / 2) + 0.03, 0.03, 1.6)
end
for _, line in world.paths do
	local last
	for i, p in line do
		local at = V(p[1], ground(p[1], p[3]) + 0.35, p[3])
		-- Paths stop where a road begins.
		if last and cover((last.X + at.X) / 2, (last.Z + at.Z) / 2) ~= "b" then
			strip(floor, last, at, 7.4, 1.6, ASPHALT, { name = "Path", material = M.Asphalt, over = 2 * math.max(lap(line, i - 1), lap(line, i)), shadow = false })
		end
		last = at
	end
end

---------------------------------------------------------------- lakes
local fountains = Kit.group("Fountains", map, "Folder")
local lake = {}
for _, l in world.lakes do lake[l.name] = l end
for _, f in world.fountains do
	local level = lake.B.level
	local nearest = math.huge
	for _, l in world.lakes do
		local s = l.shore[1]
		local d = (s[1] - f[1]) ^ 2 + (s[2] - f[2]) ^ 2
		if d < nearest then nearest, level = d, l.level end
	end
	local base = post(fountains, CFrame.new(f[1], level, f[2]), 0, 0.1, 0, 0.9, 4, rgb(30, 34, 40), { name = "Fountain", solid = false })
	for i = 1, 3 do
		local lamp = part(fountains, { name = "Glow", shape = "Ball", size = V(0.8, 0.8, 0.8), at = CFrame.new(f[1], level + 0.7, f[2]) * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(1.4, 0, 0), color = rgb(220, 240, 255), material = M.Neon, solid = false })
		if i == 1 then Kit.light(lamp, rgb(200, 226, 255), 40, 2) end
	end
	local spray = Instance.new("ParticleEmitter")
	spray.Name, spray.Rate, spray.Lifetime, spray.Speed = "Spray", 70, roblox.NumberRange.new(1.5, 1.9), roblox.NumberRange.new(24, 29)
	spray.EmissionDirection, spray.SpreadAngle, spray.Acceleration = roblox.Enum.NormalId.Right, roblox.Vector2.new(9, 9), V(0, -34, 0)
	spray.Size = roblox.NumberSequence.new(0.7, 2.6)
	spray.Transparency = roblox.NumberSequence.new(0.35, 1)
	spray.Color, spray.LightEmission = roblox.ColorSequence.new(rgb(226, 240, 255)), 0.4
	spray.Parent = base
end
-- Reeds and bushes grow all along the shore.
for _, l in world.lakes do
	for i, a in l.shore do
		local b = l.shore[i % #l.shore + 1]
		local steps = math.floor(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) / 6)
		for k = 0, steps do
			local t = (k + rng()) / (steps + 1)
			local x, z = a[1] + (b[1] - a[1]) * t + rng(-1.5, 1.5), a[2] + (b[2] - a[2]) * t + rng(-1.5, 1.5)
			if rng() < 0.62 and (V(x, 0, z) - V(-337, 0, -168)).Magnitude > 13 then
				local s = rng(1.6, 4)
				if rng() < 0.6 then
					local home = Kit.looks(Kit.group("ShoreBush", scenery), rng() < 0.5 and "BushA" or "BushB", CFrame.new(x, l.level - 0.1, z) * CFrame.Angles(0, rng(0, 6.28), 0), V(s / 4.2, s / 3.4, s / 4.2))
					part(home, { name = "Bush", shape = "Ball", size = V(s, s, s), at = CFrame.new(x, l.level + s * 0.22, z), color = ({ rgb(74, 104, 48), rgb(96, 118, 54), rgb(140, 124, 70) })[1 + math.floor(rng() * 3)], material = M.LeafyGrass, solid = false, shadow = false })
				else
					local home = Kit.looks(Kit.group("Reeds", scenery), "Reeds", CFrame.new(x, l.level - 0.4, z) * CFrame.Angles(0, rng(0, 6.28), 0), V(1, rng(0.75, 1.15), 1))
					for _ = 1, 3 do
						local tall = rng(2.4, 4.4)
						part(home, { name = "Reed", size = V(0.16, tall, 0.16), at = CFrame.new(x + rng(-0.8, 0.8), l.level + tall / 2 - 0.3, z + rng(-0.8, 0.8)) * CFrame.Angles(rng(-0.16, 0.16), 0, rng(-0.16, 0.16)), color = rgb(150, 142, 84), solid = false, shadow = false })
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- the gazebo
-- Measured from the scan: a square, pointed roof 18 studs across, at the end of a
-- wooden pier that runs out from the path around the big lake.
local shore, middle = V(-122.6 * 3, 0, -60.1 * 3), V(-108.8 * 3, 0, -53.8 * 3)
local deckTop = lake.A.level + 6.4
local gazebo = CFrame.lookAt(V(middle.X, deckTop, middle.Z), V(middle.X * 2 - shore.X, deckTop, middle.Z * 2 - shore.Z)) -- looks out over the lake
local home = Kit.group("Gazebo", map)
home:SetAttribute("Frame", V(middle.X, deckTop, middle.Z))
home:SetAttribute("Out", gazebo.LookVector)
local function rails(add, x1, z1, x2, z2, y, color)
	local a, b = V(x1, 0, z1), V(x2, 0, z2)
	local along = (b - a).Magnitude
	local turn = CFrame.Angles(0, math.atan2(-(b.Z - a.Z), b.X - a.X), 0)
	local mx, mz = (x1 + x2) / 2, (z1 + z2) / 2
	add("Rail", mx, y + 3.3, mz, along, 0.24, 0.5, color, { turn = turn, shadow = false, material = M.Wood })
	add("Rail", mx, y + 0.5, mz, along, 0.2, 0.3, color, { turn = turn, shadow = false, material = M.Wood })
	local count = math.floor(along / 1.1)
	for i = 1, count do
		local t = i / (count + 1)
		add("Baluster", x1 + (x2 - x1) * t, y + 1.9, z1 + (z2 - z1) * t, 0.2, 2.7, 0.2, color, { turn = turn, solid = false, shadow = false, material = M.Wood })
	end
end
do
	local add = within(home, gazebo, true)
	local half = 7.8
	local deck = add("Deck", 0, -0.5, 0, half * 2, 1, half * 2, WOOD, { material = M.WoodPlanks })
	deck.Parent = floor
	for i = -7, 7 do add("Gap", i * 1.04, 0.012, 0, 0.07, 0.03, half * 2, rgb(70, 54, 44), { solid = false, shadow = false }) end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			add("Post", x * (half - 0.5), 3.7, z * (half - 0.5), 0.8, 7.6, 0.8, DARKWOOD, { material = M.Wood })
			post(home, gazebo, x * (half - 0.5), -5, z * (half - 0.5), 10, 1, rgb(72, 58, 48), { name = "Pile", material = M.Wood })
			add("Brace", x * (half - 1.5), 6.6, z * (half - 0.5), 2.6, 0.4, 0.4, DARKWOOD, { solid = false, material = M.Wood, turn = CFrame.Angles(0, 0, x * 0.78) })
			add("Brace", x * (half - 0.5), 6.6, z * (half - 1.5), 0.4, 0.4, 2.6, DARKWOOD, { solid = false, material = M.Wood, turn = CFrame.Angles(z * -0.78, 0, 0) })
		end
		add("Beam", x * (half - 0.4), 7.4, 0, 0.7, 0.7, half * 2, DARKWOOD, { solid = false, material = M.Wood })
		add("Beam", 0, 7.4, x * (half - 0.4), half * 2, 0.7, 0.7, DARKWOOD, { solid = false, material = M.Wood })
	end
	rails(add, -half + 0.5, -half + 0.5, half - 0.5, -half + 0.5, 0, DARKWOOD)
	rails(add, -half + 0.5, -half + 0.5, -half + 0.5, half - 0.5, 0, DARKWOOD)
	rails(add, half - 0.5, -half + 0.5, half - 0.5, half - 0.5, 0, DARKWOOD)
	rails(add, -half + 0.5, half - 0.5, -3.7, half - 0.5, 0, DARKWOOD)
	rails(add, 3.7, half - 0.5, half - 0.5, half - 0.5, 0, DARKWOOD)
	Kit.pyramid(home, gazebo * CFrame.new(0, 7.5, 0), 8.9, 5.6, rgb(122, 112, 104), M.RoofShingles)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local rafter = CFrame.lookAt(V(math.cos(a) * 12, 7.5, math.sin(a) * 12), V(0, 12.9, 0))
		part(home, { name = "Rafter", size = V(0.3, 0.4, 13), at = gazebo * rafter * CFrame.new(0, -0.35, -6.5), color = DARKWOOD, material = M.Wood, solid = false, shadow = false })
	end
	post(home, gazebo, 0, 13.4, 0, 1.2, 0.5, DARKWOOD, { name = "Finial", solid = false })
	-- String lights and a lantern over the table.
	for i = 0, 27 do
		local side, t = i // 7, (i % 7 + 0.5) / 7 * 2 - 1
		local spot = CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(t * 7, 7.05 - 0.3 * (1 - (t * 1.6 % 1 - 0.5) ^ 2), -7)
		part(home, { name = "FairyLight", shape = "Ball", size = V(0.24, 0.24, 0.24), at = gazebo * spot, color = rgb(255, 224, 150), material = M.Neon, solid = false, shadow = false })
	end
	post(home, gazebo, 0, 10.4, 0, 3.4, 0.08, rgb(30, 30, 30), { name = "Cord", solid = false, shadow = false })
	local lantern = post(home, gazebo, 0, 8.4, 0, 1, 0.9, rgb(255, 222, 156), { name = "Lantern", material = M.Neon, solid = false, shadow = false })
	Kit.light(lantern, rgb(255, 208, 146), 30, 2)
	-- The card table and four stools.
	post(home, gazebo, 0, 1.05, 0, 2.1, 0.7, DARKWOOD, { name = "TableLeg", material = M.Wood })
	post(home, gazebo, 0, 0.1, 0, 0.2, 2.6, DARKWOOD, { name = "TableFoot", material = M.Wood })
	post(home, gazebo, 0, 2.2, 0, 0.2, 5.4, rgb(122, 88, 62), { name = "Table", material = M.Wood })
	post(home, gazebo, 0, 2.31, 0, 0.04, 4.9, rgb(34, 74, 58), { name = "Felt", material = M.Fabric, solid = false, shadow = false })
	for i = 0, 3 do
		local seat = gazebo * CFrame.Angles(0, i * math.pi / 2, 0)
		for _, a in { 0.785, 2.356, 3.927, 5.498 } do post(home, seat * CFrame.new(math.cos(a) * 0.6, 0, 4.1 + math.sin(a) * 0.6) * CFrame.Angles(math.sin(a) * 0.12, 0, math.cos(a) * -0.12), 0, 0.64, 0, 1.3, 0.16, rgb(74, 56, 42), { name = "StoolLeg", solid = false, material = M.Wood }) end
		post(home, seat, 0, 1.34, 4.1, 0.22, 1.7, rgb(126, 88, 58), { name = "Stool", solid = false, material = M.Wood })
	end
	-- A speaker, snacks and drinks on the rail side.
	add("Speaker", 5.6, 1, -5.6, 2.4, 2, 1.2, rgb(24, 26, 32), { solid = false, turn = CFrame.Angles(0, 0.7, 0) })
	for _, up in { 0.62, 1.44 } do
		part(home, { name = "SpeakerCone", shape = "Cylinder", size = V(0.1, 0.72, 0.72), at = gazebo * CFrame.new(5.6, up, -5.6) * CFrame.Angles(0, 0.7, 0) * CFrame.new(0, 0, 0.62) * CFrame.Angles(0, math.rad(90), 0), color = rgb(58, 60, 66), material = M.Fabric, solid = false, shadow = false })
	end
	add("SpeakerLight", 5.2, 1.9, -5.15, 0.3, 0.06, 0.06, rgb(90, 200, 255), { solid = false, shadow = false, material = M.Neon, turn = CFrame.Angles(0, 0.7, 0) })
	do
		local chest = Kit.looks(Kit.group("Cooler", home), "Cooler", gazebo * CFrame.new(-5.7, 0, -5.5))
		local put = within(chest, gazebo * CFrame.new(-5.7, 0, -5.5), false)
		put("Cooler", 0, 0.7, 0, 2.6, 1.4, 1.7, rgb(158, 40, 38))
		put("CoolerLid", 0, 1.5, 0, 2.7, 0.26, 1.8, rgb(226, 226, 222))
	end
	for i, spot in { { 1.75, 1.55 }, { -1.7, 1.7 }, { -1.75, -1.55 }, { 1.6, -1.75 } } do
		local color = ({ rgb(150, 34, 38), rgb(34, 82, 150), rgb(120, 58, 140), rgb(40, 112, 62) })[i]
		post(home, gazebo, spot[1], 2.33 + 0.25, spot[2], 0.5, 0.27, color, { name = "Can", solid = false, shadow = false, material = M.Metal })
		post(home, gazebo, spot[1], 2.33 + 0.505, spot[2], 0.03, 0.23, rgb(200, 203, 208), { name = "CanTop", solid = false, shadow = false, material = M.Metal })
	end
	add("Chips", 0.9, 2.42, 2, 0.95, 0.18, 0.7, rgb(196, 58, 40), { solid = false, shadow = false, turn = CFrame.Angles(0, 0.5, 0.06) })
	-- The pier back to the path, sloping up to meet it.
	local run = (shore - middle).Magnitude
	local land = ground(shore.X, shore.Z) + 0.4
	local from, to = (gazebo * CFrame.new(0, 0, half)).Position, V(shore.X, land, shore.Z)
	strip(floor, from, to, 7.2, 0.9, WOOD, { name = "Pier", material = M.WoodPlanks, over = 0.6 })
	local pier = CFrame.lookAt(from, to)
	local walk = within(home, pier, true)
	local length = (to - from).Magnitude
	for _, side in { -1, 1 } do
		for i = 0, 5 do walk("Post", side * 3.5, 1.7, -length * i / 5, 0.5, 3.8, 0.5, DARKWOOD, { material = M.Wood }) end
		rails(walk, side * 3.5, 0, side * 3.5, -length, 0, DARKWOOD)
		-- White posts where the pier meets the path.
		walk("WhitePost", side * 3.9, 1.7, -length - 0.8, 0.9, 4.2, 0.9, rgb(240, 240, 236))
		post(home, pier, side * 3.4, -5, -length * 0.42, 10, 0.9, rgb(72, 58, 48), { name = "Pile", material = M.Wood })
	end
	-- The paved apron that opens onto the path.
	local meet = V(-127.3 * 3, ground(-382, -188.4) + 0.42, -62.8 * 3)
	strip(floor, to, meet, 12, 1.6, ASPHALT, { name = "Path", material = M.Asphalt, over = 6, shadow = false })
end

-- The smaller lake has a plain fishing dock, with no roof.
do
	local at = CFrame.new(38.2 * 3, lake.B.level + 8.2, 89.8 * 3) * CFrame.Angles(0, math.rad(-23), 0)
	local add = within(Kit.group("Dock", scenery), at, true)
	add("Deck", 0, -0.5, 0, 20, 1, 20, WOOD, { material = M.WoodPlanks })
	add("Deck", -20, -0.5, 0, 22, 0.9, 6.4, WOOD, { material = M.WoodPlanks })
	rails(add, 9.6, -9.6, 9.6, 9.6, 0, DARKWOOD); rails(add, -9.6, -9.6, 9.6, -9.6, 0, DARKWOOD); rails(add, -9.6, 9.6, 9.6, 9.6, 0, DARKWOOD)
	for _, x in { -8, 8 } do for _, z in { -8, 8 } do post(scenery, at, x, -6, z, 11, 1, rgb(72, 58, 48), { name = "Pile", material = M.Wood }) end end
end

---------------------------------------------------------------- pools
-- Fits a flat box around a list of corners.
local function bounds(points)
	local a, b, c, d = math.huge, -math.huge, math.huge, -math.huge
	for _, p in points do a, b, c, d = math.min(a, p[1]), math.max(b, p[1]), math.min(c, p[2]), math.max(d, p[2]) end
	return (a + b) / 2, (c + d) / 2, b - a, d - c
end
local function lounger(frame)
	local add = within(scenery, frame, false)
	add("Lounger", 0, 0.8, 0, 1.8, 0.24, 3.8, rgb(246, 246, 246), { shadow = false })
	add("Lounger", 0, 1.5, 2.4, 1.8, 0.24, 2, rgb(246, 246, 246), { shadow = false, turn = CFrame.Angles(math.rad(-48), 0, 0) })
	add("Legs", 0, 0.35, 0, 1.5, 0.7, 3.2, rgb(200, 200, 204), { shadow = false })
end
local terrace = ground(4 * 3, 23 * 3) + 0.4
do
	-- The main pool sits on a curved terrace at the edge of the big lake, between
	-- two cream-roofed shelters.
	-- (Deep slabs, so that it stands on the bank like a wall.)
	part(floor, { name = "Terrace", size = V(42, 12, 96), at = CFrame.new(18, terrace - 6, 76), color = rgb(206, 188, 164), material = M.Concrete })
	part(floor, { name = "Terrace", size = V(11, 9, 60), at = CFrame.new(-8.5, terrace - 4.52, 67), color = rgb(200, 182, 158), material = M.Concrete })
	for _, shelter in { { -3.5, -34.5 }, { -4.8, -14.2 } } do
		local at = CFrame.new(shelter[1] * 3, terrace, -shelter[2] * 3) * CFrame.Angles(0, 0.72, 0)
		Kit.pyramid(scenery, at * CFrame.new(0, 7.2, 0), 8.8, 5.4, rgb(232, 222, 200), M.Fabric)
		for _, x in { -1, 1 } do for _, z in { -1, 1 } do post(scenery, at, x * 7, 2, z * 7, 11, 0.7, rgb(240, 240, 236), { name = "ShelterPost" }) end end
		Kit.light(post(scenery, at, 0, 7.4, 0, 0.4, 1.2, rgb(255, 226, 176), { name = "Bulb", material = M.Neon, solid = false }), rgb(255, 214, 160), 30, 1.1)
	end
	for i, pool in world.pools do
		if i > 1 then
			local x, z, wide, deep = bounds(pool)
			local y = i == 4 and ground(x, z) + 0.5 or terrace
			if i == 2 then
				-- The long pool lies at an angle on its own deck, a few steps up the bank.
				local a, b, c = V(pool[1][1], 0, pool[1][2]), V(pool[2][1], 0, pool[2][2]), V(pool[3][1], 0, pool[3][2])
				local high = ground(x, z) + 0.5
				local at = CFrame.lookAt(V(x, high, z), V(x + a.X - b.X, high, z + a.Z - b.Z))
				local long, across = (a - b).Magnitude, (c - b).Magnitude
				part(floor, { name = "Terrace", size = V(across + 9, 4, long + 6), at = at * CFrame.new(0, -2, 0), color = rgb(206, 188, 164), material = M.Concrete })
				local water = part(scenery, { name = "Pool", size = V(across - 1, 0.3, long - 6), at = at * CFrame.new(0, 0.06, 0), color = rgb(70, 196, 232), material = M.Neon, clear = 0.25, solid = false, shadow = false })
				part(scenery, { name = "PoolRim", size = V(across + 1, 0.3, long - 4), at = at, color = rgb(238, 232, 220), material = M.Concrete, shadow = false })
				Kit.light(water, rgb(90, 210, 250), 40, 1.4)
				-- Lane lines on the bottom, and chairs along the sides.
				for k = -1, 1 do part(scenery, { name = "Lane", size = V(0.5, 0.03, long - 12), at = at * CFrame.new(k * across * 0.25, 0.22, 0), color = rgb(30, 74, 120), solid = false, shadow = false }) end
				for _, side in { -1, 1 } do for k = 0, 2 do lounger(at * CFrame.new(side * (across / 2 + 2.6), 0, (k - 1) * long * 0.27) * CFrame.Angles(0, side * math.pi / 2, 0)) end end
				for k = 1, 3 do part(floor, { name = "Step", size = V(8, 1, 1.4), at = at * CFrame.new(-across / 2 - 4 - k * 1.3, -k * 0.55 - 0.4, long * 0.3), color = rgb(196, 180, 156), material = M.Concrete, shadow = false }) end
			elseif math.abs(x + 213) < 40 then -- the stone water garden up the hill
				local at = CFrame.new(x, y, z)
				for k = 1, 22 do
					local a = k * math.pi / 11
					local s = rng(3, 5.4)
					part(scenery, { name = "Boulder", shape = "Ball", size = V(s, s, s), at = at * CFrame.new(math.cos(a) * (wide / 2 + 1), 0, math.sin(a) * (deep / 2 + 1)), color = shade(rgb(136, 130, 122), rng(0.8, 1.15)), material = M.Slate })
				end
				for k = 1, 5 do part(scenery, { name = "Step", size = V(16 - k * 2, 1.4, 4), at = at * CFrame.new(wide / 2 + 7 - k, k * 1.1, 4 - k * 3), color = rgb(150, 142, 132), material = M.Cobblestone }) end
				part(scenery, { name = "Pond", size = V(wide, 0.5, deep), at = at * CFrame.new(0, 0.3, 0), color = rgb(40, 92, 116), material = M.Glass, clear = 0.2, solid = false, shadow = false })
			else
				local water = part(scenery, { name = "Pool", size = V(wide * 0.72, 0.3, deep * 0.86), at = CFrame.new(x, y + 0.06, z), color = rgb(70, 196, 232), material = M.Neon, clear = 0.25, solid = false, shadow = false })
				part(scenery, { name = "PoolRim", size = V(wide * 0.72 + 2.4, 0.3, deep * 0.86 + 2.4), at = CFrame.new(x, y, z), color = rgb(238, 232, 220), material = M.Concrete, shadow = false })
				Kit.light(water, rgb(90, 210, 250), 40, 1.4)
				for k = 0, 6 do lounger(CFrame.new(x - wide / 2 - 4, y, z - deep / 2 + k * deep / 6) * CFrame.Angles(0, math.pi / 2, 0)) end
				for k = 0, 4 do lounger(CFrame.new(x + wide / 2 + 3, y, z - deep / 2 + k * deep / 5) * CFrame.Angles(0, -math.pi / 2, 0)) end
			end
		end
	end
end

---------------------------------------------------------------- courts
local white = rgb(240, 242, 244)
local function court(cx, cz, turn, wide, long, surround, inner, gaps)
	local top = -math.huge
	local frame = CFrame.new(cx, 0, cz) * CFrame.Angles(0, math.rad(turn), 0)
	for x = -1, 1 do for z = -1, 1 do local p = (frame * CFrame.new(x * wide / 2, 0, z * long / 2)).Position; top = math.max(top, ground(p.X, p.Z)) end end
	frame = CFrame.new(cx, top + 0.45, cz) * CFrame.Angles(0, math.rad(turn), 0)
	part(floor, { name = "Court", size = V(wide, 3, long), at = frame * CFrame.new(0, -1.5, 0), color = surround, material = M.Concrete, shadow = false })
	local add = within(scenery, frame, false)
	local function paint(x, z, w, l, color, y) add("Paint", x, y or 0.02, z, w, 0.05, l, color, { shadow = false }) end
	paint(0, 0, inner[1], inner[2], inner[3])
	-- A tall chain-link fence, open where people walk in.
	local function fence(x1, z1, x2, z2)
		local wideOf = math.abs(x2 - x1) + math.abs(z2 - z1)
		if wideOf < 1 then return end
		local flat = math.abs(x2 - x1) > 0.1
		add("Fence", (x1 + x2) / 2, 5, (z1 + z2) / 2, flat and wideOf or 0.12, 10, flat and 0.12 or wideOf, rgb(120, 130, 134), { clear = 0.94, solid = true, shadow = false })
		add("FenceBar", (x1 + x2) / 2, 10, (z1 + z2) / 2, flat and wideOf or 0.24, 0.24, flat and 0.24 or wideOf, rgb(70, 78, 82), { shadow = false })
		local posts = math.ceil(wideOf / 12)
		for i = 0, posts do post(scenery, frame, x1 + (x2 - x1) * i / posts, 5, z1 + (z2 - z1) * i / posts, 10, 0.3, rgb(70, 78, 82), { name = "FencePost", solid = false, shadow = false }) end
	end
	local w, l = wide / 2, long / 2
	fence(-w, -l, -w, l); fence(w, -l, w, l)
	for _, z in { -l, l } do
		if gaps then
			local gap = gaps[z < 0 and 1 or 2]
			fence(-w, z, gap[1], z); fence(gap[2], z, w, z)
		else
			fence(-w, z, w * 0.5, z); fence(w * 0.8, z, w, z)
		end
	end
	for _, x in { -1, 1 } do
		post(scenery, frame, x * (w + 1), 11, 0, 22, 0.6, rgb(60, 66, 72), { name = "FloodPole" })
		local flood = add("Flood", x * (w - 0.4), 21.6, 0, 1.2, 1, 4, rgb(240, 246, 255), { material = M.Neon })
		Kit.light(flood, rgb(226, 236, 255), 60, 2)
	end
	return frame, add, paint
end
local BLUEGREY, RED = rgb(108, 124, 140), rgb(168, 72, 66)
do
	-- Local -Z points from the entrance end to the far end, which is the way the chase
	-- crosses it. The openings line up with the route.
	local frame, add, paint = court(278, -152.7, 180 + math.deg(math.atan2(0.63, 0.77)) + 180, 43, 95, BLUEGREY, { 42, 94, BLUEGREY }, { { -5.4, 14 }, { -1.8, 17.2 } })
	paint(0, 0, 40, 0.3, white, 0.05); paint(-20, 0, 0.3, 90, white, 0.05); paint(20, 0, 0.3, 90, white, 0.05)
	for i = 0, 23 do
		local a = i * math.pi / 12
		add("Paint", math.cos(a) * 6, 0.05, math.sin(a) * 6, 0.3, 0.05, 1.65, white, { shadow = false, turn = CFrame.Angles(0, -a, 0) })
	end
	for _, z in { -1, 1 } do
		paint(0, z * 45, 40, 0.3, white, 0.05)
		paint(0, z * 36, 12, 18, RED, 0.04); paint(0, z * 27, 12, 0.3, white, 0.06); paint(-6, z * 36, 0.3, 18, white, 0.06); paint(6, z * 36, 0.3, 18, white, 0.06)
		for i = 0, 15 do
			local a = i * math.pi / 16
			-- From this step of the curve to the next, so the line has no gaps.
			local b = a + math.pi / 16
			local from, to = Vector3.new(math.cos(a) * 17, 0, z * (42 - math.sin(a) * 22)), Vector3.new(math.cos(b) * 17, 0, z * (42 - math.sin(b) * 22))
			local middle = (from + to) / 2
			add("Paint", middle.X, 0.05, middle.Z, 0.3, 0.05, (to - from).Magnitude + 0.2, white, { shadow = false, turn = CFrame.lookAt(Vector3.zero, to - from) })
		end
		-- Hoop
		-- (Stood a little to one side, clear of the opening people run through.)
		post(scenery, frame, -1.3, 5, z * 46, 11, 0.7, rgb(46, 50, 58), { name = "HoopPole" })
		add("HoopArm", -0.5, 10.2, z * 45.8, 2.2, 0.5, 0.5, rgb(46, 50, 58))
		add("HoopArm", 0, 10.2, z * 44.4, 0.5, 0.5, 3.6, rgb(46, 50, 58))
		add("Backboard", 0, 10.8, z * 42.6, 6, 4, 0.24, white, { clear = 0.1 })
		add("BackboardBox", 0, 10.4, z * 42.4, 2, 1.5, 0.1, RED)
		for i = 0, 9 do
			local a = i * math.pi / 5
			add("Rim", math.cos(a) * 0.9, 9.4, z * 41.2 + math.sin(a) * 0.9, 0.14, 0.16, 0.6, rgb(255, 110, 40), { shadow = false, turn = CFrame.Angles(0, -a, 0) })
			add("Net", math.cos(a) * 0.75, 8.6, z * 41.2 + math.sin(a) * 0.75, 0.06, 1.5, 0.06, white, { shadow = false, clear = 0.2 })
		end
	end
	part(scenery, { name = "Ball", shape = "Ball", size = V(1.4, 1.4, 1.4), at = frame * CFrame.new(-9, 0.75, 12), color = rgb(222, 112, 48), solid = false })
end
do
	local frame, add, paint = court(261, -90, math.deg(math.atan2(0.64, 0.76)), 48, 100, RED, { 27, 58, BLUEGREY })
	for _, l in { { -13.4, 0, 0.3, 58 }, { 13.4, 0, 0.3, 58 }, { -10, 0, 0.3, 58 }, { 10, 0, 0.3, 58 }, { 0, -29, 27, 0.3 }, { 0, 29, 27, 0.3 }, { 0, -15.6, 20, 0.3 }, { 0, 15.6, 20, 0.3 }, { 0, 0, 0.3, 31 } } do paint(l[1], l[2], l[3], l[4], white, 0.05) end
	add("Net", 0, 1.6, 0, 32, 2.6, 0.1, rgb(36, 40, 44), { clear = 0.45, shadow = false })
	add("NetTape", 0, 3, 0, 32, 0.3, 0.16, white, { shadow = false })
	for _, x in { -16, 16 } do post(scenery, frame, x, 1.6, 0, 3.4, 0.4, rgb(40, 44, 50), { name = "NetPost" }) end
end

-- The playground beside the courts.
do
	local y = ground(212, -147) + 0.4
	local at = CFrame.new(212, y, -147) * CFrame.Angles(0, math.rad(42), 0)
	part(floor, { name = "Bark", size = V(31, 1.4, 28), at = at * CFrame.new(0, -0.7, 0), color = rgb(128, 92, 66), material = M.Ground, shadow = false })
	local yard = Kit.looks(Kit.group("Playground", scenery), "Playground", at)
	local add = within(yard, at, true)
	local teal, yellow, purple = rgb(60, 170, 170), rgb(250, 196, 60), rgb(130, 88, 190)
	for _, x in { -3, 3 } do for _, z in { -3, 3 } do post(yard, at, x, 5, z, 10, 0.6, teal, { name = "PlayPost" }) end end
	add("Platform", 0, 4.4, 0, 6.6, 0.4, 6.6, purple)
	Kit.pyramid(yard, at * CFrame.new(0, 9.8, 0), 4.6, 3, yellow, M.SmoothPlastic)
	add("Slide", 0, 2.4, -7.2, 2.6, 0.3, 9.4, yellow, { turn = CFrame.Angles(math.rad(-27), 0, 0) })
	for _, x in { -1.3, 1.3 } do add("SlideSide", x, 2.8, -7.2, 0.2, 0.9, 9.4, yellow, { turn = CFrame.Angles(math.rad(-27), 0, 0) }) end
	for i = 1, 4 do add("Rung", 0, i, 3.6 + (4 - i) * 0.2, 2.6, 0.2, 0.3, teal) end
	add("SwingBar", 11, 8, 0, 0.4, 0.4, 13, teal)
	for _, z in { -6.4, 6.4 } do for _, x in { -1, 1 } do add("SwingLeg", 11 + x * 1.7, 4, z, 0.4, 8.6, 0.4, teal, { turn = CFrame.Angles(0, 0, x * 0.4) }) end end
	for _, z in { -3, 3 } do
		add("SwingSeat", 11, 2, z, 1.2, 0.2, 1.8, rgb(30, 30, 34), { solid = false })
		for _, e in { -0.8, 0.8 } do add("Chain", 11, 5, z + e, 0.08, 6, 0.08, rgb(170, 174, 184), { solid = false, shadow = false }) end
	end
end

---------------------------------------------------------------- newer things, from the aerial photos
do
	-- A row of blue and green shade sails west of the lake.
	for i = 0, 4 do
		local x, z = -429 + i * 15.4, -276 - i * 15
		local at = CFrame.new(x, ground(x, z), z) * CFrame.Angles(0, math.rad(45), 0)
		local color = i % 2 == 0 and rgb(36, 124, 214) or rgb(110, 206, 92)
		for _, px in { -1, 1 } do for _, pz in { -1, 1 } do post(scenery, at, px * 7, 5, pz * 7, 12, 0.6, rgb(200, 204, 210), { name = "SailPole" }) end end
		Kit.pyramid(scenery, at * CFrame.new(0, 10.6, 0), 7.6, 2.6, color, M.Fabric)
		local add = within(scenery, at, true)
		add("PicnicTable", 0, 2.6, 0, 6, 0.3, 3, rgb(150, 114, 84), { material = M.WoodPlanks })
		add("PicnicLeg", 0, 1.2, 0, 4, 2.6, 0.5, DARKWOOD)
		for _, s in { -1, 1 } do add("PicnicBench", 0, 1.5, s * 2.6, 6, 0.3, 1, rgb(150, 114, 84), { material = M.WoodPlanks }) end
	end
	-- The putting green, with its pale patio.
	local gx, gz = -330, -456
	local gy = ground(gx, gz) + 0.5
	post(floor, CFrame.new(gx, gy, gz), 0, -0.7, 0, 1.4, 40, rgb(206, 200, 190), { name = "Patio", material = M.Concrete })
	post(floor, CFrame.new(gx, gy, gz), 0, -0.6, 0, 1.44, 30, rgb(64, 150, 74), { name = "Putting", material = M.Grass })
	for i = 1, 3 do
		local at = CFrame.new(gx + math.cos(i * 2.1) * 8, gy, gz + math.sin(i * 2.1) * 8)
		post(scenery, at, 0, 2.4, 0, 5, 0.14, white, { name = "Pin", solid = false })
		part(scenery, { name = "Flag", size = V(1.5, 0.9, 0.06), at = at * CFrame.new(0.8, 4.4, 0), color = rgb(230, 60, 60), solid = false })
	end
	-- The community garden: raised beds and blue umbrellas.
	local y = ground(-462, 324)
	local at = CFrame.new(-462, y, 324)
	local add = within(scenery, at, true)
	for col = -1, 1, 2 do
		for row = -4, 4 do
			add("Bed", col * 14, 0.8, row * 11, 16, 1.8, 6, rgb(136, 104, 78), { material = M.WoodPlanks })
			for k = -1, 1 do
				local s = rng(1.8, 3)
				add("Crop", col * 14 + k * 5, 2, row * 11, s, s, s, ({ rgb(86, 140, 66), rgb(120, 160, 70), rgb(186, 88, 60) })[1 + math.floor(rng() * 3)], { shape = "Ball", solid = false, shadow = false, material = M.LeafyGrass })
			end
		end
	end
	for _, z in { -14, 20 } do
		post(scenery, at, 0, 4, z, 9, 0.3, rgb(220, 220, 224), { name = "UmbrellaPole" })
		Kit.pyramid(scenery, at * CFrame.new(0, 7.6, z), 4.4, 1.8, rgb(44, 110, 206), M.Fabric)
		post(scenery, at, 0, 2.4, z, 0.3, 5, rgb(214, 210, 200), { name = "GardenTable" })
	end
	for _, side in { { 0, -56, 56, 0 }, { 0, 56, 56, 0 }, { -28, 0, 0, 112 }, { 28, 0, 0, 112 } } do
		add("GardenFence", side[1], 2, side[2], math.max(0.2, side[3]), 4, math.max(0.2, side[4]), rgb(60, 64, 62), { clear = 0.55, shadow = false, solid = true })
	end
end

---------------------------------------------------------------- roads
do
	-- Dashes down the big road, and a yellow crosswalk where the lake road starts.
	for _, line in world.roads do
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			if a[1] > 325 and a[3] > -60 and i % 2 == 0 then
				local pa, pb = V(a[1], ground(a[1], a[3]) + 0.12, a[3]), V(b[1], ground(b[1], b[3]) + 0.12, b[3])
				strip(scenery, pa, pa:Lerp(pb, 0.5), 0.5, 0.2, white, { name = "Dash", solid = false, shadow = false })
			end
		end
	end
	-- The road between the lakes: tan brick walks, clipped hedges and a low rail.
	local lane = {}
	for _, p in routeAt do
		if p.Z > 78 and p.Z < 385 and p.X > -12 then table.insert(lane, p) end
	end
	local seats = {}
	do
		local far = 0
		for i = 2, #routeAt do
			for _, n in NOOKS do if far <= n[1] and far + (routeAt[i] - routeAt[i - 1]).Magnitude > n[1] then table.insert(seats, { routeAt[i], n[2] }) end end
			far += (routeAt[i] - routeAt[i - 1]).Magnitude
		end
	end
	for i = 1, #lane - 1 do
		local a, b = lane[i], lane[i + 1]
		local side = (b - a).Unit:Cross(Vector3.yAxis)
		for _, s in { -1, 1 } do
			local function edge(p, out, up) local q = p + side * s * out; return V(q.X, ground(q.X, q.Z) + up, q.Z) end
			-- Not yet where the pavement is still wide, by the parking spaces.
			local wide = edge(a, 21, 0)
			local bare = cover(wide.X, wide.Z) == "b"
			if not bare then
				strip(floor, edge(a, 14.6, 0.5), edge(b, 14.6, 0.5), 5, 1.6, TAN, { name = "Walk", material = M.Brick, over = 0.6, shadow = false })
				strip(floor, edge(a, 11.8, 0.45), edge(b, 11.8, 0.45), 0.8, 1.6, rgb(206, 202, 192), { name = "Curb", material = M.Concrete, over = 0.2, shadow = false })
			end
			local seat = bare
			for _, n in seats do if n[2] == s and (n[1] - a).Magnitude < 9 then seat = true end end
			if i % 2 == 0 then
				-- A clipped hedge in short pieces, which the detailed shrubs stand in for.
				local from, to = edge(a, 18.6, -0.1), edge(b, 18.6, -0.1)
				local pieces = math.max(1, math.floor((to - from).Magnitude / 3.7 + 0.5))
				for k = 1, pieces do
					local foot = CFrame.lookAt(from:Lerp(to, (k - 0.5) / pieces), to + (to - from))
					local tone = Kit.shade(rgb(56, 84, 48), rng(0.9, 1.1))
					if seat then continue end -- left open
					local piece = Kit.group("HedgeRow", scenery)
					part(piece, { name = "Hedge", size = V(2.2, 2.7, (to - from).Magnitude / pieces + 0.3), at = foot * CFrame.new(0, 1.2, 0), color = tone, material = M.LeafyGrass, shadow = false, solid = false })
					Kit.looks(piece, "Shrub", foot * CFrame.Angles(0, k % 2 * math.pi, 0), V(1.02, 0.98, 1.6))
					piece:SetAttribute("Leaves", tone)
				end
			end
		end
	end
	for _, spot in { 6, #lane - 4 } do
		local a, b = lane[spot], lane[spot + 1]
		for k = -4, 4 do
			local at = CFrame.lookAt(V(a.X, ground(a.X, a.Z) + 0.2, a.Z), V(b.X, ground(b.X, b.Z) + 0.2, b.Z)) * CFrame.new(k * 2.4, 0, 0)
			part(scenery, { name = "Crossing", size = V(1.3, 0.1, 6), at = at, color = rgb(240, 190, 60), solid = false, shadow = false })
		end
	end
	-- The sign at the entrance, with a brick base and flowers.
	local x, z = 288, 562
	local at = CFrame.new(x, ground(x, z), z) * CFrame.Angles(0, math.rad(-90), 0)
	local add = within(scenery, at, true)
	add("SignBase", 0, 1.6, 0, 18, 3.6, 2.6, rgb(150, 98, 80), { material = M.Brick })
	add("SignLedge", 0, 3.5, 0, 18, 0.3, 3, rgb(196, 190, 176), { material = M.Concrete, shadow = false })
	add("SignFrame", 0, 6.2, 0, 16.4, 5.2, 0.9, rgb(222, 210, 178), { shadow = false })
	local board = add("Sign", 0, 6.2, 0, 15.8, 4.6, 1.2, rgb(34, 58, 84))
	Kit.sign(board, "Front", "Lakeside", rgb(246, 236, 206), 170, roblox.Enum.Font.Merriweather)
	Kit.sign(board, "Back", "Lakeside", rgb(246, 236, 206), 170, roblox.Enum.Font.Merriweather)
	for _, s in { -1, 1 } do
		add("SignPost", s * 9.4, 4.7, 0, 2.4, 9.8, 2.8, rgb(150, 98, 80), { material = M.Brick })
		add("SignFoot", s * 9.4, 0.5, 0, 2.9, 1.4, 3.3, rgb(196, 190, 176), { material = M.Concrete, shadow = false })
		add("SignCap", s * 9.4, 9.8, 0, 3.1, 0.5, 3.5, rgb(196, 190, 176), { material = M.Concrete, shadow = false })
		local lamp = add("SignLamp", s * 9.4, 10.9, 0, 1.1, 1.6, 1.1, rgb(255, 226, 170), { material = M.Neon, shadow = false })
		add("SignLampHat", s * 9.4, 11.8, 0, 1.6, 0.26, 1.6, rgb(30, 32, 34), { material = M.Metal, shadow = false })
		Kit.light(lamp, rgb(255, 216, 150), 30, 1.4)
	end
	for i = -4, 4 do -- mums, planted a little unevenly
		local s = 1 + i * 37 % 5 * 0.1
		add("Flower", i * 1.9 + i * 23 % 3 * 0.2, s * 0.25, -2.9 + i * 29 % 4 * 0.2, s, s, s, ({ rgb(196, 142, 44), rgb(150, 54, 40), rgb(226, 220, 204) })[i % 3 + 1], { shape = "Ball", material = M.Grass, solid = false, shadow = false })
	end
end

---------------------------------------------------------------- buildings, trees, cars, lamps
Homes.close = fromRoute
for _, b in world.buildings do
	local home = { x = b[2], z = b[3], turn = b[4], long = b[5], deep = b[6], base = b[7], eave = b[8], ridge = b[9], near = b[10] }
	-- The path the crew walk in on at the start is seen from close up as well.
	if b[1] == "home" and b[10] < 75 and room.stroll(b[2], b[3]) < 80 and fromRoute(b[2], b[3]) > 110 then
		Homes.closer(scenery, home, 34, function(x, z) return math.min(fromRoute(x, z), room.stroll(x, z) + 14) end)
	elseif b[1] == "home" then Homes.block(scenery, home, b[10] < 75)
	elseif b[1] == "shed" then Homes.shed(scenery, home)
	elseif b[1] == "club" then Homes.club(scenery, home)
	else Homes.plain(scenery, home) end
end
for i, t in world.trees do
	-- Nothing grows through the things added from the photos.
	local clear = true
	for _, spot in { { -398, -306, 46 }, { -330, -456, 26 }, { -462, 324, 60 }, { 278, -152, 52 }, { 261, -90, 52 }, { 288, 560, 20 }, { 212, -147, 22 }, { 28, 76, 40 } } do
		if (t[1] - spot[1]) ^ 2 + (t[2] - spot[2]) ^ 2 < spot[3] ^ 2 then clear = false end
	end
	-- One stood right in front of the sign. (Still made, so the others stay as they are.)
	if t[1] == 253 and t[2] == 572 then Homes.tree(Kit.group("Gone"), t, true, 20)
	elseif clear then Homes.tree(scenery, t, i < 190, fromRoute(t[1], t[2])) end
end
-- The color of each block car, and the model that stands in for it.
local garage = { { rgb(222, 223, 220), "SedanWhite" }, { rgb(24, 25, 28), "SedanBlack" }, { rgb(82, 86, 91), "SedanGray" }, { rgb(158, 162, 168), "HatchSilver" }, { rgb(34, 50, 88), "HatchBlue" },
	{ rgb(112, 22, 24), "HatchRed" }, { rgb(26, 27, 30), "SuvBlack" }, { rgb(56, 66, 54), "SuvGreen" }, { rgb(218, 219, 214), "TruckWhite" }, { rgb(26, 34, 54), "TruckNavy" }, { rgb(98, 18, 20), "TruckRed" } }
for _, c in world.cars do
	local kind = garage[1 + math.floor(rng() ^ 1.2 * #garage)]
	-- None where the island with the sign is, nor in the way of the ride.
	if math.abs(c[2] - 562) < 14 and math.abs(c[1] - 278) < 40 or (c[1] - 243) ^ 2 + (c[2] - 606) ^ 2 < 16 then continue end
	Rides.car(scenery, CFrame.new(c[1], ground(c[1], c[2]) + 0.1, c[2]) * CFrame.Angles(0, math.rad(c[4] - 90), 0), kind[1], false, kind[2])
end
do
	local put = {}
	local function try(x, z)
		if cover(x, z) == "b" or cover(x, z) == "e" or cover(x, z) == "f" or cover(x, z) == "g" or fromRoute(x, z) < 8.5 then return end
		for _, p in put do if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < 58 ^ 2 then return end end
		for _, b in world.buildings do
			local p = (CFrame.new(b[2], 0, b[3]) * CFrame.Angles(0, math.rad(b[4]), 0)):PointToObjectSpace(V(x, 0, z))
			if math.abs(p.X) < b[5] / 2 + 3 and math.abs(p.Z) < b[6] / 2 + 5 then return end
		end
		if (x - 278) ^ 2 + (z + 152) ^ 2 < 40 ^ 2 or (x - 261) ^ 2 + (z + 90) ^ 2 < 40 ^ 2 or #put >= 96 then return end
		table.insert(put, { x, z })
		Homes.lamp(lights, x, ground(x, z), z)
	end
	local function along(line, out)
		for i = 1, #line - 1 do
			local a, b = V(line[i][1], 0, line[i][3]), V(line[i + 1][1], 0, line[i + 1][3])
			if (b - a).Magnitude > 0.1 then
				local side = (b - a).Unit:Cross(Vector3.yAxis) * out
				try(a.X + side.X, a.Z + side.Z); try(a.X - side.X, a.Z - side.Z)
			end
		end
	end
	along(world.route, 9.5)
	along(world.route, 21)
	for _, l in world.paths do along(l, 7) end
	for _, l in world.roads do along(l, 24) end
	print(#put .. " lamps")
end

-- Benches by the lake, hydrants, stop signs and trash carts at the curb.
do
	local street = Kit.group("Street", scenery, "Folder")
	local function free(x, z, room)
		local on = cover(x, z)
		if on == "b" or on == "e" or on == "f" or on == "g" or fromRoute(x, z) < room then return false end
		for _, b in world.buildings do
			local p = (CFrame.new(b[2], 0, b[3]) * CFrame.Angles(0, math.rad(b[4]), 0)):PointToObjectSpace(V(x, 0, z))
			if math.abs(p.X) < b[5] / 2 + 3 and math.abs(p.Z) < b[6] / 2 + 5 then return false end
		end
		for _, t in world.trees do if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < 25 then return false end end
		for _, c in world.cars do if (c[1] - x) ^ 2 + (c[2] - z) ^ 2 < 144 then return false end end
		return (x - 278) ^ 2 + (z + 152) ^ 2 > 60 ^ 2 and (x - 261) ^ 2 + (z + 90) ^ 2 > 62 ^ 2
	end
	-- Walks along the way out, putting something down beside it every so often.
	local count = 0
	local function line(from, to, every, out, what)
		local last = -math.huge
		for i = math.max(2, math.floor(from * #routeAt)), math.min(#routeAt - 1, math.floor(to * #routeAt)) do
			if i - last >= every then
				local along = (routeAt[i + 1] - routeAt[i - 1]) * V(1, 0, 1)
				if along.Magnitude > 0.1 then
					local side = along.Unit:Cross(Vector3.yAxis)
					for _, s in (i % 2 == 0 and { 1, -1 } or { -1, 1 }) do
						local spot = routeAt[i] + side * s * out
						if free(spot.X, spot.Z, out - 1.5) then
							local feet = V(spot.X, ground(spot.X, spot.Z), spot.Z)
							what(CFrame.lookAt(feet, feet - side * s)) -- facing the way
							last, count = i, count + 1
							break
						end
					end
				end
			end
		end
	end
	local iron, slat = rgb(36, 38, 40), rgb(126, 94, 66)
	line(0.05, 0.36, 26, 12.5, function(at)
		local m = Kit.looks(Kit.group("Bench", street), "Bench", at)
		local add = within(m, at, true)
		for _, z in { -0.62, -0.2, 0.22, 0.64 } do add("Slat", 0, 1.42, z, 6.2, 0.13, 0.36, slat, { material = M.Wood, shadow = false }) end
		for _, y in { 1.95, 2.4, 2.85 } do add("Slat", 0, y, 0.86 + (y - 1.7) * 0.22, 6.2, 0.34, 0.12, slat, { material = M.Wood, shadow = false, turn = CFrame.Angles(0.22, 0, 0) }) end
		for _, x in { -2.6, 2.6 } do
			add("Leg", x, 0.7, -0.55, 0.16, 1.4, 0.16, iron, { material = M.Metal, shadow = false })
			add("Leg", x, 1.5, 0.95, 0.16, 3, 0.16, iron, { material = M.Metal, shadow = false, turn = CFrame.Angles(0.12, 0, 0) })
			add("Arm", x, 2.1, 0.1, 0.14, 0.14, 1.6, iron, { material = M.Metal, shadow = false })
		end
	end)
	line(0.4, 1, 60, 17.5, function(at)
		local m = Kit.looks(Kit.group("Hydrant", street), "Hydrant", at)
		local red = rgb(142, 32, 28)
		post(m, at, 0, 0.9, 0, 1.8, 0.7, red, { name = "Barrel", material = M.Metal })
		post(m, at, 0, 0.12, 0, 0.24, 1.1, red, { name = "Flange", material = M.Metal, shadow = false })
		post(m, at, 0, 1.7, 0, 0.2, 0.95, red, { name = "Collar", material = M.Metal, shadow = false })
		part(m, { name = "Bonnet", shape = "Ball", size = V(0.76, 0.76, 0.76), at = at * CFrame.new(0, 1.9, 0), color = red, material = M.Metal, shadow = false })
		part(m, { name = "Cap", shape = "Cylinder", size = V(1.1, 0.34, 0.34), at = at * CFrame.new(0, 1.25, 0), color = red, material = M.Metal, shadow = false })
	end)
	line(0.37, 0.46, 9, 16.5, function(at)
		for k, one in { "Trash", "Recycling" } do
			local here = at * CFrame.new(k * 2.7 - 4, 0, 0)
			local m = Kit.looks(Kit.group(one, street), one, here)
			local add = within(m, here, true)
			local color = k == 1 and rgb(38, 62, 48) or rgb(32, 74, 132)
			add("Bin", 0, 1.75, 0, 2, 2.9, 2, color, { material = M.Plastic })
			add("Lid", 0, 3.3, 0, 2.3, 0.26, 2.4, shade(color, 0.8), { material = M.Plastic, shadow = false })
		end
	end)
	-- Stop signs where the lake road meets the others.
	for _, spot in { { 0.455, 1 }, { 0.6, -1 }, { 0.865, 1 } } do
		local i = math.floor(spot[1] * #routeAt)
		local along = ((routeAt[i + 2] - routeAt[i - 2]) * V(1, 0, 1)).Unit
		local side = along:Cross(Vector3.yAxis) * spot[2]
		for out = 18, 30, 3 do
			local at = routeAt[i] + side * out
			if free(at.X, at.Z, 15) then
				local feet = V(at.X, ground(at.X, at.Z), at.Z)
				local frame = CFrame.lookAt(feet, feet - along)
				local m = Kit.looks(Kit.group("StopSign", street), "StopSign", frame)
				post(m, frame, 0, 4, 0.1, 8, 0.2, rgb(140, 144, 146), { name = "SignPost", material = M.Metal })
				-- Three boxes turned over each other make the eight sides.
				for k = 0, 3 do part(m, { name = "Octagon", size = V(2.5, 1.036, 0.08), at = frame * CFrame.new(0, 7.2, -0.04) * CFrame.Angles(0, 0, k * math.pi / 4), color = rgb(166, 26, 30), solid = false, shadow = false }) end
				Kit.sign(part(m, { name = "Face", size = V(2.4, 1, 0.02), at = frame * CFrame.new(0, 7.2, -0.1), color = rgb(166, 26, 30), solid = false, shadow = false }), "Front", "STOP", rgb(240, 240, 240), 40)
				count += 1
				break
			end
		end
	end
	print(count .. " street things")
	Curbs = CurbMaker({ left = LEFT, top = TOP, covers = covers, floor = floor, scenery = scenery, world = world, ground = ground, cover = cover, room = room })
	Details({ scenery = scenery, floor = floor, street = street, world = world, route = routeAt, ground = ground, cover = cover, fromRoute = fromRoute })
	-- What was put down for the cars and the tree that made way for the sign goes too.
	for _, p in scenery.Details:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Litter" and p.Name ~= "Crack" and math.abs(p.CFrame.X - 278) < 42 and math.abs(p.CFrame.Z - 562) < 15 then p:Destroy() end
	end
	Street({ scenery = scenery, floor = floor, lights = lights, world = world, route = routeAt, ground = ground, cover = cover, room = room, curbs = Curbs, terrace = terrace, nooks = NOOKS, left = LEFT, top = TOP })
end

-- Where players start: on the lake path, looking toward the gazebo.
do
	local start = Instance.new("SpawnLocation")
	start.Name, start.Anchored, start.Neutral, start.Duration = "Start", true, true, 0
	start.Size, start.Transparency, start.CanCollide, start.CanQuery = V(8, 1, 8), 1, false, false
	local x, z = -205, -252
	start.CFrame = CFrame.lookAt(V(x, ground(x, z) + 0.6, z), V(-300, ground(x, z) + 0.6, -318))
	start.Parent = map
end

---------------------------------------------------------------- output
local function points(list)
	local out = {}
	for _, p in list do table.insert(out, string.format("{%g,%g,%g}", p[1], p[2], p[3])) end
	return "{" .. table.concat(out, ",") .. "}"
end
local function quoted(list)
	local out = {}
	for _, line in list do table.insert(out, string.format("%q", line)) end
	return "{" .. table.concat(out, ",\n") .. "}"
end
-- The land follows the smoothed edges of the streets.
for _, square in Curbs.changed do covers[square[1]][square[2]] = square[3] end
for row, kinds in covers do
	local line, i = {}, 1
	while i <= #kinds do
		local j = i
		while kinds[j + 1] == kinds[i] do j += 1 end
		table.insert(line, (j > i and tostring(j - i + 1) or "") .. kinds[i])
		i = j + 1
	end
	world.M[row] = table.concat(line)
end
local levels = {}
for _, l in world.lakes do table.insert(levels, string.format("%s=%g", ({ A = "e", B = "f", C = "g" })[l.name], l.level)) end
fs.writeDir("build")
fs.writeFile("build/Land.luau", "-- Written by course/build-map.luau.\nreturn {Left=" .. LEFT .. ",Top=" .. TOP .. ",Levels={" .. table.concat(levels, ",") .. "},\nHeights=" .. quoted(world.H) .. ",\nCovers=" .. quoted(world.M) .. "}\n")
fs.writeFile("build/Route.luau", "-- Written by course/build-map.luau: the way out of Lakeside, a point every 4 studs.\nreturn {Run=" .. points(world.route) .. ",\nDrive=" .. points(world.drive) .. "}\n")
fs.writeFile("build/Map.rbxm", roblox.serializeModel({ map }))
local cast = People.models()
fs.writeFile("build/Crew.rbxm", roblox.serializeModel({ cast }))
local rides = Kit.group("Rides", nil, "Folder")
Rides.van(rides)
Rides.cruiser(rides)
fs.writeFile("build/Rides.rbxm", roblox.serializeModel({ rides }))

-- The road out of town waits in storage until the getaway.
local highway = require("./highway")(require("./homes")(Kit.random(52)))
fs.writeFile("build/Highway.rbxm", roblox.serializeModel({ highway }))

local function dump(root)
	local out = {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(out, { name = p.Name, parent = p.Parent.Name, shape = p.ClassName == "WedgePart" and "Wedge" or p.ClassName == "Part" and p.Shape.Name or "Block",
				size = { p.Size.X, p.Size.Y, p.Size.Z }, cframe = { p.CFrame:GetComponents() }, color = { p.Color.R, p.Color.G, p.Color.B },
				material = p.Material.Name, transparency = p.Transparency, joint = p:GetAttribute("Joint"), light = p:FindFirstChildOfClass("PointLight") ~= nil })
		end
	end
	return out
end
local seen = {}
for _, p in dump(map) do seen[p.name] = (seen[p.name] or 0) + 1 end
fs.writeFile("build/map.json", serde.encode("json", { parts = dump(map), crew = dump(cast), rides = dump(rides), H = world.H, M = world.M, route = world.route, drive = world.drive, lakes = world.lakes, gazebo = { gazebo:GetComponents() } }))
local top = {}
for name, n in seen do table.insert(top, { name, n }) end
table.sort(top, function(a, b) return a[2] > b[2] end)
local text = {}
for i = 1, 12 do table.insert(text, top[i][1] .. " " .. top[i][2]) end
print(#dump(map) .. " parts: " .. table.concat(text, ", "))
print("crew parts", #dump(cast), "ride parts", #dump(rides), "highway parts", #dump(highway))
