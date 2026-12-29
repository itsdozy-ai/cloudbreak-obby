--!strict
-- Starts everything on the player's own device: the screen, the music, who they
-- are playing as, and the story.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Air = require(script.Parent.Air)
local Faces = require(script.Parent.Faces)
local Feedback = require(script.Parent.Feedback)
local Figure = require(script.Parent.Figure)
local Hud = require(script.Parent.Hud)
local Music = require(script.Parent.Music)
local Panel = require(script.Parent.Panel)
local Story = require(script.Parent.Story)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes: any = ReplicatedStorage:WaitForChild("Remotes")

while player:GetAttribute("Ready") == nil do
	player:GetAttributeChangedSignal("Ready"):Wait()
end
Figure.ready(20) -- for the server to have everybody's looks

local root = Hud.start(playerGui)
Music.start(player:GetAttribute("Music") ~= false, function(song, genre)
	Hud.song(song.Name .. "  /  " .. genre)
end)
Feedback.loop("Crickets", 0.22)
task.spawn(Air.start, workspace:WaitForChild("Map"))

------------------------------------------------------------ who are you tonight
local pick = Panel.new(root, "Who are you tonight?")
pick.body.Size = UDim2.fromOffset(1190, 0)
local row = Ui.create("Frame", { Name = "Friends", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 440), LayoutOrder = pick:nextOrder(), Parent = pick.body })
for i, friend in Config.Friends do
	local button = pick:button("", function()
		remotes.SetHero:FireServer(friend.Name)
		Story.recast(friend.Name)
		Feedback.play("Pop")
		pick:hide()
	end)
	button.Name = friend.Name
	button.Parent = row
	button.Position = UDim2.fromOffset((i - 1) * 280, 0)
	button.Size = UDim2.fromOffset(268, 440)
	local portrait = Faces.portrait(friend.Name, UDim2.fromOffset(248, 356), button, true)
	portrait.Position = UDim2.fromOffset(10, 10)
	Ui.text({ Name = "Who", Text = friend.Name, TextSize = 38, FontFace = Ui.Heading, TextColor3 = friend.Color, Position = UDim2.new(0, 0, 1, -68), Size = UDim2.new(1, 0, 0, 60), Parent = button })
end
pick:text("The other three are played by the computer.", 24, nil, Ui.Muted)

---------------------------------------------------------------------- the menu
local menu = Panel.new(root, "Lakeside")
menu:button("Keep going", function()
	menu:hide()
end)
menu:button("Play as somebody else", function()
	pick:show()
end)
local function setting(name: string, label: string)
	local button: TextButton
	local function draw()
		button.Text = label .. (if player:GetAttribute(name) ~= false then ": on" else ": off")
	end
	button = menu:button("", function()
		remotes.SetSetting:FireServer(name, player:GetAttribute(name) == false)
	end)
	player:GetAttributeChangedSignal(name):Connect(function()
		draw()
		if name == "Music" then
			Music.set(player:GetAttribute("Music") ~= false)
		end
	end)
	draw()
end
local Models = ReplicatedStorage:FindFirstChild("Models")
setting("Music", "Music")
setting("Voices", "Voices")
setting("Vibration", "Controller rumble")
menu:text("Map: Overture Maps, OpenStreetMap contributors, USGS. Motion capture: Carnegie Mellon University.", 20, nil, Ui.Muted)
if Models and Models:FindFirstChild("SuvRide") then
	menu:text("Cars and street things: Nate Koenig, Ian Chen, Cole Biesemeyer, from the Gazebo models (Creative Commons Attribution 3.0), changed. Music: APM Music. Sounds: Pro Sound Effects.", 20, nil, Ui.Muted)
end

local menuButton = Ui.create("TextButton", { Name = "Menu", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(150, 52), BackgroundColor3 = Ui.Ink, BackgroundTransparency = 0.2, Text = "Menu", TextSize = 25, TextColor3 = Ui.Pale, FontFace = Ui.Body, Selectable = false, Parent = root }, { Ui.corner(6) })
local function toggle()
	if menu:isOpen() then
		menu:hide()
	elseif Story.free() and not pick:isOpen() then
		menu:show()
	end
end
menuButton.Activated:Connect(toggle)
ContextActionService:BindAction("Menu", function(_, state)
	if state == Enum.UserInputState.Begin then
		toggle()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.ButtonY, Enum.KeyCode.M)

---------------------------------------------------------------------- go
local hero = player:GetAttribute("Hero")
Talk.setYou(if type(hero) == "string" then hero else Config.Friends[1].Name)
Story.begin(root, playerGui, remotes, (player:GetAttribute("Escapes") or 0) > 0)

local input = game:GetService("UserInputService")
RunService.PreRender:Connect(function(delta)
	Story.step(math.min(delta, 0.1))
	Air.step(math.min(delta, 0.1))
	Hud.step()
	Music.step(delta)
	local free = Story.free()
	if menuButton.Visible ~= free then
		menuButton.Visible = free
	end
	menuButton.Text = if input.PreferredInput == Enum.PreferredInput.Gamepad then "Y: Menu" else "Menu"
end)

if type(hero) ~= "string" then
	pick:show()
end
