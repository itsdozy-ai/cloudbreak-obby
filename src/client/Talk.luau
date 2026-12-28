--!strict
-- Who says what, and when: the story scenes, and the chatter in between. Lines
-- show up as captions with a portrait, one at a time. Chatter waits its turn, and
-- never talks over the story.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Lines = require(ReplicatedStorage.Shared.Lines)
local Hud = require(script.Parent.Hud)

local Talk = {}

local QUIET = 9 -- seconds between bits of chatter, unless it matters
local ANGRY = Color3.fromRGB(255, 120, 96)

local player = Players.LocalPlayer
local quietUntil = 0
local scene = 0 -- goes up with every scene, so a new one ends the one before
local acting = false
local lastPick: { [any]: number } = {}
local colors: { [string]: Color3 } = { [Config.Villain.Name] = ANGRY }
for zone, episode in Lines.Episodes do
	colors[episode.Neighbour] = Config.Zones[zone].Accent
end
for _, hero in Config.Heroes do
	colors[hero.Name] = hero.Color
end

local function pick(from: { string }): string
	-- Never the same line twice running.
	local index = math.random(#from)
	if index == lastPick[from] then
		index = index % #from + 1
	end
	lastPick[from] = index
	return from[index]
end

local function chat(who: string, line: string, important: boolean?)
	local now = os.clock()
	if acting or (not important and now < quietUntil) then
		return
	end
	quietUntil = now + QUIET
	Hud.say(who, line, colors[who])
end

-- Who is speaking, once nobody is left talking to themselves.
local function cast(who: string, line: string): (string, string)
	if not string.find(line, "{you}", 1, true) then
		return who, line
	end
	local playing: string? = nil
	for i, hero in Config.Heroes do
		if hero.Name == player:GetAttribute("Hero") then
			playing = hero.Name
			if hero.Name == who then
				who = Config.Heroes[i % #Config.Heroes + 1].Name
			end
			break
		end
	end
	return who, (string.gsub(line, "{you}", playing or "rookie"))
end

-- Plays a scene from start to finish. `done` runs if nothing cuts it short.
function Talk.scene(lines: { Lines.Line }, done: (() -> ())?)
	scene += 1
	local mine = scene
	acting = true
	task.spawn(function()
		for _, line in lines do
			local who, words = cast(line[1], line[2])
			task.wait(Hud.say(who, words, colors[who]))
			if scene ~= mine then
				return
			end
		end
		acting = false
		quietUntil = os.clock() + QUIET
		if done then
			done()
		end
	end)
end

-- Ends whatever scene is playing.
function Talk.stop()
	scene += 1
	acting = false
end

function Talk.villain(about: string, important: boolean?)
	chat(Config.Villain.Name, pick(Lines.Villain[about]), important)
end

function Talk.fell(zone: number, watched: boolean)
	if watched and math.random() < 0.35 then
		Talk.villain("Fall")
	else
		local episode = Lines.Episodes[zone]
		chat(episode.Neighbour, pick(episode.Fall))
	end
end

function Talk.nice(zone: number)
	local episode = Lines.Episodes[zone]
	chat(episode.Neighbour, pick(episode.Nice))
end

return Talk
