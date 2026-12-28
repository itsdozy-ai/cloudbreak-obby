--!strict
-- The numbers you are most likely to want to change.

local Config = {}

Config.StageCount = 24 -- the finish is checkpoint StageCount + 1

-- Checkpoints
Config.CheckpointRadius = 9.5
Config.CheckpointHeight = 9

-- Fastest believable average speed between checkpoints, in studs per second.
-- Players run at 16. Anything quicker than this is ignored as cheating.
Config.MaxAverageSpeed = 32

-- Saving
Config.SaveKey = "PlayerProgress_v1"
Config.BoardKey = "FastestRuns_v2" -- v2: the course with boss levels
Config.AutosaveSeconds = 120
Config.BoardRefreshSeconds = 90
Config.BoardSize = 10

-- Sounds that ship with Roblox. Swap in your own "rbxassetid://..." ids.
Config.Sounds = {
	Checkpoint = "rbxasset://sounds/electronicpingshort.wav",
	Fall = "rbxasset://sounds/uuhhh.mp3",
	Bounce = "rbxasset://sounds/action_jump.mp3",
	Select = "rbxasset://sounds/clickfast.wav",
	Finish = "rbxasset://sounds/victory.wav",
	-- From Roblox's own library, free to use in any Roblox game.
	Shoot = "rbxassetid://12222103", -- Rubber band sling shot
	Laser = "rbxassetid://9120221105", -- Toy Ray Gun 1
	Hurt = "rbxassetid://9113496949", -- Body Hit Comic 2
	Hit = "rbxassetid://12222124", -- Short spring sound
	Down = "rbxassetid://9119236749", -- Small Explosion 1
	Shield = "rbxassetid://9125646705", -- Magic Whooshes
	Reflect = "rbxassetid://9118168612", -- Ricochet Metal 1
	Power = "rbxassetid://9113867249", -- Synth Hits Bright 2
}

-- The concert. These tracks are from APM Music, which Roblox licenses for games.
Config.Music = {
	Volume = 0.3, -- 0 is silent, 1 is full
	Tracks = {
		{ Name = "Coolin", Id = "rbxassetid://9038910278", BeatsPerMinute = 90 },
		{ Name = "Fly High", Id = "rbxassetid://9043903560", BeatsPerMinute = 90 },
		{ Name = "Hot Flame", Id = "rbxassetid://9038913027", BeatsPerMinute = 120 },
	},
}

-- What players unlock on the way up, and the checkpoint that hands it over.
export type Power = { Key: string, Name: string, Stage: number, Hint: string }
Config.Powers = {
	{ Key = "Blaster", Name = "Acorn Blaster", Stage = 3, Hint = "Knock that squirrel out of the sky" },
	{ Key = "Shield", Name = "Bubble Shield", Stage = 7, Hint = "Pops lasers before they reach you" },
	{ Key = "Triple", Name = "Triple Acorns", Stage = 13, Hint = "Three acorns in every shot" },
	{ Key = "Mirror", Name = "Mirror Shield", Stage = 19, Hint = "Your shield sends lasers back at him" },
} :: { Power }

Config.Squirrel = {
	FirstStage = 3, -- he shows up here
	Hearts = 3,
	MercySeconds = 1.5, -- nothing hurts for this long after a hit
	LaserSpeed = 21, -- players run at 16
	Gaps = { 4.6, 4.2, 3.8, 3.4 }, -- seconds between shots in each zone
	ChargeSeconds = 0.8, -- his guns glow this long before a shot
	FirstShotDelay = 2.5,
	ChaseHits = 3, -- hits that chase him off, outside boss levels
	GoneSeconds = 22,
	HitRadius = 4.6,
	BossHeal = 0.2, -- share of his health he gets back when he sends you to the checkpoint
	AcornSpeed = 110,
	AcornCooldown = 0.45,
	AimHelp = 20, -- degrees; aim this close to him and the acorn goes his way
	ShieldRadius = 4.5,
	ShieldSeconds = 2.5,
	ShieldRecharge = 7,
	MirrorDamage = 3,
}

-- Boss levels, by stage number. Moves are Shot, Fan, Burst and Sweep.
export type Boss = { Name: string, Hits: number, Gap: number, LaserSpeed: number, Orbit: number, Moves: { string } }
Config.Bosses = {
	[6] = { Name = "Captain Acorn", Hits = 10, Gap = 2.6, LaserSpeed = 23, Orbit = 0.4, Moves = { "Shot" } },
	[12] = { Name = "Captain Acorn is back", Hits = 16, Gap = 2.7, LaserSpeed = 24, Orbit = 0.5, Moves = { "Shot", "Fan", "Shot", "Sweep" } },
	[18] = { Name = "Captain Acorn is furious", Hits = 40, Gap = 2.7, LaserSpeed = 25, Orbit = 0.6, Moves = { "Fan", "Sweep", "Burst" } },
	[24] = { Name = "Captain Acorn's last flight", Hits = 60, Gap = 2.5, LaserSpeed = 26, Orbit = 0.7, Moves = { "Burst", "Fan", "Sweep", "Fan" } },
} :: { [number]: Boss }

-- Sky and light for each zone. The world shifts as players climb.
Config.Zones = {
	{ Name = "Garden", Accent = Color3.fromRGB(255, 209, 82), ClockTime = 9.5, Ambient = Color3.fromRGB(128, 138, 148), Haze = Color3.fromRGB(199, 226, 245), Density = 0.26 },
	{ Name = "Toy Works", Accent = Color3.fromRGB(94, 172, 255), ClockTime = 13, Ambient = Color3.fromRGB(140, 142, 150), Haze = Color3.fromRGB(188, 214, 250), Density = 0.24 },
	{ Name = "Furnace", Accent = Color3.fromRGB(255, 150, 60), ClockTime = 17.7, Ambient = Color3.fromRGB(138, 104, 100), Haze = Color3.fromRGB(255, 176, 128), Density = 0.34 },
	{ Name = "Stratosphere", Accent = Color3.fromRGB(96, 240, 230), ClockTime = 21, Ambient = Color3.fromRGB(112, 116, 168), Haze = Color3.fromRGB(70, 74, 140), Density = 0.18 },
}

return Config
