--!strict
-- The server only brings the models, keeps each player's progress, tells players where the others are, and knows who owns the game.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Models = require(script.Models)
local Maps = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Maps")) :: any

local function remote(class: string, name: string): any local r = Instance.new(class); r.Name = name; r.Parent = ReplicatedStorage; return r end
local load, save, pose, others, boss = remote("RemoteFunction", "Load"), remote("RemoteEvent", "Save"), remote("UnreliableRemoteEvent", "Pose"), remote("UnreliableRemoteEvent", "Others"), remote("RemoteEvent", "Boss")

-- The first map, the boards and the skater at once, the other maps after that. Each player puts up the map they skate.
local shelf = Instance.new("Folder"); shelf.Name = "Maps"; shelf.Parent = ReplicatedStorage
task.spawn(Models.load, "boards", ReplicatedStorage, "Boards", "Boards")
task.spawn(Models.load, "skater", ReplicatedStorage, "Skater", "Skater")
task.spawn(function() for _, m in Maps do Models.load(m.id, shelf, m.id, "Map_" .. m.id) end end)

-- ---------------------------------------------------------------- the owner of the game
local bosses: { [Player]: boolean } = {}
local function known(player: Player): boolean
	if bosses[player] then return true end
	local own = false
	if game.CreatorType == Enum.CreatorType.User then own = player.UserId == game.CreatorId
	else pcall(function() own = player:GetRankInGroup(game.CreatorId) == 255 end) end
	bosses[player] = own or nil
	return own
end
Players.PlayerRemoving:Connect(function(player: Player) bosses[player] = nil end)
-- Only the owner can call everybody over. The server checks it, whatever a player's machine says.
boss.OnServerEvent:Connect(function(player: Player, what: any, map: any, x: any, y: any, z: any, yaw: any)
	if not bosses[player] or what ~= "bring" or type(map) ~= "string" or #map > 20 then return end
	for _, n in { x, y, z, yaw } do if type(n) ~= "number" or n ~= n or math.abs(n) > 1000 then return end end
	for _, other in Players:GetPlayers() do if other ~= player then boss:FireClient(other, "bring", player.DisplayName, map, x, y, z, yaw) end end
end)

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
--- Gives back what was kept, and whether this is the owner of the game.
load.OnServerInvoke = function(player: Player): (string?, boolean)
	local own, h = known(player), held[player]
	if h then return h.text, own end
	h = { text = nil, dirty = false, loaded = false }; held[player] = h
	if not found then return nil, own end
	for attempt = 1, 3 do
		local ok, text = pcall(function() return (store :: DataStore):GetAsync("p" .. player.UserId) end)
		if ok then
			h.loaded = true -- only now may anything be written over it
			if h.text == nil and type(text) == "string" then h.text = text end
			return h.text, own
		end
		task.wait(attempt)
	end
	return nil, own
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
