--!strict
-- The server only brings the models, keeps each player's progress, and tells players where the others are.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Models = require(script.Models)

local function remote(class: string, name: string): any local r = Instance.new(class); r.Name = name; r.Parent = ReplicatedStorage; return r end
local load, save, pose, others = remote("RemoteFunction", "Load"), remote("RemoteEvent", "Save"), remote("UnreliableRemoteEvent", "Pose"), remote("UnreliableRemoteEvent", "Others")

task.spawn(Models.load, "park", Workspace)
task.spawn(Models.load, "skater", ReplicatedStorage)

-- ---------------------------------------------------------------- progress
local LONGEST, EVERY = 60000, 20
local found, store = pcall(function() return DataStoreService:GetDataStore("DozySkate1") end)
if not found then warn("Progress is not kept here:", store) end
local held: { [Player]: { text: string?, dirty: boolean, loaded: boolean } } = {}
local function write(player: Player)
	local h = held[player]
	if not (found and h and h.dirty and h.loaded and h.text) then return end
	h.dirty = false
	local ok, problem = pcall(function() (store :: DataStore):SetAsync("p" .. player.UserId, h.text) end)
	if not ok then h.dirty = true; warn("Progress was not saved:", problem) end
end
load.OnServerInvoke = function(player: Player): string?
	local h = held[player]
	if h then return h.text end
	h = { text = nil, dirty = false, loaded = false }; held[player] = h
	if not found then return nil end
	for attempt = 1, 3 do
		local ok, text = pcall(function() return (store :: DataStore):GetAsync("p" .. player.UserId) end)
		if ok then
			h.loaded = true -- only now may anything be written over it
			if h.text == nil and type(text) == "string" then h.text = text end
			return h.text
		end
		task.wait(attempt)
	end
	return nil
end
save.OnServerEvent:Connect(function(player: Player, text: any)
	local h = held[player]
	if not h or type(text) ~= "string" or #text > LONGEST or text == h.text then return end
	if not pcall(function() return HttpService:JSONDecode(text) end) then return end
	h.text, h.dirty = text, true
end)
task.spawn(function() while true do task.wait(EVERY); for player in held do write(player) end end end)
Players.PlayerRemoving:Connect(function(player: Player) write(player); held[player] = nil end)
game:BindToClose(function() for player in held do write(player) end end)

-- ---------------------------------------------------------------- where everybody is
local last: { [Player]: number } = {}
pose.OnServerEvent:Connect(function(player: Player, b: any)
	local now = os.clock()
	if type(b) ~= "buffer" or buffer.len(b) > 700 or now - (last[player] or 0) < 0.04 then return end
	last[player] = now
	for _, other in Players:GetPlayers() do if other ~= player then others:FireClient(other, player.UserId, b) end end
end)
Players.PlayerRemoving:Connect(function(player: Player) last[player] = nil end)
