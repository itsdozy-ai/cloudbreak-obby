--!strict
-- The numbers you are most likely to want to change.

local Config = {}

Config.StageCount = 48 -- the finish is checkpoint StageCount + 1

-- Checkpoints
Config.CheckpointRadius = 9.5
Config.CheckpointHeight = 9

-- Fastest believable average speed between checkpoints, in studs per second.
-- Players run at 16. Anything quicker than this is ignored as cheating.
Config.MaxAverageSpeed = 32

-- Saving
Config.SaveKey = "PlayerProgress_v1"
Config.BoardKey = "FastestRuns_v4" -- v4: the 48-stage course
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
	Shoot = "rbxassetid://9116335315", -- Machine Gun 5, single shots
	Reload = "rbxassetid://9116347612", -- Machine Gun 11, AK-47 clip handling
	Laser = "rbxassetid://9120221105", -- Toy Ray Gun 1
	Hurt = "rbxassetid://9113496949", -- Body Hit Comic 2
	Hit = "rbxassetid://9116673944", -- Metal Impact Heavy 4
	Boom = "rbxassetid://9119236749", -- Small Explosion 1
	Kablam = "rbxassetid://9117876706", -- Power Explosions Big Heavy 2
	Charge = "rbxassetid://9119816546", -- Synth Power Up
	Whoosh = "rbxassetid://9125648149", -- Magic Zoom Up
	Shield = "rbxassetid://9125646705", -- Magic Whooshes
	Reflect = "rbxassetid://9118168612", -- Ricochet Metal 1
	Power = "rbxassetid://9113867249", -- Synth Hits Bright 2
}

-- The songs themselves are listed in Songs.luau.
Config.Music = {
	Volume = 0.3, -- 0 is silent, 1 is full
	GenreMinutes = 45, -- play this long, then move on to the next genre
	FadeSeconds = 2, -- each song melts into the next
	LoadSeconds = 12, -- skip a song that has not loaded by then
}

-- What players unlock on the way up, and the checkpoint that hands it over.
export type Power = { Key: string, Name: string, Stage: number, Hint: string }
Config.Powers = {
	{ Key = "Draco", Name = "The Draco", Stage = 3, Hint = "Hold to let it rip" },
	{ Key = "Shield", Name = "Bubble Shield", Stage = 7, Hint = "Pops lasers before they reach you" },
	{ Key = "Nova", Name = "Nova Burst", Stage = 10, Hint = "Land shots to charge it, then unleash it" },
	{ Key = "Double", Name = "Double Draco", Stage = 13, Hint = "One in each hand" },
	{ Key = "Mirror", Name = "Mirror Shield", Stage = 19, Hint = "Your shield sends lasers back at him" },
	{ Key = "Katana", Name = "The Katana", Stage = 25, Hint = "Your Nova Burst is now a Nova Slash" },
	{ Key = "Gold", Name = "Gold Dracos", Stage = 31, Hint = "Every shot hits twice as hard" },
	{ Key = "Drum", Name = "Drum Mags", Stage = 37, Hint = "A hundred rounds before you reload" },
} :: { Power }

-- Who you can play as, and what each of them is good at. Numbers left out are
-- the same as everybody else's.
export type Hero = { Name: string, Role: string, Perk: string, Color: Color3, Hearts: number?, NovaShots: number?, ShieldSeconds: number?, ShieldRecharge: number? }
Config.Heroes = {
	{ Name = "Kyree", Role = "The Voice", Perk = "Nova Burst charges faster", Color = Color3.fromRGB(255, 176, 92), NovaShots = 30 },
	{ Name = "Damari", Role = "The DJ", Perk = "Shield lasts longer, back sooner", Color = Color3.fromRGB(255, 110, 190), ShieldSeconds = 3.5, ShieldRecharge = 4.5 },
	{ Name = "Mike", Role = "The Keys", Perk = "One extra heart", Color = Color3.fromRGB(94, 172, 255), Hearts = 4 },
} :: { Hero }

Config.Draco = {
	Interval = 0.11, -- seconds between shots
	Magazine = 30,
	Drum = 100,
	ReloadSeconds = 1.3,
	IdleReload = 1.5, -- tops itself up when you stop shooting for this long
	Speed = 260,
	Spread = 1.1, -- degrees
	AimHelp = 20, -- degrees; aim this close to him and the shots go his way
	NovaShots = 45, -- hits that fill the Nova Burst
	NovaShare = 0.14, -- how much of a boss one Nova Burst takes
	SlashShare = 0.18, -- the same, once you have the Katana
}

Config.Villain = {
	Name = "Mr. Grumbley",
	FirstStage = 3, -- he shows up here
	Hearts = 3,
	MercySeconds = 1.5, -- nothing hurts for this long after a hit
	LaserSpeed = 21, -- players run at 16
	Gaps = { 4.6, 4.4, 4.3, 4.2, 4, 3.8, 3.6, 3.3 }, -- seconds between shots in each zone
	ChargeSeconds = 0.8, -- his guns glow this long before a shot
	FirstShotDelay = 2.5,
	ChaseHits = 14, -- hits that chase him off, outside boss levels
	GoneSeconds = 22,
	HitRadius = 4.6,
	BossHeal = 0.2, -- share of his health he gets back when he sends you to the checkpoint
	ShieldRadius = 4.5,
	ShieldSeconds = 2.5,
	ShieldRecharge = 7,
	MirrorDamage = 10,
	MeteorSeconds = 1.4, -- warning before one lands
	MeteorRadius = 5,
}

-- Boss levels, by stage number. Moves are Shot, Fan, Burst, Sweep and Meteor.
export type Boss = { Name: string, Title: string, Hits: number, Gap: number, LaserSpeed: number, Orbit: number, Moves: { string } }
Config.Bosses = {
	[6] = { Name = "Mr. Grumbley", Title = "President of the homeowners' association", Hits = 60, Gap = 2.6, LaserSpeed = 23, Orbit = 0.4, Moves = { "Shot" } },
	[12] = { Name = "Inspector Grumbley", Title = "He has a decibel meter", Hits = 90, Gap = 2.7, LaserSpeed = 24, Orbit = 0.5, Moves = { "Shot", "Fan", "Shot", "Sweep" } },
	[18] = { Name = "Manager Grumbley", Title = "No refunds, no music", Hits = 200, Gap = 2.7, LaserSpeed = 25, Orbit = 0.55, Moves = { "Fan", "Sweep", "Burst" } },
	[24] = { Name = "Professor Grumbley", Title = "These toys are too loud", Hits = 250, Gap = 2.7, LaserSpeed = 25, Orbit = 0.6, Moves = { "Meteor", "Fan", "Sweep", "Burst" } },
	[30] = { Name = "Master Grumbley", Title = "Black belt in complaining", Hits = 320, Gap = 2.7, LaserSpeed = 25, Orbit = 0.6, Moves = { "Burst", "Sweep", "Fan", "Sweep" } },
	[36] = { Name = "Red-Hot Grumbley", Title = "Steam is coming out of his ears", Hits = 600, Gap = 2.6, LaserSpeed = 26, Orbit = 0.65, Moves = { "Meteor", "Burst", "Fan", "Sweep" } },
	[42] = { Name = "Captain Grumbley", Title = "He bought the hat himself", Hits = 720, Gap = 2.6, LaserSpeed = 26, Orbit = 0.65, Moves = { "Burst", "Meteor", "Fan", "Sweep" } },
	[48] = { Name = "Galactic Grumbley", Title = "The final citation", Hits = 900, Gap = 2.5, LaserSpeed = 26, Orbit = 0.7, Moves = { "Meteor", "Burst", "Fan", "Meteor", "Sweep", "Fan" } },
} :: { [number]: Boss }

-- Sky and light for each zone. It is always night; the glow changes colour as
-- players climb. Keep ClockTime under 5 so the sun stays down.
Config.Zones = {
	{ Name = "Cloud Court", Accent = Color3.fromRGB(255, 209, 82), ClockTime = 0, Ambient = Color3.fromRGB(104, 112, 160), Haze = Color3.fromRGB(52, 58, 140), Density = 0.2 },
	{ Name = "The Block", Accent = Color3.fromRGB(255, 84, 170), ClockTime = 0.5, Ambient = Color3.fromRGB(126, 98, 154), Haze = Color3.fromRGB(122, 44, 138), Density = 0.22 },
	{ Name = "The Mall", Accent = Color3.fromRGB(176, 255, 92), ClockTime = 0.9, Ambient = Color3.fromRGB(118, 124, 160), Haze = Color3.fromRGB(44, 96, 120), Density = 0.2 },
	{ Name = "Toy Works", Accent = Color3.fromRGB(94, 172, 255), ClockTime = 1.3, Ambient = Color3.fromRGB(102, 116, 172), Haze = Color3.fromRGB(40, 76, 166), Density = 0.2 },
	{ Name = "The Dojo", Accent = Color3.fromRGB(255, 176, 206), ClockTime = 1.7, Ambient = Color3.fromRGB(132, 108, 144), Haze = Color3.fromRGB(132, 56, 104), Density = 0.22 },
	{ Name = "Furnace", Accent = Color3.fromRGB(255, 150, 60), ClockTime = 2.1, Ambient = Color3.fromRGB(142, 98, 112), Haze = Color3.fromRGB(150, 52, 66), Density = 0.24 },
	{ Name = "Stratosphere", Accent = Color3.fromRGB(96, 240, 230), ClockTime = 2.5, Ambient = Color3.fromRGB(100, 126, 168), Haze = Color3.fromRGB(32, 100, 146), Density = 0.18 },
	{ Name = "Galaxy", Accent = Color3.fromRGB(196, 112, 255), ClockTime = 3, Ambient = Color3.fromRGB(120, 100, 178), Haze = Color3.fromRGB(84, 36, 150), Density = 0.16 },
}

return Config
