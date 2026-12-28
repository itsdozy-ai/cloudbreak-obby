--!strict
-- Starts the game on the player's device and connects the pieces together.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Lines = require(ReplicatedStorage.Shared.Lines)
local Powers = require(ReplicatedStorage.Shared.Powers)
local timeText = require(ReplicatedStorage.Shared.TimeText)
local Ambience = require(script.Parent.Ambience)
local Course = require(script.Parent.Course)
local Feedback = require(script.Parent.Feedback)
local Fight = require(script.Parent.Fight)
local Flair = require(script.Parent.Flair)
local Gun = require(script.Parent.Gun)
local Hud = require(script.Parent.Hud)
local Ink = require(script.Parent.Ink)
local Music = require(script.Parent.Music)
local Panel = require(script.Parent.Panel)
local Runner = require(script.Parent.Runner)
local Show = require(script.Parent.Show)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local restartRun = remotes:WaitForChild("RestartRun") :: RemoteEvent
local fell = remotes:WaitForChild("Fell") :: RemoteEvent
local bossBeaten = remotes:WaitForChild("BossBeaten") :: RemoteEvent
local setSetting = remotes:WaitForChild("SetSetting") :: RemoteEvent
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

-- The Draco is always in hand, so Roblox's own item bar has nothing to show, and
-- this leaves the controller's bumpers free.
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

Course.start()
Gun.start()
Flair.start(playerGui)
Runner.start(function()
	Hud.blink()
	Fight.onRespawn()
end)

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

-- A menu button that turns a saved setting on and off.
local function switch(setting: string, label: string, changed: ((on: boolean) -> ())?)
	local button = menu:button("", function()
		setSetting:FireServer(setting, player:GetAttribute(setting) == false)
	end)
	local function refresh()
		local on = player:GetAttribute(setting) ~= false
		button.Text = label .. if on then ": on" else ": off"
		if changed then
			changed(on)
		end
	end
	player:GetAttributeChangedSignal(setting):Connect(refresh)
	refresh()
end
local songName = ""
Music.start(player:GetAttribute("Music") ~= false, function(song, genre)
	songName = song.Name .. "  -  " .. genre
	if Hud.ready and player:GetAttribute("Music") ~= false then
		Hud.song("Now playing: " .. songName)
	end
end)
Show.start()
Ink.start(playerGui)
switch("Music", "Music", Music.set)
menu:button("Next song", function()
	Music.skip()
end)
switch("Vibration", "Controller vibration")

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
ContextActionService:BindAction("Shield", onPress(Fight.shield), false, Enum.KeyCode.ButtonL2, Enum.KeyCode.Q)
ContextActionService:BindAction("Nova", onPress(Fight.nova), false, Enum.KeyCode.ButtonR1, Enum.KeyCode.E)
ContextActionService:BindAction("Fire", function(_, state)
	-- Hold to keep shooting.
	Fight.setFiring(state == Enum.UserInputState.Begin)
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.ButtonR2, Enum.KeyCode.F, Enum.UserInputType.MouseButton1)
ContextActionService:BindAction("BackToCheckpoint", onPress(backToCheckpoint), false, Enum.KeyCode.ButtonX, Enum.KeyCode.R)

local zones: { [number]: number } = {}
for _, pad in CollectionService:GetTagged("Checkpoint") do
	zones[pad:GetAttribute("Stage") :: number] = pad:GetAttribute("Zone") :: number
end
Hud.start(playerGui, {
	{ name = "Menu", text = "Menu", gamepad = Enum.KeyCode.ButtonY, key = "M", activated = toggleMenu },
	{ name = "Back", text = "Back to checkpoint", gamepad = Enum.KeyCode.ButtonX, key = "R", activated = backToCheckpoint },
	{ name = "Fire", text = "Fire", gamepad = Enum.KeyCode.ButtonR2, key = "Click", held = Fight.setFiring },
	{ name = "Nova", text = "Nova", gamepad = Enum.KeyCode.ButtonR1, key = "E", activated = Fight.nova },
	{ name = "Shield", text = "Shield", gamepad = Enum.KeyCode.ButtonL2, key = "Q", activated = Fight.shield },
}, zones)
if player:GetAttribute("Music") ~= false then
	Hud.song("Now playing: " .. songName)
end

---------------------------------------------------------------------- progress

local lastStage = Runner.stage()

local function opensZone(stage: number): boolean
	return stage < FINISH and (stage == 1 or zones[stage - 1] ~= zones[stage])
end

local function announceStage(stage: number)
	local pad = Runner.pad(stage)
	local zone = Config.Zones[zones[stage]]
	local name = pad:GetAttribute("StageName") :: string
	if opensZone(stage) then
		name = zone.Name .. "\n" .. name
	end
	Hud.announce(name, zone.Accent)
end

-- Every zone is an episode, with a title card and somebody to say hello.
local function announceEpisode(stage: number, wait: number)
	task.delay(wait, function()
		if Runner.stage() ~= stage then
			return -- already moved on
		end
		local zone = zones[stage]
		Flair.nameCard("EPISODE " .. zone, Lines.Episodes[zone].Title, Config.Zones[zone].Accent, 2.4)
		task.wait(1.6)
		if Runner.stage() == stage then
			Talk.hello(zone)
		end
	end)
end

local function announcePower(power: Config.Power)
	Feedback.play("Power")
	Flair.nameCard(string.upper(power.Name), "Unlocked", Ui.Gold, 1.3)
	Flair.speedLines(0.8)
	Hud.announce(power.Name .. " unlocked\n" .. power.Hint, Ui.Gold, 4.5)
end

local function showBridges()
	Course.setBridges(Runner.stage(), (player:GetAttribute("Beaten") :: number?) or 0)
end

-- Everything that depends on which checkpoint the player has reached.
local function enter(stage: number, instant: boolean)
	Hud.setStage(stage)
	Ink.setStage(stage)
	Fight.setStage(stage)
	Ambience.markCheckpoints(stage)
	Ambience.setZone(zones[stage], instant)
	Show.setStage(Runner.pad(stage), zones[stage], instant)
	showBridges()
end

local function onStage()
	local stage = Runner.stage()
	local previous = lastStage
	lastStage = stage
	enter(stage, false)
	if stage < previous then
		Runner.toCheckpoint()
		announceStage(stage)
	elseif stage == FINISH and previous < FINISH then
		Feedback.play("Finish")
		Ambience.celebrate()
		Show.cheer()
		task.delay(1.2, showFinish)
	elseif stage > previous then
		Feedback.play("Checkpoint")
		local power = Powers.at(stage)
		if power then
			announcePower(power)
		else
			announceStage(stage)
		end
		if opensZone(stage) then
			announceEpisode(stage, if power then 1.9 else 0.6)
		elseif not power and math.random() < 0.6 then
			Talk.nice(zones[stage])
		end
	end
end
player:GetAttributeChangedSignal("Stage"):Connect(onStage)

player:GetAttributeChangedSignal("Beaten"):Connect(showBridges)

player:GetAttributeChangedSignal("Falls"):Connect(function()
	if ((player:GetAttribute("Falls") :: number?) or 0) > 0 then
		local stage = Runner.stage()
		Talk.fell(zones[stage], stage >= Config.Villain.FirstStage and stage < FINISH)
	end
end)

Fight.start(function()
	Show.cheer()
	Hud.announce("Grumbley down!\nThe bridge is open", Ui.Gold, 3.5)
end)
enter(lastStage, true)
if lastStage < FINISH then
	announceStage(lastStage)
	announceEpisode(lastStage, 1.4)
end

player.CharacterAdded:Connect(function(character)
	character:WaitForChild("HumanoidRootPart")
	task.wait() -- let the default camera attach first
	Runner.faceCourse()
	Fight.onRespawn()
end)
if player.Character then
	Runner.faceCourse()
end

RunService.PreSimulation:Connect(function()
	Course.step(workspace:GetServerTimeNow())
	Gun.pose()
end)
RunService.Heartbeat:Connect(function(delta)
	Fight.paused = menu:isOpen() or finish:isOpen()
	Runner.step(fell)
	Fight.step(delta, fell, bossBeaten)
	Gun.step(delta)
	Flair.step(delta)
	Music.step(delta)
	Show.step(delta)
	Ambience.step(delta)
	Hud.step()
end)
