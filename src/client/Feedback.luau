--!strict
-- Sound and controller rumble.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local Feedback = {}

local volumes = { Select = 0.3, Pop = 0.35, Jump = 0.4, Win = 0.6, Oof = 0.35, Trip = 0.7, Swish = 0.25, Card = 0.6, Shuffle = 0.7,
	Switch = 0.9, Click = 0.9, Siren = 0.45, Radio = 0.35, Honk = 0.4, Door = 0.6, Peel = 0.6, Dap = 0.9, Cheer = 0.4,
	Crinkle = 0.5, Crunch = 0.5, Slip = 0.45, Flop = 0.6,
	Splat = 0.8, Swerve = 0.6, Crash = 0.4, Thud = 0.5, Horn = 0.6, Garage = 0.4 }
-- Sounds that repeat quickly get several copies, so they overlap instead of
-- cutting each other off. Seconds is how much of the recording to use.
local rapid: { [string]: { copies: number, seconds: number } } = {
	Card = { copies = 3, seconds = 0.6 },
	Dap = { copies = 3, seconds = 1.2 },
	Click = { copies = 3, seconds = 0.6 },
	Honk = { copies = 2, seconds = 1 },
	Crinkle = { copies = 2, seconds = 0.7 },
	Crunch = { copies = 3, seconds = 0.6 },
	Thud = { copies = 4, seconds = 0.8 },
	Garage = { copies = 1, seconds = 2.3 },
}
local rumbles = {
	Select = Enum.HapticEffectType.UIClick,
	Pop = Enum.HapticEffectType.UINotification,
	Jump = Enum.HapticEffectType.UIClick,
	Trip = Enum.HapticEffectType.GameplayCollision,
	Crash = Enum.HapticEffectType.GameplayCollision,
	Thud = Enum.HapticEffectType.UINotification,
	Dap = Enum.HapticEffectType.UINotification,
	Win = Enum.HapticEffectType.GameplayExplosion,
}

local sounds: { [string]: { Sound } } = {}
local turn: { [string]: number } = {}
for name, id in Config.Sounds do
	local copies = {}
	local quick = rapid[name]
	for i = 1, if quick then quick.copies else 1 do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = id
		sound.Volume = volumes[name]
		if quick then
			sound.PlaybackRegionsEnabled = true
			sound.PlaybackRegion = NumberRange.new(0, quick.seconds)
		end
		sound.Parent = SoundService
		copies[i] = sound
	end
	sounds[name] = copies
	turn[name] = 0
end

local effects: { [string]: HapticEffect } = {}
for name, kind in rumbles do
	local effect = Instance.new("HapticEffect")
	effect.Name = name .. "Rumble"
	effect.Type = kind
	effect.Parent = workspace
	effects[name] = effect
end

function Feedback.play(name: string)
	local copies = sounds[name]
	if copies then
		turn[name] = turn[name] % #copies + 1
		local sound = copies[turn[name]]
		if #copies > 1 then
			sound.PlaybackSpeed = 0.95 + math.random() * 0.1 -- so no two are quite alike
		end
		sound:Play()
	end
	local effect = effects[name]
	if effect and player:GetAttribute("Vibration") ~= false then
		effect:Play()
	end
end

-- Sounds that go on and on: crickets, footsteps and a heartbeat.
local loops: { [string]: Sound } = {}
function Feedback.loop(name: string, volume: number, speed: number?)
	local sound = loops[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = Config.Loops[name]
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		loops[name] = sound
	end
	if speed then
		sound.PlaybackSpeed = speed
	end
	if volume > 0 and sound.Volume == 0 then
		sound:Play()
	elseif volume == 0 and sound.Volume > 0 then
		sound:Stop()
	end
	sound.Volume = volume
end

return Feedback
