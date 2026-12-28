--!strict
-- Draws playing cards out of plain shapes, on the screen or on a part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spades = require(ReplicatedStorage.Shared.Spades)
local Ui = require(script.Parent.Ui)

local Cards = {}

local BLACK, RED = Color3.fromRGB(26, 26, 34), Color3.fromRGB(206, 38, 48)

-- One suit mark, `size` pixels across, centred on x, y.
local function mark(parent: Instance, suit: number, x: number, y: number, size: number)
	local color = if suit == 2 or suit == 3 then RED else BLACK
	local function shape(cx: number, cy: number, w: number, h: number, round: boolean, turn: number?)
		local piece = Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x + cx * size, y + cy * size),
			Size = UDim2.fromOffset(w * size, h * size),
			Rotation = turn or 0,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = parent,
		})
		if round then
			Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = piece })
		end
	end
	if suit == 1 then -- clubs
		shape(0, -0.24, 0.46, 0.46, true)
		shape(-0.25, 0.1, 0.46, 0.46, true)
		shape(0.25, 0.1, 0.46, 0.46, true)
		shape(0, 0.02, 0.24, 0.3, false)
		shape(0, 0.32, 0.12, 0.36, false)
	elseif suit == 2 then -- diamonds
		shape(0, 0, 0.62, 0.62, false, 45)
	elseif suit == 3 then -- hearts
		shape(0, 0.02, 0.52, 0.52, false, 45)
		shape(-0.184, -0.164, 0.52, 0.52, true)
		shape(0.184, -0.164, 0.52, 0.52, true)
	else -- spades
		shape(0, -0.08, 0.52, 0.52, false, 45)
		shape(-0.184, 0.1, 0.52, 0.52, true)
		shape(0.184, 0.1, 0.52, 0.52, true)
		shape(0, 0.32, 0.12, 0.34, false)
	end
end

-- Fills `parent` with the face of a card. `unit` is the card's width in pixels.
function Cards.face(parent: Instance, card: number, unit: number)
	local suit = Spades.suit(card)
	local color = if suit == 2 or suit == 3 then RED else BLACK
	local function rank(x: number, y: number, turn: number)
		Ui.create("TextLabel", {
			Name = "Rank",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(unit * x, unit * y),
			Size = UDim2.fromOffset(unit * 0.5, unit * 0.36),
			Rotation = turn,
			Text = Spades.face(card),
			TextSize = unit * 0.38,
			TextColor3 = color,
			FontFace = Font.fromEnum(Enum.Font.GothamBold),
			Parent = parent,
		})
	end
	rank(0.27, 0.21, 0)
	mark(parent, suit, unit * 0.27, unit * 0.53, unit * 0.27)
	mark(parent, suit, unit * 0.63, unit * 0.95, unit * 0.54)
end
-- Turns a card to lie flat, face up, the right way round for whoever is behind it.
Cards.Flat = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, -1, 0))

-- A card in the world, standing up with its face forward. Blank if `card` is nil.
-- A `loose` one is bigger and lit from within, to be seen from far down the way.
function Cards.part(card: number?, parent: Instance, loose: boolean?): Part
	local scale = if loose then 1.28 else 1
	local part = Instance.new("Part")
	part.Name = "Card"
	part.Size = Vector3.new(0.86 * scale, 1.2 * scale, 0.03)
	part.Color = if card then Color3.fromRGB(250, 250, 246) else Color3.fromRGB(38, 60, 128)
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	if card then
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 100 / scale
		gui.LightInfluence = if loose then 0 else 0.3
		gui.MaxDistance = 130
		gui.Parent = part
		Cards.face(gui, card, 86)
	end
	-- The printed back: a white edge round a pattern of diamonds.
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100 / scale
	gui.LightInfluence = if loose then 0 else 0.3
	gui.MaxDistance = 130
	local function box(x: number, y: number, w: number, h: number, color: Color3, turn: number)
		Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Rotation = turn, BorderSizePixel = 0, BackgroundColor3 = color, Parent = gui })
	end
	local blue, pale = Color3.fromRGB(34, 54, 122), Color3.fromRGB(226, 230, 242)
	box(43, 60, 86, 120, Color3.fromRGB(250, 250, 246), 0)
	box(43, 60, 74, 108, blue, 0)
	box(43, 60, 66, 100, pale, 0)
	box(43, 60, 63, 97, blue, 0)
	for row = 0, 4 do
		for column = 0, 2 do
			box(43 + (column - 1) * 19, 60 + (row - 2) * 18, 10, 10, pale, 45)
		end
	end
	gui.Parent = part
	part.Parent = parent
	return part
end

return Cards
