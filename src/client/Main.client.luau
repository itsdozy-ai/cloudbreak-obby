--!strict
-- Starts the game on the player's device and connects the pieces together.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local timeText = require(ReplicatedStorage.Shared.TimeText)
local Ambience = require(script.Parent.Ambience)
local Course = require(script.Parent.Course)
local Feedback = require(script.Parent.Feedback)
local Hud = require(script.Parent.Hud)
local Panel = require(script.Parent.Panel)
local Runner = require(script.Parent.Runner)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local restartRun = remotes:WaitForChild("RestartRun") :: RemoteEvent
local fell = remotes:WaitForChild("Fell") :: RemoteEvent
local setVibration = remotes:WaitForChild("SetVibration") :: RemoteEvent
local FINISH = Config.StageCount + 1

-- The server sets this once the player's save has loaded.
while player:GetAttribute("Stage") == nil do
	player:GetAttributeChangedSignal("Stage"):Wait()
end

-- Roblox asks console games to hide the chat window, which is unreadable on a TV.
if Ui.isTv() then
	for _, name in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
		local configuration: any = TextChatService:FindFirstChildOfClass(name)
		if configuration then
			configuration.Enabled = false
		end
	end
end

Course.start()
Runner.start(Hud.blink)

----------------------------------------------------------------------- panels

local panels = Ui.layer("Panels", 5, playerGui)
local menu = Panel.new(panels, "Menu")
local finish = Panel.new(panels, "You broke through!")

local function restart()
	restartRun:FireServer()
	if Runner.stage() == 1 then
		Runner.toCheckpoint() -- otherwise the stage change below handles it
	end
end

menu:button("Keep playing", function()
	menu:hide()
end)
menu:button("Back to checkpoint", function()
	menu:hide()
	Runner.toCheckpoint()
end)

local RESTART = "Restart from stage 1"
local sure = false
menu:button(RESTART, function(button)
	if sure then
		sure = false
		button.Text = RESTART
		menu:hide()
		restart()
	else
		sure = true
		button.Text = "Press again to lose this run"
	end
end, function(button)
	sure = false
	button.Text = RESTART
end)

local vibration = menu:button("", function()
	setVibration:FireServer(player:GetAttribute("Vibration") == false)
end)
local function showVibration()
	vibration.Text = if player:GetAttribute("Vibration") == false then "Controller vibration: off" else "Controller vibration: on"
end
player:GetAttributeChangedSignal("Vibration"):Connect(showVibration)
showVibration()

local summary = finish:text("", 32)
finish:button("Run it again", function()
	finish:hide()
	restart()
end)
finish:button("Look around", function()
	finish:hide()
end)

local function showFinish()
	local falls = (player:GetAttribute("Falls") :: number?) or 0
	local best = (player:GetAttribute("BestTime") :: number?) or 0
	local time = (player:GetAttribute("RunTime") :: number?) or 0
	summary.Text = string.format(
		"Time  %s\nBest  %s\n%s",
		timeText(time),
		timeText(best),
		if falls == 0 then "Not a single fall" elseif falls == 1 then "1 fall" else falls .. " falls"
	)
	finish:show()
end

------------------------------------------------------------------------- input

local function toggleMenu()
	if menu:isOpen() then
		menu:hide()
	elseif not finish:isOpen() then
		menu:show()
	end
end

local function backToCheckpoint()
	if not menu:isOpen() and not finish:isOpen() then
		Runner.toCheckpoint()
	end
end

local function onPress(action: () -> ())
	return function(_: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			action()
		end
		return Enum.ContextActionResult.Pass
	end
end
ContextActionService:BindAction("ToggleMenu", onPress(toggleMenu), false, Enum.KeyCode.ButtonY, Enum.KeyCode.M)
ContextActionService:BindAction("BackToCheckpoint", onPress(backToCheckpoint), false, Enum.KeyCode.ButtonX, Enum.KeyCode.R)

local zones: { [number]: number } = {}
for _, pad in CollectionService:GetTagged("Checkpoint") do
	zones[pad:GetAttribute("Stage") :: number] = pad:GetAttribute("Zone") :: number
end
Hud.start(playerGui, {
	{ text = "Menu", gamepad = Enum.KeyCode.ButtonY, keyboard = Enum.KeyCode.M, activated = toggleMenu },
	{ text = "Back to checkpoint", gamepad = Enum.KeyCode.ButtonX, keyboard = Enum.KeyCode.R, activated = backToCheckpoint },
}, zones)

---------------------------------------------------------------------- progress

local lastStage = Runner.stage()

local function announceStage(stage: number)
	local pad = Runner.pad(stage)
	local zone = Config.Zones[zones[stage]]
	local name = pad:GetAttribute("StageName") :: string
	if stage == 1 or zones[stage - 1] ~= zones[stage] then
		name = zone.Name .. "\n" .. name
	end
	Hud.announce(name, zone.Accent)
end

local function onStage()
	local stage = Runner.stage()
	local previous = lastStage
	lastStage = stage
	Hud.setStage(stage)
	Ambience.markCheckpoints(stage)
	Ambience.setZone(zones[stage], false)
	if stage < previous then
		Runner.toCheckpoint()
		announceStage(stage)
	elseif stage == FINISH and previous < FINISH then
		Feedback.play("Finish")
		Ambience.celebrate()
		task.delay(1.2, showFinish)
	elseif stage > previous then
		Feedback.play("Checkpoint")
		announceStage(stage)
	end
end
player:GetAttributeChangedSignal("Stage"):Connect(onStage)

Hud.setStage(lastStage)
Ambience.markCheckpoints(lastStage)
Ambience.setZone(zones[lastStage], true)
if lastStage < FINISH then
	announceStage(lastStage)
end

player.CharacterAdded:Connect(function(character)
	character:WaitForChild("HumanoidRootPart")
	task.wait() -- let the default camera attach first
	Runner.faceCourse()
end)
if player.Character then
	Runner.faceCourse()
end

RunService.PreSimulation:Connect(function()
	Course.step(workspace:GetServerTimeNow())
end)
RunService.Heartbeat:Connect(function()
	Runner.step(fell)
	Hud.step()
end)
