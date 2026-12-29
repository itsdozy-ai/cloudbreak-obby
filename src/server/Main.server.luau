--!strict
-- Runs the game on the server: the land, who is playing as whom, and saving.
-- The story itself plays on each player's own device.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Ground = require(script.Parent.Ground)
local Models = require(script.Parent.Models)
local Profiles = require(script.Parent.Profiles)
local Wardrobe = require(script.Parent.Wardrobe)

local WALKERS = "Walkers"
local SETTINGS = { Music = "music", Voices = "voices", Vibration = "vibration" }

type Session = { profile: Profiles.Profile, spawning: boolean, lastHero: number, runSince: number?, ran: number?, ranAt: number, escapes: IntValue }

local sessions: { [Player]: Session } = {}
local landReady = false

Players.CharacterAutoLoads = false

-- Players pass through each other, so nobody can block the pier.
PhysicsService:RegisterCollisionGroup(WALKERS)
PhysicsService:CollisionGroupSetCollidable(WALKERS, WALKERS, false)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = remotes
	return event
end
local setHero, setSetting = remote("SetHero"), remote("SetSetting")
local runStarted, escaped, home = remote("RunStarted"), remote("Escaped"), remote("Home")
remotes.Parent = ReplicatedStorage

local function onCharacter(character: Model)
	local function add(item: Instance)
		if item:IsA("BasePart") then
			item.CollisionGroup = WALKERS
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
	while not landReady do
		task.wait(0.1)
	end
	local hero = session.profile.hero
	player.RespawnLocation = (workspace :: any).Map.Start
	local ok, problem = pcall(Wardrobe.load, player, hero)
	if not ok then
		warn("Could not spawn", player.Name, problem)
	end
	session.spawning = false
	if sessions[player] ~= session then
		return
	end
	if session.profile.hero ~= hero then
		spawnPlayer(player) -- picked somebody else in the meantime
		return
	end
	local character = player.Character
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

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(onCharacter)
	local profile = Profiles.load(player.UserId)
	if not player:IsDescendantOf(Players) then
		return
	end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local escapes = Instance.new("IntValue")
	escapes.Name = "Escapes"
	escapes.Value = profile.escapes
	escapes.Parent = leaderstats
	leaderstats.Parent = player
	sessions[player] = { profile = profile, spawning = false, lastHero = -10, runSince = nil, ran = nil, ranAt = 0, escapes = escapes }
	for name, field in SETTINGS do
		player:SetAttribute(name, (profile :: any)[field])
	end
	player:SetAttribute("Escapes", profile.escapes)
	player:SetAttribute("Hero", profile.hero)
	player:SetAttribute("Ready", true)
	spawnPlayer(player)
end

setHero.OnServerEvent:Connect(function(player, name)
	local session = sessions[player]
	if not session or type(name) ~= "string" or not Wardrobe.has(name) or os.clock() - session.lastHero < 1 or session.profile.hero == name then
		return
	end
	session.lastHero = os.clock()
	session.profile.hero = name
	player:SetAttribute("Hero", name)
	spawnPlayer(player)
end)

setSetting.OnServerEvent:Connect(function(player, name, on)
	local session = sessions[player]
	local field = type(name) == "string" and (SETTINGS :: any)[name]
	if session and field and type(on) == "boolean" then
		(session.profile :: any)[field] = on
		player:SetAttribute(name, on)
	end
end)

runStarted.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if session then
		session.runSince = os.clock()
	end
end)

escaped.OnServerEvent:Connect(function(player, seconds)
	local session = sessions[player]
	if not session or not session.runSince or type(seconds) ~= "number" or seconds ~= seconds then
		return
	end
	local took = os.clock() - session.runSince
	session.runSince = nil
	if took < Config.Chase.Quickest then
		return -- nobody gets there that fast
	end
	session.ran, session.ranAt = math.max(seconds, took - 5), os.clock()
end)

-- It counts once they are over the tracks and away.
home.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session or not session.ran or os.clock() - session.ranAt < Config.Chase.Quickest then
		return
	end
	local profile = session.profile
	profile.escapes += 1
	profile.best = math.min(profile.best or math.huge, session.ran)
	session.ran = nil
	session.escapes.Value = profile.escapes
	player:SetAttribute("Escapes", profile.escapes)
	Profiles.save(player.UserId, profile)
end)

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	sessions[player] = nil
	if session then
		Profiles.save(player.UserId, session.profile)
	end
end)
game:BindToClose(function()
	local left = 0
	for player, session in sessions do
		left += 1
		task.spawn(function()
			Profiles.save(player.UserId, session.profile)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait(0.1)
	end
end)

task.spawn(Models.load, (workspace :: any).Map)
local ok, problem = pcall(Ground.build)
if not ok then
	warn("The land did not finish", problem)
end
landReady = true

-- The road out of town is only needed later on, so nobody waits for it.
task.spawn(function()
	local fine, why = pcall(Ground.highway)
	if not fine then
		warn("The road out of town did not finish", why)
	end
end)

-- Nobody should be without a character for long.
while true do
	task.wait(3)
	for player, session in sessions do
		if not player.Character and not session.spawning then
			task.spawn(spawnPlayer, player)
		end
	end
end
