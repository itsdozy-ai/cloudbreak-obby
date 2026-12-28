--!strict
-- Conversations: who speaks next, the caption, the voice, and whose mouth moves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Lines = require(ReplicatedStorage.Shared.Lines)
local Hud = require(script.Parent.Hud)
local Music = require(script.Parent.Music)
local Voice = require(script.Parent.Voice)

local Talk = {}

Talk.you = "Kyree"
Talk.others = { "Damari", "Mike", "Raman" }
Talk.figures = {} :: { [string]: any } -- people on screen, so their mouths move too

local colors: { [string]: Color3 } = {}
for _, friend in Config.Friends do
	colors[friend.Name] = friend.Color
end
for _, other in Config.Others do
	colors[other.Name] = other.Color
end
local lastPick: { [any]: number } = {}
local scene = 0 -- goes up whenever the talking changes, which ends what came before
local quietUntil = 0

function Talk.setYou(name: string)
	Talk.you = name
	Talk.others = {}
	for _, friend in Config.Friends do
		if friend.Name ~= name then
			table.insert(Talk.others, friend.Name)
		end
	end
end

function Talk.pick(from: { string }): string
	-- Never the same line twice running.
	local index = math.random(#from)
	if index == lastPick[from] then
		index = index % #from + 1
	end
	lastPick[from] = index
	return from[index]
end

local function person(who: string): string
	local number = tonumber(who)
	if number then
		return Talk.others[number]
	end
	return if who == "You" then Talk.you else who
end

local function words(line: string): string
	return (string.gsub(string.gsub(line, "{you}", Talk.you), "{pal}", Talk.others[2]))
end

-- Says one line and returns how long it takes.
local function speak(who: string, line: string, patience: number, important: boolean): number
	local spoken = Voice.say(who, line, patience, important)
	local seconds = math.max(spoken or 0, 0.9 + #line * 0.052)
	Music.duck(spoken or 0)
	Hud.say(who, line, colors[who] or Color3.new(1, 1, 1), seconds)
	local figure = Talk.figures[who]
	if figure then
		figure.talkUntil = os.clock() + seconds
	end
	for _, other in Talk.figures do
		other.watching = figure -- people look at whoever is talking
	end
	return seconds
end

-- Loads the voices for a scene that is coming up.
function Talk.ready(lines: { Lines.Line })
	for _, line in lines do
		Voice.prepare(person(line[1]), words(line[2]), true)
	end
end

-- Plays a scene and waits for it to end. Returns false if something cut it short.
function Talk.scene(lines: { Lines.Line }): boolean
	scene += 1
	local mine = scene
	quietUntil = math.huge -- nobody chats over a scene
	for i, line in lines do
		local following = lines[i + 1]
		if following then
			Voice.prepare(person(following[1]), words(following[2]), true)
		end
		local seconds = speak(person(line[1]), words(line[2]), 1.6, true)
		if scene ~= mine then
			return false
		end
		local finished = os.clock() + seconds + 0.2
		while scene == mine and os.clock() < finished do
			task.wait() -- so that skipping ahead is immediate
		end
		if scene ~= mine then
			return false
		end
	end
	quietUntil = os.clock() + 1
	return true
end

-- Something said in passing. It is skipped if somebody is already talking.
function Talk.chat(who: string, line: string, rest: number?, important: boolean?)
	if os.clock() < quietUntil then
		return
	end
	quietUntil = os.clock() + 2
	scene += 1
	local mine = scene
	task.spawn(function()
		local seconds = speak(person(who), words(line), 0.7, important == true)
		if scene == mine then
			quietUntil = os.clock() + seconds + (rest or 2)
		end
	end)
end

function Talk.stop()
	scene += 1
	quietUntil = 0
	Voice.hush()
	Hud.hush()
end

return Talk
