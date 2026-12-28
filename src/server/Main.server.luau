--!strict
-- Runs the game on the server: spawning, checkpoints, run times and saving.
-- The server decides which checkpoint a player has reached. Falling and the
-- moving platforms run on each player's own device, so they feel instant.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Powers = require(ReplicatedStorage.Shared.Powers)
local Armory = require(script.Parent.Armory)
local Leaderboard = require(script.Parent.Leaderboard)
local Profiles = require(script.Parent.Profiles)
local Wardrobe = require(script.Parent.Wardrobe)

local FINISH = Config.StageCount + 1
local RUNNERS = "Runners"

type Session = {
	profile: Profiles.Profile,
	clock: number?, -- os.clock() when the timer last started, nil while stopped
	ready: boolean, -- seen standing on the first checkpoint, so leaving it starts the timer
	reachedAt: number, -- os.clock() when the current checkpoint was reached
	spawning: boolean,
	missingSince: number?,
	lastRestart: number,
	lastFall: number,
	lastHero: number,
	beaten: number, -- the boss stage whose bridge is open, or 0
	stat: IntValue,
	wins: IntValue,
}

local sessions: { [Player]: Session } = {}
local pads: { [number]: SpawnLocation } = {}

Players.CharacterAutoLoads = false

for _, pad in CollectionService:GetTagged("Checkpoint") do
	pads[pad:GetAttribute("Stage") :: number] = pad :: SpawnLocation
end

-- Players pass through each other, so nobody can be pushed off a platform.
PhysicsService:RegisterCollisionGroup(RUNNERS)
PhysicsService:CollisionGroupSetCollidable(RUNNERS, RUNNERS, false)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end
local restartRun = remote("RestartRun")
local fell = remote("Fell")
local bossBeaten = remote("BossBeaten")
local setSetting = remote("SetSetting")
local setHero = remote("SetHero")
remotes.Parent = ReplicatedStorage

local function elapsed(session: Session): number
	local running = if session.clock then os.clock() - session.clock else 0
	return session.profile.elapsed + running
end

local function stopClock(session: Session)
	session.profile.elapsed = elapsed(session)
	session.clock = nil
end

-- The client draws the HUD from these attributes, so there is nothing to sync.
local function publish(player: Player, session: Session)
	local profile = session.profile
	player:SetAttribute("Falls", profile.runFalls)
	player:SetAttribute("Wins", profile.wins)
	player:SetAttribute("BestTime", profile.best)
	player:SetAttribute("RunTime", profile.elapsed)
	player:SetAttribute("RunStart", if session.clock then workspace:GetServerTimeNow() - elapsed(session) else nil)
	player:SetAttribute("Beaten", session.beaten)
	player:SetAttribute("Stage", profile.stage) -- last: clients react to this one
	session.stat.Value = math.min(profile.stage, Config.StageCount)
	session.wins.Value = profile.wins
	player.RespawnLocation = pads[profile.stage]
	Armory.equip(player.Character, profile.stage)
end

local function onCharacter(character: Model)
	local function add(item: Instance)
		if item:IsA("BasePart") then
			item.CollisionGroup = RUNNERS
		end
	end
	character.DescendantAdded:Connect(add)
	for _, item in character:GetDescendants() do
		add(item)
	end
end

local function spawnPlayer(player: Player): ()
	local session = sessions[player]
	if not session or session.spawning then
		return
	end
	session.spawning = true
	session.missingSince = nil
	local hero = session.profile.hero
	local ok, problem = pcall(Wardrobe.load, player, hero)
	if not ok then
		warn("Could not spawn", player.Name, problem)
	end
	session.spawning = false
	if sessions[player] == session and session.profile.hero ~= hero then
		spawnPlayer(player) -- picked somebody else in the meantime
		return
	end
	local character = player.Character
	Armory.equip(character, session.profile.stage)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(function()
			task.wait(1)
			if player.Character == character then
				spawnPlayer(player)
			end
		end)
	end
end

local function advance(player: Player, session: Session)
	local profile = session.profile
	profile.stage += 1
	session.reachedAt = os.clock()
	session.beaten = 0
	if profile.stage == FINISH then
		stopClock(session)
		profile.wins += 1
		local finalTime = profile.elapsed
		if not profile.best or finalTime < profile.best then
			profile.best = finalTime
		end
		task.spawn(function()
			Leaderboard.submit(player.UserId, finalTime)
			Profiles.save(player.UserId, profile)
		end)
	end
	publish(player, session)
end

local function check(player: Player, session: Session)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		-- Safety net: a character that vanished without dying gets a new one.
		local since = session.missingSince or os.clock()
		session.missingSince = since
		if os.clock() - since > 4 then
			spawnPlayer(player)
		end
		return
	end
	session.missingSince = nil

	local profile = session.profile
	if profile.stage == FINISH then
		return
	end
	local pad = pads[profile.stage]

	-- The timer waits until the player leaves the first checkpoint.
	if not session.clock then
		local away = (root.Position - pad.Position) * Vector3.new(1, 0, 1)
		if away.Magnitude <= Config.CheckpointRadius then
			session.ready = true
		elseif session.ready then
			session.ready = false
			session.clock = os.clock()
			session.reachedAt = os.clock()
			publish(player, session)
		end
		return
	end

	local nextPad = pads[profile.stage + 1]
	local offset = root.Position - nextPad.Position
	local flat = (offset * Vector3.new(1, 0, 1)).Magnitude
	if flat <= Config.CheckpointRadius and offset.Y > -1 and offset.Y < Config.CheckpointHeight then
		local quickest = (pad:GetAttribute("Length") :: number) / Config.MaxAverageSpeed
		local bridgeOpen = not Config.Bosses[profile.stage] or session.beaten == profile.stage
		if bridgeOpen and os.clock() - session.reachedAt >= quickest then
			advance(player, session)
		end
	end
end

local function stat(name: string, parent: Instance): IntValue
	local value = Instance.new("IntValue")
	value.Name = name
	value.Parent = parent
	return value
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(onCharacter)
	local profile = Profiles.load(player.UserId)
	if not player:IsDescendantOf(Players) then
		return
	end

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local session: Session = {
		profile = profile,
		clock = nil,
		ready = false,
		reachedAt = os.clock(),
		spawning = false,
		missingSince = nil,
		lastRestart = 0,
		lastFall = 0,
		lastHero = -10,
		beaten = 0,
		stat = stat("Stage", leaderstats),
		wins = stat("Wins", leaderstats),
	}
	leaderstats.Parent = player

	if profile.stage == 1 then
		profile.elapsed = 0
		profile.runFalls = 0
	elseif profile.stage < FINISH then
		session.clock = os.clock() -- picking up a run that was already going
	end
	sessions[player] = session
	player:SetAttribute("Vibration", profile.vibration)
	player:SetAttribute("Music", profile.music)
	player:SetAttribute("Saving", profile.canSave)
	player:SetAttribute("Hero", profile.hero) -- nil until they pick
	publish(player, session)
	spawnPlayer(player)
end

local function save(player: Player, session: Session)
	local profile = table.clone(session.profile)
	profile.elapsed = elapsed(session)
	Profiles.save(player.UserId, profile)
end

restartRun.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session or os.clock() - session.lastRestart < 1 then
		return
	end
	session.lastRestart = os.clock()
	session.clock = nil
	session.ready = false
	session.reachedAt = os.clock()
	session.profile.stage = 1
	session.profile.elapsed = 0
	session.profile.runFalls = 0
	session.beaten = 0
	publish(player, session)
end)

fell.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session or os.clock() - session.lastFall < 0.2 then
		return
	end
	session.lastFall = os.clock()
	session.profile.falls += 1
	if session.profile.stage < FINISH then
		session.profile.runFalls += 1
		player:SetAttribute("Falls", session.profile.runFalls)
	end
end)

-- Fights run on the player's device. The server checks one was possible in the
-- time, then lets that player use the bridge.
bossBeaten.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session then
		return
	end
	local stage = session.profile.stage
	if Config.Bosses[stage] and session.beaten ~= stage and os.clock() - session.reachedAt >= Powers.quickest(stage) then
		session.beaten = stage
		player:SetAttribute("Beaten", stage)
	end
end)

setSetting.OnServerEvent:Connect(function(player, name, enabled)
	local session = sessions[player]
	if not session or type(enabled) ~= "boolean" then
		return
	end
	if name == "Vibration" then
		session.profile.vibration = enabled
	elseif name == "Music" then
		session.profile.music = enabled
	else
		return
	end
	player:SetAttribute(name, enabled)
end)

-- Playing as somebody else means a fresh body at the same checkpoint.
setHero.OnServerEvent:Connect(function(player, name)
	local session = sessions[player]
	if not session or type(name) ~= "string" or not Wardrobe.has(name) or os.clock() - session.lastHero < 1 then
		return
	end
	local old = session.profile.hero or Wardrobe.Own
	session.lastHero = os.clock()
	session.profile.hero = name
	player:SetAttribute("Hero", name)
	if old ~= name then
		spawnPlayer(player)
	end
end)

Leaderboard.start()

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	sessions[player] = nil
	if session then
		save(player, session)
	end
end)

game:BindToClose(function()
	local waiting = 0
	for player, session in sessions do
		waiting += 1
		task.spawn(function()
			save(player, session)
			waiting -= 1
		end)
	end
	local deadline = os.clock() + 25
	while waiting > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

local sinceCheck, sinceSave = 0, 0
RunService.Heartbeat:Connect(function(delta)
	sinceCheck += delta
	sinceSave += delta
	if sinceCheck >= 0.1 then
		sinceCheck = 0
		for player, session in sessions do
			check(player, session)
		end
	end
	if sinceSave >= Config.AutosaveSeconds then
		sinceSave = 0
		for player, session in sessions do
			task.spawn(save, player, session)
		end
	end
end)
