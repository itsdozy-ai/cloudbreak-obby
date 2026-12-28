--!strict
-- People speaking out loud, with Roblox's own text-to-speech. Speech is loaded a
-- line ahead where possible. If it is slow, switched off or unavailable, the
-- captions carry on without it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local Voice = {}

type Clip = { speech: any, state: string } -- state: loading, ready or failed

local player = Players.LocalPlayer
local clips: { [string]: Clip } = {}
local order: { string } = {}
local output: any = nil
local budget = 7 -- Roblox allows about this many new lines a minute for each player
local refilled = os.clock()
local working = true
local current: any = nil
local KEEP = 40

local cast: { [string]: Config.Friend } = {}
for _, friend in Config.Friends do
	cast[friend.Name] = friend
end
for _, other in Config.Others do
	cast[other.Name] = other
end

pcall(function()
	output = (Instance :: any).new("AudioDeviceOutput")
	output.Parent = SoundService
end)

local function key(who: string, line: string): string
	return who .. "|" .. line
end

local function spend(important: boolean): boolean
	local now = os.clock()
	budget = math.min(7, budget + (now - refilled) * 7 / 60)
	refilled = now
	-- Table talk leaves some room for the story.
	if budget < (if important then 1 else 3) then
		return false
	end
	budget -= 1
	return true
end

local function drop(name: string)
	local clip = clips[name]
	clips[name] = nil
	if clip and clip.speech then
		clip.speech:Destroy()
	end
end

-- Starts loading a line, so it is ready when it is needed.
function Voice.prepare(who: string, line: string, important: boolean?): Clip?
	local name = key(who, line)
	if clips[name] then
		return clips[name]
	end
	local person = cast[who]
	if not person or not working or not output or player:GetAttribute("Voices") == false or not spend(important == true) then
		return nil
	end
	local clip: Clip = { speech = nil, state = "loading" }
	clips[name] = clip
	table.insert(order, name)
	if #order > KEEP then
		drop(table.remove(order, 1) :: string)
	end
	task.spawn(function()
		local ok = pcall(function()
			local speech = (Instance :: any).new("AudioTextToSpeech")
			speech.Text = line
			speech.VoiceId = person.Voice
			speech.Pitch = person.Pitch
			speech.Speed = person.Speed
			speech.Volume = 1.6
			speech.Parent = SoundService
			local wire = (Instance :: any).new("Wire")
			wire.SourceInstance = speech
			wire.TargetInstance = output
			wire.Parent = speech
			clip.speech = speech
			if speech:LoadAsync() ~= Enum.AssetFetchStatus.Success then
				error("not loaded")
			end
		end)
		clip.state = if ok then "ready" else "failed"
		if not ok and clips[name] == clip then
			table.remove(order, table.find(order, name) or #order + 1)
			drop(name)
		end
	end)
	return clip
end

function Voice.hush()
	if current then
		pcall(function()
			current:Pause()
		end)
		current = nil
	end
end

-- Says a line, waiting up to `patience` seconds for it to load. Returns how long
-- the speech lasts, or nil if it could not be spoken.
function Voice.say(who: string, line: string, patience: number, important: boolean?): number?
	local clip = Voice.prepare(who, line, important)
	if not clip then
		return nil
	end
	local giveUp = os.clock() + patience
	while clip.state == "loading" and os.clock() < giveUp do
		task.wait(0.05)
	end
	if clip.state ~= "ready" then
		return nil
	end
	Voice.hush()
	local ok, seconds = pcall(function()
		clip.speech.TimePosition = 0
		clip.speech:Play()
		return clip.speech.TimeLength / math.max(0.1, clip.speech.PlaybackSpeed)
	end)
	if not ok then
		return nil
	end
	current = clip.speech
	return seconds
end

-- Everybody at once. Lines that are not ready are left out.
function Voice.chorus(names: { string }, line: string)
	Voice.hush()
	for _, who in names do
		local clip = Voice.prepare(who, line, true)
		if clip and clip.state == "ready" then
			pcall(function()
				clip.speech.TimePosition = 0
				clip.speech:Play()
			end)
		end
	end
end

return Voice
