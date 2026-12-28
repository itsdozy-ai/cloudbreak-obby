-- Small helpers for making parts, shared by everything in this folder.

local roblox = require("@lune/roblox")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local Kit = {}
Kit.rgb = Color3.fromRGB
Kit.M = Enum.Material

function Kit.shade(color, by)
	return Color3.new(math.clamp(color.R * by, 0, 1), math.clamp(color.G * by, 0, 1), math.clamp(color.B * by, 0, 1))
end

function Kit.group(name, parent, class)
	local g = Instance.new(class or "Model")
	g.Name = name
	g.Parent = parent
	return g
end

-- o: name, size, at, color, material, shape ("Ball", "Cylinder"), wedge, clear, solid, shadow
function Kit.part(parent, o)
	local p = Instance.new(if o.wedge then "WedgePart" else "Part")
	if o.shape then p.Shape = Enum.PartType[o.shape] end
	p.Name = o.name or "Part"
	p.Size = o.size
	p.CFrame = o.at
	p.Color = o.color
	p.Material = o.material or Enum.Material.SmoothPlastic
	p.Transparency = o.clear or 0
	p.Anchored = true
	p.CanCollide = o.solid ~= false
	p.CanTouch = false
	p.CanQuery = o.solid ~= false
	p.CastShadow = o.shadow ~= false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Boxes placed inside a frame: add(name, x, y, z, width, height, depth, color, extra)
function Kit.within(parent, frame, solid)
	return function(name, x, y, z, sx, sy, sz, color, extra)
		local o = extra or {}
		o.name, o.size, o.color = name, Vector3.new(sx, sy, sz), color
		o.at = frame * CFrame.new(x, y, z) * (o.turn or CFrame.new())
		if o.solid == nil then o.solid = solid end
		return Kit.part(parent, o)
	end
end

-- An upright round post or disc.
function Kit.post(parent, frame, x, y, z, height, wide, color, extra)
	local o = extra or {}
	o.shape, o.size, o.color = "Cylinder", Vector3.new(height, wide, wide), color
	o.at = frame * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	return Kit.part(parent, o)
end

-- Marks something that is swapped for a detailed model when the server has them:
-- which model, where its feet are, and how much to stretch it.
function Kit.looks(model, name, frame, scale)
	model:SetAttribute("Look", name)
	model:SetAttribute("Base", frame)
	if scale then model:SetAttribute("Stretch", scale) end
	return model
end

-- A flat strip from a to b.
function Kit.strip(parent, a, b, wide, thick, color, extra)
	local o = extra or {}
	local along = b - a
	if along.Magnitude < 0.05 then return end
	o.size, o.color = Vector3.new(wide, thick, along.Magnitude + (o.over or 0)), color
	o.at = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -thick / 2, 0)
	return Kit.part(parent, o)
end

-- Two wedges leaning together: a roof whose ridge runs along the frame's X.
function Kit.gable(parent, frame, long, deep, rise, color, material, extra)
	for _, turn in { 0, math.pi } do
		local o = table.clone(extra or {})
		o.wedge, o.name, o.color, o.material = true, o.name or "Roof", color, material
		o.size = Vector3.new(long, rise, deep / 2)
		o.at = frame * CFrame.Angles(0, turn, 0) * CFrame.new(0, rise / 2, -deep / 4)
		Kit.part(parent, o)
	end
end

-- A four-sided pointed roof made of eight thin right triangles, open underneath.
function Kit.pyramid(parent, frame, half, rise, color, material)
	local slope = math.sqrt(half * half + rise * rise)
	for quarter = 0, 3 do
		local side = frame * CFrame.Angles(0, quarter * math.pi / 2, 0)
		local up = Vector3.new(0, rise, half).Unit
		for _, hand in { -1, 1 } do
			local z = Vector3.new(-hand, 0, 0)
			local middle = Vector3.new(hand * half / 2, 0, -half) + up * (slope / 2)
			Kit.part(parent, { name = "Roof", wedge = true, size = Vector3.new(0.35, slope, half), color = color, material = material, solid = false,
				at = side * CFrame.fromMatrix(middle, up:Cross(z), up, z) })
		end
	end
end

function Kit.light(part, color, range, strength)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, strength, false
	light.Parent = part
	return light
end

-- A headlight's light on the road ahead.
function Kit.beam(part)
	local light = Instance.new("SpotLight")
	light.Color, light.Brightness, light.Range, light.Angle = Color3.fromRGB(255, 240, 214), 3, 48, 62
	light.Face, light.Shadows = Enum.NormalId.Front, false
	light.Parent = part
	return light
end

-- Writing on a part. Text is 50 pixels to the stud.
function Kit.sign(part, face, text, color, size, font)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId[face]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.2
	local label = Instance.new("TextLabel")
	label.Size = roblox.UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text, label.TextColor3, label.TextSize = text, color, size
	label.FontFace = roblox.Font.fromEnum(font or Enum.Font.GothamBold)
	label.Parent = gui
	gui.Parent = part
	return gui
end

-- The same "random" numbers on every build.
function Kit.random(seed)
	local state = seed
	return function(low, high)
		state = (state * 16807) % 2147483647
		local share = state / 2147483647
		if not low then return share end
		return low + share * (high - low)
	end
end

return Kit
