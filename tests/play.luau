-- Plays the whole game through the real scripts and checks what happens.

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local newEngine = require("./fake-engine")

local Vector3, Enum = roblox.Vector3, roblox.Enum
local PLACE = process.args[1] or "Cloudbreak Obby.rbxl"
local passed = 0
local function expect(condition, what)
	if not condition then
		print("FAILED: " .. what)
		process.exit(1)
	end
	passed += 1
end
local function near(a, b, within) return (a - b).Magnitude <= within end

local saves = {}
local E = newEngine(PLACE, saves)
E.startServer()
E.join(42, "Tester")
E.step(0.5)
E.startClient()
E.step(1)

local player = E.player
local pads = {}
for _, pad in E.tagged("Checkpoint") do pads[pad:GetAttribute("Stage")] = pad end
local function stand(stage) E.root().CFrame = pads[stage].CFrame + Vector3.new(0, 3, 0) end
local BOSSES = { [6] = true, [12] = true, [18] = true, [24] = true, [30] = true, [36] = true, [42] = true, [48] = true }
local function passBoss(stage)
	-- The fights themselves are played in fight.luau.
	if BOSSES[stage] then
		stand(stage + 1)
		E.step(0.3)
		expect(player:GetAttribute("Stage") == stage, "the way past boss " .. stage .. " is shut until he is beaten")
		stand(stage)
		E.game:GetService("ReplicatedStorage").Remotes.BossBeaten:FireServer()
		E.step(0.1)
		expect(player:GetAttribute("Beaten") == stage, "beating boss " .. stage .. " counts")
		for _, bridge in E.tagged("Bridge") do
			if bridge:GetAttribute("Stage") == stage then expect(bridge.CanCollide and bridge.Transparency == 0, "and his bridge opens") end
		end
	end
end
local function find(name, class)
	for _, d in E.gui:GetDescendants() do
		if d.ClassName == class and (d.Name == name or (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text == name) then return d end
	end
	return nil
end
local function dump(path)
	-- Saves the live interface so it can be drawn as a picture.
	local function value(v)
		local t = typeof(v)
		if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
		if t == "UDim" then return { v.Scale, v.Offset } end
		if t == "Vector2" then return { v.X, v.Y } end
		if t == "Color3" then return { v.R, v.G, v.B } end
		if t == "EnumItem" then return v.Name end
		if t == "Font" then return v.Family end
		return v
	end
	local wanted = {
		GuiObject = { "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "Visible", "LayoutOrder", "AutomaticSize", "Rotation" },
		TextLabel = { "Text", "TextSize", "TextColor3", "TextTransparency", "TextStrokeTransparency", "TextStrokeColor3", "TextXAlignment", "TextWrapped", "FontFace" },
		TextButton = { "Text", "TextSize", "TextColor3", "TextTransparency", "TextXAlignment", "FontFace" },
		ImageLabel = { "Image" }, UICorner = { "CornerRadius" }, UIScale = { "Scale" }, UIStroke = { "Color", "Thickness", "Enabled" },
		UIPadding = { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" },
		UIListLayout = { "Padding", "FillDirection", "VerticalAlignment", "HorizontalAlignment" }, ScreenGui = { "DisplayOrder" },
	}
	local function walk(i)
		local node = { class = i.ClassName, name = i.Name, children = {} }
		for class, names in wanted do
			if i:IsA(class) then for _, n in names do node[n] = value(i[n]) end end
		end
		for _, c in i:GetChildren() do table.insert(node.children, walk(c)) end
		return node
	end
	fs.writeFile(path, serde.encode("json", walk(E.gui)))
end
local dumps = process.args[2]

-- Joining
expect(player:GetAttribute("Stage") == 1, "a new player starts on stage 1")
expect(near(E.root().__Position, pads[1].__Position, 5), "a new player spawns on the first checkpoint")
expect(E.root().CollisionGroup == "Runners", "players pass through each other")
expect(player:GetAttribute("RunStart") == nil, "the timer waits on the start pad")
expect(E.game:GetService("TextChatService") ~= nil, "chat service exists")
if dumps then dump(dumps .. "/hud.json") end

-- Moving parts move, and carry a matching velocity
local mover = E.tagged("Mover")[1]
local before = mover.CFrame.Position
local velocity = mover.__AssemblyLinearVelocity
E.step(1 / 60)
expect(near((mover.CFrame.Position - before) * 60, velocity, 0.6), "platforms carry players at the speed they move")

-- Leaving the pad starts the timer; falling puts you back at once
E.root().CFrame = pads[1].CFrame * roblox.CFrame.new(0, 3, -18)
E.step(0.3)
expect(player:GetAttribute("RunStart") ~= nil, "leaving the first pad starts the timer")
E.root().CFrame = E.root().CFrame + Vector3.new(0, -60, 0)
E.step(0.1)
expect(near(E.root().__Position, pads[1].__Position, 5), "a fall returns the player to the checkpoint")
expect(player:GetAttribute("Falls") == 1, "the fall is counted once")
expect(table.find(E.rumbled, "FallRumble") ~= nil, "the controller rumbles on a fall")

-- A made-up win on an ordinary stage does nothing
E.game:GetService("ReplicatedStorage").Remotes.BossBeaten:FireServer()
E.step(0.1)
expect(player:GetAttribute("Beaten") == 0, "a boss win only counts on a boss level")

-- Skipping ahead does nothing
stand(5)
E.step(2)
expect(player:GetAttribute("Stage") == 1, "checkpoints cannot be skipped")

-- Every hazard on the course sends you back
for _, hazard in E.tagged("Hazard") do
	if hazard:HasTag("Jet") then -- wait for it to go off
		local waited = 0
		while hazard.Transparency == 1 and waited < 400 do E.step(1 / 60); waited += 1 end
	end
	stand(1)
	E.step(0.3)
	local falls = player:GetAttribute("Falls")
	-- Touch near an end, since the middle of a sweeper is its hub.
	E.step(1 / 60, function() E.root().CFrame = roblox.CFrame.new((hazard.CFrame * roblox.CFrame.new(hazard.Size.X * 0.3, 0, 0)).Position) end)
	E.step(0.05)
	expect(player:GetAttribute("Falls") == falls + 1, "hazard " .. hazard.Parent.Name .. "/" .. hazard.Name .. " works")
end

-- Bouncers launch
for _, bouncer in E.tagged("Bouncer") do
	stand(1)
	E.step(0.3)
	E.root().__AssemblyLinearVelocity = Vector3.new(0, -5, 0)
	E.step(1 / 60, function() E.root().CFrame = roblox.CFrame.new(bouncer.CFrame.Position + Vector3.new(1, 3.5, 0)) end)
	expect(E.root().__AssemblyLinearVelocity.Y > 70, "bouncer in " .. bouncer.Parent.Name .. " launches")
	E.root().__AssemblyLinearVelocity = Vector3.zero
end

-- Crumbling platforms fall away, then return
local tile = E.tagged("Crumble")[1]
local function onTile() E.root().CFrame = roblox.CFrame.new(tile.CFrame.Position + Vector3.new(0, 3.5, 0)) end
stand(1)
E.step(0.3)
E.step(0.5, onTile)
expect(tile.CanCollide, "a crumbling platform holds at first")
E.step(0.5, onTile)
expect(not tile.CanCollide, "then it gives way")
stand(1)
E.step(3)
expect(tile.CanCollide and tile.Transparency == 0, "and comes back")

-- Controller: menu
E.press(Enum.KeyCode.ButtonY)
local gui = E.game:GetService("GuiService")
expect(gui.__SelectedObject and gui.__SelectedObject.Text == "Keep playing", "Y opens the menu with the first button selected")
expect(not E.controls, "the character stands still while the menu is open")
if dumps then dump(dumps .. "/menu.json") end
E.press(Enum.KeyCode.ButtonB)
expect(gui.__SelectedObject == nil and E.controls, "B closes the menu and gives control back")
E.press(Enum.KeyCode.ButtonY)
local vibration = find("Controller vibration: on", "TextButton")
E.event(vibration, "Activated"):Fire()
E.step(0.1)
expect(vibration.Text == "Controller vibration: off", "vibration can be turned off")
local music = find("Music: on", "TextButton")
E.event(music, "Activated"):Fire()
E.step(0.1)
E.press(Enum.KeyCode.ButtonB)
E.step(0.1)
E.press(Enum.KeyCode.ButtonY)
expect(music.Text == "Music: off" and E.game:GetService("SoundService").Deck1.Volume == 0 and E.game:GetService("SoundService").Deck2.Volume == 0, "the music can be turned off")
local songsBefore = #E.songs
E.event(find("Next song", "TextButton"), "Activated"):Fire()
E.step(0.1)
expect(#E.songs == songsBefore + 1, "Next song puts another one on")
expect(E.game:GetService("StarterGui").__Backpack == false, "Roblox's item bar is out of the way of the bumpers")
local rumbles = #E.rumbled
E.press(Enum.KeyCode.ButtonY)
E.press(Enum.KeyCode.ButtonY)
expect(#E.rumbled == rumbles, "and then nothing rumbles")
E.press(Enum.KeyCode.ButtonB)

-- X returns to the checkpoint without counting a fall
local falls = player:GetAttribute("Falls")
E.root().CFrame = pads[1].CFrame * roblox.CFrame.new(0, 3, -20)
E.step(0.3)
E.press(Enum.KeyCode.ButtonX)
E.step(0.1)
expect(near(E.root().__Position, pads[1].__Position, 5) and player:GetAttribute("Falls") == falls, "X goes back to the checkpoint")

-- Too fast to be real
stand(2)
E.step(0.2)
local early = player:GetAttribute("Stage")
expect(early <= 2, "stages advance one at a time")

-- Run the course
for stage = early + 1, 12 do
	E.step(6)
	passBoss(stage - 1)
	stand(stage)
	E.step(0.3)
	expect(player:GetAttribute("Stage") == stage, "reached stage " .. stage)
	expect((E.player.__Character:FindFirstChild("Draco") ~= nil) == (stage >= 3), "the Draco is in hand from stage 3 (now " .. stage .. ")")
end
if dumps then
	E.step(5)
	dump(dumps .. "/unlock.json")
	E.root().CFrame = pads[12].CFrame * roblox.CFrame.new(0, 3, -30)
	E.step(6)
	dump(dumps .. "/boss.json")
	stand(12)
	E.step(0.5)
end

-- Reset through Roblox's own menu
local spawns = E.spawns
E.player.__Character.Humanoid.__Health = 0
E.event(E.player.__Character.Humanoid, "Died"):Fire()
E.step(2)
expect(E.player.__Character:FindFirstChild("Draco") ~= nil, "a new character is handed the Draco again")
expect(E.spawns == spawns + 1 and near(E.root().__Position, pads[12].__Position, 5), "resetting respawns at the checkpoint")

-- A character that vanishes is replaced
E.root():Destroy()
E.step(6)
expect(E.root() and near(E.root().__Position, pads[12].__Position, 5), "a lost character is replaced")

-- Leave and come back mid run
local saved
E.leave()
E.step(0.5)
saved = saves.PlayerProgress_v1.player_42
expect(saved.stage == 12 and saved.elapsed > 60 and saved.vibration == false and saved.music == false, "leaving saves the run and the settings")

E = newEngine(PLACE, saves)
E.startServer()
E.join(42, "Tester")
E.step(0.5)
E.startClient()
E.step(1)
player = E.player
pads = {}
for _, pad in E.tagged("Checkpoint") do pads[pad:GetAttribute("Stage")] = pad end
expect(player:GetAttribute("Stage") == 12 and near(E.root().__Position, pads[12].__Position, 5), "coming back resumes at stage 12")
local resumed = 1.79e9 + E.now - player:GetAttribute("RunStart")
expect(resumed >= saved.elapsed and resumed < saved.elapsed + 3, "with the timer where it was")

for stage = 13, 49 do
	E.step(stage > 30 and 14 or 8)
	passBoss(stage - 1)
	stand(stage)
	E.step(0.3)
	expect(player:GetAttribute("Stage") == stage, "reached stage " .. stage)
	local character = E.player.__Character
	expect((character:FindFirstChild("DracoLeft") ~= nil) == (stage < 49), "a second Draco from stage 13 until the finish (now " .. stage .. ")")
	if stage == 24 or stage == 25 then
		expect((character.Draco.Receiver.Color.B < 0.25) == (stage == 25), "they turn gold at stage 25 (now " .. stage .. ")")
	end
end
E.step(2)
gui = E.game:GetService("GuiService")
expect(gui.__SelectedObject and gui.__SelectedObject.Text == "Run it again", "the finish screen opens, ready for a controller")
expect(player:GetAttribute("Wins") == 1 and player:GetAttribute("BestTime") > 100, "the win and best time are recorded")
expect(saves.FastestRuns_v3["42"] == math.floor(player:GetAttribute("BestTime") * 1000 + 0.5), "the time is on the leaderboard")
expect(E.confetti > 0, "confetti falls")
local shown = false
for _, board in E.tagged("Leaderboard") do
	for _, d in board:GetDescendants() do
		if d:IsA("TextLabel") and d.Text == "Tester" then shown = true end
	end
end
expect(shown, "the board shows the player's name")
if dumps then dump(dumps .. "/finish.json") end

-- Run it again: back to the start with a clean, stopped timer
E.event(gui.__SelectedObject, "Activated"):Fire()
E.step(0.5)
expect(player:GetAttribute("Stage") == 1 and near(E.root().__Position, pads[1].__Position, 5), "run it again returns to the start")
expect(player:GetAttribute("RunStart") == nil and player:GetAttribute("RunTime") == 0, "and the timer waits at zero")
expect(player:GetAttribute("BestTime") > 100, "the best time survives a restart")

-- Data stores down: still playable, and the old save is untouched
local copy = serde.encode("json", saves.PlayerProgress_v1)
E = newEngine(PLACE, saves)
E.storeDown = true
E.startServer()
E.join(42, "Tester")
E.step(8)
E.startClient()
E.step(1)
expect(E.player:GetAttribute("Stage") == 1 and E.root(), "the game still works when saving is down")
expect(E.player:GetAttribute("Saving") == false, "and says so")
E.storeDown = false
E.leave()
E.step(0.5)
expect(serde.encode("json", saves.PlayerProgress_v1) == copy, "a failed load never overwrites a save")

-- Saves from the 20-stage and 24-stage courses move to the same place on this one
for _, move in { { nil, 1, 1 }, { nil, 5, 5 }, { nil, 6, 19 }, { nil, 12, 32 }, { nil, 20, 41 }, { nil, 21, 43 }, { 2, 6, 6 }, { 2, 7, 19 }, { 2, 24, 42 }, { 2, 25, 43 }, { 3, 12, 12 }, { 3, 13, 19 }, { 3, 18, 24 }, { 3, 19, 31 }, { 3, 37, 49 } } do
	local course, old, new = move[1], move[2], move[3]
	E = newEngine(PLACE, { PlayerProgress_v1 = { player_9 = { stage = old, elapsed = 50, best = 90, wins = 1, course = course } } })
	E.startServer()
	E.join(9, "Early")
	E.step(0.5)
	expect(E.player:GetAttribute("Stage") == new, "stage " .. old .. " of course " .. (course or 1) .. " becomes " .. new)
	expect(E.player:GetAttribute("BestTime") == nil and E.player:GetAttribute("Wins") == 1, "old times are dropped, wins are kept")
end

-- Studio before publishing: no data stores at all. Also a phone screen.
E = newEngine(PLACE, {})
E.unpublished = true
E.screen = roblox.Vector2.new(844, 332)
E.game:GetService("GuiService").__ViewportDisplaySize = Enum.DisplaySize.Small
E.game:GetService("UserInputService").__PreferredInput = Enum.PreferredInput.Touch
E.startServer()
E.join(7, "Phone")
E.step(0.5)
E.startClient()
E.step(1)
expect(E.root() ~= nil, "the game runs in Studio before it is published")
expect(not E.gui.Hud.Root.Prompts.Fire.Visible, "no fire button before the Draco is unlocked")

-- Touch buttons for the powers
E = newEngine(PLACE, { PlayerProgress_v1 = { player_7 = { stage = 14, elapsed = 50, course = 4, hero = "Own" } } })
E.screen = roblox.Vector2.new(844, 332)
E.game:GetService("GuiService").__ViewportDisplaySize = Enum.DisplaySize.Small
E.game:GetService("UserInputService").__PreferredInput = Enum.PreferredInput.Touch
E.startServer()
E.join(7, "Phone")
E.step(0.5)
E.startClient()
E.step(1)
local prompts = E.gui.Hud.Root.Prompts
expect(prompts.Fire.Visible and prompts.Shield.Visible and prompts.Nova.Visible, "a returning player still has their powers")
local function count(name)
	local n = 0
	for _, played in E.played do if played == name then n += 1 end end
	return n
end
E.event(prompts.Fire, "MouseButton1Down"):Fire()
E.step(2)
E.event(prompts.Fire, "MouseButton1Up"):Fire()
local thrown = count("Shoot")
expect(thrown >= 14 and thrown <= 20, "holding the fire button sprays (" .. thrown .. " shots in 2 s)")
expect(E.player.__Character.RightUpperArm.RightShoulder.__Transform ~= roblox.CFrame.new(), "and the arm comes up to aim")
E.step(1)
expect(count("Shoot") == thrown, "and letting go stops")
E.event(prompts.Shield, "Activated"):Fire()
E.step(0.1)
expect(E.workspace.Fight.Bubble.Transparency == 0, "the shield button raises the shield")
E.event(prompts.Shield, "Activated"):Fire()
E.step(3)
expect(E.workspace.Fight.Bubble.Transparency == 1 and count("Shield") == 1, "which drops again and has to recharge")
if dumps then
	dump(dumps .. "/phone.json")
end

print(string.format("All %d checks passed.", passed))
