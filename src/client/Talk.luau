--!strict
-- Who says what, and when. Lines show up as captions, never more than one at a
-- time, and not so often that they get in the way.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Lines = require(ReplicatedStorage.Shared.Lines)
local Hud = require(script.Parent.Hud)

local Talk = {}

local QUIET = 9 -- seconds between lines, unless it matters
local ANGRY = Color3.fromRGB(255, 120, 96)

local quietUntil = 0
local lastPick: { [any]: number } = {}

local function pick(from: { string }): string
	-- Never the same line twice running.
	local index = math.random(#from)
	if index == lastPick[from] then
		index = index % #from + 1
	end
	lastPick[from] = index
	return from[index]
end

local function say(who: string, line: string, color: Color3, important: boolean?)
	local now = os.clock()
	if not important and now < quietUntil then
		return
	end
	quietUntil = now + QUIET
	Hud.say(who, line, color)
end

function Talk.villain(about: string, important: boolean?)
	say(Config.Villain.Name, pick(Lines.Villain[about]), ANGRY, important)
end

function Talk.hello(zone: number)
	local episode = Lines.Episodes[zone]
	say(episode.Neighbour, episode.Hello, Config.Zones[zone].Accent, true)
end

function Talk.fell(zone: number, watched: boolean)
	if watched and math.random() < 0.35 then
		Talk.villain("Fall")
	else
		local episode = Lines.Episodes[zone]
		say(episode.Neighbour, pick(episode.Fall), Config.Zones[zone].Accent)
	end
end

function Talk.nice(zone: number)
	local episode = Lines.Episodes[zone]
	say(episode.Neighbour, pick(episode.Nice), Config.Zones[zone].Accent)
end

return Talk
