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
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local Hud = {}

export type Prompt = { text: string, gamepad: Enum.KeyCode, keyboard: Enum.KeyCode, activated: () -> () }

local stageLabel: TextLabel
local timerLabel: TextLabel
local banner: TextLabel
local flash: Frame
local segments: { Frame } = {}
local zoneOf: { [number]: number } = {}
local bannerCount = 0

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
			LayoutOrder = 1,
		})
		Ui.corner(10).Parent = keycap
		local button = Ui.create("TextButton", {
			Name = prompt.text,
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
			Ui.text({ Text = prompt.text, Size = UDim2.fromOffset(0, 60), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 }),
		})
		button.Activated:Connect(prompt.activated)
		table.insert(refreshers, function(input: Enum.PreferredInput)
			-- Taller on touch screens, so it is easy to hit with a thumb.
			button.Size = UDim2.fromOffset(0, if input == Enum.PreferredInput.Touch then 84 else 60)
			icon.Visible = input == Enum.PreferredInput.Gamepad
			keycap.Visible = input == Enum.PreferredInput.KeyboardAndMouse
			if icon.Visible then
				-- Returns Xbox or PlayStation art to match the controller.
				icon.Image = UserInputService:GetImageForKeyCode(prompt.gamepad)
			end
			keycap.Text = prompt.keyboard.Name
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
		FontFace = Ui.Heading,
		TextSize = 46,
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
end

function Hud.setStage(stage: number)
	stageLabel.Text = if stage > Config.StageCount then "Finished" else string.format("Stage %d of %d", stage, Config.StageCount)
	for i, segment in segments do
		local accent = Config.Zones[zoneOf[i] or 1].Accent
		segment.BackgroundColor3 = if i == stage then Ui.Pale else accent
		segment.BackgroundTransparency = if i <= stage then 0 else 0.75
	end
end

function Hud.announce(message: string, color: Color3)
	bannerCount += 1
	local mine = bannerCount
	banner.Text = message
	banner.TextColor3 = color
	banner.TextTransparency = 0
	banner.BackgroundTransparency = 0.2
	task.delay(2.4, function()
		if mine == bannerCount then
			TweenService:Create(banner, TweenInfo.new(0.5), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		end
	end)
end

-- A quick dip that hides the jump back to the checkpoint.
function Hud.blink()
	if GuiService.ReducedMotionEnabled then
		return
	end
	flash.BackgroundTransparency = 0.15
	TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
end

function Hud.step()
	local started = player:GetAttribute("RunStart") :: number?
	local seconds = if started then workspace:GetServerTimeNow() - started else (player:GetAttribute("RunTime") :: number?) or 0
	timerLabel.Text = timeText(seconds)
end

return Hud
