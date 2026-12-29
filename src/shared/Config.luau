--!strict
-- Names, sounds and settings you may want to change.

local Config = {}

Config.SaveKey = "Lakeside_v1"

export type Friend = { Name: string, Color: Color3, Voice: string, Pitch: number, Speed: number }
-- Voice is one of Roblox's text-to-speech voices. Pitch is in semitones.
Config.Friends = {
	{ Name = "Kyree", Color = Color3.fromRGB(255, 209, 82), Voice = "3", Pitch = 0, Speed = 1.1 },
	{ Name = "Damari", Color = Color3.fromRGB(150, 226, 120), Voice = "5", Pitch = 0, Speed = 1 },
	{ Name = "Mike", Color = Color3.fromRGB(96, 190, 255), Voice = "5", Pitch = -3, Speed = 1.05 },
	{ Name = "Raman", Color = Color3.fromRGB(255, 140, 110), Voice = "3", Pitch = -2.5, Speed = 1.05 },
} :: { Friend }

Config.Others = {
	Neighbor = { Name = "Neighbor", Color = Color3.fromRGB(214, 170, 255), Voice = "4", Pitch = 4, Speed = 1.05 },
	Officer = { Name = "Officer", Color = Color3.fromRGB(130, 170, 255), Voice = "5", Pitch = -4, Speed = 1.1 },
	Driver = { Name = "Driver", Color = Color3.fromRGB(70, 230, 180), Voice = "6", Pitch = -1, Speed = 1.1 },
} :: { [string]: Friend }

-- Which figure to show for somebody who is not one of the four.
Config.Figures = { Neighbor = "Neighbor", Officer = "OfficerA", Driver = "Driver" }

Config.Chase = {
	StartSpeed = 23, -- studs a second
	TopSpeed = 36,
	Lane = 3.7, -- studs between lanes
	Gap = 34, -- how far back the cops start
	CloseGap = 9, -- how near they get when you trip
	Recover = 6, -- seconds without tripping before you have shaken them off
	Quickest = 45, -- nobody can finish faster than this many seconds
}

Config.Music = { Volume = 0.26, GenreMinutes = 45, FadeSeconds = 2, LoadSeconds = 12 }

-- From Roblox, Pro Sound Effects and APM, free to use in any Roblox game.
Config.Sounds = {
	Select = "rbxasset://sounds/clickfast.wav",
	Pop = "rbxasset://sounds/electronicpingshort.wav",
	Jump = "rbxasset://sounds/action_jump.mp3",
	Win = "rbxasset://sounds/victory.wav",
	Oof = "rbxasset://sounds/uuhhh.mp3",
	Trip = "rbxassetid://9113496949",
	Swish = "rbxassetid://9126229255",
	Card = "rbxassetid://9118835414",
	Shuffle = "rbxassetid://9118835637",
	Switch = "rbxassetid://9120484192",
	Click = "rbxassetid://9114480271",
	Siren = "rbxassetid://9117810961",
	Radio = "rbxassetid://9117800976",
	Honk = "rbxassetid://9117241038",
	Door = "rbxassetid://9120373449",
	Peel = "rbxassetid://9113661510",
	Dap = "rbxassetid://9114796961",
	Cheer = "rbxassetid://9120974378",
	Crinkle = "rbxassetid://9117410297",
	Crunch = "rbxassetid://9113734636",
	Slip = "rbxassetid://9119198150",
	Flop = "rbxassetid://9113470020",
	Splat = "rbxassetid://9113663566",
	Swerve = "rbxassetid://9120079044",
	Crash = "rbxassetid://9116547012",
	Thud = "rbxassetid://9120388733",
	Horn = "rbxassetid://9114075649",
	Garage = "rbxassetid://9113910249",
}
Config.Loops = {
	Crickets = "rbxassetid://9112764573",
	Steps = "rbxasset://sounds/action_footsteps_plastic.mp3",
	Heart = "rbxassetid://1839090417",
	Engine = "rbxassetid://9112736090",
	Sirens = "rbxassetid://9112871822",
	Rails = "rbxassetid://9112769003",
}

return Config
