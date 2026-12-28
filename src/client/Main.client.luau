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
local Faces = require(script.Parent.Faces)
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
local setHero = remotes:WaitForChild("SetHero") :: RemoteEvent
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

Faces.start() -- before anybody in them moves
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
local finish = Panel.new(panels, "The show goes on!")
local casting = Panel.new(panels, "Who's climbing tonight?")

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

menu:button("Change character", function()
	menu:hide()
	casting:show()
end)

-- Play as Kyree, Damari or Mike, or as yourself.
for _, hero in Config.Heroes do
	local button = casting:button(string.format("%s, %s\n%s", hero.Name, hero.Role, hero.Perk), function()
		setHero:FireServer(hero.Name)
		casting:hide()
	end)
	button.Size = UDim2.new(1, 0, 0, 116)
	button.TextSize = 30
	button.TextXAlignment = Enum.TextXAlignment.Left
	Ui.create("UIPadding", { PaddingLeft = UDim.new(0, 132), Parent = button })
	local portrait = Faces.portrait(hero.Name, 100, button)
	portrait.AnchorPoint = Vector2.new(0, 0.5)
	portrait.Position = UDim2.new(0, -122, 0.5, 0)
end
casting:button("My own avatar", function()
	setHero:FireServer("Own")
	casting:hide()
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
Ink.start()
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
	elseif not finish:isOpen() and not casting:isOpen() then
		menu:show()
	end
end

local function backToCheckpoint()
	if not menu:isOpen() and not finish:isOpen() and not casting:isOpen() then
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
			Talk.scene(Lines.Chapters[zone])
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
	Show.setRecord(if stage == FINISH then #Config.Zones else zones[stage] - 1)
	showBridges()
end

local function onStage()
	local stage = Runner.stage()
	local previous = lastStage
	lastStage = stage
	enter(stage, false)
	if stage < previous then
		Runner.toCheckpoint()
		Talk.stop()
		announceStage(stage)
		if stage == 1 then
			announceEpisode(1, 0.6)
		end
	elseif stage == FINISH and previous < FINISH then
		Feedback.play("Finish")
		Ambience.celebrate()
		Show.cheer()
		Flair.nameCard("THE GOLDEN RECORD", "All eight pieces", Ui.Gold, 2.2)
		Talk.scene(Lines.Ending, function()
			if Runner.stage() == FINISH then
				showFinish()
			end
		end)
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
	local zone = zones[Runner.stage()]
	Show.setRecord(zone)
	Hud.announce(string.format("Golden Record: piece %d of %d!\nThe bridge is open", zone, #Config.Zones), Ui.Gold, 3.5)
	Talk.scene(Lines.Won[zone])
end)
enter(lastStage, true)
if lastStage < FINISH then
	announceStage(lastStage)
end
-- The story starts once a character has been picked.
local function begin()
	casting.closed = nil
	if lastStage < FINISH then
		announceEpisode(lastStage, 0.8)
	end
end
if player:GetAttribute("Hero") == nil then
	casting.closed = begin
	casting:show()
else
	begin()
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
	Fight.paused = menu:isOpen() or finish:isOpen() or casting:isOpen()
	Runner.step(fell)
	Fight.step(delta, fell, bossBeaten)
	Gun.step(delta)
	Flair.step(delta)
	Music.step(delta)
	Show.step(delta)
	Ambience.step(delta)
	Hud.step()
end)
