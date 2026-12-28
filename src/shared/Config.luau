--!strict
-- The numbers you are most likely to want to change.

local Config = {}

Config.StageCount = 20 -- the finish is checkpoint StageCount + 1

-- Checkpoints
Config.CheckpointRadius = 9.5
Config.CheckpointHeight = 9

-- Fastest believable average speed between checkpoints, in studs per second.
-- Players run at 16. Anything quicker than this is ignored as cheating.
Config.MaxAverageSpeed = 32

-- Saving
Config.SaveKey = "PlayerProgress_v1"
Config.BoardKey = "FastestRuns_v1"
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
}

-- Sky and light for each zone. The world shifts as players climb.
Config.Zones = {
	{ Name = "Garden", Accent = Color3.fromRGB(255, 209, 82), ClockTime = 9.5, Ambient = Color3.fromRGB(128, 138, 148), Haze = Color3.fromRGB(199, 226, 245), Density = 0.26 },
	{ Name = "Toy Works", Accent = Color3.fromRGB(94, 172, 255), ClockTime = 13, Ambient = Color3.fromRGB(140, 142, 150), Haze = Color3.fromRGB(188, 214, 250), Density = 0.24 },
	{ Name = "Furnace", Accent = Color3.fromRGB(255, 150, 60), ClockTime = 17.7, Ambient = Color3.fromRGB(138, 104, 100), Haze = Color3.fromRGB(255, 176, 128), Density = 0.34 },
	{ Name = "Stratosphere", Accent = Color3.fromRGB(96, 240, 230), ClockTime = 21, Ambient = Color3.fromRGB(112, 116, 168), Haze = Color3.fromRGB(70, 74, 140), Density = 0.18 },
}

return Config
