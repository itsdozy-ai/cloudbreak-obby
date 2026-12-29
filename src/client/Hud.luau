--!strict
-- Everything drawn on screen during play: captions, the current objective, the
-- mission messages, the chase meter and the hints for each control.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Spades = require(ReplicatedStorage.Shared.Spades)
local Cards = require(script.Parent.Cards)
local Faces = require(script.Parent.Faces)
local Ui = require(script.Parent.Ui)

local Hud = {}

local root: Frame
local caption: any, captionFace: any, captionName: any, captionText: any
local objective: any, objectiveText: any
local toast: any
local big: any, bigText: any, smallText: any, bigBar: any
local meter: any, meterFill: any, meterMe: any, meterCops: any, cards: any
local meterGoal: any
local hint: any, hintText: any
local prompt: any, promptText: any
local fade: any
local grabbed: any, grabbedText: any
local skip: any
local skipped: (() -> ())? = nil
local grabbedUntil = 0
local flashes: { any } = {}
local captionUntil, toastUntil, hintUntil, promptUntil = 0, 0, 0, 0
local flashing = 0

local function tween(object: any, seconds: number, goal: { [string]: any })
	TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Quad), goal):Play()
end

local function outline(thickness: number): any
	return Ui.create("UIStroke", { Color = Color3.fromRGB(10, 12, 22), Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

function Hud.start(playerGui: Instance)
	-- Behind everything: fades, and the red and blue at the edges.
	local back = Ui.create("ScreenGui", { Name = "Edges", DisplayOrder = 1, ResetOnSpawn = false, IgnoreGuiInset = true, Parent = playerGui })
	for i, color in { Color3.fromRGB(255, 40, 60), Color3.fromRGB(50, 100, 255) } do
		flashes[i] = Ui.create("Frame", {
			Name = if i == 1 then "Red" else "Blue",
			AnchorPoint = Vector2.new(i - 1, 0),
			Position = UDim2.fromScale(i - 1, 0),
			Size = UDim2.fromScale(0.3, 1),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Visible = false,
			Parent = back,
		}, { Ui.create("UIGradient", { Transparency = if i == 1 then NumberSequence.new(0.35, 1) else NumberSequence.new(1, 0.35) }) })
	end
	local front = Ui.create("ScreenGui", { Name = "Fade", DisplayOrder = 40, ResetOnSpawn = false, IgnoreGuiInset = true, Parent = playerGui })
	fade = Ui.create("Frame", { Name = "Fade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, BackgroundTransparency = 1, Parent = front })

	root = Ui.layer("Hud", 5, playerGui)
	caption = Ui.create("Frame", {
		Name = "Caption",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.fromOffset(820, 128),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.12,
		Visible = false,
		Parent = root,
	}, { Ui.corner(9) })
	captionFace = Ui.create("Frame", { Name = "Face", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(104, 104), BackgroundTransparency = 1, Parent = caption })
	captionName = Ui.text({ Name = "Who", Position = UDim2.fromOffset(134, 12), Size = UDim2.new(1, -154, 0, 34), TextSize = 28, FontFace = Ui.Heading, TextXAlignment = Enum.TextXAlignment.Left, Parent = caption })
	captionText = Ui.text({ Name = "Words", Position = UDim2.fromOffset(134, 46), Size = UDim2.new(1, -154, 0, 72), TextSize = 29, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = caption })

	objective = Ui.create("Frame", { Name = "Objective", Position = UDim2.fromOffset(8, 64), Size = UDim2.fromOffset(470, 58), BackgroundColor3 = Ui.Ink, BackgroundTransparency = 0.2, Visible = false, Parent = root }, {
		Ui.corner(6),
		Ui.create("Frame", { Name = "Mark", Position = UDim2.fromOffset(16, 21), Size = UDim2.fromOffset(16, 16), Rotation = 45, BackgroundColor3 = Ui.Gold, BorderSizePixel = 0 }),
	})
	objectiveText = Ui.text({ Name = "What", Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -60, 1, 0), TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left, Parent = objective })
	toast = Ui.text({ Name = "Song", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(420, 30), TextSize = 21, TextColor3 = Ui.Muted, TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 1, Parent = root })

	-- MISSION SUCCESSFUL and the like: slanted letters over a dark band.
	big = Ui.create("Frame", { Name = "Big", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.new(1.4, 0, 0, 230), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, Parent = root }, {
		Ui.create("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	bigBar = Ui.create("Frame", { Name = "Bar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 148), Size = UDim2.fromOffset(620, 6), BackgroundColor3 = Ui.Gold, BorderSizePixel = 0, Parent = big })
	bigText = Ui.text({ Name = "Mission", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 24), Size = UDim2.new(1, 0, 0, 120), TextSize = 118, FontFace = Ui.Loud, Parent = big })
	outline(5).Parent = bigText
	smallText = Ui.text({ Name = "Detail", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 166), Size = UDim2.new(1, 0, 0, 44), TextSize = 34, Parent = big })

	meter = Ui.create("Frame", { Name = "Meter", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(640, 22), BackgroundColor3 = Ui.Ink, BackgroundTransparency = 0.15, Visible = false, Parent = root }, { Ui.corner(4) })
	meterFill = Ui.create("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.Gold, Parent = meter }, { Ui.corner(4) })
	local function marker(name: string, text: string, color: Color3): any
		return Ui.text({ Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, 0, 1, 4), Size = UDim2.fromOffset(110, 26), Text = text, TextSize = 22, TextColor3 = color, Parent = meter }, nil)
	end
	meterMe = marker("Me", "You", Ui.Gold)
	meterCops = marker("Cops", "Cops", Color3.fromRGB(130, 170, 255))
	meterCops.AnchorPoint = Vector2.new(0.5, 1) -- above the bar, clear of your own marker
	meterGoal = marker("Goal", "The ride", Config.Others.Driver.Color)
	meterGoal.Position = UDim2.new(1, 0, 1, 4)
	cards = Ui.text({ Name = "Cards", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 64, 0.5, 0), Size = UDim2.fromOffset(220, 34), TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left, Parent = meter })

	-- The card you just picked up, for a moment, top right.
	grabbed = Ui.create("Frame", { Name = "Grabbed", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 34), Size = UDim2.fromOffset(74, 74 * Cards.Tall), BackgroundTransparency = 1, Visible = false, Parent = root })
	grabbedText = Ui.text({ Name = "Which", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 1, 6), Size = UDim2.fromOffset(240, 28), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, Parent = grabbed })
	outline(2).Parent = grabbedText

	skip = Ui.create("TextButton", { Name = "Skip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Ui.Ink, BackgroundTransparency = 0.35, Text = "Skip", TextSize = 23, TextColor3 = Ui.Pale, FontFace = Ui.Body, Selectable = false, Visible = false, Parent = root }, { Ui.corner(6) })
	skip.Activated:Connect(function()
		if skipped then
			skipped()
		end
	end)

	hint = Ui.create("Frame", { Name = "Hint", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(560, 92), BackgroundColor3 = Ui.Gold, Visible = false, Parent = root }, { Ui.corner(8) })
	hintText = Ui.text({ Name = "Do", Size = UDim2.fromScale(1, 1), TextSize = 52, TextColor3 = Ui.Ink, FontFace = Ui.Loud, Parent = hint })
	prompt = Ui.create("Frame", { Name = "Prompt", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -166), Size = UDim2.fromOffset(900, 46), BackgroundTransparency = 1, Visible = false, Parent = root })
	promptText = Ui.text({ Name = "Keys", Size = UDim2.fromScale(1, 1), TextSize = 27, Parent = prompt })
	outline(3).Parent = promptText
	return root
end

function Hud.say(who: string, line: string, color: Color3, seconds: number)
	caption.Visible = true
	captionName.Text = who
	captionName.TextColor3 = color
	captionText.Text = line
	captionUntil = os.clock() + seconds + 0.25
	Faces.show(who, seconds, captionFace)
end

function Hud.hush()
	captionUntil = 0
end

-- Moves captions out of the way of a hand of cards.
function Hud.lift(up: boolean)
	caption.Position = if up then UDim2.fromOffset(418, 136) else UDim2.new(0.5, 0, 1, -26)
end

function Hud.objective(text: string?)
	objective.Visible = text ~= nil
	objectiveText.Text = text or ""
end

function Hud.song(text: string)
	toast.Text = text
	toastUntil = os.clock() + 5
	tween(toast, 0.4, { TextTransparency = 0.15 })
end

-- A button for leaving a scene early: B on a controller, X on a keyboard, or a tap.
function Hud.skip(done: (() -> ())?)
	skipped = done
	skip.Visible = done ~= nil
	if not done then
		ContextActionService:UnbindAction("SkipScene")
		return
	end
	skip.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "B: Skip" elseif UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Skip" else "X: Skip"
	ContextActionService:BindAction("SkipScene", function(_, state)
		if state == Enum.UserInputState.Begin and skipped then
			skipped()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonB, Enum.KeyCode.X)
end

-- One huge message across the screen, with a smaller line under it.
function Hud.big(text: string?, detail: string?, color: Color3?)
	big.Visible = text ~= nil
	if text then
		hintUntil, promptUntil = 0, 0
		bigText.Text = text
		bigText.TextColor3 = color or Ui.Gold
		bigBar.BackgroundColor3 = color or Ui.Gold
		smallText.Text = detail or ""
		bigText.TextSize = if GuiService.ReducedMotionEnabled then 118 else 190
		tween(bigText, 0.22, { TextSize = 118 })
		bigBar.Size = UDim2.fromOffset(0, 6)
		tween(bigBar, 0.5, { Size = UDim2.fromOffset(620, 6) })
	end
end

-- A quick instruction in the middle: jump, slide, turn.
function Hud.hint(text: string, seconds: number)
	hint.Visible = true
	hintText.Text = text
	hintUntil = os.clock() + seconds
end

-- Which buttons do what, for whatever the player is holding.
function Hud.prompt(pad: string, keys: string, touch: string, seconds: number)
	local input = UserInputService.PreferredInput
	promptText.Text = if input == Enum.PreferredInput.Gamepad then pad elseif input == Enum.PreferredInput.Touch then touch else keys
	prompt.Visible = true
	promptUntil = os.clock() + seconds
end

local RANKS = { [11] = "Jack", [12] = "Queen", [13] = "King", [14] = "Ace" } :: { [number]: string }
local SPECIAL = { Joker = "Joker!", Gold = "Gold ace  +5", Goose = "The goose  +3" } :: { [string]: string }
-- Shows a card that was just picked up.
function Hud.card(card: number, kind: string?)
	local old = grabbed:FindFirstChild("Sheet")
	if old then
		old:Destroy()
	end
	local sheet = Ui.create("Frame", { Name = "Sheet", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Cards.Paper, BorderSizePixel = 0, Parent = grabbed }, { Ui.corner(5) })
	if kind then
		Cards.special(sheet, kind, 74)
	else
		Cards.face(sheet, card, 74)
	end
	local rank = Spades.rank(card)
	grabbedText.Text = if kind then SPECIAL[kind] else string.format("%s of %s", RANKS[rank] or tostring(rank), ({ "Clubs", "Diamonds", "Hearts", "Spades" })[Spades.suit(card)])
	grabbed.Visible = true
	grabbedUntil = os.clock() + (if kind then 1.8 else 0.9)
end

-- How far you have got. Without a `goal` it is the run, to the ride, with your cards.
function Hud.meter(share: number?, behind: number?, count: number?, goal: string?, note: string?)
	meter.Visible = share ~= nil
	if share then
		meterFill.Size = UDim2.fromScale(math.clamp(share, 0.03, 1), 1)
		meterMe.Position = UDim2.new(share, 0, 1, 4)
		meterCops.Position = UDim2.new(math.max(0, share - (behind or 0)), 0, 0, -4)
		cards.Text = note or string.format("%d of 52 cards", count or 0)
		meterGoal.Text = goal or "The ride"
	end
end

function Hud.fade(to: number, seconds: number)
	tween(fade, seconds, { BackgroundTransparency = 1 - to })
	task.wait(seconds)
end

-- Red and blue at the edges of the screen, from 0 to 1.
function Hud.lights(strength: number)
	flashing = strength
end

function Hud.step()
	local now = os.clock()
	if caption.Visible and now > captionUntil then
		caption.Visible = false
	end
	if hint.Visible and now > hintUntil then
		hint.Visible = false
	end
	if grabbed.Visible and now > grabbedUntil then
		grabbed.Visible = false
	end
	if prompt.Visible and now > promptUntil then
		prompt.Visible = false
	end
	if toastUntil > 0 and now > toastUntil then
		toastUntil = 0
		tween(toast, 0.8, { TextTransparency = 1 })
	end
	-- At most one change a second each, and steady for anyone who asked for less.
	local side = if GuiService.ReducedMotionEnabled then 0 else math.floor(now * 1.6) % 2 + 1
	for i, edge in flashes do
		local on = flashing > 0 and (side == 0 or side == i)
		if edge.Visible ~= on then
			edge.Visible = on
		end
		if on then
			edge.BackgroundTransparency = 1 - flashing * (if side == 0 then 0.35 else 0.75)
		end
	end
	Faces.step()
end

return Hud
