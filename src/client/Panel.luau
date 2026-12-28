--!strict
-- A centred panel of big buttons that works with a controller, mouse or touch.
-- Used for the menu and the finish screen. Only one is open at a time.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Feedback = require(script.Parent.Feedback)
local Ui = require(script.Parent.Ui)

local Panel = {}
Panel.__index = Panel

local player = Players.LocalPlayer
local open: any = nil
local CLOSE_ACTION = "ClosePanel"

-- While a panel is open the left stick moves between buttons, not the character.
local function setControls(enabled: boolean)
	pcall(function()
		local module: any = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)
		local controls = (require(module) :: any):GetControls()
		if enabled then
			controls:Enable()
		else
			controls:Disable()
		end
	end)
end

function Panel.new(root: Frame, title: string)
	local self = setmetatable({}, Panel) :: any
	self.buttons = {}
	self.shade = Ui.create("TextButton", {
		Name = title,
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		Modal = true, -- frees the mouse if the camera had locked it
		BackgroundColor3 = Color3.fromRGB(12, 14, 26),
		BackgroundTransparency = 0.45,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2, 2),
		Visible = false,
		Parent = root,
	})
	self.body = Ui.create("Frame", {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(620, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Ui.Ink,
		SelectionGroup = true,
		SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
		SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
		SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
		SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
		Parent = self.shade,
	}, {
		Ui.corner(28),
		Ui.create("UIPadding", { PaddingTop = UDim.new(0, 36), PaddingBottom = UDim.new(0, 36), PaddingLeft = UDim.new(0, 40), PaddingRight = UDim.new(0, 40) }),
		Ui.create("UIListLayout", { Padding = UDim.new(0, 16), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	self.order = 0
	self.title = self:text(title, 56, Ui.Heading, Ui.Gold)
	return self
end

function Panel:nextOrder(): number
	self.order += 1
	return self.order
end

function Panel:text(value: string, size: number, font: Font?, color: Color3?): TextLabel
	return Ui.text({
		Text = value,
		TextSize = size,
		FontFace = font or Ui.Body,
		TextColor3 = color or Ui.Pale,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self:nextOrder(),
		Parent = self.body,
	})
end

function Panel:button(value: string, activated: (button: TextButton) -> (), left: ((button: TextButton) -> ())?): TextButton
	local stroke = Ui.create("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Ui.Gold,
		Thickness = 5,
		Enabled = false,
	})
	local button = Ui.create("TextButton", {
		Text = value,
		TextSize = 34,
		FontFace = Ui.Body,
		TextColor3 = Ui.Pale,
		BackgroundColor3 = Ui.Raised,
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 0, 78),
		LayoutOrder = self:nextOrder(),
		-- The gold outline below replaces Roblox's default selection box.
		SelectionImageObject = Ui.create("Frame", { BackgroundTransparency = 1 }),
		Parent = self.body,
	}, { Ui.corner(18), stroke })

	local function focus()
		stroke.Enabled = true
		Feedback.play("Select")
	end
	local function blur()
		stroke.Enabled = false
		if left then
			left(button)
		end
	end
	button.SelectionGained:Connect(focus)
	button.SelectionLost:Connect(blur)
	button.MouseEnter:Connect(focus)
	button.MouseLeave:Connect(blur)
	button.Activated:Connect(function()
		activated(button)
	end)
	table.insert(self.buttons, button)
	return button
end

-- Whether any panel is open.
function Panel.busy(): boolean
	return open ~= nil
end

function Panel:isOpen(): boolean
	return open == self
end

function Panel:show()
	if open == self then
		return
	end
	if open then
		open:hide()
	end
	open = self
	self.shade.Visible = true
	setControls(false)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = self.buttons[1]
	end
	ContextActionService:BindActionAtPriority(CLOSE_ACTION, function(_, state)
		if state == Enum.UserInputState.Begin then
			self:hide()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.ButtonB)
end

function Panel:hide()
	if open ~= self then
		return
	end
	open = nil
	ContextActionService:UnbindAction(CLOSE_ACTION)
	GuiService.SelectedObject = nil
	self.shade.Visible = false
	setControls(true)
	if self.closed then
		self.closed()
	end
end

-- Picking up a controller while a panel is open should select something.
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	if not open then
		return
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = open.buttons[1]
	else
		GuiService.SelectedObject = nil
	end
end)

return Panel
