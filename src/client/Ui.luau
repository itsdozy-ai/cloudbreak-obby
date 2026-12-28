--!strict
-- Shared look and sizing for the interface. Everything is designed at 900 px
-- tall and scaled to the screen, with extra margin and size on TVs.

local GuiService = game:GetService("GuiService")

local Ui = {}

Ui.Ink = Color3.fromRGB(15, 16, 19)
Ui.Raised = Color3.fromRGB(42, 44, 50)
Ui.Pale = Color3.fromRGB(240, 239, 235)
Ui.Muted = Color3.fromRGB(176, 178, 184)
Ui.Gold = Color3.fromRGB(240, 196, 84)
Ui.Heading = Font.fromEnum(Enum.Font.BuilderSansExtraBold)
Ui.Loud = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
Ui.Body = Font.fromEnum(Enum.Font.BuilderSansBold)

function Ui.create(class: string, props: { [string]: any }, children: { Instance }?): any
	local object: any = Instance.new(class :: any)
	for name, value in props do
		if name ~= "Parent" then
			object[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = object
	end
	if props.Parent then
		object.Parent = props.Parent
	end
	return object
end

function Ui.corner(radius: number): UICorner
	return Ui.create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Ui.text(props: { [string]: any }): TextLabel
	local label = Ui.create("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Ui.Body,
		TextColor3 = Ui.Pale,
		TextSize = 28,
	})
	for name, value in props do
		label[name] = value
	end
	return label
end

local function isTv(): boolean
	return GuiService.ViewportDisplaySize == Enum.DisplaySize.Large
end
Ui.isTv = isTv

-- A full-screen layer clear of Roblox's own buttons, notches and TV edges.
function Ui.layer(name: string, order: number, parent: Instance): Frame
	local gui = Ui.create("ScreenGui", {
		Name = name,
		DisplayOrder = order,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = parent,
	})
	local scale = Ui.create("UIScale", {})
	local root = Ui.create("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = gui,
	}, { scale })

	local function fit()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local tv = isTv()
		local factor = math.clamp(math.min(size.X / 1500, size.Y / 860), 0.55, 3) * (if tv then 1.1 else 1)
		local margin = if tv then 0.92 else 0.97
		scale.Scale = factor
		-- The frame is scaled too, so divide to keep it filling the screen.
		root.Size = UDim2.fromScale(margin / factor, margin / factor)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("ViewportDisplaySize"):Connect(fit)
	fit()
	return root
end

return Ui
