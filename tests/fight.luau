-- Plays the fights with Mr. Grumbley through the real scripts with a simulated player
-- who runs, jumps and aims. Give stage numbers to check only those.

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local newEngine = require("./fake-engine")

local Vector3, CFrame, Enum = roblox.Vector3, roblox.CFrame, roblox.Enum
local PLACE = "Cloudbreak Obby.rbxl"
local FLAT = Vector3.new(1, 0, 1)
local JUMP = math.sqrt(2 * 196.2 * 7.2)

local function begin(stage)
	local E = newEngine(PLACE, { PlayerProgress_v1 = { player_1 = { stage = stage, elapsed = 100, course = 4, hero = "Own" } } })
	E.startServer()
	E.join(1, "Fighter")
	E.step(0.5)
	E.startClient()
	E.step(1)
	local pads, arena = {}, nil
	for _, pad in E.tagged("Checkpoint") do pads[pad:GetAttribute("Stage")] = pad end
	for _, part in E.tagged("Arena") do
		if part:GetAttribute("Stage") == stage then arena = part end
	end
	E.hearts = function()
		local row, full = E.gui.Hud.Root.Hearts, 0
		if not row.Visible then return nil end
		for _, shape in row:GetChildren() do
			if shape:IsA("Frame") and shape.BackgroundColor3.R > 0.9 then full += 1 end
		end
		return full / 3
	end
	return E, pads, arena, E.tagged("Villain")[1]
end

local function lasersIn(E)
	local list = {}
	for _, part in E.workspace.Fight:GetChildren() do
		if part.Name == "Laser" and part.Transparency == 0 then table.insert(list, part) end
	end
	return list
end

-- Nova goes off whenever it is ready, as a player would. style.moves: keep running. style.jumps: jump the sweeps. style.aim: how far
-- off the aim wobbles, in degrees. style.shield: use the shield.
local function fight(stage, style, limit)
	local E, pads, arena, plane = begin(stage)
	local centre = arena.CFrame.Position + Vector3.new(0, 1, 0)
	local at, height, rise = centre + Vector3.new(0, 0, 8), 0, 0
	local started, lost, sent, hearts, angle = E.now, 0, 0, 3, 0
	local seen = { shots = 0, sweeps = 0, highest = 0 }
	E.press(Enum.KeyCode.ButtonR2)
	while E.player:GetAttribute("Beaten") ~= stage and E.now - started < limit do
		E.step(1 / 60, function()
			local root = E.root()
			if (root.CFrame.Position - pads[stage].CFrame.Position).Magnitude < 5 and E.now - started > 1 then
				-- Sent back: run over to the arena again.
				if hearts ~= 3 then sent += 1 end
				hearts, height, rise = 3, 0, 0
			end
			local dt = 1 / 60
			if style.moves then
				angle += dt * 15 / 8
				at = centre + Vector3.new(math.cos(angle) * 8, 0, math.sin(angle) * 8)
			end
			local lasers = lasersIn(E)
			for _, laser in lasers do
				if laser.Size.X > 10 then
					seen.sweeps += 1
					local gap = math.abs(laser.CFrame:PointToObjectSpace(at + Vector3.new(0, laser.CFrame.Position.Y - at.Y, 0)).Z)
					if style.jumps and gap < 4.5 and height == 0 then rise = JUMP end
				end
			end
			seen.highest = math.max(seen.highest, #lasers)
			if rise ~= 0 or height > 0 then
				height += rise * dt
				rise -= 196.2 * dt
				if height <= 0 then height, rise = 0, 0 end
			end
			root.CFrame = CFrame.new(at + Vector3.new(0, 3 + height, 0))
			if plane.Parent then
				local eye = root.CFrame.Position + Vector3.new(0, 3, 0)
				local wobble = CFrame.Angles(math.rad(style.aim) * math.sin(E.now * 1.7), math.rad(style.aim) * math.sin(E.now * 1.1), 0)
				E.camera.CFrame = CFrame.lookAt(eye, plane.Fuselage.CFrame.Position) * wobble
			end
			if style.shield and #lasers > 0 then E.press(Enum.KeyCode.ButtonL2) end
			if style.nova then E.press(Enum.KeyCode.ButtonR1) end
		end)
		local now = E.hearts()
		if now and now < hearts then
			lost += hearts - now
			hearts = now
		elseif now and now > hearts then
			if hearts < 3 then sent += 1; lost += hearts end
			hearts = now
		end
	end
	return { won = E.player:GetAttribute("Beaten") == stage, time = E.now - started, lost = lost, sent = sent, seen = seen, E = E, pads = pads }
end

local failed = false
local function expect(ok, what)
	print((ok and "  ok      " or "  FAILED  ") .. what)
	if not ok then failed = true end
end

local function roam()
	-- An ordinary stage without other hazards: he turns up at stage 3, shoots slowly, and can be chased off.
	local E = begin(2)
	expect(E.hearts() == nil and E.tagged("Villain")[1].Parent == nil, "no Mr. Grumbley on stage 2")
	local pads, plane
	E, pads, _, plane = begin(3)
	expect(plane.Parent ~= nil and E.hearts() == 3, "he is there on stage 3, and the player has three hearts")
	E.step(12)
	expect(#lasersIn(E) == 0 and E.hearts() == 3, "he never shoots at someone on a checkpoint")
	local spot = CFrame.new((pads[3].CFrame * CFrame.new(0, 4, -50)).Position)
	local waited = E.now
	E.step(12, function() E.root().CFrame = spot end)
	expect(E.hearts() < 3 or table.find(E.played, "Fall"), "standing still in the open gets you hit")
	local falls = E.player:GetAttribute("Falls")
	E.step(20, function() E.root().CFrame = spot end)
	expect(E.player:GetAttribute("Falls") > falls, "three hits send you to the checkpoint")
	-- Run up and down instead, without even trying to dodge.
	local E2, pads2 = begin(3)
	local least = 3
	local start = E2.now
	E2.step(40, function()
		local t = E2.now - start
		E2.root().CFrame = CFrame.new((pads2[3].CFrame * CFrame.new(0, 4, -50 + math.abs(((t * 15) % 60) - 30) - 15)).Position)
		least = math.min(least, E2.hearts())
	end)
	expect(least >= 1 and E2.player:GetAttribute("Falls") == 0, "a player who just keeps running lasts 40 s with hearts to spare (lowest: " .. least .. ")")
	-- Shoot him down.
	local E3, pads3, _, plane3 = begin(3)
	E3.press(Enum.KeyCode.ButtonR2)
	local hidden = 0
	E3.step(14, function()
		E3.root().CFrame = CFrame.new((pads3[3].CFrame * CFrame.new(0, 4, -40)).Position)
		if plane3.Parent then E3.camera.CFrame = CFrame.lookAt(E3.root().CFrame.Position, plane3.Fuselage.CFrame.Position) else hidden += 1 end
	end)
	E3.press(Enum.KeyCode.ButtonR2, Enum.UserInputState.End)
	expect(table.find(E3.played, "Hit") and hidden > 120, "enough hits chase him off")
	E3.step(22)
	expect(plane3.Parent ~= nil, "and he comes back later")
	-- A menu freezes the fight.
	E3.root().CFrame = CFrame.new((pads3[3].CFrame * CFrame.new(0, 4, -40)).Position)
	E3.step(1)
	E3.press(Enum.KeyCode.ButtonY)
	local before, count = plane3.Fuselage.CFrame.Position, #E3.played
	E3.step(10)
	expect((plane3.Fuselage.CFrame.Position - before).Magnitude < 0.01, "he waits while the menu is open")
end

local function bossFight(stage)
	print("Boss on stage " .. stage)
	local good = fight(stage, { moves = true, jumps = true, aim = 26, shield = stage > 6, nova = true }, 150)
	expect(good.won, string.format("a player who dodges wins: %.0f s, %d hearts lost, sent back %d times", good.time, good.lost, good.sent))
	expect(good.time > 9, "and it is not over in a flash")
	-- Through the bridge to the next checkpoint.
	local E = good.E
	local power = ({ [6] = "Bubble Shield", [12] = "Double Draco", [18] = "Mirror Shield", [24] = "The Katana", [30] = "Gold Dracos", [36] = "Drum Mags" })[stage]
	if good.won then
		E.step(1)
		E.root().CFrame = good.pads[stage + 1].CFrame + Vector3.new(0, 3, 0)
		E.step(0.4)
		expect(E.player:GetAttribute("Stage") == stage + 1, "the next checkpoint counts after the fight")
		if power then
			local told = false
			for _, d in E.gui:GetDescendants() do
				if d:IsA("TextLabel") and string.find(d.Text, power .. " unlocked", 1, true) then told = true end
			end
			expect(told, power .. " is handed over there")
		end
		E.step(6)
	end
	if stage >= 12 then expect(table.find(E.played, "Kablam") ~= nil and (E.sparks or 0) > 100, "with plenty of sparks and a big finish") end
	expect(#good.E.warnings == 0, "no warnings")
	-- Last, because starting another engine retires the one before.
	local still = fight(stage, { moves = false, jumps = false, aim = 60 }, 45)
	expect(still.sent > 0 or still.lost >= 3, string.format("standing still gets punished: %d hearts lost in 45 s", still.lost))
	expect(stage == 6 or good.seen.sweeps + still.seen.sweeps > 0, "sweeps turn up from the second boss on")
end

local function noShortcuts()
	local E, pads, arena, plane = begin(6)
	local function bar() return E.gui.Hud.Root.Boss.Visible, E.gui.Hud.Root.Boss.Health.Fill.Size.X.Scale end
	local function shootFrom(place, seconds)
		E.press(Enum.KeyCode.ButtonR2)
		E.step(seconds, function()
			E.root().CFrame = CFrame.new(place)
			if plane.Parent then E.camera.CFrame = CFrame.lookAt(place, plane.Fuselage.CFrame.Position) end
		end)
		E.press(Enum.KeyCode.ButtonR2, Enum.UserInputState.End)
	end
	local onPad = pads[6].CFrame.Position + Vector3.new(0, 3, 0)
	local inside = arena.CFrame.Position + Vector3.new(0, 4, 0)
	shootFrom(inside, 2)
	local shown, left = bar()
	expect(shown and left < 1 and left > 0, "shots from the arena wear the boss down")
	shootFrom(onPad, 8)
	E.step(1, function() E.root().CFrame = CFrame.new(onPad) end)
	shootFrom(inside, 1 / 60)
	local _, after = bar()
	expect(after == left and E.player:GetAttribute("Beaten") == 0, "shots from the safe checkpoint do nothing to him")
	E.player.__Character.Humanoid.__Health = 0
	E.event(E.player.__Character.Humanoid, "Died"):Fire()
	E.step(2)
	expect(not bar() and E.hearts() == 3, "resetting mid-fight counts as being sent back")
	shootFrom(inside, 1 / 60)
	local _, healed = bar()
	expect(healed > left, "and he gets some health back")
	-- The server ignores wins that come too quickly.
	E, pads = begin(5)
	E.root().CFrame = pads[5].CFrame * CFrame.new(0, 3, -30)
	E.step(4)
	E.root().CFrame = pads[6].CFrame + Vector3.new(0, 3, 0)
	E.step(0.3)
	expect(E.player:GetAttribute("Stage") == 6, "reached the boss")
	E.game:GetService("ReplicatedStorage").Remotes.BossBeaten:FireServer()
	E.step(0.2)
	expect(E.player:GetAttribute("Beaten") == 0, "a win one second in is refused")
end

if #process.args == 0 or process.args[1] == "roam" then
	roam()
	noShortcuts()
end
for _, stage in #process.args == 0 and { 6, 12, 18, 24, 30, 36, 42, 48 } or process.args do
	if tonumber(stage) then bossFight(tonumber(stage)) end
end
if failed then process.exit(1) end
