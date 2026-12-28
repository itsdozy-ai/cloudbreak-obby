--!strict
-- Loads and saves each player's progress. If Roblox's data service is down, the
-- player can still play, and nothing is written over their real save.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Profile = {
	hero: string?, -- who they play as, nil until they pick
	escapes: number,
	best: number?, -- quickest getaway, in seconds
	music: boolean,
	voices: boolean,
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
		hero = if type(data.hero) == "string" then data.hero else nil,
		escapes = math.floor(number(data.escapes, 0, 0, 1e9)),
		best = if type(data.best) == "number" and data.best == data.best then data.best else nil,
		music = data.music ~= false,
		voices = data.voices ~= false,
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
			local oldBest = type(old) == "table" and old.best
			if type(oldBest) == "number" and (not best or oldBest < best) then
				best = oldBest
			end
			return { hero = profile.hero, escapes = profile.escapes, best = best, music = profile.music, voices = profile.voices, vibration = profile.vibration }
		end)
	end)
	if not ok then
		warn("Could not save progress for", userId, result)
	end
	return ok
end

return Profiles
