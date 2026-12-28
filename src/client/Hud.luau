--!strict
-- The in-game display: stage, timer, progress strip, stage names, and the
-- button prompts, which match whatever the player is holding.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local timeText = require(ReplicatedStorage.Shared.TimeText)
local Faces = require(script.Parent.Faces)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local Hud = {}
Hud.ready = false

export type Prompt = {
	name: string,
	text: string,
	gamepad: Enum.KeyCode,
	key: string, -- what to print on the keycap
	activated: (() -> ())?,
	held: ((down: boolean) -> ())?, -- for buttons you can hold down
}

local stageLabel: TextLabel
local timerLabel: TextLabel
local banner: TextLabel
local flash: Frame
local segments: { Frame } = {}
local zoneOf: { [number]: number } = {}
local bannerCount = 0
local heartRow: Frame
local heartParts: { { Frame } } = {}
local nowPlaying: TextLabel
local songCount = 0
local caption: Frame
local captionFace: Frame
local captionWho: TextLabel
local captionLine: TextLabel
local captionCount = 0
local bossCard: Frame
local bossName: TextLabel
local bossFill: Frame
local pointers: { [number]: TextLabel } = {}
local promptButtons: { [string]: TextButton } = {}
local promptLabels: { [string]: TextLabel } = {}

local function buildPrompts(root: Frame, prompts: { Prompt })
	local layout = Ui.create("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder })
	local holder = Ui.create("Frame", {
		Name = "Prompts",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = root,
	}, { layout })

	local refreshers = {}
	for order, prompt in prompts do
		local icon = Ui.create("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(44, 44), LayoutOrder = 1 })
		local keycap = Ui.text({
			TextSize = 26,
			TextColor3 = Ui.Ink,
			BackgroundTransparency = 0,
			BackgroundColor3 = Ui.Pale,
			Size = UDim2.fromOffset(40, 40),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = 1,
		})
		Ui.corner(10).Parent = keycap
		Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = keycap })
		local label = Ui.text({ Text = prompt.text, Size = UDim2.fromOffset(0, 60), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 })
		local button = Ui.create("TextButton", {
			Name = prompt.name,
			Text = "",
			Selectable = false,
			BackgroundColor3 = Ui.Ink,
			BackgroundTransparency = 0.2,
			Size = UDim2.fromOffset(0, 60),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = order,
			Parent = holder,
		}, {
			Ui.corner(18),
			Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 20) }),
			Ui.create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 12),
			}),
			icon,
			keycap,
			label,
		})
		promptButtons[prompt.name], promptLabels[prompt.name] = button, label
		local activated, held = prompt.activated, prompt.held
		if activated then
			button.Activated:Connect(activated)
		end
		if held then
			button.MouseButton1Down:Connect(function()
				held(true)
			end)
			button.MouseButton1Up:Connect(function()
				held(false)
			end)
			button.MouseLeave:Connect(function()
				held(false)
			end)
		end
		table.insert(refreshers, function(input: Enum.PreferredInput)
			-- Taller on touch screens, so it is easy to hit with a thumb.
			button.Size = UDim2.fromOffset(0, if input == Enum.PreferredInput.Touch then 84 else 60)
			icon.Visible = input == Enum.PreferredInput.Gamepad
			keycap.Visible = input == Enum.PreferredInput.KeyboardAndMouse
			if icon.Visible then
				-- Returns Xbox or PlayStation art to match the controller.
				icon.Image = UserInputService:GetImageForKeyCode(prompt.gamepad)
			end
			keycap.Text = prompt.key
		end)
	end

	local function refresh()
		local input = UserInputService.PreferredInput
		local touch = input == Enum.PreferredInput.Touch
		-- Thumbs cover the bottom corners on phones, so the buttons move up there.
		holder.AnchorPoint = if touch then Vector2.new(1, 0) else Vector2.new(0, 1)
		holder.Position = if touch then UDim2.fromScale(1, 0) else UDim2.fromScale(0, 1)
		layout.HorizontalAlignment = if touch then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
		for _, update in refreshers do
			update(input)
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	refresh()
end

-- Three small hearts, each made of two circles and a turned square.
local function buildHearts(root: Frame)
	heartRow = Ui.create("Frame", {
		Name = "Hearts",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.5, -314, 0, 0),
		Size = UDim2.fromOffset(40 + 46 * Config.Villain.Hearts, 64),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = root,
	}, { Ui.corner(22) })
	for i = 1, Config.Villain.Hearts + 1 do -- one of the crew has an extra
		local shapes = {}
		for _, shape in { { 13, 25, 20, 0 }, { 27, 25, 20, 0 }, { 20, 32, 20, 45 } } do
			table.insert(shapes, Ui.create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(23 + (i - 1) * 46 + shape[1], shape[2]),
				Size = UDim2.fromOffset(shape[3], shape[3]),
				Rotation = shape[4],
				BorderSizePixel = 0,
				Parent = heartRow,
			}, { Ui.corner(if shape[4] == 0 then 10 else 2) }))
		end
		heartParts[i] = shapes
	end
end

local function buildBossBar(root: Frame)
	bossCard = Ui.create("Frame", {
		Name = "Boss",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 104),
		Size = UDim2.fromOffset(600, 78),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = root,
	}, {
		Ui.corner(22),
		Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 14) }),
	})
	bossName = Ui.text({ FontFace = Ui.Loud, TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 34), Parent = bossCard })
	local track = Ui.create("Frame", {
		Name = "Health",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = Ui.Raised,
		Parent = bossCard,
	}, { Ui.corner(8) })
	bossFill = Ui.create("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 82, 66), Parent = track }, { Ui.corner(8) })
end

-- Arrows at the screen edges that say which way Mr. Grumbley is.
local function buildPointers(root: Frame)
	for _, side in { -1, 1 } do
		pointers[side] = Ui.text({
			Name = "Pointer",
			Text = if side < 0 then "<" else ">",
			FontFace = Ui.Heading,
			TextSize = 56,
			TextColor3 = Color3.fromRGB(255, 110, 90),
			BackgroundColor3 = Ui.Ink,
			BackgroundTransparency = 0.2,
			AnchorPoint = Vector2.new(if side < 0 then 0 else 1, 0.5),
			Position = UDim2.fromScale(if side < 0 then 0 else 1, 0.42),
			Size = UDim2.fromOffset(72, 88),
			Visible = false,
			Parent = root,
		})
		Ui.corner(22).Parent = pointers[side]
	end
end

function Hud.start(playerGui: Instance, prompts: { Prompt }, zones: { [number]: number })
	zoneOf = zones
	local root = Ui.layer("Hud", 1, playerGui)

	local card = Ui.create("Frame", {
		Name = "Run",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(600, 92),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.2,
		Parent = root,
	}, {
		Ui.corner(22),
		Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 16) }),
	})
	stageLabel = Ui.text({
		FontFace = Ui.Heading,
		TextSize = 36,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(0.6, 0, 0, 42),
		Parent = card,
	})
	timerLabel = Ui.text({
		FontFace = Ui.Heading,
		TextSize = 36,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.4, 0, 0, 42),
		Parent = card,
	})
	local strip = Ui.create("Frame", {
		Name = "Progress",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 12),
		Parent = card,
	})
	for i = 1, Config.StageCount do
		segments[i] = Ui.create("Frame", {
			Position = UDim2.fromScale((i - 1) / Config.StageCount, 0),
			Size = UDim2.new(1 / Config.StageCount, -4, 1, 0),
			BorderSizePixel = 0,
			Parent = strip,
		}, { Ui.corner(4) })
	end

	banner = Ui.text({
		FontFace = Ui.Loud,
		TextSize = 54,
		TextTransparency = 1,
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 108),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Parent = root,
	})
	Ui.corner(22).Parent = banner
	Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 30), PaddingRight = UDim.new(0, 30), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 14), Parent = banner })
	buildPrompts(root, prompts)
	buildHearts(root)
	buildBossBar(root)
	buildPointers(root)

	nowPlaying = Ui.text({
		Name = "NowPlaying",
		TextSize = 26,
		TextTransparency = 1,
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -44),
		Size = UDim2.fromOffset(0, 48),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = root,
	})
	Ui.corner(16).Parent = nowPlaying
	Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20), Parent = nowPlaying })

	-- What people say: a thick black panel, like a page out of a comic.
	caption = Ui.create("Frame", {
		Name = "Caption",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -112),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Color3.fromRGB(255, 250, 236),
		Visible = false,
		Parent = root,
	}, {
		Ui.corner(14),
		Ui.create("UIStroke", { Color = Color3.fromRGB(8, 8, 14), Thickness = 5 }),
		Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12) }),
		Ui.create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 18) }),
	})
	captionFace = Ui.create("Frame", { Name = "Face", BackgroundTransparency = 1, Size = UDim2.fromOffset(108, 108), LayoutOrder = 1, Parent = caption })
	local words = Ui.create("Frame", { Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = 2, Parent = caption }, {
		Ui.create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	captionWho = Ui.text({ Name = "Who", FontFace = Ui.Loud, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, Parent = words })
	Ui.create("UIStroke", { Color = Color3.fromRGB(8, 8, 14), Thickness = 3, Parent = captionWho })
	captionLine = Ui.text({ Name = "Line", TextSize = 30, TextColor3 = Color3.fromRGB(24, 22, 34), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextWrapped = true, LayoutOrder = 2, Parent = words })
	Ui.create("UISizeConstraint", { MaxSize = Vector2.new(700, math.huge), Parent = captionLine })

	if player:GetAttribute("Saving") == false then
		Ui.text({
			Text = "Progress is not saving right now",
			TextSize = 24,
			TextColor3 = Ui.Gold,
			TextStrokeTransparency = 0.4,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromOffset(600, 34),
			Parent = root,
		})
	end

	local cover = Ui.create("ScreenGui", {
		Name = "Flash",
		DisplayOrder = 10,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		Parent = playerGui,
	})
	flash = Ui.create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = cover,
	})
	Hud.ready = true
end

function Hud.setStage(stage: number)
	stageLabel.Text = if stage > Config.StageCount then "Finished" else string.format("Stage %d of %d", stage, Config.StageCount)
	for i, segment in segments do
		local accent = Config.Zones[zoneOf[i] or 1].Accent
		segment.BackgroundColor3 = if i == stage then Ui.Pale else accent
		segment.BackgroundTransparency = if i <= stage then 0 else 0.75
	end
end

function Hud.announce(message: string, color: Color3, seconds: number?)
	bannerCount += 1
	local mine = bannerCount
	banner.Text = message
	banner.TextColor3 = color
	banner.TextTransparency = 0
	banner.BackgroundTransparency = 0.2
	task.delay(seconds or 2.4, function()
		if mine == bannerCount then
			TweenService:Create(banner, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end

-- The song that just came on.
function Hud.song(text: string)
	songCount += 1
	local mine = songCount
	nowPlaying.Text = text
	nowPlaying.TextTransparency = 0
	nowPlaying.BackgroundTransparency = 0.2
	task.delay(5, function()
		if mine == songCount then
			TweenService:Create(nowPlaying, TweenInfo.new(0.6), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end

-- Somebody has something to say. Returns how long it stays up.
function Hud.say(who: string, line: string, color: Color3): number
	local seconds = 1.7 + #line * 0.042
	if not Hud.ready then
		return seconds
	end
	captionCount += 1
	local mine = captionCount
	captionWho.Text = who
	captionWho.TextColor3 = color
	captionLine.Text = line
	Faces.show(who, seconds - 1, captionFace)
	caption.Visible = true
	task.delay(seconds + 0.3, function()
		if mine == captionCount then
			caption.Visible = false
		end
	end)
	return seconds
end

-- A quick dip that hides the jump back to the checkpoint.
function Hud.blink()
	if GuiService.ReducedMotionEnabled then
		return
	end
	flash.BackgroundColor3 = Ui.Ink
	flash.BackgroundTransparency = 0.15
	TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
end

-- A red wink when a laser lands.
function Hud.hurt()
	flash.BackgroundColor3 = Color3.fromRGB(255, 70, 50)
	flash.BackgroundTransparency = if GuiService.ReducedMotionEnabled then 0.85 else 0.55
	TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
end

-- nil hides them.
function Hud.setHearts(count: number?, most: number?)
	local slots = most or Config.Villain.Hearts
	heartRow.Visible = count ~= nil
	heartRow.Size = UDim2.fromOffset(40 + 46 * slots, 64)
	for i, shapes in heartParts do
		for _, shape in shapes do
			shape.Visible = i <= slots
			shape.BackgroundColor3 = if count and i <= count then Color3.fromRGB(255, 82, 96) else Ui.Raised
		end
	end
end

function Hud.setBoss(name: string?, share: number)
	bossCard.Visible = name ~= nil
	banner.Position = UDim2.new(0.5, 0, 0, if name then 198 else 108)
	bossName.Text = name or ""
	bossFill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
end

-- -1 for left, 1 for right, 0 when Mr. Grumbley is in view.
function Hud.point(side: number)
	pointers[-1].Visible = side < 0
	pointers[1].Visible = side > 0
end

function Hud.setPrompt(name: string, visible: boolean)
	promptButtons[name].Visible = visible
end

function Hud.setPromptText(name: string, text: string)
	promptLabels[name].Text = text
end

function Hud.step()
	local started = player:GetAttribute("RunStart") :: number?
	local seconds = if started then workspace:GetServerTimeNow() - started else (player:GetAttribute("RunTime") :: number?) or 0
	timerLabel.Text = timeText(seconds)
	Faces.step()
end

return Hud
