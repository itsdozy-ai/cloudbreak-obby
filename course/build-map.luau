-- Builds Map.rbxm (and a JSON copy for checking and previews) from stages.luau.
-- Run through build.sh.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local stages = require("./stages")
local looks = require("./looks")

local Instance, Vector3, CFrame = roblox.Instance, roblox.Vector3, roblox.CFrame
local Color3, UDim2, Enum = roblox.Color3, roblox.UDim2, roblox.Enum

local PAD_RADIUS = 9
local rgb = Color3.fromRGB
local HAZARD = rgb(255, 62, 36)
local rng = require("./random")(20)

local THEMES = {
	{ -- Cloud Court
		name = "CLOUD COURT", accent = rgb(255, 209, 82),
		top = rgb(98, 184, 82), topMaterial = Enum.Material.Grass,
		under = rgb(134, 92, 62), underMaterial = Enum.Material.Ground,
		moving = rgb(255, 209, 82),
	},
	{ -- The Block
		name = "THE BLOCK", accent = rgb(255, 84, 170), font = Enum.Font.PermanentMarker,
		top = rgb(104, 106, 128), topMaterial = Enum.Material.Concrete,
		under = rgb(150, 70, 58), underMaterial = Enum.Material.Brick,
		moving = rgb(255, 196, 60),
	},
	{ -- The Mall
		name = "THE MALL", accent = rgb(176, 255, 92),
		top = rgb(226, 220, 236), topMaterial = Enum.Material.Marble,
		under = rgb(88, 78, 132), underMaterial = Enum.Material.SmoothPlastic,
		moving = rgb(255, 196, 40),
	},
	{ -- Toy Works
		name = "TOY WORKS", accent = rgb(64, 156, 255),
		top = rgb(250, 244, 230), topMaterial = Enum.Material.SmoothPlastic,
		under = rgb(48, 110, 214), underMaterial = Enum.Material.SmoothPlastic,
		moving = rgb(255, 196, 40),
	},
	{ -- The Dojo
		name = "THE DOJO", accent = rgb(255, 176, 206),
		top = rgb(166, 116, 78), topMaterial = Enum.Material.WoodPlanks,
		under = rgb(52, 74, 72), underMaterial = Enum.Material.Slate,
		moving = rgb(255, 214, 120),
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
	{ -- Galaxy
		name = "GALAXY", accent = rgb(196, 112, 255),
		top = rgb(96, 82, 160), topMaterial = Enum.Material.SmoothPlastic,
		under = rgb(38, 28, 78), underMaterial = Enum.Material.Slate,
		moving = rgb(255, 128, 214),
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

local function label(parent, face, text, color, textSize, font)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = roblox.Font.fromEnum(font or Enum.Font.FredokaOne)
	t.Text = text
	t.TextColor3 = color
	t.TextSize = textSize
	t.TextWrapped = true
	t.Parent = gui
	gui.Parent = parent
end

-- Dresses up a working part. Moving parts carry their decoration along by
-- welds; still ones have it standing next to them. `upright` is where the
-- decoration thinks the middle is, for parts that are lying cylinders.
local function dress(driver, look, moving, ...)
	local base = driver.CFrame
	if driver.Shape == Enum.PartType.Cylinder then base *= UPRIGHT:Inverse() end
	look(function(name, x, y, z, sx, sy, sz, color, extra)
		local props = table.clone(extra or {})
		props.name, props.size, props.color, props.shadow = name, Vector3.new(sx, sy, sz), color, false
		props.cframe = base * CFrame.new(x, y, z) * (props.turn or CFrame.new())
		props.collide, props.parent = props.solid == true, moving and driver or driver.Parent
		local piece = part(props)
		if moving then
			piece.Anchored, piece.Massless, piece.CanQuery = false, true, false
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1, weld.C0 = driver, piece, driver.CFrame:ToObjectSpace(piece.CFrame)
			weld.Parent = piece
		end
		return piece
	end, ...)
end

----------------------------------------------------------------------- stages

local report = {} -- what the course checker reads

local function newStage(index, spec, origin)
	local theme = THEMES[spec.zone]
	local parent = Instance.new("Model") -- a model, so the ink outline can wrap it
	parent.Name = string.format("%02d %s", index, spec.name)
	parent.Parent = stagesFolder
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
		-- A lit edge, so every platform reads clearly against the night.
		part({ name = "Edge", size = Vector3.new(sx + 0.24, 0.22, sz + 0.24), cframe = at(x, y - 1, z), color = theme.accent, material = Enum.Material.Neon,
			collide = false, shadow = false, parent = parent })
		node("slab", x, y, z, sx, sz)
	end

	function s:mover(x, y, z, sx, sz, m)
		local floor = part({ name = "MovingPlatform", size = Vector3.new(sx, 1.4, sz), cframe = at(x, y - 0.7, z),
			color = theme.moving, parent = parent, tags = { "Mover" },
			attributes = { Offset = dir(m.dx or 0, m.dy or 0, m.dz or 0), Period = m.period, Phase = m.phase } })
		if looks.mover[spec.zone] then dress(floor, looks.mover[spec.zone], true, sx, sz) end
		node("mover", x, y, z, sx, sz, { dx = m.dx or 0, dy = m.dy or 0, dz = m.dz or 0, period = m.period, phase = m.phase })
	end

	function s:blink(x, y, z, sx, sz, group)
		local phase = group == "A" and 0 or 0.5
		local color = group == "A" and rgb(96, 240, 230) or rgb(255, 140, 220)
		local floor = part({ name = "BlinkPlatform" .. group, size = Vector3.new(sx, 1, sz), cframe = at(x, y - 0.5, z),
			color = color, material = Enum.Material.Neon,
			parent = parent, tags = { "Blink" }, attributes = { Period = 4, OnTime = 2.5, Phase = phase } })
		if looks.blink[spec.zone] then dress(floor, looks.blink[spec.zone], true, sx, sz, color) end
		node("blink", x, y, z, sx, sz, { period = 4, onTime = 2.5, phase = phase })
	end

	function s:crumble(x, y, z, sx, sz)
		local look = looks.crumble[spec.zone]
		local floor = part({ name = "CrumblePlatform", size = Vector3.new(sx, 1, sz), cframe = at(x, y - 0.5, z),
			color = look and look.color or rgb(255, 232, 150), material = look and Enum.Material.SmoothPlastic or Enum.Material.Cobblestone,
			parent = parent, tags = { "Crumble" }, attributes = { Delay = 0.8, Return = 2.5 } })
		if look then dress(floor, look.dress, true, sx, sz) end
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
		local look = looks.bouncer[spec.zone]
		local pad = disc({ name = "Bouncer", height = 1, radius = size / 2, cframe = at(x, y - 0.5, z),
			color = look[1], parent = parent, tags = { "Bouncer" }, attributes = { Height = height, Radius = size / 2 } })
		disc({ name = "BouncerRing", height = 0.1, radius = size / 2 - 1, cframe = at(x, y + 0.02, z), collide = false,
			color = look[2], parent = parent, shadow = false })
		dress(pad, look[3], false, size)
		disc({ name = "Stem", height = 3, radius = size / 5, cframe = at(x, y - 2.5, z),
			color = rgb(255, 240, 220), parent = parent })
		node("bouncer", x, y, z, size, size, { height = height })
	end

	-- The part that hurts. With a look for its zone it is invisible, and the
	-- look is what players see.
	local function danger(props, look, moving, ...)
		props.collide, props.color, props.material, props.parent = false, props.color or HAZARD, Enum.Material.Neon, parent
		props.transparency, props.shadow = look and 1 or 0, false
		local hit = part(props)
		if look then dress(hit, look, moving, ...) end
		return hit
	end

	function s:hazard(x, y, z, sx, sy, sz)
		danger({ name = "Hazard", size = Vector3.new(sx, sy, sz), cframe = at(x, y, z), tags = { "Hazard" } }, looks.bar[spec.zone], false, sx, sy, sz)
		table.insert(s.hazards, { x = x, y = y, z = z, sx = sx, sy = sy, sz = sz })
	end

	-- Something heavy on a rope, swinging across the path.
	function s:swing(x, y, z, m)
		local length = m.length or 14
		danger({ name = "Swing", size = Vector3.new(3.4, 3.4, 3.4), cframe = at(x, y + 2.4, z), tags = { "Hazard", "Swinger" },
			attributes = { Length = length, Degrees = m.degrees or 50, Period = m.period, Phase = m.phase or 0 } }, looks.swing[spec.zone], true, length)
		table.insert(s.hazards, { swing = true, z = z, period = m.period })
	end

	-- Something rolling towards you along `length` studs, again and again.
	function s:roller(x, y, z, length, m)
		local radius, wide = m.radius or 1.5, m.wide or 5
		danger({ name = "Roller", size = Vector3.new(wide, radius * 1.8, radius * 1.8), cframe = at(x, y + radius, z), tags = { "Hazard", "Roller" },
			attributes = { Travel = dir(0, 0, -length), Radius = radius, Speed = m.speed, Phase = m.phase or 0 } }, looks.roller[spec.zone], true, wide, radius)
		table.insert(s.hazards, { roller = true, z = z })
	end

	-- A blast out of the floor that comes and goes.
	function s:jet(x, y, z, m)
		local look, wide = looks.jet[spec.zone], m.wide or 2.8
		part({ name = "Blast", shape = Enum.PartType.Cylinder, size = Vector3.new(7, wide, wide), cframe = at(x, y + 3.6, z) * UPRIGHT, collide = false, shadow = false,
			color = look[1], material = Enum.Material.Neon, transparency = 0.4, parent = parent, tags = { "Hazard", "Jet" },
			attributes = { Period = m.period or 4, OnTime = m.on or 1.5, Phase = m.phase or 0 } })
		local floor = part({ name = "Nozzle", size = Vector3.new(0.1, 0.1, 0.1), cframe = at(x, y, z), collide = false, transparency = 1, shadow = false, parent = parent })
		dress(floor, look[2], false, wide)
		table.insert(s.hazards, { jet = true, z = z })
	end

	-- A round floor that turns, with you on it.
	function s:turntable(x, y, z, radius, speed)
		local record = spec.zone == 2
		local floor = disc({ name = "Turntable", height = 1, radius = radius, cframe = at(x, y - 0.5, z), color = record and rgb(26, 24, 32) or theme.top, parent = parent,
			tags = { "Turntable" }, attributes = { Speed = speed, Radius = radius } })
		disc({ name = "TurntableRim", height = 0.5, radius = radius + 0.3, cframe = at(x, y - 1.1, z), color = theme.accent, material = Enum.Material.Neon, collide = false, parent = parent })
		dress(floor, function(add)
			local flat, lying = Enum.PartType.Cylinder, UPRIGHT
			if record then
				for i = 1, 3 do -- grooves, then the label
					add("Groove", 0, 0.5 + i * 0.01, 0, 0.04, radius * (2 - i * 0.36), radius * (2 - i * 0.36), i % 2 == 0 and rgb(26, 24, 32) or rgb(58, 54, 72), { shape = flat, turn = lying })
				end
				add("RecordLabel", 0, 0.56, 0, 0.06, radius * 0.7, radius * 0.7, theme.accent, { shape = flat, turn = lying })
				add("RecordMark", radius * 0.2, 0.6, 0, radius * 0.2, 0.06, 0.5, rgb(255, 255, 255))
			end
			for i = 1, 6 do
				local a = i * math.pi / 3
				add("Dot", math.cos(a) * (radius - 1), 0.53, math.sin(a) * (radius - 1), 0.1, 1, 1, i % 2 == 0 and theme.accent or theme.moving, { shape = flat, turn = lying, material = Enum.Material.Neon })
			end
		end, true)
		disc({ name = "TurntableBase", height = 2.6, radius = radius * 0.8, cframe = at(x, y - 2.4, z), color = theme.under, material = theme.underMaterial, parent = parent })
		node("turntable", x, y, z, radius * 1.4, radius * 2)
	end

	-- A walkway along the top of a picket fence.
	function s:fence(x, y, z, sx, sz)
		s:slab(x, y, z, sx, sz)
		for i = 0, math.floor(sz / 1.8) do
			for _, side in { -1, 1 } do
				part({ name = "Picket", size = Vector3.new(0.24, 4.4, 1.1), cframe = at(x + side * (sx / 2 + 0.2), y - 2.5, z - sz / 2 + 0.7 + i * 1.8), color = rgb(250, 250, 250), collide = false, parent = parent })
			end
		end
	end

	function s:prop(name, x, y, z, turn)
		local spot = part({ name = "Spot", size = Vector3.new(0.1, 0.1, 0.1), cframe = at(x, y, z) * CFrame.Angles(0, math.rad(turn or 0), 0), collide = false, transparency = 1, shadow = false, parent = parent })
		dress(spot, looks.prop[name], false)
	end

	function s:lava(x, y, z, sx, sz)
		part({ name = "Lava", size = Vector3.new(sx, 2, sz), cframe = at(x, y - 1, z), collide = false,
			color = HAZARD, material = Enum.Material.Neon, parent = parent, tags = { "Hazard" } })
	end

	function s:sweeper(x, y, z, length, speed, startAngle)
		danger({ name = "Sweeper", size = Vector3.new(length, 1.6, 1), cframe = at(x, y + 1.2, z) * CFrame.Angles(0, math.rad(startAngle or 0), 0),
			tags = { "Hazard", "Spinner" }, attributes = { Speed = speed } }, looks.sweeper[spec.zone], true, length)
		disc({ name = "Hub", height = 3, radius = 1.2, cframe = at(x, y + 1.5, z), color = theme.under, parent = parent })
	end

	function s:piston(x, y, z, sx, sz, m)
		local lift, height = 11, 7
		danger({ name = "Piston", size = Vector3.new(sx, height, sz), cframe = at(x, y + 0.2 + height / 2, z), tags = { "Hazard", "Mover" },
			attributes = { Offset = Vector3.new(0, lift, 0), Period = m.period, Phase = m.phase } }, looks.piston[spec.zone], true, sx, height, sz)
		for _, side in { -1, 1 } do
			part({ name = "PistonFrame", size = Vector3.new(1.4, 21, 2), cframe = at(x + side * (sx / 2 + 0.9), y + 8.5, z),
				color = theme.under, material = theme.underMaterial, parent = parent })
		end
		part({ name = "PistonFrame", size = Vector3.new(sx + 3.2, 1.6, 2), cframe = at(x, y + 19.8, z),
			color = theme.under, material = theme.underMaterial, parent = parent })
		table.insert(s.hazards, { piston = true, z = z, sz = sz, period = m.period, lift = lift })
	end

	function s:slider(x, y, z, m)
		danger({ name = "Slider", size = Vector3.new(2.4, 5, 2.4), cframe = at(x - m.dx / 2, y + 2.7, z), tags = { "Hazard", "Mover" },
			attributes = { Offset = dir(m.dx, 0, 0), Period = m.period, Phase = m.phase, Roll = spec.zone == 5 and 300 or nil } }, looks.slider[spec.zone], true)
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
	local theme = THEMES[spec and spec.zone or 8]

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
		label(sign, Enum.NormalId.Front, index .. "\n" .. spec.name, theme.accent, 46, theme.font)
		part({ name = "SignPost", size = Vector3.new(0.5, 3.4, 0.5), cframe = frame * CFrame.new(-8.3, 1.5, -2), color = theme.under, parent = pad })

		-- Gate at the start of each zone.
		if index == 1 or stages[index - 1].zone ~= spec.zone then
			for _, side in { -1, 1 } do
				part({ name = "GatePost", size = Vector3.new(1.6, 13, 1.6), cframe = frame * CFrame.new(side * 6.6, 5, -5.6), color = theme.under, material = theme.underMaterial, parent = pad })
			end
			local beam = part({ name = "GateBeam", size = Vector3.new(18, 3.2, 2), cframe = frame * CFrame.new(0, 12.5, -5.6), color = theme.accent, parent = pad })
			label(beam, Enum.NormalId.Back, theme.name, rgb(28, 32, 54), 110, theme.font)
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
	spawn:SetAttribute("Zone", spec and spec.zone or 8)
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
for _, spot in { { 14, 21, 1.3 }, { 6, 29, 1.6 }, { -5, 28, 1.1 } } do
	tree(startFrame * CFrame.new(spot[1], -0.1, spot[2]), spot[3])
end

-- Central spire. Its bands match the zones, so it doubles as a progress marker.
local top = points[#points].Y
local levels = {}
do
	local previous = 20
	for zone = 1, 8 do
		local ceiling = zone == 8 and top + 26 or points[zone * 6 + 1].Y + 6
		table.insert(levels, { from = previous, to = ceiling })
		previous = ceiling
	end
end
for zone, level in levels do
	local theme = THEMES[zone]
	local height = level.to - level.from
	local radius = 20.5 - zone * 1.7
	disc({ name = "Spire", height = height, radius = radius, cframe = CFrame.new(0, level.from + height / 2, 0), color = theme.under, material = theme.underMaterial, parent = scenery })
	disc({ name = "SpireRing", height = 2.4, radius = radius + 3, cframe = CFrame.new(0, level.to, 0), color = theme.top, material = theme.topMaterial, parent = scenery })
	disc({ name = "SpireGlow", height = 0.8, radius = radius + 3.3, cframe = CFrame.new(0, level.to, 0), color = theme.accent, material = Enum.Material.Neon, collide = false, parent = scenery })
	for i = 1, 6 do
		local turn = CFrame.Angles(0, i * math.pi / 3 + zone, 0)
		part({ name = "SpireWindow", size = Vector3.new(2, math.min(6, height * 0.4), 0.6), cframe = CFrame.new(0, level.from + height * 0.5, 0) * turn * CFrame.new(0, 0, -radius), color = theme.accent, material = Enum.Material.Neon, collide = false, parent = scenery })
	end
end
-- A black hole over the summit, with its glowing ring.
do
	local hole = CFrame.new(0, top + 46, 0) * CFrame.Angles(math.rad(18), 0, math.rad(12))
	part({ name = "BlackHole", shape = Enum.PartType.Ball, size = Vector3.new(24, 24, 24), cframe = hole, color = rgb(4, 2, 10), collide = false, shadow = false, parent = scenery })
	for i, ring in { { 21, rgb(255, 214, 150), 0 }, { 27, rgb(255, 132, 70), 0.35 }, { 34, rgb(206, 70, 190), 0.65 } } do
		disc({ name = "Accretion", height = 0.9 - i * 0.2, radius = ring[1], cframe = hole, color = ring[2], transparency = ring[3], material = Enum.Material.Neon, collide = false, shadow = false, parent = scenery })
	end
end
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
		-- Drifts of nebula instead of daytime clouds.
		local tint = ({ rgb(92, 58, 176), rgb(158, 62, 176), rgb(52, 78, 186), rgb(44, 122, 168) })[i % 4 + 1]
		for _ = 1, 4 do
			local size = 14 + rng() * 20
			part({ name = "Cloud", shape = Enum.PartType.Ball, size = Vector3.new(size, size, size), collide = false, shadow = false,
				cframe = CFrame.new(position + Vector3.new((rng() - 0.5) * 36, (rng() - 0.5) * 7, (rng() - 0.5) * 24)), color = tint, transparency = 0.42, parent = scenery })
		end
	end
end

------------------------------------------------------------------------ space

-- Planets, a spiral galaxy and near stars. The far stars are the sky itself.
do
	local space = folder("Space", map)
	local function ball(name, at, size, color, neon)
		return part({ name = name, shape = Enum.PartType.Ball, size = Vector3.new(size, size, size), cframe = CFrame.new(at), color = color,
			material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic, collide = false, shadow = false, parent = space })
	end
	local function out(degrees, distance, height)
		return Vector3.new(math.cos(math.rad(degrees)) * distance, height, math.sin(math.rad(degrees)) * distance)
	end
	-- angle, distance, height, size, colour, stripe colour, ring colour
	for _, p in {
		{ 28, 760, 330, 210, rgb(226, 150, 92), rgb(186, 100, 70), rgb(255, 214, 160) },
		{ 122, 690, 150, 120, rgb(84, 128, 236), rgb(120, 200, 255), nil },
		{ 205, 820, 420, 170, rgb(170, 84, 214), rgb(228, 130, 240), rgb(208, 170, 255) },
		{ 292, 640, 60, 90, rgb(224, 84, 96), rgb(255, 146, 120), nil },
		{ 335, 700, 560, 70, rgb(96, 224, 190), rgb(180, 255, 226), nil },
	} do
		local at = out(p[1], p[2], p[3])
		ball("Planet", at, p[4], p[5])
		local lean = CFrame.new(at) * CFrame.Angles(math.rad(20), 0, math.rad(p[1] % 40 - 12))
		for band = -1, 1 do -- cloud bands, just proud of the surface
			local y = band * p[4] * 0.2
			disc({ name = "Band", height = p[4] * 0.055, radius = math.sqrt((p[4] / 2) ^ 2 - y ^ 2) * 1.006, cframe = lean * CFrame.new(0, y, 0), color = p[6], collide = false, shadow = false, parent = space })
		end
		if p[7] then
			for i, wide in { 0.78, 0.98 } do
				disc({ name = "Ring", height = 1.4 - i * 0.4, radius = p[4] * wide, cframe = lean, color = p[7], transparency = 0.35 + i * 0.18, material = Enum.Material.Neon, collide = false, shadow = false, parent = space })
			end
		end
	end
	-- The galaxy: two arms winding out from a bright core.
	local centre = CFrame.new(out(165, 900, 470)) * CFrame.Angles(math.rad(58), math.rad(20), math.rad(24))
	ball("GalaxyCore", centre.Position, 58, rgb(255, 236, 200), true)
	for arm = 0, 1 do
		for i = 1, 84 do
			local t = i / 84
			local turn, reach = arm * math.pi + t * 3.6 * math.pi / 2 + (rng() - 0.5) * 0.35, 34 + t * 270 + (rng() - 0.5) * 26
			local at = (centre * CFrame.new(math.cos(turn) * reach, (rng() - 0.5) * 16, math.sin(turn) * reach)).Position
			local color = t < 0.3 and rgb(255, 214, 178) or t < 0.65 and rgb(236, 130, 226) or rgb(126, 150, 255)
			ball("GalaxyStar", at, 4 + rng() * 12 * (1.2 - t), color, true)
		end
	end
	for _ = 1, 130 do
		local at = out(rng() * 360, outer + 150 + rng() * 380, -120 + rng() * (top + 420))
		ball("Star", at, 0.9 + rng() * 2.4, ({ rgb(255, 255, 255), rgb(190, 214, 255), rgb(255, 224, 186), rgb(236, 190, 255) })[1 + math.floor(rng() * 4)], true)
	end
end

------------------------------------------------------------------------ street

local extras = require("./extras")(part, disc, label, rng, THEMES)
do
	local taken, frames = {}, {}
	for _, p in map:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Cloud" and p.Parent.Name ~= "Space" then
			local offset = p:HasTag("Mover") and p:GetAttribute("Offset").Magnitude or 0
			table.insert(taken, { at = p.CFrame.Position, reach = p.Size.Magnitude / 2 + offset })
		end
	end
	for index, spec in stages do
		frames[spec.zone] = frames[spec.zone] or {}
		table.insert(frames[spec.zone], checkpoints:FindFirstChild(string.format("Checkpoint%02d", index)).Spawn.CFrame)
	end
	local built = extras.neighborhood(map, frames, startFrame, function(at, radius)
		for _, t in taken do
			if (t.at - at).Magnitude < t.reach + radius then return false end
		end
		table.insert(taken, { at = at, reach = radius })
		return true
	end)
	for zone, count in built do assert(count >= 5, "zone " .. zone .. " is looking empty: " .. count .. " pieces of scenery") end
end

----------------------------------------------------- concert and villain

-- Pick a spot for the concert beside every stage: out in the open sky, ahead
-- of the player and to the side, touching nothing.
local obstacles = {}
for _, p in map:GetDescendants() do
	if p:IsA("BasePart") then
		local offset = p:HasTag("Mover") and p:GetAttribute("Offset").Magnitude or 0
		table.insert(obstacles, { at = p.CFrame.Position, wide = p.Size.Magnitude / 2 + offset, tall = p.Size.Magnitude / 2 + offset, cloud = p.Name == "Cloud" })
	end
end
local function roomy(at)
	for _, o in obstacles do
		if o.at.Y + o.tall > at.Y - 16 and o.at.Y - o.tall < at.Y + 34 and (Vector3.new(o.at.X, at.Y, o.at.Z) - at).Magnitude - o.wide - 31 <= 6 then
			return false
		end
	end
	return true
end
for index = 1, #stages + 1 do
	local pad = checkpoints:FindFirstChild(string.format("Checkpoint%02d", index)).Spawn
	local frame = pad.CFrame
	local length = math.max(pad:GetAttribute("Length"), 70)
	local side = frame.RightVector:Dot(Vector3.new(points[index].X, 0, points[index].Z)) > 0 and 1 or -1
	-- The villain circles a boss arena, so the concert keeps well back from it.
	local arena
	for _, p in map:GetDescendants() do
		if p.Name == "Arena" and p:GetAttribute("Stage") == index then arena = p.CFrame.Position end
	end
	local best, bestCost
	for forward = 40, 200, 10 do
		for out = 50, 146, 8 do
			for lift = -12, 36, 6 do
				local at = (frame * CFrame.new(side * out, lift, -forward)).Position
				local crowded = arena and (Vector3.new(at.X, arena.Y, at.Z) - arena).Magnitude < 80
				local angle, distance = math.deg(math.atan2(out, forward)), math.sqrt(out ^ 2 + forward ^ 2)
				local cost = math.abs(angle - 33) * 2 + math.abs(distance - 112) + math.abs(lift - 6) * 1.5
				-- Checking for room is slow, so only for spots that would win.
				if not crowded and (not bestCost or cost < bestCost) and roomy(at) then best, bestCost = at, cost end
			end
		end
	end
	assert(best, "no room for the concert at stage " .. index)
	local watch = (frame * CFrame.new(0, 0, -length * 0.4)).Position
	pad:SetAttribute("ShowAt", best)
	pad:SetAttribute("ShowTurn", math.atan2(best.X - watch.X, best.Z - watch.Z))
end

extras.concert(map)
extras.villain(map)

----------------------------------------------------------------------- output

fs.writeDir("build")
fs.writeFile("build/Map.rbxm", roblox.serializeModel({ map }))
fs.writeFile("build/Draco.rbxm", roblox.serializeModel({ extras.draco() }))
fs.writeFile("build/Crew.rbxm", roblox.serializeModel({ extras.crew() }))
fs.writeFile("build/Katana.rbxm", roblox.serializeModel({ extras.katana() }))

local out = {}
for _, p in map:GetDescendants() do
	if p:IsA("BasePart") then
		local attributes = {}
		for k, v in p:GetAttributes() do
			attributes[k] = type(v) ~= "userdata" and v or { v.X, v.Y, v.Z }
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
