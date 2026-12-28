--!strict
-- Sound and controller rumble.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local Feedback = {}

local volumes = { Checkpoint = 0.5, Fall = 0.35, Bounce = 0.5, Select = 0.35, Finish = 0.6 }
local rumbles = {
	Checkpoint = Enum.HapticEffectType.UINotification,
	Fall = Enum.HapticEffectType.GameplayCollision,
	Finish = Enum.HapticEffectType.GameplayExplosion,
	Select = Enum.HapticEffectType.UIClick,
}

local sounds: { [string]: Sound } = {}
for name, id in Config.Sounds do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Volume = volumes[name]
	sound.Parent = SoundService
	sounds[name] = sound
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
	local sound = sounds[name]
	if sound then
		sound:Play()
	end
	local effect = effects[name]
	if effect and player:GetAttribute("Vibration") ~= false then
		effect:Play()
	end
end

return Feedback
