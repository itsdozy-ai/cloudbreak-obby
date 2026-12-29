--!strict
-- Draws playing cards out of plain shapes, on the screen or on a part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spades = require(ReplicatedStorage.Shared.Spades)
local Ui = require(script.Parent.Ui)

local Cards = {}

local BLACK, RED = Color3.fromRGB(26, 26, 34), Color3.fromRGB(196, 30, 42)
local PAPER, INK, PALE = Color3.fromRGB(246, 245, 238), Color3.fromRGB(150, 26, 36), Color3.fromRGB(240, 226, 218)
local UNIT = 120 -- pixels across a card in the world

-- One suit mark, `size` pixels across, centred on x, y.
local function mark(parent: Instance, suit: number, x: number, y: number, size: number, over: boolean?)
	local color = if suit == 2 or suit == 3 then RED else BLACK
	local way = if over then -1 else 1
	local function shape(cx: number, cy: number, w: number, h: number, round: boolean, turn: number?)
		local piece = Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x + cx * size, y + cy * size * way),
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

-- Where the marks go on the number cards, as shares of the way across and down.
local L, C, R = 0.31, 0.5, 0.69
local T, B = 0.2, 0.8
local ROWS = {
	[2] = { { C, T }, { C, B } },
	[3] = { { C, T }, { C, 0.5 }, { C, B } },
	[4] = { { L, T }, { R, T }, { L, B }, { R, B } },
	[5] = { { L, T }, { R, T }, { C, 0.5 }, { L, B }, { R, B } },
	[6] = { { L, T }, { R, T }, { L, 0.5 }, { R, 0.5 }, { L, B }, { R, B } },
	[7] = { { L, T }, { R, T }, { C, 0.35 }, { L, 0.5 }, { R, 0.5 }, { L, B }, { R, B } },
	[8] = { { L, T }, { R, T }, { C, 0.35 }, { L, 0.5 }, { R, 0.5 }, { C, 0.65 }, { L, B }, { R, B } },
	[9] = { { L, T }, { R, T }, { L, 0.4 }, { R, 0.4 }, { C, 0.5 }, { L, 0.6 }, { R, 0.6 }, { L, B }, { R, B } },
	[10] = { { L, T }, { R, T }, { C, 0.3 }, { L, 0.4 }, { R, 0.4 }, { L, 0.6 }, { R, 0.6 }, { C, 0.7 }, { L, B }, { R, B } },
} :: { [number]: { { number } } }

local GOLD, RUST, NAVY = Color3.fromRGB(226, 172, 52), Color3.fromRGB(190, 40, 44), Color3.fromRGB(38, 52, 110)
local SKIN, HAIR, LINE = Color3.fromRGB(150, 98, 68), Color3.fromRGB(38, 26, 22), Color3.fromRGB(30, 30, 38)

-- A jack, queen or king: half a figure, and the same again upside down.
local function court(parent: Instance, card: number, unit: number, tall: number)
	local rank = Spades.rank(card)
	local red = Spades.suit(card) == 2 or Spades.suit(card) == 3
	local robe, trim = if red then RUST else NAVY, if red then NAVY else RUST
	Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(unit * 0.5, tall * 0.5), Size = UDim2.fromOffset(unit * 0.6, tall * 0.76), BackgroundColor3 = Color3.fromRGB(252, 246, 226), BorderSizePixel = 0, Parent = parent }, {
		Ui.create("UIStroke", { Color = NAVY, Thickness = math.max(1, unit * 0.012) }),
	})
	for half = 0, 1 do
		-- x and y are shares of the card's width from its middle; y goes up.
		local function shape(x: number, y: number, w: number, h: number, color: Color3, turn: number?, round: boolean?)
			local way = if half == 0 then 1 else -1
			local piece = Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(unit * (0.5 + x * way), tall * 0.5 - unit * y * way), Size = UDim2.fromOffset(unit * w, unit * h), Rotation = (turn or 0) + half * 180, BackgroundColor3 = color, BorderSizePixel = 0, Parent = parent })
			if round then
				Ui.create("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = piece })
			end
		end
		shape(0, 0.09, 0.54, 0.18, robe)
		shape(-0.13, 0.1, 0.05, 0.2, GOLD, 24)
		shape(0.13, 0.1, 0.05, 0.2, GOLD, -24)
		shape(0, 0.08, 0.13, 0.16, trim)
		for i = 0, 1 do
			shape(0, 0.045 + i * 0.07, 0.04, 0.04, GOLD, 45)
		end
		shape(0, 0.27, 0.23, if rank == 12 then 0.24 else 0.2, HAIR, 0, true)
		shape(0, 0.19, 0.08, 0.06, SKIN)
		shape(0, 0.27, 0.15, 0.17, SKIN, 0, true)
		for _, side in { -1, 1 } do
			shape(side * 0.034, 0.285, 0.02, 0.014, LINE, 0, true)
		end
		shape(0, 0.225, 0.04, 0.012, RUST, 0, true)
		if rank == 13 then
			shape(0, 0.2, 0.13, 0.07, HAIR, 0, true) -- a beard
			shape(0, 0.228, 0.04, 0.012, RUST, 0, true)
		end
		if rank == 11 then -- a flat cap with a feather
			shape(0, 0.36, 0.22, 0.06, robe, 0, true)
			shape(0.1, 0.4, 0.02, 0.12, GOLD, 30, true)
		else -- a crown
			shape(0, 0.362, 0.2, 0.045, GOLD)
			for i = -1, 1 do
				shape(i * 0.075, 0.395, 0.052, 0.052, GOLD, 45)
				shape(i * 0.075, 0.425, 0.026, 0.026, if rank == 12 then trim else robe, 0, true)
			end
		end
	end
	Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(unit * 0.5, tall * 0.5), Size = UDim2.fromOffset(unit * 0.6, math.max(1, unit * 0.014)), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = parent })
end

Cards.Tall = 1.4 -- a card is this many times as tall as it is wide

-- Fills `parent` with the face of a card. `unit` is the card's width in pixels.
function Cards.face(parent: Instance, card: number, unit: number)
	local suit, rank = Spades.suit(card), Spades.rank(card)
	local color = if suit == 2 or suit == 3 then RED else BLACK
	local tall = unit * Cards.Tall
	for half = 0, 1 do
		local function corner(x: number, y: number): (number, number)
			return if half == 0 then unit * x else unit * (1 - x), if half == 0 then unit * y else tall - unit * y
		end
		local x, y = corner(0.125, 0.145)
		Ui.create("TextLabel", {
			Name = "Rank",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(unit * 0.4, unit * 0.24),
			Rotation = half * 180,
			Text = Spades.face(card),
			TextSize = unit * (if rank == 10 then 0.2 else 0.235),
			TextColor3 = color,
			FontFace = Font.fromEnum(Enum.Font.Merriweather, Enum.FontWeight.Bold),
			Parent = parent,
		})
		x, y = corner(0.125, 0.33)
		mark(parent, suit, x, y, unit * 0.13, half == 1)
	end
	if rank > 10 and rank < 14 then
		court(parent, card, unit, tall)
	elseif rank == 14 then
		mark(parent, suit, unit * 0.5, tall * 0.5, unit * (if suit == 4 then 0.62 else 0.34))
	else
		for _, at in ROWS[rank] do
			mark(parent, suit, unit * at[1], tall * at[2], unit * 0.2, at[2] > 0.5)
		end
	end
end

-- Turns a card to lie flat, face up, the right way round for whoever is behind it.
Cards.Flat = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, -1, 0))

-- One side of a card in the world, with rounded corners.
local function sheet(part: BasePart, side: Enum.NormalId, wide: number, glow: boolean?): Frame
	local gui = Ui.create("SurfaceGui", { Face = side, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = UNIT / wide, LightInfluence = if glow then 0.15 else 0.8, MaxDistance = 130, Parent = part })
	return Ui.create("Frame", { Name = "Sheet", Size = UDim2.fromOffset(UNIT, UNIT * Cards.Tall), BackgroundColor3 = PAPER, BorderSizePixel = 0, Parent = gui }, { Ui.corner(UNIT * 0.06) })
end

-- The printed back: a white edge, a double line, and a lattice of diamonds.
local function back(on: Frame)
	local tall = UNIT * Cards.Tall
	local function box(x: number, y: number, w: number, h: number, color: Color3, turn: number, round: number?)
		local piece = Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Rotation = turn, BorderSizePixel = 0, BackgroundColor3 = color, Parent = on })
		if round then
			Ui.create("UICorner", { CornerRadius = UDim.new(0, round), Parent = piece })
		end
	end
	local x, y = UNIT / 2, tall / 2
	box(x, y, UNIT * 0.88, tall - UNIT * 0.12, INK, 0, 4)
	box(x, y, UNIT * 0.8, tall - UNIT * 0.2, PALE, 0, 3)
	box(x, y, UNIT * 0.775, tall - UNIT * 0.225, INK, 0, 3)
	for row = 0, 6 do
		for column = 0, (if row % 2 == 0 then 3 else 2) do
			box(x + (column - (if row % 2 == 0 then 1.5 else 1)) * UNIT * 0.19, y + (row - 3) * UNIT * 0.165, UNIT * 0.075, UNIT * 0.075, PALE, 45)
		end
	end
	box(x, y, UNIT * 0.26, UNIT * 0.26, PALE, 0, UNIT)
	box(x, y, UNIT * 0.22, UNIT * 0.22, INK, 0, UNIT)
	box(x, y, UNIT * 0.1, UNIT * 0.1, PALE, 45)
end

-- A card in the world, standing up with its face forward, `wide` studs across. Only
-- its back is drawn if `card` is nil. `glow` keeps it bright in the dark.
function Cards.part(card: number?, parent: Instance, wide: number, glow: boolean?): Part
	local part = Instance.new("Part")
	part.Name = "Card"
	part.Size = Vector3.new(wide, wide * Cards.Tall, 0.01)
	part.Transparency = 1 -- only the two printed sides show, so the corners are round
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	if card then
		Cards.face(sheet(part, Enum.NormalId.Front, wide, glow), card, UNIT)
	else
		sheet(part, Enum.NormalId.Front, wide, glow)
	end
	back(sheet(part, Enum.NormalId.Back, wide, glow))
	part.Parent = parent
	return part
end

return Cards
