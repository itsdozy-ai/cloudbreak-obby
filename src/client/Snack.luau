--!strict
-- The bag of sesame crisps that goes round the table: a made-up brand with a goose
-- on it, and the crisps people take out of it and eat.

local Cards = require(script.Parent.Cards)
local Feedback = require(script.Parent.Feedback)
local Ui = require(script.Parent.Ui)

local Snack = {}

local rgb = Color3.fromRGB
local RED, GOLD, FOIL = rgb(150, 34, 32), rgb(196, 156, 74), rgb(176, 172, 164)
local WIDE, TALL, DEEP = 0.94, 1.3, 0.36

local function piece(size: Vector3, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = "Snack"
	part.Size, part.Color, part.Material = size, color, material
	if shape then
		part.Shape = shape
	end
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	return part
end

-- Puts a bag in somebody's right hand. Returns its parts.
function Snack.bag(figure: any): { BasePart }
	local parts: { BasePart } = {}
	local hand = CFrame.new((figure.pivot.HandR :: Vector3) + Vector3.new(0, -0.66, -0.1)) * CFrame.Angles(math.rad(-78), 0, 0)
	local function add(part: Part, at: CFrame)
		part.Parent = figure.model
		figure:add(part, "ForeR", hand * at)
		table.insert(parts, part)
		return part
	end
	-- Puffed up in the middle, flat and crimped at the ends.
	add(piece(Vector3.new(WIDE - 0.08, TALL * 0.8, DEEP), RED, Enum.Material.SmoothPlastic), CFrame.new())
	add(piece(Vector3.new(WIDE, TALL * 0.62, DEEP * 0.7), RED, Enum.Material.SmoothPlastic), CFrame.new())
	for _, side in { -1, 1 } do
		add(piece(Vector3.new(TALL * 0.7, DEEP * 0.9, DEEP * 0.9), RED, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder), CFrame.new(side * (WIDE / 2 - 0.09), 0, 0) * CFrame.Angles(0, 0, math.pi / 2))
		add(piece(Vector3.new(WIDE - 0.02, 0.09, 0.03), GOLD, Enum.Material.Foil), CFrame.new(0, side * TALL * 0.45, 0))
		for i = -4, 4 do
			add(piece(Vector3.new(0.02, 0.09, 0.045), FOIL, Enum.Material.Foil), CFrame.new(i * 0.1, side * TALL * 0.45, 0))
		end
	end
	-- What is printed on it, front and back.
	local print_ = piece(Vector3.new(WIDE - 0.09, TALL * 0.78, DEEP + 0.02), RED, Enum.Material.SmoothPlastic)
	print_.Transparency = 1
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Ui.create("SurfaceGui", { Face = side, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 190, LightInfluence = 1, Parent = print_ })
		local w, h = (WIDE - 0.09) * 190, TALL * 0.78 * 190
		local sun = Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2, h * 0.54), Size = UDim2.fromOffset(w * 0.86, w * 0.86), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = gui }, { Ui.corner(w) })
		local art = Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w * 0.52, w * 0.52 * Cards.Tall), BackgroundTransparency = 1, Parent = sun })
		Cards.goose(art, w * 0.72, w * 0.52)
		for _, line in { { "ANGRY GOOSE", 0.09, 21, rgb(236, 214, 150) }, { "SESAME CRISPS", 0.9, 16, rgb(232, 226, 210) }, { "芝麻脆", 0.8, 17, rgb(236, 214, 150) } } do
			Ui.create("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, line[2]), Size = UDim2.fromScale(1, 0.14), Text = line[1], TextSize = line[3], TextColor3 = line[4], FontFace = Ui.Loud, Parent = gui }, {
				Ui.create("UIStroke", { Color = rgb(70, 14, 14), Thickness = 1.5 }),
			})
		end
	end
	add(print_, CFrame.new())
	return parts
end

-- One person takes a crisp out of the bag at `from` and eats it.
function Snack.take(figure: any, from: Vector3)
	local began = os.clock()
	local crisp: BasePart? = nil
	while figure.model.Parent do
		local t = os.clock() - began
		if t < 0.5 then
			figure.reaching = from + Vector3.new(0, 0.35, 0)
			figure.reachShare = t / 0.5
		elseif t < 1.25 then
			if not crisp then
				local made = piece(Vector3.new(0.035, 0.26, 0.26), rgb(196, 146, 82), Enum.Material.Sand, Enum.PartType.Cylinder)
				made.Parent = figure.model
				figure:add(made, "ForeR", CFrame.new((figure.pivot.HandR :: Vector3) + Vector3.new(0, -0.42, -0.1)))
				crisp = made
				Feedback.play("Crinkle")
			end
			-- Up to the mouth.
			local mouth = (figure.headAt :: Vector3) + figure.at.LookVector * 0.62 - Vector3.new(0, 0.32, 0)
			local share = math.clamp((t - 0.5) / 0.5, 0, 1)
			figure.reaching = (from + Vector3.new(0, 0.35, 0)):Lerp(mouth, share * share * (3 - 2 * share))
			figure.reachShare = 1
		elseif t < 1.7 then
			if crisp then
				figure:remove(crisp)
				crisp:Destroy()
				crisp = nil
				Feedback.play("Crunch")
			end
			figure.reachShare = 1 - (t - 1.25) / 0.45
		else
			break
		end
		task.wait()
	end
	if crisp then
		figure:remove(crisp)
		crisp:Destroy()
	end
	figure.reaching = nil
end

-- Puts everything away again.
function Snack.done(figure: any, parts: { BasePart }, others: { any })
	for _, part in parts do
		figure:remove(part)
		part:Destroy()
	end
	figure.reaching = nil
	for _, other in others do
		other.reaching = nil
	end
end

return Snack
