--!strict
-- The server only brings the models, keeps each player's progress, tells players where the others are, and knows who owns the game.
local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local HttpService = game:GetService("HttpService")
local InsertService = game:GetService("InsertService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Models = require(script.Models)
local Maps = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Maps")) :: any
local Decks = require(ReplicatedStorage.Shared.Decks) :: any

local function remote(class: string, name: string): any local r = Instance.new(class); r.Name = name; r.Parent = ReplicatedStorage; return r end
local load, save, pose, others, boss = remote("RemoteFunction", "Load"), remote("RemoteEvent", "Save"), remote("UnreliableRemoteEvent", "Pose"), remote("UnreliableRemoteEvent", "Others"), remote("RemoteEvent", "Boss")

-- Everything is fetched side by side, so that one slow map holds nobody up. Each player puts up the map they skate.
local shelf = Instance.new("Folder"); shelf.Name = "Maps"; shelf.Parent = ReplicatedStorage
task.spawn(Models.load, "boards", ReplicatedStorage, "Boards", "Boards")
task.spawn(Models.load, "skater", ReplicatedStorage, "Skater", "Skater")
for _, m in Maps do task.spawn(Models.load, m.id, shelf, m.id, "Map_" .. m.id) end

-- The logo was uploaded as a sticker; the number of the picture inside it is what the title needs.
local LOGO = 75894623217130
task.spawn(function()
	for attempt = 1, 4 do
		local ok, model = pcall(function() return InsertService:LoadAsset(LOGO) end)
		local sticker = ok and model:FindFirstChildWhichIsA("Decal", true) :: Decal?
		if sticker then ReplicatedStorage:SetAttribute("Logo", sticker.Texture); return end
		task.wait(attempt * 3)
	end
end)

-- ---------------------------------------------------------------- the owner of the game
local bosses: { [Player]: boolean } = {}
local function known(player: Player): boolean
	if bosses[player] then return true end
	local own = false
	if game.CreatorType == Enum.CreatorType.User then own = player.UserId == game.CreatorId
	else pcall(function() local chief = GroupService:GetGroupInfoAsync(game.CreatorId).Owner; own = chief ~= nil and chief.Id == player.UserId end) end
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
type Held = { key: string, text: string?, dirty: boolean, loaded: boolean, asking: boolean, writing: boolean }
local held: { [Player]: Held } = {}
local function decode(text: any): any local ok, t = pcall(function() return HttpService:JSONDecode(text) end); return if ok and type(t) == "table" then t else nil end
local function write(h: Held)
	if not (found and h.dirty and h.loaded and h.text) or h.writing then return end
	local text = h.text; local new = decode(text); h.dirty = false; if not new then return end -- a player's machine may send anything
	h.writing = true
	local ok, problem = pcall(function()
		(store :: DataStore):UpdateAsync(h.key, function(old: any): any
			local was = decode(old); local before, now = was and tonumber(was.points) or 0, tonumber(new.points) or 0
			if not (now >= before) then new.points = before; return HttpService:JSONEncode(new) end -- points never go down, also when the server he left writes last
			return text
		end)
	end)
	h.writing = false
	if not ok then h.dirty = true; warn("Progress was not saved:", problem) end
end
--- For somebody who leaves: waits for a save going on, and tries again when one fails.
local function finish(player: Player)
	local h = held[player]; if not h then return end
	for attempt = 1, 4 do
		while h.writing do task.wait(0.1) end
		if h.dirty then write(h) end
		if not h.dirty or not h.loaded then break end
		task.wait(attempt * 2)
	end
	held[player] = nil
end
--- Gives back what was kept, whether this is the owner of the game, and whether that is really all: false when it could not be fetched.
load.OnServerInvoke = function(player: Player): (string?, boolean, boolean)
	local own = known(player); if player.Parent ~= Players then return nil, own, true end
	local h = held[player]; if not h then h = { key = "p" .. player.UserId, text = nil, dirty = false, loaded = false, asking = false, writing = false }; held[player] = h end
	if h.loaded or not found then return h.text, own, true elseif h.asking then return nil, own, false end
	h.asking = true
	for attempt = 1, 3 do
		local ok, text = pcall(function() return (store :: DataStore):GetAsync(h.key) end)
		if ok then
			h.loaded, h.asking = true, false -- only now may anything be written over it
			if type(text) ~= "string" then return nil, own, true end
			h.text, h.dirty = text, false
			return text, own, true
		end
		task.wait(attempt)
	end
	h.asking = false
	return nil, own, false
end
save.OnServerEvent:Connect(function(player: Player, text: any)
	local h = held[player]
	if h and type(text) == "string" and #text <= LONGEST and text ~= h.text then h.text, h.dirty = text, true end -- it is read when it is written down, not each time
end)
task.spawn(function() while true do task.wait(EVERY); for _, h in table.clone(held) do task.spawn(write, h) end end end)
Players.PlayerRemoving:Connect(finish)
-- When the server stops, Roblox waits for this, for up to 30 seconds.
game:BindToClose(function() local from = os.clock(); for player in table.clone(held) do task.spawn(finish, player) end while next(held) ~= nil and os.clock() - from < 27 do task.wait(0.1) end end)

-- ---------------------------------------------------------------- where everybody is
local last: { [Player]: number }, place: { [Player]: number } = {}, {}
pose.OnServerEvent:Connect(function(player: Player, b: any)
	local now = os.clock()
	if type(b) ~= "buffer" or buffer.len(b) > 700 or buffer.len(b) < 20 or now - (last[player] or 0) < 0.04 then return end
	-- Players on the same map see each other move. The others only hear now and then where somebody is.
	local len = buffer.len(b); local map, deck, slow = buffer.readu8(b, len - 2), Decks[buffer.readu8(b, len - 1)], math.floor(now) ~= math.floor(last[player] or 0) -- the last two numbers, see Body.pack
	if deck and not deck.need and not bosses[player] then buffer.writeu8(b, len - 1, 1) end -- that board is the owner's
	last[player], place[player] = now, map
	for _, other in Players:GetPlayers() do if other ~= player and (slow or (place[other] or map) == map) then others:FireClient(other, player.UserId, b) end end
end)
Players.PlayerRemoving:Connect(function(player: Player) last[player], place[player] = nil, nil end)
