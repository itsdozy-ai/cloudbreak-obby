--!strict
-- Sound and controller rumble.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local Feedback = {}

local volumes = { Checkpoint = 0.5, Fall = 0.35, Bounce = 0.5, Select = 0.35, Finish = 0.6,
	Shoot = 0.3, Reload = 0.45, Laser = 0.3, Hurt = 0.6, Hit = 0.25, Boom = 0.5, Kablam = 0.8, Charge = 0.6, Whoosh = 0.6,
	Shield = 0.5, Reflect = 0.5, Power = 0.5 }
-- Sounds that repeat quickly get several copies, so they overlap instead of
-- cutting each other off. Seconds is how much of the recording to use.
local rapid: { [string]: { copies: number, seconds: number } } = {
	Shoot = { copies = 4, seconds = 0.5 },
	Hit = { copies = 3, seconds = 0.4 },
	Boom = { copies = 3, seconds = 3 },
}
local rumbles = {
	Checkpoint = Enum.HapticEffectType.UINotification,
	Fall = Enum.HapticEffectType.GameplayCollision,
	Finish = Enum.HapticEffectType.GameplayExplosion,
	Select = Enum.HapticEffectType.UIClick,
	Hurt = Enum.HapticEffectType.GameplayCollision,
	Shoot = Enum.HapticEffectType.UIClick,
	Boom = Enum.HapticEffectType.GameplayExplosion,
	Kablam = Enum.HapticEffectType.GameplayExplosion,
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
		if #copies > 1 and name ~= "Boom" then
			sound.PlaybackSpeed = 0.95 + math.random() * 0.1 -- so no two are quite alike
		end
		sound:Play()
	end
	local effect = effects[name]
	if effect and player:GetAttribute("Vibration") ~= false then
		effect:Play()
	end
end

return Feedback
