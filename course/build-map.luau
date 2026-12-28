-- Builds Map.rbxm (and a JSON copy for checking and previews) from stages.luau.
-- Run through build.sh.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local stages = require("./stages")

local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame
local Color3, UDim2, Enum = roblox.Color3, roblox.UDim2, roblox.Enum

local PAD_RADIUS = 9
local rgb = Color3.fromRGB
local HAZARD = rgb(255, 62, 36)
local rng = require("./random")(20)

local THEMES = {
	{ -- Garden
		name = "GARDEN", accent = rgb(255, 209, 82),
		top = rgb(98, 184, 82), topMaterial = Enum.Material.Grass,
		under = rgb(134, 92, 62), underMaterial = Enum.Material.Ground,
		moving = rgb(255, 209, 82),
	},
	{ -- Toy Works
		name = "TOY WORKS", accent = rgb(64, 156, 255),
		top = rgb(250, 244, 230), topMaterial = Enum.Material.SmoothPlastic,
		under = rgb(48, 110, 214), underMaterial = Enum.Material.SmoothPlastic,
		moving = rgb(255, 196, 40),
	},
	{ -- Furnace
		name = "FURNACE", accent = rgb(255, 150, 60),
		top = rgb(92, 82, 92), topMaterial = Enum.Material.Slate,
		under = rgb(46, 38, 46), underMaterial = Enum.Material.Basalt,
		moving = rgb(196, 184, 176),
	},
	{ -- Stratosphere
		name = "STRATOSPHERE", accent = rgb(96, 240, 230),
		top = rgb(214, 226, 255), topMaterial = Enum.Material.SmoothPlastic,
		under = rgb(70, 76, 160), underMaterial = Enum.Material.SmoothPlastic,
		moving = rgb(150, 128, 255),
	},
}

local map = Instance.new("Folder")
map.Name = "Map"
local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local checkpoints = folder("Checkpoints", map)
local stagesFolder = folder("Stages", map)
local scenery = folder("Scenery", map)

local function part(props)
	local p = Instance.new(props.class or "Part")
	p.Name = props.name or "Part"
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.shape then p.Shape = props.shape end
	p.Size = props.size
	p.CFrame = props.cframe
	p.Color = props.color or rgb(255, 255, 255)
	p.Material = props.material or Enum.Material.SmoothPlastic
	p.Transparency = props.transparency or 0
	p.CanCollide = props.collide ~= false
	p.CanTouch = false
	p.CastShadow = props.shadow ~= false
	for key, value in props.attributes or {} do p:SetAttribute(key, value) end
	for _, tag in props.tags or {} do p:AddTag(tag) end
	p.Parent = props.parent
	return p
end

-- A cylinder standing upright (Roblox cylinders lie along X by default).
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local function disc(props)
	props.shape = Enum.PartType.Cylinder
	props.size = Vector3.new(props.height, props.radius * 2, props.radius * 2)
	props.cframe = props.cframe * UPRIGHT
	return part(props)
end

local function label(parent, face, text, color, textSize)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = roblox.Font.fromEnum(Enum.Font.FredokaOne)
	t.Text = text
	t.TextColor3 = color
	t.TextSize = textSize
	t.TextWrapped = true
	t.Parent = gui
	gui.Parent = parent
end

----------------------------------------------------------------------- stages

local report = {} -- what the course checker reads

local function newStage(index, spec, origin)
	local theme = THEMES[spec.zone]
	local parent = folder(string.format("%02d %s", index, spec.name), stagesFolder)
	local s = { nodes = {}, hazards = {}, low = 0 }

	local function at(x, y, z)
		return origin * CFrame.new(x, y, -z)
	end
	local function dir(x, y, z)
		return origin:VectorToWorldSpace(Vector3.new(x, y, -z))
	end
	local function node(kind, x, y, z, sx, sz, extra)
		local n = { kind = kind, x = x, y = y, z = z, sx = sx, sz = sz }
		for k, v in extra or {} do n[k] = v end
		s.low = math.min(s.low, y + math.min(0, n.dy or 0))
		table.insert(s.nodes, n)
	end

	function s:slab(x, y, z, sx, sz)
		local lip = math.min(0.8, math.min(sx, sz) * 0.2)
		part({ name = "Platform", size = Vector3.new(sx, 1, sz), cframe = at(x, y - 0.5, z),
			color = theme.top, material = theme.topMaterial, parent = parent })
		part({ name = "Base", size = Vector3.new(sx - lip, 1.6, sz - lip), cframe = at(x, y - 1.8, z),
			color = theme.under, material = theme.underMaterial, parent = parent })
		node("slab", x, y, z, sx, sz)
	end

	function s:mover(x, y, z, sx, sz, m)
		part({ name = "MovingPlatform", size = Vector3.new(sx, 1.4, sz), cframe = at(x, y - 0.7, z),
			color = theme.moving, parent = parent, tags = { "Mover" },
			attributes = { Offset = dir(m.dx or 0, m.dy or 0, m.dz or 0), Period = m.period, Phase = m.phase } })
		node("mover", x, y, z, sx, sz, { dx = m.dx or 0, dy = m.dy or 0, dz = m.dz or 0, period = m.period, phase = m.phase })
	end

	function s:blink(x, y, z, sx, sz, group)
		local phase = group == "A" and 0 or 0.5
		part({ name = "BlinkPlatform" .. group, size = Vector3.new(sx, 1, sz), cframe = at(x, y - 0.5, z),
			color = group == "A" and rgb(96, 240, 230) or rgb(255, 140, 220), material = Enum.Material.Neon,
			parent = parent, tags = { "Blink" }, attributes = { Period = 4, OnTime = 2.5, Phase = phase } })
		node("blink", x, y, z, sx, sz, { period = 4, onTime = 2.5, phase = phase })
	end

	function s:crumble(x, y, z, sx, sz)
		part({ name = "CrumblePlatform", size = Vector3.new(sx, 1, sz), cframe = at(x, y - 0.5, z),
			color = spec.zone == 3 and rgb(214, 160, 96) or rgb(255, 232, 150), material = Enum.Material.Cobblestone,
			parent = parent, tags = { "Crumble" }, attributes = { Delay = 0.8, Return = 2.5 } })
		node("crumble", x, y, z, sx, sz, { delay = 0.8 })
	end

	function s:conveyor(x, y, z, sx, sz, c)
		local along, speed
		if c.side then
			along, speed = dir(math.sign(c.side), 0, 0), math.abs(c.side)
		else
			along, speed = dir(0, 0, math.sign(c.push)), math.abs(c.push)
		end
		part({ name = "Conveyor", size = Vector3.new(sx, 1.4, sz), cframe = at(x, y - 0.7, z),
			color = rgb(54, 60, 78), parent = parent, tags = { "Conveyor" },
			attributes = { Velocity = along * speed } })
		for _, side in { -1, 1 } do
			local rail = c.side and Vector3.new(sx, 1.6, 0.5) or Vector3.new(0.5, 1.6, sz)
			local rx, rz = c.side and 0 or side * (sx / 2 + 0.25), c.side and side * (sz / 2 + 0.25) or 0
			part({ name = "Rail", size = rail, cframe = at(x + rx, y - 0.75, z + rz), color = theme.accent, parent = parent })
		end
		-- Arrows that run along the belt so its direction reads at a glance.
		local length = c.side and sx or sz
		local count = math.max(2, math.floor(length / 5))
		local facing = CFrame.lookAt(at(x, y + 0.03, z).Position, at(x, y + 0.03, z).Position + along)
		for i = 1, count do
			for _, side in { -1, 1 } do
				part({ name = "Arrow", size = Vector3.new(0.6, 0.08, 2.4), collide = false, shadow = false,
					cframe = facing * CFrame.new(side * 0.72, 0, 0) * CFrame.Angles(0, math.rad(side * 45), 0),
					color = theme.moving, parent = parent, tags = { "Arrow" },
					attributes = { Travel = along * (length - 2.4), Speed = speed, Phase = i / count } })
			end
		end
		node("conveyor", x, y, z, sx, sz, { push = c.push or 0, side = c.side or 0 })
	end

	function s:bouncer(x, y, z, size, height)
		disc({ name = "Bouncer", height = 1, radius = size / 2, cframe = at(x, y - 0.5, z),
			color = spec.zone == 1 and rgb(232, 72, 110) or rgb(150, 128, 255), parent = parent,
			tags = { "Bouncer" }, attributes = { Height = height, Radius = size / 2 } })
		disc({ name = "BouncerRing", height = 0.1, radius = size / 2 - 1, cframe = at(x, y + 0.02, z), collide = false,
			color = rgb(255, 246, 230), parent = parent, shadow = false })
		disc({ name = "Stem", height = 3, radius = size / 5, cframe = at(x, y - 2.5, z),
			color = rgb(255, 240, 220), parent = parent })
		node("bouncer", x, y, z, size, size, { height = height })
	end

	function s:hazard(x, y, z, sx, sy, sz)
		part({ name = "Hazard", size = Vector3.new(sx, sy, sz), cframe = at(x, y, z), collide = false,
			color = HAZARD, material = Enum.Material.Neon, parent = parent, tags = { "Hazard" } })
		table.insert(s.hazards, { x = x, y = y, z = z, sx = sx, sy = sy, sz = sz })
	end

	function s:lava(x, y, z, sx, sz)
		part({ name = "Lava", size = Vector3.new(sx, 2, sz), cframe = at(x, y - 1, z), collide = false,
			color = HAZARD, material = Enum.Material.Neon, parent = parent, tags = { "Hazard" } })
	end

	function s:sweeper(x, y, z, length, speed, startAngle)
		part({ name = "Sweeper", size = Vector3.new(length, 1.6, 1), collide = false,
			cframe = at(x, y + 1.2, z) * CFrame.Angles(0, math.rad(startAngle or 0), 0),
			color = HAZARD, material = Enum.Material.Neon, parent = parent,
			tags = { "Hazard", "Spinner" }, attributes = { Speed = speed } })
		disc({ name = "Hub", height = 3, radius = 1.2, cframe = at(x, y + 1.5, z), color = theme.under, parent = parent })
	end

	function s:piston(x, y, z, sx, sz, m)
		local lift, height = 11, 7
		part({ name = "Piston", size = Vector3.new(sx, height, sz), cframe = at(x, y + 0.2 + height / 2, z), collide = false,
			color = HAZARD, material = Enum.Material.Neon, parent = parent, tags = { "Hazard", "Mover" },
			attributes = { Offset = Vector3.new(0, lift, 0), Period = m.period, Phase = m.phase } })
		for _, side in { -1, 1 } do
			part({ name = "PistonFrame", size = Vector3.new(1.4, 21, 2), cframe = at(x + side * (sx / 2 + 0.9), y + 8.5, z),
				color = theme.under, material = theme.underMaterial, parent = parent })
		end
		part({ name = "PistonFrame", size = Vector3.new(sx + 3.2, 1.6, 2), cframe = at(x, y + 19.8, z),
			color = theme.under, material = theme.underMaterial, parent = parent })
		table.insert(s.hazards, { piston = true, z = z, sz = sz, period = m.period, lift = lift })
	end

	function s:slider(x, y, z, m)
		part({ name = "Slider", size = Vector3.new(2.4, 5, 2.4), cframe = at(x - m.dx / 2, y + 2.7, z), collide = false,
			color = HAZARD, material = Enum.Material.Neon, parent = parent, tags = { "Hazard", "Mover" },
			attributes = { Offset = dir(m.dx, 0, 0), Period = m.period, Phase = m.phase } })
		table.insert(s.hazards, { slider = true, z = z, period = m.period, dx = m.dx })
	end

	function s:truss(x, y, z, height)
		part({ class = "TrussPart", name = "Ladder", size = Vector3.new(2, height, 2), cframe = at(x, y + height / 2, z),
			color = theme.accent, material = Enum.Material.Metal, parent = parent })
		node("truss", x, y, z, 2, 2, { height = height })
	end

	-- A round floor for a boss fight, with four blocks to hide behind.
	function s:arena(x, y, z, radius)
		disc({ name = "Arena", height = 2, radius = radius, cframe = at(x, y - 1, z), color = theme.top, material = theme.topMaterial,
			parent = parent, tags = { "Arena" }, attributes = { Stage = index, Radius = radius } })
		disc({ name = "ArenaRim", height = 0.8, radius = radius + 0.5, cframe = at(x, y - 1.1, z), color = theme.accent, material = Enum.Material.Neon, collide = false, parent = parent })
		for i, shrink in { 0.84, 0.58, 0.3 } do
			disc({ name = "ArenaBase", height = 4, radius = radius * shrink, cframe = at(x, y - i * 4, z), color = theme.under, material = theme.underMaterial, parent = parent })
		end
		disc({ name = "ArenaRing", height = 0.1, radius = 6, cframe = at(x, y + 0.01, z), color = theme.accent, collide = false, shadow = false, parent = parent })
		disc({ name = "ArenaRing", height = 0.12, radius = 5.3, cframe = at(x, y + 0.02, z), color = theme.top, material = theme.topMaterial, collide = false, shadow = false, parent = parent })
		for _, side in { -1, 1 } do
			for _, ahead in { -1, 1 } do
				part({ name = "Cover", size = Vector3.new(4.5, 6, 2), cframe = at(x + side * 11, y + 3, z + ahead * 9), color = theme.under, material = theme.underMaterial, parent = parent })
				part({ name = "CoverTop", size = Vector3.new(4.9, 0.6, 2.4), cframe = at(x + side * 11, y + 6.3, z + ahead * 9), color = theme.accent, parent = parent })
			end
		end
		node("arena", x, y, z, radius * 1.4, radius * 2)
	end

	-- Solid only once the boss of this stage is beaten (see Course.luau).
	function s:bridge(x, y, z, length)
		part({ name = "Bridge", size = Vector3.new(7, 0.8, length), cframe = at(x, y - 0.4, z), color = theme.accent, material = Enum.Material.Neon,
			transparency = 0.85, collide = false, shadow = false, parent = parent, tags = { "Bridge" }, attributes = { Stage = index } })
		node("bridge", x, y, z, 7, length)
	end

	function s:finish(y, z)
		s.height, s.length = y, z
	end

	return s
end

local function dryRun(spec)
	-- Find a stage's length before placing it.
	local probe = setmetatable({}, { __index = function() return function() end end })
	local length, height
	probe.finish = function(_, y, z) length, height = z, y end
	spec.build(probe)
	return length, height
end

----------------------------------------------------- lay stages along a spiral

local R0, GROWTH = 78, 46
local function spiral(angle, y)
	local r = R0 + GROWTH * angle / (2 * math.pi)
	return Vector3.new(math.cos(angle) * r, y, math.sin(angle) * r)
end

local points, angle, y = { spiral(0, 40) }, 0, 40
for _, spec in stages do
	local length, height = dryRun(spec)
	local from = points[#points]
	local lo, hi = angle, angle + 2.5
	for _ = 1, 60 do
		local mid = (lo + hi) / 2
		local to = spiral(mid, y)
		if (to - Vector3.new(from.X, y, from.Z)).Magnitude < length then lo = mid else hi = mid end
	end
	angle, y = lo, y + height
	table.insert(points, spiral(angle, y))
end

local function heading(from, to)
	return CFrame.lookAt(from, Vector3.new(to.X, from.Y, to.Z))
end

local function island(cframe, radius, theme)
	disc({ name = "Island", height = 2, radius = radius, cframe = cframe * CFrame.new(0, -1.1, 0),
		color = theme.top, material = theme.topMaterial, parent = scenery })
	for i, shrink in { 0.86, 0.62, 0.34 } do
		disc({ name = "IslandBase", height = 4, radius = radius * shrink, cframe = cframe * CFrame.new(0, -0.1 - i * 4, 0),
			color = theme.under, material = theme.underMaterial, parent = scenery })
	end
end

local function board(cframe)
	local post = rgb(62, 66, 92)
	part({ name = "Leaderboard", size = Vector3.new(13, 10, 0.6), cframe = cframe * CFrame.new(0, 7, 0),
		color = rgb(28, 32, 54), parent = scenery, tags = { "Leaderboard" } })
	for _, side in { -1, 1 } do
		part({ name = "BoardPost", size = Vector3.new(0.8, 12.6, 0.8), cframe = cframe * CFrame.new(side * 6.9, 6.1, 0), color = post, parent = scenery })
	end
end

for index = 1, #stages + 1 do
	local spec = stages[index]
	local here = points[index]
	local frame
	if spec then
		frame = heading(here, points[index + 1])
	else
		local before = points[index - 1]
		frame = heading(here, here + (here - Vector3.new(before.X, here.Y, before.Z)))
	end
	local theme = THEMES[spec and spec.zone or 4]

	local pad = folder(string.format("Checkpoint%02d", index), checkpoints)
	disc({ name = "Pad", height = 1.6, radius = PAD_RADIUS, cframe = frame * CFrame.new(0, -0.8, 0), color = theme.top, material = theme.topMaterial, parent = pad })
	disc({ name = "PadBase", height = 1.4, radius = PAD_RADIUS - 1, cframe = frame * CFrame.new(0, -2.3, 0), color = theme.under, material = theme.underMaterial, parent = pad })
	disc({ name = "Marker", height = 0.12, radius = 4.2, cframe = frame * CFrame.new(0, 0.05, 0), collide = false, shadow = false,
		color = rgb(150, 154, 170), material = Enum.Material.SmoothPlastic, parent = pad, tags = { "Marker" }, attributes = { Stage = index, Accent = theme.accent } })
	disc({ name = "MarkerInner", height = 0.14, radius = 3.2, cframe = frame * CFrame.new(0, 0.06, 0), collide = false, shadow = false,
		color = theme.top, material = theme.topMaterial, parent = pad })

	local low, record = 0, nil
	if spec then
		local s = newStage(index, spec, frame)
		spec.build(s)
		low = s.low
		record = { name = spec.name, zone = spec.zone, nodes = s.nodes, hazards = s.hazards, length = s.length, height = s.height }
		table.insert(report, record)

		-- Stage sign beside the way out.
		local sign = part({ name = "StageSign", size = Vector3.new(6, 3, 0.4), cframe = frame * CFrame.new(-8.3, 4.6, -2) * CFrame.Angles(0, math.rad(-148), 0),
			color = rgb(28, 32, 54), parent = pad })
		label(sign, Enum.NormalId.Front, index .. "\n" .. spec.name, theme.accent, 48)
		part({ name = "SignPost", size = Vector3.new(0.5, 3.4, 0.5), cframe = frame * CFrame.new(-8.3, 1.5, -2), color = theme.under, parent = pad })

		-- Gate at the start of each zone.
		if index == 1 or stages[index - 1].zone ~= spec.zone then
			for _, side in { -1, 1 } do
				part({ name = "GatePost", size = Vector3.new(1.6, 13, 1.6), cframe = frame * CFrame.new(side * 6.6, 5, -5.6), color = theme.under, material = theme.underMaterial, parent = pad })
			end
			local beam = part({ name = "GateBeam", size = Vector3.new(18, 3.2, 2), cframe = frame * CFrame.new(0, 12.5, -5.6), color = theme.accent, parent = pad })
			label(beam, Enum.NormalId.Back, theme.name, rgb(28, 32, 54), 110)
		end
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored, spawn.CanCollide, spawn.CanTouch, spawn.CastShadow = true, false, false, false
	spawn.Neutral, spawn.Enabled, spawn.Duration = true, true, 0
	spawn.Size = Vector3.new(4, 0.2, 4)
	spawn.CFrame = frame * CFrame.new(0, 0.1, 0)
	spawn.Transparency = 1
	spawn:SetAttribute("Stage", index)
	spawn:SetAttribute("StageName", spec and spec.name or "Finish")
	spawn:SetAttribute("Zone", spec and spec.zone or 4)
	spawn:SetAttribute("FallY", here.Y + low - 24)
	spawn:SetAttribute("Length", spec and dryRun(spec) or 0)
	spawn:AddTag("Checkpoint")
	spawn.Parent = pad

	if index == 1 then
		island(frame * CFrame.new(0, 0, 13), 20, theme)
		board(frame * CFrame.new(-13.5, 0, 10.5) * CFrame.Angles(0, math.rad(-52), 0))
	elseif not spec then
		island(frame * CFrame.new(0, 0, -13), 20, theme)
		board(frame * CFrame.new(0, 0, -24) * CFrame.Angles(0, math.rad(180), 0))
		part({ name = "Confetti", size = Vector3.new(20, 1, 20), cframe = frame * CFrame.new(0, 22, -6), collide = false, transparency = 1, shadow = false, parent = scenery, tags = { "Confetti" } })
	end
end

---------------------------------------------------------------------- scenery

local function tree(cframe, size)
	disc({ name = "Trunk", height = 5 * size, radius = 0.6 * size, cframe = cframe * CFrame.new(0, 2.5 * size, 0), color = rgb(120, 82, 56), material = Enum.Material.Wood, parent = scenery })
	for i, blob in { { 0, 6.4, 0, 6 }, { 1.7, 5.2, 0.8, 4.2 }, { -1.6, 5.4, -0.9, 4.4 } } do
		part({ name = "Leaves", shape = Enum.PartType.Ball, size = Vector3.new(1, 1, 1) * blob[4] * size, collide = false,
			cframe = cframe * CFrame.new(blob[1] * size, blob[2] * size, blob[3] * size), color = i == 1 and rgb(96, 190, 92) or rgb(74, 164, 84), material = Enum.Material.Grass, parent = scenery })
	end
end

local startFrame = heading(points[1], points[2])
for _, spot in { { 13, 17, 1.3 }, { 7, 27, 1.6 }, { -4, 28, 1.1 }, { 16, 8, 0.9 } } do
	tree(startFrame * CFrame.new(spot[1], -0.1, spot[2]), spot[3])
end

-- Central spire. Its bands match the zones, so it doubles as a progress marker.
local top = points[#points].Y
local levels = {}
do
	local previous = 20
	for zone = 1, 4 do
		local ceiling = zone == 4 and top + 26 or points[zone * 6 + 1].Y + 6
		table.insert(levels, { from = previous, to = ceiling })
		previous = ceiling
	end
end
for zone, level in levels do
	local theme = THEMES[zone]
	local height = level.to - level.from
	local radius = 21 - zone * 3
	disc({ name = "Spire", height = height, radius = radius, cframe = CFrame.new(0, level.from + height / 2, 0), color = theme.under, material = theme.underMaterial, parent = scenery })
	disc({ name = "SpireRing", height = 2.4, radius = radius + 3, cframe = CFrame.new(0, level.to, 0), color = theme.top, material = theme.topMaterial, parent = scenery })
	disc({ name = "SpireGlow", height = 0.8, radius = radius + 3.3, cframe = CFrame.new(0, level.to, 0), color = theme.accent, material = Enum.Material.Neon, collide = false, parent = scenery })
	for i = 1, 6 do
		local turn = CFrame.Angles(0, i * math.pi / 3 + zone, 0)
		part({ name = "SpireWindow", size = Vector3.new(2, math.min(6, height * 0.4), 0.6), cframe = CFrame.new(0, level.from + height * 0.5, 0) * turn * CFrame.new(0, 0, -radius), color = theme.accent, material = Enum.Material.Neon, collide = false, parent = scenery })
	end
end
part({ name = "Beacon", shape = Enum.PartType.Ball, size = Vector3.new(16, 16, 16), cframe = CFrame.new(0, top + 36, 0), color = rgb(255, 244, 214), material = Enum.Material.Neon, collide = false, parent = scenery })
part({ name = "SpireBase", shape = Enum.PartType.Ball, size = Vector3.new(52, 52, 52), cframe = CFrame.new(0, 14, 0), color = THEMES[1].under, material = Enum.Material.Ground, parent = scenery })
disc({ name = "SpireLawn", height = 3, radius = 27, cframe = CFrame.new(0, 21, 0), color = THEMES[1].top, material = Enum.Material.Grass, parent = scenery })
for i = 1, 7 do
	local a = i / 7 * 2 * math.pi
	tree(CFrame.new(math.cos(a) * 22.5, 22.4, math.sin(a) * 22.5), 0.9 + rng() * 0.6)
end

-- Clouds, kept clear of the path and thinning out higher up.
local function clearOfPath(position, margin)
	for _, p in points do
		if (Vector3.new(p.X, position.Y, p.Z) - position).Magnitude < margin then return false end
	end
	return true
end
local outer = R0 + GROWTH * angle / (2 * math.pi)
for i = 1, 34 do
	local a, r = rng() * 2 * math.pi, outer + 45 + rng() * 170
	local position = Vector3.new(math.cos(a) * r, 5 + rng() ^ 1.4 * (top - 10), math.sin(a) * r)
	if clearOfPath(position, 40) then
		for _ = 1, 4 do
			local size = 14 + rng() * 20
			part({ name = "Cloud", shape = Enum.PartType.Ball, size = Vector3.new(size, size, size), collide = false, shadow = false,
				cframe = CFrame.new(position + Vector3.new((rng() - 0.5) * 36, (rng() - 0.5) * 7, (rng() - 0.5) * 24)), color = rgb(255, 255, 255), transparency = 0.12, parent = scenery })
		end
	end
end

----------------------------------------------------- concert and squirrel

-- Pick a spot for the concert beside every stage: out in the open sky, ahead
-- of the player and to the side, touching nothing.
local obstacles = {}
for _, p in map:GetDescendants() do
	if p:IsA("BasePart") then
		local offset = p:HasTag("Mover") and p:GetAttribute("Offset").Magnitude or 0
		table.insert(obstacles, { at = p.CFrame.Position, wide = p.Size.Magnitude / 2 + offset, tall = p.Size.Magnitude / 2 + offset, cloud = p.Name == "Cloud" })
	end
end
local function clearance(at)
	local least = 1e9
	for _, o in obstacles do
		if o.at.Y + o.tall > at.Y - 16 and o.at.Y - o.tall < at.Y + 34 then
			least = math.min(least, (Vector3.new(o.at.X, at.Y, o.at.Z) - at).Magnitude - o.wide - 31)
		end
	end
	return least
end
for index = 1, #stages + 1 do
	local pad = checkpoints:FindFirstChild(string.format("Checkpoint%02d", index)).Spawn
	local frame = pad.CFrame
	local length = math.max(pad:GetAttribute("Length"), 70)
	local side = frame.RightVector:Dot(Vector3.new(points[index].X, 0, points[index].Z)) > 0 and 1 or -1
	-- The squirrel circles a boss arena, so the concert keeps well back from it.
	local arena
	for _, p in map:GetDescendants() do
		if p.Name == "Arena" and p:GetAttribute("Stage") == index then arena = p.CFrame.Position end
	end
	local best, bestCost
	for forward = 40, 190, 10 do
		for out = 50, 146, 8 do
			for lift = -6, 30, 6 do
				local at = (frame * CFrame.new(side * out, lift, -forward)).Position
				local crowded = arena and (Vector3.new(at.X, arena.Y, at.Z) - arena).Magnitude < 80
				if not crowded and clearance(at) > 6 then
					local angle, distance = math.deg(math.atan2(out, forward)), math.sqrt(out ^ 2 + forward ^ 2)
					local cost = math.abs(angle - 33) * 2 + math.abs(distance - 112) + math.abs(lift - 6) * 1.5
					if not bestCost or cost < bestCost then best, bestCost = at, cost end
				end
			end
		end
	end
	assert(best, "no room for the concert at stage " .. index)
	local watch = (frame * CFrame.new(0, 0, -length * 0.4)).Position
	pad:SetAttribute("ShowAt", best)
	pad:SetAttribute("ShowTurn", math.atan2(best.X - watch.X, best.Z - watch.Z))
end

local extras = require("./extras")(part, disc, label, rng, THEMES)
local concert = extras.concert(map)
local squirrel = extras.squirrel(map)

----------------------------------------------------------------------- output

fs.writeDir("build")
fs.writeFile("build/Map.rbxm", roblox.serializeModel({ map }))

local out = {}
for _, p in map:GetDescendants() do
	if p:IsA("BasePart") then
		local attributes = {}
		for k, v in p:GetAttributes() do
			attributes[k] = (type(v) == "number" or type(v) == "string") and v or { v.X, v.Y, v.Z }
		end
		table.insert(out, {
			name = p.Name, parent = p.Parent.Name, class = p.ClassName, shape = p.ClassName == "Part" and p.Shape.Name or "Block",
			size = { p.Size.X, p.Size.Y, p.Size.Z }, cframe = { p.CFrame:GetComponents() },
			color = { p.Color.R, p.Color.G, p.Color.B }, material = p.Material.Name, transparency = p.Transparency,
			tags = p:GetTags(), attributes = attributes, collide = p.CanCollide,
		})
	end
end
fs.writeFile("build/map.json", serde.encode("json", { parts = out, stages = report }))
print(string.format("Map built: %d stages, %d parts, rises %d studs", #stages, #out, top - 40))
