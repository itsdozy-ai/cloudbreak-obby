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
	canSave: boolean,
}

local Profiles = {}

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
	return {
		stage = math.floor(number(data.stage, 1, 1, Config.StageCount + 1)),
		elapsed = number(data.elapsed, 0, 0, 1e7),
		best = if type(data.best) == "number" then data.best else nil,
		wins = number(data.wins, 0, 0, 1e9),
		falls = number(data.falls, 0, 0, 1e9),
		runFalls = number(data.runFalls, 0, 0, 1e9),
		vibration = data.vibration ~= false,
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
			local oldBest = if type(old) == "table" then old.best else nil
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
			}
		end)
	end)
	if not ok then
		warn("Could not save progress for", userId, result)
	end
	return ok
end

return Profiles
