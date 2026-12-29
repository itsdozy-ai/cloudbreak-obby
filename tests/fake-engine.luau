-- A small stand-in for the Roblox engine, enough to run this game's real
-- scripts from the real place file. Property names and types are checked
-- against Roblox's own API database by Lune, so typos fail here.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local LIVE = {
	"Position", "AssemblyLinearVelocity", "AssemblyAngularVelocity", "ViewportDisplaySize",
	"PreferredInput", "SelectedObject", "Character", "RespawnLocation",
	"UserId", "LocalPlayer", "AbsoluteSize", "ReducedMotionEnabled",
	"Health", "HipHeight", "PlaybackLoudness", "CurrentCamera", "WorldPivot",
	"IsLoaded", "TimeLength", "TimePosition", "IsPlaying", "Transform", "MenuIsOpen",
}

-- Lune registers a property or method once per process, so register a forwarder
-- and let each new engine swap what is behind it.
local current = {}
local function implementProperty(class, name, get, set)
	local key = class .. "." .. name
	if not current[key] then
		roblox.implementProperty(class, name, function(i) return current[key].get(i) end, function(i, v) current[key].set(i, v) end)
	end
	current[key] = { get = get, set = set }
end
local function implementMethod(class, name, f)
	local key = class .. ":" .. name
	if not current[key] then
		roblox.implementMethod(class, name, function(...) return current[key](...) end)
	end
	current[key] = f
end

return function(placePath: string, saves)
	local E = { now = 1000, log = {}, warnings = {}, played = {}, rumbled = {}, saves = saves or {}, removed = false }
	local game = roblox.deserializePlace(fs.readFile(placePath))
	local Instance, Vector3, Enum = roblox.Instance, roblox.Vector3, roblox.Enum
	local workspace = game:GetService("Workspace")
	E.game, E.workspace = game, workspace

	--------------------------------------------------------------- scheduler
	local queue = {}
	local function resume(thread, ...)
		local ok, problem = coroutine.resume(thread, ...)
		if not ok then error("script error: " .. tostring(problem) .. "\n" .. debug.traceback(thread), 0) end
	end
	local task = {}
	function task.spawn(f, ...)
		local thread = type(f) == "thread" and f or coroutine.create(f)
		resume(thread, ...)
		return thread
	end
	function task.delay(seconds, f, ...)
		local args = { ... }
		table.insert(queue, { at = E.now + seconds, run = function() task.spawn(f, table.unpack(args)) end })
	end
	function task.defer(f, ...) task.delay(0, f, ...) end
	function task.wait(seconds)
		local thread = coroutine.running()
		local from = E.now
		table.insert(queue, { at = E.now + (seconds or 0) + 1e-6, run = function() resume(thread, E.now - from) end })
		return coroutine.yield()
	end

	----------------------------------------------------------------- signals
	local function signal()
		local s = { handlers = {} }
		function s:Connect(f)
			local entry = { f = f }
			table.insert(self.handlers, entry)
			return { Disconnect = function() entry.dead = true end }
		end
		function s:Once(f)
			local entry
			entry = { f = function(...) entry.dead = true; f(...) end }
			table.insert(self.handlers, entry)
		end
		function s:Wait()
			local thread = coroutine.running()
			self:Once(function(...) resume(thread, ...) end)
			return coroutine.yield()
		end
		function s:Fire(...)
			for _, entry in table.clone(self.handlers) do
				if not entry.dead then task.spawn(entry.f, ...) end
			end
		end
		return s
	end
	E.signal = signal

	-- Per-instance storage for things Lune does not model.
	local slots = {}
	local function slot(instance)
		slots[instance] = slots[instance] or {}
		return slots[instance]
	end
	E.slot = slot
	local function lazySignal(instance, name)
		local s = slot(instance)
		s[name] = s[name] or signal()
		return s[name]
	end
	E.event = lazySignal
	local function event(class, name)
		implementProperty(class, name, function(i) return lazySignal(i, name) end, function() error(name .. " is read only") end)
	end
	local function property(class, name, default, readOnly)
		implementProperty(class, name, function(i)
			local v = slot(i)[name]
			if v == nil then
				if type(default) == "function" then return default(i) end
				return default
			end
			return v
		end, function(i, v)
			if readOnly then error(name .. " is read only") end
			slot(i)[name] = v
			lazySignal(i, "Changed:" .. name:gsub("^__", "")):Fire()
		end)
	end
	local method = implementMethod

	for class, names in {
		DataModel = { "Loaded" }, Players = { "PlayerAdded", "PlayerRemoving" }, Player = { "CharacterAdded" },
		Humanoid = { "Died" }, RemoteEvent = { "OnServerEvent" }, RunService = { "Heartbeat", "PreSimulation", "PreRender" },
		UserInputService = { "InputBegan", "InputChanged", "InputEnded" }, ProximityPrompt = { "Triggered" }, BindableEvent = { "Event" },
		Instance = { "DescendantAdded" },
		GuiButton = { "Activated", "MouseButton1Down", "MouseButton1Up" }, Sound = { "Ended" }, GuiObject = { "SelectionGained", "SelectionLost", "MouseEnter", "MouseLeave" },
	} do
		for _, name in names do event(class, name) end
	end
	method("Instance", "GetPropertyChangedSignal", function(i, name) return lazySignal(i, "Changed:" .. name) end)
	method("Instance", "GetAttributeChangedSignal", function(i, name) return lazySignal(i, "Attribute:" .. name) end)
	method("Instance", "WaitForChild", function(i, name)
		for _ = 1, 100 do
			local child = i:FindFirstChild(name)
			if child then return child end
			task.wait(0.05)
		end
		error("WaitForChild gave up on " .. name)
	end)

	---------------------------------------------------------------- services
	method("DataModel", "IsLoaded", function() return true end)
	method("DataModel", "BindToClose", function(_, f) E.onClose = f end)
	local tagged = {}
	method("CollectionService", "GetTagged", function(_, tag)
		if not tagged[tag] then
			tagged[tag] = {}
			for _, d in workspace:GetDescendants() do
				if d:HasTag(tag) then table.insert(tagged[tag], d) end
			end
		end
		return table.clone(tagged[tag])
	end)
	E.tagged = function(tag) return game:GetService("CollectionService"):GetTagged(tag) end
	method("PhysicsService", "RegisterCollisionGroup", function() end)
	method("PhysicsService", "CollisionGroupSetCollidable", function() end)
	method("Workspace", "GetServerTimeNow", function() return 1.79e9 + E.now end)

	property("BasePart", "__Position", function(p) return p.CFrame.Position end, true)
	property("BasePart", "__AssemblyLinearVelocity", Vector3.zero)
	property("BasePart", "__AssemblyAngularVelocity", Vector3.zero)
	property("BasePart", "CollisionGroup", "Default")
	property("BasePart", "LocalTransparencyModifier", 0)
	property("Decal", "LocalTransparencyModifier", 0)
	property("Humanoid", "__Health", 100)
	property("Humanoid", "__HipHeight", 2)
	method("Humanoid", "ChangeState", function() end)
	method("Humanoid", "GetState", function() return Enum.HumanoidStateType.Running end)

	E.camera = Instance.new("Camera")
	E.camera.FieldOfView = 70
	property("Workspace", "__CurrentCamera", function() return E.camera end, true)
	property("Sound", "__PlaybackLoudness", 180, true)
	-- Recordings take a moment to load, then run for as long as E.songLength says.
	-- Ids in E.badSounds never load.
	E.badSounds, E.songLength, E.songs = {}, 100, {}
	local function loaded(s)
		local state = slot(s)
		if state.id ~= s.SoundId then
			state.id, state.asked, state.started = s.SoundId, E.now, nil
		end
		return not E.badSounds[s.SoundId] and E.now - state.asked >= 0.8
	end
	local function position(s)
		local state = slot(s)
		if not loaded(s) or not state.started then return 0 end
		return math.clamp(E.now - math.max(state.started, state.asked + 0.8), 0, E.songLength)
	end
	property("Sound", "__IsLoaded", loaded, true)
	property("Sound", "__TimeLength", function(s) return loaded(s) and E.songLength or 0 end, true)
	property("Sound", "__TimePosition", position)
	property("Sound", "__IsPlaying", function(s) return slot(s).started ~= nil and position(s) < E.songLength end, true)
	property("Motor6D", "__Transform", roblox.CFrame.new())
	property("StarterGui", "__Backpack", true)
	method("StarterGui", "SetCoreGuiEnabled", function(gui, kind, on)
		assert(kind == Enum.CoreGuiType.Backpack)
		gui.__Backpack = on
	end)
	method("UserInputService", "GetMouseLocation", function() return roblox.Vector2.new(960, 540) end)
	method("Camera", "ViewportPointToRay", function(camera) return { Origin = camera.CFrame.Position, Direction = camera.CFrame.LookVector } end)
	method("WorldRoot", "BulkMoveTo", function(_, parts, places)
		assert(#parts == #places, "BulkMoveTo needs one place per part")
		for i, part in parts do part.CFrame = places[i] end
	end)

	property("Model", "__WorldPivot", roblox.CFrame.new())
	method("Model", "PivotTo", function(model, to)
		local move = to * model.__WorldPivot:Inverse()
		for _, d in model:GetDescendants() do if d:IsA("BasePart") then d.CFrame = move * d.CFrame end end
		model.__WorldPivot = to
	end)

	implementProperty("GuiObject", "__Position", function(o) return o.Position end, function(o, v) o.Position = v end)

	-- Exact box against box (separating axes), like Roblox's query.
	local function overlaps(cf, size, part)
		local a = { cf.RightVector, cf.UpVector, cf.LookVector }
		local b = { part.CFrame.RightVector, part.CFrame.UpVector, part.CFrame.LookVector }
		local ha, hb = { size.X / 2, size.Y / 2, size.Z / 2 }, { part.Size.X / 2, part.Size.Y / 2, part.Size.Z / 2 }
		local d = part.CFrame.Position - cf.Position
		local axes = { a[1], a[2], a[3], b[1], b[2], b[3] }
		for _, u in a do for _, v in b do
			local c = u:Cross(v)
			if c.Magnitude > 1e-4 then table.insert(axes, c.Unit) end
		end end
		for _, axis in axes do
			local r = 0
			for i = 1, 3 do r += ha[i] * math.abs(axis:Dot(a[i])) + hb[i] * math.abs(axis:Dot(b[i])) end
			if math.abs(d:Dot(axis)) > r then return false end
		end
		return true
	end
	method("WorldRoot", "GetPartBoundsInBox", function(_, cf, size, params)
		local hits = {}
		for _, part in params.FilterDescendantsInstances do
			if (part.CFrame.Position - cf.Position).Magnitude < (part.Size.Magnitude + size.Magnitude) / 2 and overlaps(cf, size, part) then
				table.insert(hits, part)
			end
		end
		return hits
	end)

	local heights
	local function land(x, z)
		if not heights then
			local source = game:GetService("ServerScriptService").Server.Land.Source
			heights = { left = tonumber(source:match("Left=(%-?%d+)")), top = tonumber(source:match("Top=(%-?%d+)")), lines = {} }
			local from = source:find("Heights=", 1, true)
			local to = source:find("Covers=", 1, true)
			for line in source:sub(from, to):gmatch('"([^"]*)"') do table.insert(heights.lines, line) end
		end
		local function digit(line, i) local n = string.byte(line, i) return n > 92 and n - 36 or n - 35 end
		local function at(i, j)
			local line = heights.lines[j + 1]
			if not line or i < 0 or i * 2 + 2 > #line then return nil end
			return (digit(line, i * 2 + 1) * 90 + digit(line, i * 2 + 2)) / 20 - 40
		end
		local a, b = (x - heights.left) / 8, (z - heights.top) / 8
		local i, j = math.floor(a), math.floor(b)
		local u, v = a - i, b - j
		local p, q, r, w = at(i, j), at(i + 1, j), at(i, j + 1), at(i + 1, j + 1)
		return p and q and r and w and (p * (1 - u) + q * u) * (1 - v) + (r * (1 - u) + w * u) * v or nil
	end
	-- A ray against solid parts, treating every shape as its box.
	local solids
	method("WorldRoot", "Raycast", function(_, origin, direction, params)
		if not solids then
			solids = {}
			for _, root in params.FilterDescendantsInstances do
				for _, d in root:GetDescendants() do
					if d:IsA("BasePart") then
						table.insert(solids, { part = d, reach = d.Size.Magnitude / 2, still = not d:HasTag("Mover"), at = d.CFrame.Position })
					end
				end
			end
		end
		local best
		for _, s in solids do
			local centre = s.still and s.at or s.part.CFrame.Position
			if (centre - origin).Magnitude < s.reach + direction.Magnitude and s.part.CanCollide then
				local o, d = s.part.CFrame:PointToObjectSpace(origin), s.part.CFrame:VectorToObjectSpace(direction)
				local near, far = 0, 1
				for _, axis in { "X", "Y", "Z" } do
					local half = s.part.Size[axis] / 2
					if math.abs(d[axis]) < 1e-9 then
						if math.abs(o[axis]) > half then near = 2 end
					else
						local a, b = (-half - o[axis]) / d[axis], (half - o[axis]) / d[axis]
						near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
					end
				end
				if near <= far and (not best or near < best.near) then best = { near = near, Instance = s.part, Position = origin + direction * near } end
			end
		end
		-- The land itself, from the survey the server shapes it from.
		if direction.Y < 0 and math.abs(direction.X) + math.abs(direction.Z) < 0.01 then
			for _, root in params.FilterDescendantsInstances do
				if root.ClassName == "Terrain" then
					local high = land(origin.X, origin.Z)
					local near = high and (origin.Y - high) / -direction.Y
					if near and near >= 0 and near <= 1 and (not best or near < best.near) then best = { near = near, Instance = root, Position = Vector3.new(origin.X, high, origin.Z) } end
				end
			end
		end
		return best
	end)

	local Players = game:GetService("Players")
	property("Players", "__LocalPlayer", nil)
	property("Player", "__Character", nil)
	property("Player", "__UserId", 0)
	property("Player", "__RespawnLocation", nil)
	method("Players", "GetPlayers", function() return E.player and not E.removed and { E.player } or {} end)
	method("Players", "GetPlayerByUserId", function(_, id) return E.player and E.player.__UserId == id and E.player or nil end)
	method("Players", "GetNameFromUserIdAsync", function(_, id) return "Player" .. id end)
	E.spawns = 0
	local function loadCharacter(player)
		task.wait(0.1)
		assert(player.__RespawnLocation, "spawned with no RespawnLocation")
		E.spawns += 1
		local model = Instance.new("Model")
		model.Name = player.Name
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Size = Vector3.new(2, 2, 1)
		root.CFrame = player.__RespawnLocation.CFrame + Vector3.new(0, 3, 0)
		root.Parent = model
		local humanoid = Instance.new("Humanoid")
		humanoid.RigType = Enum.HumanoidRigType.R15
		humanoid.CameraOffset = Vector3.zero
		humanoid.Parent = model
		local limbs = { UpperTorso = root }
		for name, place in { Head = Vector3.new(0, 1.6, 0), UpperTorso = Vector3.new(0, 0.4, 0), LeftUpperArm = Vector3.new(-1.5, 0.8, 0), LeftHand = Vector3.new(-1.5, -0.6, 0), RightUpperArm = Vector3.new(1.5, 0.8, 0), RightHand = Vector3.new(1.5, -0.6, 0) } do
			local limb = Instance.new("Part")
			limb.Name, limb.Size, limb.CFrame = name, Vector3.new(1, 1, 1), root.CFrame + place
			limb.Parent = model
			limbs[name] = limb
		end
		for _, arm in { "Left", "Right" } do
			local joint = Instance.new("Motor6D")
			joint.Name, joint.Part0, joint.Part1 = arm .. "Shoulder", limbs.UpperTorso, limbs[arm .. "UpperArm"]
			joint.Parent = limbs[arm .. "UpperArm"]
		end
		model.Parent = workspace
		player.__Character = model
		lazySignal(player, "CharacterAdded"):Fire(model)
	end
	method("Player", "LoadCharacterAsync", loadCharacter)
	method("Player", "LoadCharacterWithHumanoidDescriptionAsync", loadCharacter)

	method("RemoteEvent", "FireServer", function(remote, ...) lazySignal(remote, "OnServerEvent"):Fire(E.player, ...) end)

	-- Data stores. E.storeDown makes every request fail.
	local function dataStore(name)
		E.saves[name] = E.saves[name] or {}
		local data = E.saves[name]
		local function guard() if E.storeDown then error("502: data store is down") end end
		local s = {}
		function s:GetAsync(key) guard(); return data[key] end
		function s:UpdateAsync(key, f)
			guard()
			local v = f(data[key])
			if v ~= nil then data[key] = v end
			return data[key]
		end
		function s:GetSortedAsync(ascending, size)
			guard()
			assert(ascending == true)
			local list = {}
			for k, v in data do table.insert(list, { key = k, value = v }) end
			table.sort(list, function(a, b) return a.value < b.value end)
			return { GetCurrentPage = function() return { table.unpack(list, 1, size) } end }
		end
		return s
	end
	method("DataStoreService", "GetDataStore", function(_, name)
		if E.unpublished then error("You must publish this place to the web to access DataStore.") end
		return dataStore(name)
	end)
	method("DataStoreService", "GetOrderedDataStore", function(_, name)
		if E.unpublished then error("You must publish this place to the web to access DataStore.") end
		return dataStore(name)
	end)

	--------------------------------------------------------------------- gui
	property("GuiService", "__ViewportDisplaySize", Enum.DisplaySize.Large)
	property("GuiService", "__ReducedMotionEnabled", false)
	property("GuiService", "__MenuIsOpen", false)
	property("UserInputService", "__PreferredInput", Enum.PreferredInput.Gamepad)
	method("UserInputService", "GetImageForKeyCode", function(_, key) return "rbxasset://textures/ui/Controls/xbox" .. key.Name .. ".png" end)
	property("ScreenGui", "__AbsoluteSize", function() return E.screen or roblox.Vector2.new(1920, 1022) end, true)
	local selected
	implementProperty("GuiService", "__SelectedObject", function() return selected end, function(_, object)
		if selected == object then return end
		local old = selected
		selected = object
		if old then lazySignal(old, "SelectionLost"):Fire() end
		if object then
			assert(object.Selectable, "selected something that is not selectable")
			lazySignal(object, "SelectionGained"):Fire()
		end
	end)
	local actions = {}
	local function bind(_, name, f, touch, priority, ...)
		actions[name] = { f = f, priority = priority, keys = { ... }, order = E.now }
	end
	method("ContextActionService", "BindAction", function(s, name, f, touch, ...) bind(s, name, f, touch, 2000, ...) end)
	method("ContextActionService", "BindActionAtPriority", bind)
	method("ContextActionService", "UnbindAction", function(_, name) actions[name] = nil end)
	function E.press(key, state)
		local list = {}
		for name, action in actions do
			if table.find(action.keys, key) then table.insert(list, { name, action }) end
		end
		table.sort(list, function(a, b) return a[2].priority > b[2].priority end)
		for _, item in list do
			if item[2].f(item[1], state or Enum.UserInputState.Begin, {}) == Enum.ContextActionResult.Sink then break end
		end
	end
	method("BindableEvent", "Fire", function(e, ...) lazySignal(e, "Event"):Fire(...) end)
	E.voxels = 0
	method("Terrain", "WriteVoxelChannels", function(_, region, size, channels)
		assert(size == 4, "voxels are 4 studs")
		local solid = channels.SolidOccupancy
		assert(#channels.SolidMaterial == #solid and #channels.LiquidOccupancy == #solid, "channels differ in size")
		E.voxels += #solid * #solid[1] * #solid[1][1]
	end)
	method("Terrain", "SetMaterialColor", function() end)
	method("WireframeHandleAdornment", "AddLines", function(_, points) assert(#points > 0 and #points % 2 == 0, "AddLines needs pairs of points") end)
	method("Sound", "Play", function(s)
		table.insert(E.played, s.Name)
		loaded(s)
		slot(s).started = E.now
		if s.Name:sub(1, 4) == "Deck" then table.insert(E.songs, { id = s.SoundId, at = E.now, ready = loaded(s) }) end
	end)
	method("Sound", "Stop", function(s) slot(s).started = nil end)
	method("HapticEffect", "Play", function(s) table.insert(E.rumbled, s.Name) end)
	method("ParticleEmitter", "Emit", function(emitter, n)
		if emitter.Parent.Name == "Confetti" then E.confetti = (E.confetti or 0) + n else E.sparks = (E.sparks or 0) + n end
	end)
	method("TweenService", "Create", function(_, object, info, goal)
		return { Play = function()
			task.delay(info.time, function() for k, v in goal do object[k] = v end end)
		end }
	end)

	---------------------------------------------------------- running scripts
	local modules = {}
	local environment
	local function run(source)
		local env = table.clone(environment)
		env.script = source
		-- Lune cannot supply values the live engine computes, so reads and writes
		-- of those few go to stand-ins named __Property.
		local text = source.Source
		for _, name in LIVE do
			text = text:gsub("([%w_%)%]]+)%.(" .. name .. ")%f[^%w_]", function(owner, found)
				-- Only parts need the stand-in for Position. Interface and coordinates have their own.
				local plain = owner == "Enum" or owner == "CFrame" or (found == "Position" and owner ~= "part")
				return plain and owner .. "." .. found or owner .. ".__" .. found
			end)
		end
		-- Uploads come from the test, through E.assets.
		text = text:gsub("InsertService:LoadAsset", "loadAsset")
		env.loadAsset = function(id) return assert(E.assets and E.assets(id), "asset " .. tostring(id) .. " is not available") end
		return luau.load(text, { debugName = source.Name, environment = env, injectGlobals = true })
	end
	local side = "server"
	local function requireModule(module)
		if type(module) == "table" then return module end
		local cache = modules[side] or {}
		modules[side] = cache
		if cache[module] == nil then cache[module] = run(module)() end
		return cache[module]
	end
	E.controls = true
	environment = {
		game = game, workspace = workspace, Instance = Instance, task = task, Enum = Enum,
		Vector3 = setmetatable({ FromNormalId = function(side)
			return ({ Right = Vector3.xAxis, Left = -Vector3.xAxis, Top = Vector3.yAxis, Bottom = -Vector3.yAxis, Back = Vector3.zAxis, Front = -Vector3.zAxis })[side.Name]
		end }, { __index = Vector3 }), Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, UDim = roblox.UDim, UDim2 = roblox.UDim2,
		Font = roblox.Font, NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, Region3 = roblox.Region3, ColorSequence = roblox.ColorSequence,
		TweenInfo = { new = function(t, style) return { time = t, style = style } end },
		OverlapParams = { new = function() return {} end }, RaycastParams = { new = function() return {} end },
		Random = { new = function() return { NextNumber = function(_, low, high) return (low or 0) + math.random() * ((high or 1) - (low or 0)) end, NextInteger = function(_, low, high) return math.random(low, high) end } end },
		os = setmetatable({ clock = function() return E.now end }, { __index = os }),
		warn = function(...) table.insert(E.warnings, table.concat({ tostring((...)), tostring((select(2, ...))), tostring((select(3, ...))) }, " ")) end,
		require = function(module)
			if typeof(module) == "Instance" and module.Name == "PlayerModule" then
				return { GetControls = function() return {
					Enable = function() E.controls = true end, Disable = function() E.controls = false end } end }
			end
			return requireModule(module)
		end,
	}

	local function runScript(where, source)
		task.spawn(function()
			local before = side
			side = where
			run(source)()
			side = before
		end)
	end
	-- A client script on its own, for tests that skip the frame loop.
	function E.client(name)
		side = "client"
		return requireModule(game:GetService("StarterPlayer").StarterPlayerScripts.Client:FindFirstChild(name))
	end
	function E.startServer()
		runScript("server", game:GetService("ServerScriptService").Server.Main)
	end
	function E.join(userId, name)
		local player = Instance.new("Player")
		player.Name = name
		player.__UserId = userId
		player.Parent = Players
		E.player, E.removed = player, false
		Players.__LocalPlayer = player
		local gui = Instance.new("PlayerGui")
		gui.Name = "PlayerGui"
		gui.Parent = player
		local scripts = Instance.new("PlayerScripts")
		scripts.Name = "PlayerScripts"
		scripts.Parent = player
		local module = Instance.new("ModuleScript")
		module.Name = "PlayerModule"
		module.Parent = scripts
		E.gui = gui
		lazySignal(Players, "PlayerAdded"):Fire(player)
	end
	function E.startClient()
		local client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
		runScript("client", client.Main)
	end
	function E.leave()
		E.removed = true
		lazySignal(Players, "PlayerRemoving"):Fire(E.player)
	end

	-- Attribute changes reach scripts at the end of each frame.
	local seen = {}
	local function sendAttributes()
		if not E.player then return end
		local current = E.player:GetAttributes()
		local changed = {}
		for k, v in current do if seen[k] ~= v then table.insert(changed, k) end end
		for k in seen do if current[k] == nil then table.insert(changed, k) end end
		seen = current
		for _, k in changed do lazySignal(E.player, "Attribute:" .. k):Fire() end
	end

	local runService = game:GetService("RunService")
	function E.step(seconds, each)
		local frames = math.max(1, math.floor(seconds * 60 + 0.5))
		for _ = 1, frames do
			E.now += 1 / 60
			lazySignal(runService, "PreSimulation"):Fire(1 / 60)
			if each then each() end
			lazySignal(runService, "PreRender"):Fire(1 / 60)
			lazySignal(runService, "Heartbeat"):Fire(1 / 60)
			table.sort(queue, function(a, b) return a.at < b.at end)
			while queue[1] and queue[1].at <= E.now do table.remove(queue, 1).run() end
			sendAttributes()
		end
	end
	function E.root()
		return E.player.__Character and E.player.__Character:FindFirstChild("HumanoidRootPart")
	end
	return E
end
