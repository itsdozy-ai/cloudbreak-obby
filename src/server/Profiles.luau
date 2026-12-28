--!strict
-- Loads and saves each player's progress. If Roblox's data service is down, the
-- player can still play, and nothing is written over their real save.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Profile = {
	stage: number,
	elapsed: number,
	best: number?,
	wins: number,
	falls: number,
	runFalls: number,
	vibration: boolean,
	music: boolean,
	hero: string?, -- who they play as, nil until they pick
	canSave: boolean,
}

local Profiles = {}

-- Version 1 had 20 stages. Version 2 added a boss level after every fifth one.
-- Version 3 put The Block after the first six and Galaxy on top. Version 4 put
-- The Mall after The Block, and The Dojo after Toy Works.
local COURSE = 4

local store: DataStore?
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.SaveKey)
	end)
	if ok then
		store = result
	else
		warn("Progress will not save until the game is published:", result)
	end
end

local function retry(action: () -> any): (boolean, any)
	local ok, result
	for attempt = 1, 3 do
		ok, result = pcall(action)
		if ok then
			return true, result
		end
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return false, result
end

local function number(value: any, fallback: number, low: number, high: number): number
	if type(value) ~= "number" or value ~= value then
		return fallback
	end
	return math.clamp(value, low, high)
end

local function key(userId: number): string
	return "player_" .. userId
end

function Profiles.load(userId: number): Profile
	local saved: any = nil
	local canSave = false
	local currentStore = store
	if currentStore then
		local ok, result = retry(function()
			return currentStore:GetAsync(key(userId))
		end)
		if ok then
			saved, canSave = result, true
		else
			warn("Could not load progress for", userId, result)
		end
	end
	local data = if type(saved) == "table" then saved else {}
	local stage = math.floor(number(data.stage, 1, 1, Config.StageCount + 1))
	local best = if type(data.best) == "number" then data.best else nil
	if data.course ~= COURSE then
		if data.course ~= 3 then
			if data.course ~= 2 then
				stage = math.min(stage + (stage - 1) // 5, 25)
			end
			if stage > 6 then
				stage += 6 -- anyone who had finished carries on into Galaxy
			end
		end
		if stage > 18 then
			stage += 12
		elseif stage > 12 then
			stage += 6
		end
		stage = math.min(stage, Config.StageCount + 1)
		best = nil -- set on a shorter course
	end
	return {
		stage = stage,
		elapsed = number(data.elapsed, 0, 0, 1e7),
		best = best,
		wins = number(data.wins, 0, 0, 1e9),
		falls = number(data.falls, 0, 0, 1e9),
		runFalls = number(data.runFalls, 0, 0, 1e9),
		vibration = data.vibration ~= false,
		music = data.music ~= false,
		hero = if type(data.hero) == "string" then data.hero else nil,
		canSave = canSave,
	}
end

function Profiles.save(userId: number, profile: Profile): boolean
	local currentStore = store
	if not currentStore or not profile.canSave then
		return false
	end
	local ok, result = retry(function()
		return currentStore:UpdateAsync(key(userId), function(old: any)
			local best = profile.best
			local oldBest = if type(old) == "table" and old.course == COURSE then old.best else nil
			if type(oldBest) == "number" and (not best or oldBest < best) then
				best = oldBest
			end
			return {
				stage = profile.stage,
				elapsed = profile.elapsed,
				best = best,
				wins = profile.wins,
				falls = profile.falls,
				runFalls = profile.runFalls,
				vibration = profile.vibration,
				music = profile.music,
				hero = profile.hero,
				course = COURSE,
			}
		end)
	end)
	if not ok then
		warn("Could not save progress for", userId, result)
	end
	return ok
end

return Profiles
