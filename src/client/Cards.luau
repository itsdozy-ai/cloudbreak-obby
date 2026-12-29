--!strict
-- Draws playing cards out of plain shapes, on the screen or on a part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spades = require(ReplicatedStorage.Shared.Spades)
local Ui = require(script.Parent.Ui)

local Cards = {}

local BLACK, RED = Color3.fromRGB(26, 26, 34), Color3.fromRGB(196, 30, 42)
local PAPER, INK, PALE = Color3.fromRGB(214, 210, 197), Color3.fromRGB(128, 24, 32), Color3.fromRGB(206, 194, 184)
local UNIT = 120 -- pixels across a card in the world
Cards.Paper = PAPER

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
	Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(unit * 0.5, tall * 0.5), Size = UDim2.fromOffset(unit * 0.6, tall * 0.76), BackgroundColor3 = Color3.fromRGB(222, 212, 184), BorderSizePixel = 0, Parent = parent }, {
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
	local gui = Ui.create("SurfaceGui", { Face = side, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = UNIT / wide, LightInfluence = if glow then 0.7 else 1, MaxDistance = 130, Parent = part })
	return Ui.create("Frame", { Name = "Sheet", Size = UDim2.fromOffset(UNIT, UNIT * Cards.Tall), BackgroundColor3 = PAPER, BorderSizePixel = 0, Parent = gui }, { Ui.corner(UNIT * 0.06) })
end

type Pen = (x: number, y: number, w: number, h: number, color: Color3, turn: number?, round: number?) -> any
local function pen(on: Instance): Pen
	return function(x, y, w, h, color, turn, round)
		local piece = Ui.create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Rotation = turn or 0, BorderSizePixel = 0, BackgroundColor3 = color, Parent = on })
		if round then
			Ui.create("UICorner", { CornerRadius = UDim.new(0, round), Parent = piece })
		end
		return piece
	end
end

local rgb = Color3.fromRGB
-- The decks that got mixed together: the color of the ink, the paper it is printed
-- on, and what the pattern is.
local BACKS = {
	{ ink = INK, pale = PALE, kind = "Lattice" },
	{ ink = rgb(28, 58, 116), pale = rgb(190, 202, 214), kind = "Waves" },
	{ ink = rgb(26, 84, 62), pale = rgb(196, 206, 184), kind = "Leaves" },
	{ ink = rgb(28, 26, 32), pale = rgb(190, 156, 84), kind = "Rays" },
	{ ink = rgb(94, 44, 104), pale = rgb(206, 190, 210), kind = "Checks" },
	{ ink = rgb(150, 76, 26), pale = rgb(218, 198, 168), kind = "Rings" },
}

-- The printed back: a white edge, a double line, and one of the patterns.
local function back(on: Frame, style: number?)
	local look = BACKS[((style or 1) - 1) % #BACKS + 1]
	local ink, pale = look.ink, look.pale
	local tall = UNIT * Cards.Tall
	local box = pen(on)
	local x, y = UNIT / 2, tall / 2
	box(x, y, UNIT * 0.88, tall - UNIT * 0.12, ink, 0, 4)
	box(x, y, UNIT * 0.8, tall - UNIT * 0.2, pale, 0, 3)
	box(x, y, UNIT * 0.775, tall - UNIT * 0.225, ink, 0, 3)
	if look.kind == "Lattice" then
		for row = 0, 6 do
			for column = 0, (if row % 2 == 0 then 3 else 2) do
				box(x + (column - (if row % 2 == 0 then 1.5 else 1)) * UNIT * 0.19, y + (row - 3) * UNIT * 0.165, UNIT * 0.075, UNIT * 0.075, pale, 45)
			end
		end
	elseif look.kind == "Waves" then
		for row = 0, 5 do
			for column = 0, 3 do
				local at = x + (column - 1.5) * UNIT * 0.185
				local down = y + (row - 2.5) * UNIT * 0.19
				box(at, down, UNIT * 0.16, UNIT * 0.16, pale, 0, UNIT)
				box(at, down + UNIT * 0.03, UNIT * 0.14, UNIT * 0.14, ink, 0, UNIT)
				box(at, down + UNIT * 0.05, UNIT * 0.05, UNIT * 0.05, pale, 0, UNIT)
			end
		end
	elseif look.kind == "Leaves" then
		for row = 0, 5 do
			for column = 0, 2 do
				local at = x + (column - 1) * UNIT * 0.25
				local down = y + (row - 2.5) * UNIT * 0.19
				for _, turn in { -38, 38 } do
					box(at + math.sign(turn) * UNIT * 0.045, down, UNIT * 0.05, UNIT * 0.15, pale, turn, UNIT)
				end
				box(at, down + UNIT * 0.05, UNIT * 0.014, UNIT * 0.12, pale)
			end
		end
	elseif look.kind == "Rays" then
		for i = 0, 11 do
			box(x, y, UNIT * 0.012, UNIT * 0.72, pale, i * 15)
		end
		box(x, y, UNIT * 0.46, UNIT * 0.46, ink, 0, UNIT)
	elseif look.kind == "Checks" then
		for row = 0, 8 do
			for column = 0, 5 do
				if (row + column) % 2 == 0 then
					box(x + (column - 2.5) * UNIT * 0.118, y + (row - 4) * UNIT * 0.118, UNIT * 0.1, UNIT * 0.1, pale, 0, 2)
				end
			end
		end
	else
		for i, size in { 0.7, 0.58, 0.46 } do
			box(x, y, UNIT * size, UNIT * (size + 0.3), if i % 2 == 1 then pale else ink, 0, UNIT * 0.2)
		end
		box(x, y, UNIT * 0.4, UNIT * 0.7, ink, 0, UNIT * 0.16)
	end
	-- A small badge in the middle, the same on all of them.
	box(x, y, UNIT * 0.28, UNIT * 0.28, pale, 0, UNIT)
	box(x, y, UNIT * 0.24, UNIT * 0.24, ink, 0, UNIT)
	mark(on, 4, x, y, UNIT * 0.15)
end

-- A goose, `size` pixels tall or so, in the middle of a card `unit` pixels wide.
function Cards.goose(on: Instance, size: number, unit: number)
	local box = pen(on)
	local x, y = unit / 2, unit * Cards.Tall / 2
	local function shape(px: number, py: number, w: number, h: number, color: Color3, turn: number?, round: number?)
		box(x + px * size, y + py * size, w * size, h * size, color, turn, if round then round * size else nil)
	end
	local dark, white, legs = rgb(30, 30, 34), rgb(224, 222, 214), rgb(34, 32, 32)
	for _, leg in { -0.01, 0.1 } do
		shape(leg, 0.38, 0.022, 0.12, legs)
		shape(leg - 0.02, 0.44, 0.08, 0.022, legs)
	end
	shape(0.23, 0.13, 0.12, 0.09, white, -28, 0.03)
	shape(0.05, 0.2, 0.4, 0.27, rgb(124, 102, 84), -6, 0.13)
	shape(0.12, 0.18, 0.26, 0.14, rgb(96, 78, 64), -10, 0.07)
	shape(-0.12, -0.05, 0.09, 0.42, dark, 7, 0.045)
	shape(-0.16, -0.27, 0.18, 0.13, dark, -8, 0.065)
	shape(-0.125, -0.24, 0.09, 0.07, white, 20, 0.03)
	shape(-0.28, -0.255, 0.1, 0.045, rgb(20, 20, 22), -4, 0.02)
	shape(-0.18, -0.295, 0.022, 0.022, white, 0, 1)
	shape(-0.185, -0.325, 0.06, 0.014, white, 24) -- and not happy about it
end

-- The special ones: the joker, a gold ace and the goose.
local function special(on: Frame, kind: string, unit: number)
	local tall = unit * Cards.Tall
	local box = pen(on)
	local x, y = unit / 2, tall / 2
	local function corners(text: string, color: Color3)
		for half = 0, 1 do
			Ui.create("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(if half == 0 then unit * 0.12 else unit * 0.88, if half == 0 then tall * 0.27 else tall * 0.73), Size = UDim2.fromOffset(unit * 0.8, unit * 0.16), Rotation = if half == 0 then 90 else -90, Text = text, TextSize = unit * 0.13, TextColor3 = color, FontFace = Font.fromEnum(Enum.Font.Merriweather, Enum.FontWeight.Bold), Parent = on })
		end
	end
	if kind == "Joker" then
		corners("JOKER", rgb(110, 34, 110))
		-- A fool's hat with three bells, over a gold star and a pair of crossed cards.
		for _, side in { -1, 1 } do
			box(x + side * unit * 0.13, y + unit * 0.25, unit * 0.3, unit * 0.42, rgb(60, 48, 66), side * 16, unit * 0.03)
			box(x + side * unit * 0.13, y + unit * 0.25, unit * 0.27, unit * 0.39, rgb(226, 220, 204), side * 16, unit * 0.025)
			mark(on, if side < 0 then 4 else 3, x + side * unit * 0.16, y + unit * 0.32, unit * 0.13)
		end
		for i = 0, 3 do
			box(x, y + unit * 0.12, unit * 0.21, unit * 0.21, if i < 2 then rgb(150, 106, 30) else rgb(222, 176, 66), i * 45, unit * 0.02)
		end
		box(x, y + unit * 0.12, unit * 0.1, unit * 0.1, rgb(150, 106, 30), 0, unit)
		for i, horn in { { -0.2, -0.2, -52, rgb(110, 34, 110) }, { 0.2, -0.2, 52, rgb(26, 96, 84) }, { 0, -0.27, 0, rgb(180, 40, 44) } } do
			box(x + horn[1] * unit, y + horn[2] * unit, unit * 0.18, unit * 0.36, horn[4], horn[3], unit * 0.09)
			for k = -1, 1 do -- diamonds down each point
				local along = math.rad(horn[3])
				box(x + (horn[1] + math.sin(along) * k * 0.09) * unit, y + (horn[2] - math.cos(along) * k * 0.09) * unit, unit * 0.035, unit * 0.035, rgb(222, 176, 66), 45 + horn[3])
			end
			local bell = ({ { -0.35, -0.08 }, { 0.35, -0.08 }, { 0, -0.47 } })[i]
			box(x + bell[1] * unit, y + bell[2] * unit, unit * 0.1, unit * 0.1, rgb(206, 162, 56), 0, unit)
			box(x + bell[1] * unit, y + (bell[2] + 0.02) * unit, unit * 0.055, unit * 0.013, rgb(70, 48, 20))
			box(x + (bell[1] - 0.015) * unit, y + (bell[2] - 0.02) * unit, unit * 0.022, unit * 0.022, rgb(246, 226, 160), 0, unit)
		end
		box(x, y - unit * 0.045, unit * 0.46, unit * 0.09, rgb(206, 162, 56), 0, unit * 0.03)
		for i = -2, 2 do
			box(x + i * unit * 0.085, y - unit * 0.045, unit * 0.035, unit * 0.035, if i % 2 == 0 then rgb(180, 40, 44) else rgb(26, 96, 84), 45)
		end
	elseif kind == "Gold" then
		-- Gold leaf, with a spade cut out of it.
		on.BackgroundColor3 = rgb(178, 132, 46)
		Ui.create("UIGradient", { Rotation = 62, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(168, 118, 48)), ColorSequenceKeypoint.new(0.35, rgb(255, 240, 190)), ColorSequenceKeypoint.new(0.6, rgb(190, 140, 64)), ColorSequenceKeypoint.new(1, rgb(240, 208, 130)) }), Parent = on })
		box(x, y, unit * 0.86, tall - unit * 0.14, rgb(48, 34, 14), 0, unit * 0.05)
		box(x, y, unit * 0.82, tall - unit * 0.18, rgb(190, 146, 58), 0, unit * 0.04)
		for i = 0, 11 do
			box(x, y, unit * 0.014, unit * 0.86, rgb(160, 116, 40), i * 15)
		end
		box(x, y, unit * 0.62, unit * 0.62, rgb(48, 34, 14), 0, unit)
		box(x, y, unit * 0.58, unit * 0.58, rgb(206, 164, 74), 0, unit)
		mark(on, 4, x, y, unit * 0.4)
		for half = 0, 1 do
			Ui.create("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(if half == 0 then unit * 0.18 else unit * 0.82, if half == 0 then unit * 0.2 else tall - unit * 0.2), Size = UDim2.fromOffset(unit * 0.3, unit * 0.3), Rotation = half * 180, Text = "A", TextSize = unit * 0.24, TextColor3 = rgb(40, 28, 12), FontFace = Font.fromEnum(Enum.Font.Merriweather, Enum.FontWeight.Bold), Parent = on })
		end
	else -- the goose, looking pleased with itself
		corners("GOOSE", rgb(74, 58, 44))
		box(x, y, unit * 0.62, tall * 0.74, rgb(112, 146, 150), 0, unit * 0.05)
		box(x, y + tall * 0.24, unit * 0.62, tall * 0.26, rgb(76, 104, 62), 0, unit * 0.05)
		for i = 0, 5 do
			box(x + (i - 2.5) * unit * 0.1, y + tall * 0.115, unit * 0.02, unit * 0.09, rgb(76, 104, 62), (i % 3 - 1) * 14)
		end
		Cards.goose(on, unit, unit)
	end
end
Cards.special = special

-- A card in the world, standing up with its face forward, `wide` studs across. Only
-- its back is drawn if `card` is nil. `glow` keeps it readable in the dark.
function Cards.part(card: number?, parent: Instance, wide: number, glow: boolean?, kind: string?, style: number?): Part
	local part = Instance.new("Part")
	part.Name = "Card"
	part.Size = Vector3.new(wide, wide * Cards.Tall, 0.01)
	part.Transparency = 1 -- only the two printed sides show, so the corners are round
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	local front = sheet(part, Enum.NormalId.Front, wide, glow)
	if kind then
		special(front, kind, UNIT)
	elseif card then
		Cards.face(front, card, UNIT)
	end
	back(sheet(part, Enum.NormalId.Back, wide, glow), style)
	part.Parent = parent
	return part
end

-- One to grab on the run. They come from all sorts of decks. The special ones are a
-- little bigger, with a soft light of their own.
function Cards.loose(card: number, parent: Instance, kind: string?, style: number): Part
	local part = Cards.part(card, parent, if kind then 0.95 else 0.7, true, kind, style)
	if kind then
		local glow = Instance.new("PointLight")
		glow.Color = if kind == "Joker" then rgb(196, 110, 220) elseif kind == "Gold" then rgb(255, 206, 110) else rgb(150, 200, 210)
		glow.Range, glow.Brightness, glow.Shadows = 9, 1.1, false
		glow.Parent = part
	end
	return part
end

return Cards
