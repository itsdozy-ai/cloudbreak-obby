-- Several servers and players in one stand-in for Roblox: every machine has its own copy of the built place, and only what Roblox would copy goes from one to the other.
-- local N = require("./net")("SK8TE.rbxl", { assets = a function or nothing, owner = the number of a player }); see tests/friends.luau
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local LIVE = { "AbsoluteSize", "AbsolutePosition", "LocalPlayer", "UserId", "CurrentCamera", "ViewportSize", "IsPlaying", "SelectedObject", "DisplayName" }
return function(file, options)
  local Instance, Enum, V2 = roblox.Instance, roblox.Enum, roblox.Vector2
  local bytes = fs.readFile(file)
  local N = { now = 100, worlds = {}, owner = options.owner or 1, assets = options.assets, ping = options.ping or 0.05, jitter = options.jitter or 0.03, loss = options.loss or 0, errors = {}, traffic = {}, rng = Random and nil }
  local rand = math.random
  -- ---- who is running
  local cur, home, byGame = nil, setmetatable({}, { __mode = "k" }), {}
  local function within(w, f, ...) local old = cur; cur = w; local r = table.pack(pcall(f, ...)); cur = old; if not r[1] then error(r[2], 0) end return table.unpack(r, 2, r.n) end
  N.within = within
  local queue, seq = {}, 0
  -- a heap by time, then by order
  local function less(a, b) return a.at < b.at or a.at == b.at and a.n < b.n end
  local function push(at, run) seq += 1; local e = { at = at, n = seq, run = run }; table.insert(queue, e); local i = #queue; while i > 1 do local p = i // 2; if less(queue[i], queue[p]) then queue[i], queue[p] = queue[p], queue[i]; i = p else break end end end
  local function pop() local top = queue[1]; local last = table.remove(queue); if #queue > 0 then queue[1] = last; local i = 1; while true do local l, r, m = i * 2, i * 2 + 1, i; if queue[l] and less(queue[l], queue[m]) then m = l end if queue[r] and less(queue[r], queue[m]) then m = r end if m == i then break end queue[i], queue[m] = queue[m], queue[i]; i = m end end return top end
  local function resume(co, ...) local w = home[co]; if w and w.dead then return end local old = cur; cur = w; local ok, e = coroutine.resume(co, ...); cur = old; if not ok then local t = tostring(e); local tag = (if w then w.name else "?") .. ": " .. t; table.insert(N.errors, tag); if options.loud ~= false then print("  SCRIPT ERROR in " .. tag .. "\n" .. debug.traceback(co)) end end end
  local task_ = {}
  function task_.spawn(f, ...) local co = if type(f) == "thread" then f else coroutine.create(f); home[co] = home[co] or cur; resume(co, ...); return co end
  function task_.wait(t) local co = coroutine.running(); home[co] = home[co] or cur; local from = N.now; push(N.now + (t or 0) + 1e-6, function() resume(co, N.now - from) end); return coroutine.yield() end
  function task_.delay(t, f, ...) local a, w = table.pack(...), cur; push(N.now + t, function() if w and w.dead then return end local old = cur; cur = w; task_.spawn(f, table.unpack(a, 1, a.n)); cur = old end) end
  task_.defer = function(f, ...) task_.delay(0, f, ...) end
  N.task = task_
  function N.after(t, f, w) push(N.now + t, function() if w and w.dead then return end local old = cur; cur = w; task_.spawn(f); cur = old end) end
  -- ---- signals and slots
  local signals = {}
  local function signal(i, n)
    signals[i] = signals[i] or {}; local s = signals[i][n]; if s then return s end
    s = { list = {}, world = cur }; signals[i][n] = s
    function s:Connect(f) local e = { f = f, w = cur }; table.insert(self.list, e); if self.waiting then local q = self.waiting; self.waiting = nil; for _, a in q do self:Fire(table.unpack(a, 1, a.n)) end end return { Disconnect = function() local k = table.find(self.list, e); if k then table.remove(self.list, k) end end } end
    function s:Once(f) local c; c = self:Connect(function(...) c.Disconnect(); f(...) end); return c end
    function s:Wait() local co = coroutine.running(); home[co] = home[co] or cur; self.once = self.once or {}; table.insert(self.once, co); return coroutine.yield() end
    function s:Fire(...) local o = self.once or {}; self.once = nil; for _, co in o do resume(co, ...) end for _, e in table.clone(self.list) do if not (e.w and e.w.dead) then local old = cur; cur = e.w; task_.spawn(e.f, ...); cur = old end end end
    return s
  end
  N.signal = signal
  for class, names in { Sound = { "Ended" }, Players = { "PlayerRemoving", "PlayerAdded" }, RemoteEvent = { "OnServerEvent", "OnClientEvent" }, UnreliableRemoteEvent = { "OnServerEvent", "OnClientEvent" }, RunService = { "Heartbeat" }, UserInputService = { "InputBegan", "InputEnded", "InputChanged", "TouchStarted", "TouchMoved", "TouchEnded", "WindowFocusReleased" }, GuiService = { "MenuOpened" }, GuiButton = { "Activated", "MouseButton1Down" } } do for _, n in names do roblox.implementProperty(class, n, function(i) return signal(i, n) end, function() error(n .. " is read only") end) end end
  local slots = {}
  local function property(class, name, get) roblox.implementProperty(class, name, function(i) local v = slots[i] and slots[i][name]; if v == nil then v = if type(get) == "function" then get(i) else get end return v end, function(i, v) slots[i] = slots[i] or {}; slots[i][name] = v end) end
  local SCREEN = V2.new(844, 390)
  local function size(g) if g:IsA("ScreenGui") then return SCREEN end local p = g.Parent; local P = if p and (p:IsA("GuiObject") or p:IsA("ScreenGui")) then size(p) else SCREEN; return V2.new(g.Size.X.Scale * P.X + g.Size.X.Offset, g.Size.Y.Scale * P.Y + g.Size.Y.Offset) end
  property("GuiObject", "__AbsoluteSize", size); property("GuiObject", "__AbsolutePosition", V2.new(0, 0)); property("Players", "__LocalPlayer", nil); property("Player", "__UserId", 0); property("Player", "__DisplayName", "?"); property("Sound", "__IsPlaying", false); property("GuiService", "__SelectedObject", nil); property("ViewportFrame", "__CurrentCamera", nil)
  property("Workspace", "__CurrentCamera", function(i) return cur.camera end); property("Camera", "__ViewportSize", function() return SCREEN end)
  roblox.implementProperty("RemoteFunction", "OnServerInvoke", function(i) return slots[i] and slots[i].f end, function(i, f) slots[i] = { f = f, w = cur } end)
  local function method(c, n, f) roblox.implementMethod(c, n, f) end
  -- ---- what Roblox copies when something goes over a remote
  local function copy(v, to, deep)
    local t = typeof(v)
    if t == "table" then if (deep or 0) > 60 then error("too deep") end local o = {}; local arr = #v > 0; for k, x in v do if arr then if type(k) == "number" then o[k] = copy(x, to, (deep or 0) + 1) end else o[tostring(k)] = copy(x, to, (deep or 0) + 1) end end return o end
    if t == "buffer" then local b = buffer.create(buffer.len(v)); buffer.copy(b, 0, v); return b end
    if t == "function" or t == "thread" then return nil end
    if t == "Instance" then if v.ClassName == "Player" then return to.players[v.__UserId] end return nil end
    return v
  end
  local function weigh(v, seen) local t = typeof(v); if t == "buffer" then return buffer.len(v) + 3 elseif t == "string" then return #v + 3 elseif t == "table" then local n = 2; for k, x in v do n += weigh(k) + weigh(x) end return n end return 9 end
  local function pack(to, ...) local a = table.pack(...); local o = { n = a.n }; for i = 1, a.n do o[i] = copy(a[i], to) end return o end
  local function lag() return N.ping + rand() * N.jitter end
  local function count(w, what, a) local n = 0; for i = 1, a.n do n += weigh(a[i]) end w.traffic[what] = (w.traffic[what] or 0) + 1; w.traffic[what .. "Bytes"] = (w.traffic[what .. "Bytes"] or 0) + n; return n end
  -- reliable: in order. Kept in line by a time that never goes back.
  local function deliver(from, line, reliable, bytes_, f, w) if not reliable then if bytes_ > 1000 then N.traffic.tooBig = (N.traffic.tooBig or 0) + 1; return end if rand() < N.loss then return end end
    local at = N.now + lag(); if reliable then from.order[line] = math.max(at, (from.order[line] or 0) + 1e-6); at = from.order[line] end push(at, function() if w.dead then return end local old = cur; cur = w; f(); cur = old end) end
  local function toServer(r, reliable, ...) local c = cur; local s = c.server; local a = pack(s, ...); local n = count(c, "up" .. r.Name, a); local name = r.Name
    deliver(c, "up", reliable, n, function() local p = s.players[c.id]; if not p or s.joined[c.id] ~= c then return end local rr = s.game:GetService("ReplicatedStorage"):FindFirstChild(name); if rr then signal(rr, "OnServerEvent"):Fire(p, table.unpack(a, 1, a.n)) end end, s) end
  local function toClient(r, reliable, who, ...) local s = cur; assert(typeof(who) == "Instance" and who.ClassName == "Player", "FireClient wants a player"); local c = s.joined[who.__UserId]; if not c or who ~= s.players[who.__UserId] then return end local a = pack(c, ...); local n = count(s, "down" .. r.Name, a); local name = r.Name
    deliver(s, "down" .. c.name, reliable, n, function() local rr = c.game:GetService("ReplicatedStorage"):FindFirstChild(name); if not rr then return end local sg = signal(rr, "OnClientEvent"); if #sg.list == 0 and reliable then sg.waiting = sg.waiting or {}; table.insert(sg.waiting, a) else sg:Fire(table.unpack(a, 1, a.n)) end end, c) end
  method("RemoteEvent", "FireServer", function(r, ...) toServer(r, true, ...) end); method("UnreliableRemoteEvent", "FireServer", function(r, ...) toServer(r, false, ...) end)
  method("RemoteEvent", "FireClient", function(r, ...) toClient(r, true, ...) end); method("UnreliableRemoteEvent", "FireClient", function(r, ...) toClient(r, false, ...) end)
  method("RemoteFunction", "InvokeServer", function(r, ...)
    local c, co = cur, coroutine.running(); home[co] = home[co] or cur; local s, name = c.server, r.Name; local a = pack(s, ...)
    deliver(c, "up", true, 0, function()
      local p = s.players[c.id]; if not p or s.joined[c.id] ~= c then return end local rr = s.game:GetService("ReplicatedStorage"):FindFirstChild(name)
      task_.spawn(function() local got = table.pack(pcall(slots[rr].f, p, table.unpack(a, 1, a.n))); local back = pack(c, table.unpack(got, 1, got.n)); count(s, "down" .. name, back); deliver(s, "down" .. c.name, true, 0, function() if back[1] then resume(co, true, table.unpack(back, 2, back.n)) else table.insert(N.errors, "server " .. name .. ": " .. tostring(back[2])); resume(co, false, back[2]) end end, c) end)
    end, s)
    local r2 = table.pack(coroutine.yield()); if not r2[1] then error(r2[2], 0) end return table.unpack(r2, 2, r2.n) end)
  -- ---- the rest of Roblox
  method("ContentProvider", "PreloadAsync", function() task_.wait(options.preload or 0.1) end)
  method("Instance", "GetAttributeChangedSignal", function(i, n) local s = signal(i, "attribute" .. n); table.insert(cur.marks, { s = s, i = i, n = n, v = i:GetAttribute(n) }); return s end)
  method("DataModel", "IsLoaded", function() return true end); method("Trail", "Clear", function() end)
  method("Instance", "GetPropertyChangedSignal", function(i, n) return signal(i, "changed" .. n) end)
  method("Instance", "WaitForChild", function(i, n, most) local from = N.now; while N.now - from < (most or 1e9) do local c = i:FindFirstChild(n); if c then return c end task_.wait(0.05) end return nil end)
  method("DataModel", "BindToClose", function(_, f) cur.close = f end)
  method("DataModel", "Peek", function(_, t) for k, v in t do cur.peek[k] = v end end)
  method("DataModel", "Hand", function(_, G, controls, act, screen) local H = cur.H; H.G, H.controls, H.act, H.screen = G or H.G, controls or H.controls, act or H.act, screen or H.screen end)
  method("Players", "GetPlayers", function(i) local o = {}; for _, p in i:GetChildren() do if p.ClassName == "Player" then table.insert(o, p) end end return o end)
  method("Players", "GetPlayerByUserId", function(i, id) for _, p in i:GetChildren() do if p.ClassName == "Player" and p.__UserId == id then return p end end return nil end)
  method("GroupService", "GetGroupInfoAsync", function(_, id) N.groupAsks = (N.groupAsks or 0) + 1; task_.wait(0.1); return { Owner = { Id = N.owner } } end)
  method("StarterGui", "SetCoreGuiEnabled", function() end); method("RunService", "BindToRenderStep", function(_, _, _, f) cur.bound = f end)
  method("UserInputService", "GetFocusedTextBox", function() return nil end); method("UserInputService", "IsMouseButtonPressed", function() return false end)
  method("WorldRoot", "BulkMoveTo", function(_, parts, places) assert(#parts == #places, "one place for each part"); for i, p in parts do local c = places[i]; assert(c.X == c.X and c.Y == c.Y and c.Z == c.Z, "a place is not a number"); if N.move ~= false or i == 1 then p.CFrame = c end end end)
  method("Sound", "Play", function(s) slots[s] = slots[s] or {}; slots[s].__IsPlaying = true end); method("Sound", "Stop", function(s) slots[s] = slots[s] or {}; slots[s].__IsPlaying = false end); method("Sound", "Pause", function(s) slots[s] = slots[s] or {}; slots[s].__IsPlaying = false end); method("Sound", "Resume", function(s) slots[s] = slots[s] or {}; slots[s].__IsPlaying = true end); method("ParticleEmitter", "Emit", function() end)
  method("HttpService", "JSONEncode", function(_, t) return serde.encode("json", t) end); method("HttpService", "JSONDecode", function(_, t) return serde.decode("json", t) end)
  method("AssetService", "CreateEditableMesh", function() local low, high, n; n = 0; return { size = function() return high - low end, AddVertex = function(_, p) n += 1; low, high = if low then low:Min(p) else p, if high then high:Max(p) else p; return n end, AddTriangle = function() end } end)
  method("AssetService", "CreateMeshPartAsync", function(_, mesh) local p = Instance.new("MeshPart"); p.Size = mesh.size(); return p end)
  -- ---- the one DataStore that all servers share. store.get / store.set: seconds a call takes; store.down: calls fail; sameKey: seconds between two writes to one key from one server
  local store = { saved = {}, get = 0.15, set = 0.3, down = false, sameKey = options.sameKey or 6, log = {}, calls = 0, minute = {}, over = 0 }; N.store = store
  local function budget() local w = cur; local n = 0; for _ in w.players do n += 1 end; w.calls = w.calls or {}; while w.calls[1] and N.now - w.calls[1] > 60 do table.remove(w.calls, 1) end table.insert(w.calls, N.now); w.most = math.max(w.most or 0, #w.calls); if #w.calls > 60 + 10 * n then store.over += 1; error("502: request was throttled") end store.calls += 1 end
  local function hold(t) if type(t) == "function" then t = t() end return t end
  method("DataStoreService", "GetDataStore", function() return {
    GetAsync = function(_, k) budget(); task_.wait(hold(store.get) * 0.6); if store.down then task_.wait(hold(store.get) * 0.4); error("500: down") end local v = store.saved[k]; task_.wait(hold(store.get) * 0.4); return v end,
    UpdateAsync = function(_, k, f) local w = cur; budget(); w.wrote = w.wrote or {}; local since = N.now - (w.wrote[k] or -99); if since < store.sameKey then task_.wait(store.sameKey - since) end w.wrote[k] = N.now; task_.wait(hold(store.set) * 0.6); if store.down then task_.wait(hold(store.set) * 0.4); error("500: down") end local v = f(store.saved[k]); if v ~= nil then assert(type(v) == "string" and #v < 4194304); store.saved[k] = v; table.insert(store.log, { at = N.now, key = k, server = w.name, text = v }) end task_.wait(hold(store.set) * 0.4); return v end } end)
  function N.kept(id) local s = store.saved["p" .. id]; return s and serde.decode("json", s) end
  -- ---- scripts
  local built = {}
  local function text_(s, side) local path = side .. s:GetFullName(); if built[path] then return built[path] end
    local text = s.Source; local ours = side == "server" or s:IsDescendantOf(cur.game:GetService("StarterPlayer"))
    if side == "client" and s.Name == "Screen" then local a, n = string.gsub(text, "(function Screen%.new%b()\n)", "%1  game:Hand(G, controls, act)\n", 1); local b, m = string.gsub(a, "\n  return me\nend\nreturn Screen", "\n  game:Hand(nil, nil, nil, me)\n  return me\nend\nreturn Screen", 1); assert(n == 1 and m == 1, "Screen looks different"); text = b end
    if side == "client" and s.Name == "Client" then local n; text, n = string.gsub(text, 'tell%("Building the park"%)', "game:Peek({ kept = kept, others = others, letters = letters, powers = powers, store = store, now = function() return { map = map, busy = busy, scene = scene, owner = owner, sure = sure, late = late, wrong = wrong } end })\n%0", 1); assert(n == 1, "Client looks different") end
    for _, n in if ours then LIVE else {} do text = text:gsub("([%w_%)%]]+)%.(" .. n .. ")%f[^%w_]", "%1.__%2") end
    text = text:gsub("InsertService:LoadAsset", "loadAsset"):gsub("game%.CreatorType", if options.group then "Enum.CreatorType.Group" else "Enum.CreatorType.User"):gsub("game%.CreatorId", if options.group then "55" else tostring(N.owner)):gsub("UserInputService%.TouchEnabled", "false"):gsub("UserInputService%.KeyboardEnabled", "true"):gsub("UserInputService%.GamepadEnabled", "false")
    built[path] = luau.compile(text, { optimizationLevel = 2, debugLevel = 1 }); return built[path] end
  local function run(w, s, side)
    local e = table.clone(w.env); e.script = s
    e.require = function(m) assert(typeof(m) == "Instance", "require wants a module"); local k = w.kept; if k[m] == nil then if m.ClassName ~= "ModuleScript" then error(m.Name .. " is a " .. m.ClassName) end k[m] = run(w, m, side)() end return k[m] end
    return luau.load(text_(s, side), { debugName = s.Name, environment = e, injectGlobals = true, codegenEnabled = true })
  end
  local function world(name, side)
    local w = { name = name, side = side, kept = {}, marks = {}, H = {}, peek = {}, players = {}, order = {}, traffic = {}, warnings = {}, camera = Instance.new("Camera") }
    w.game = roblox.deserializePlace(bytes)
    w.env = { DateTime = { now = function() return { UnixTimestampMillis = math.floor(1.7e12 + N.now * 1000) } end }, Content = { fromObject = function(o) return o end }, game = w.game, workspace = w.game:GetService("Workspace"), task = task_, Enum = Enum, Instance = Instance, os = setmetatable({ clock = function() return N.now end }, { __index = os }),
      Vector3 = setmetatable({ FromNormalId = function(s) local V = roblox.Vector3; return ({ Right = V.xAxis, Left = -V.xAxis, Top = V.yAxis, Bottom = -V.yAxis, Back = V.zAxis, Front = -V.zAxis })[s.Name] end }, { __index = roblox.Vector3 }),
      warn = function(...) local t = { ... }; for i, v in t do t[i] = tostring(v) end local s = table.concat(t, " "); table.insert(w.warnings, s); if options.warnings and not string.find(s, "models did not load") then print("  [" .. w.name .. "] " .. string.sub(s, 1, 300)) end end, loadAsset = function(id) task_.wait(0.5); return assert(N.assets and N.assets(id), "asset " .. id .. " is not there") end }
    for _, n in { "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Font", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint" } do w.env[n] = roblox[n] end
    within(w, function() w.game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.Default end)
    table.insert(N.worlds, w); return w
  end
  function N.server(name) local s = world(name or "server", "server"); s.joined = {}; s.synced = {}; within(s, function() task_.spawn(function() run(s, s.game:GetService("ServerScriptService").Server, "server")() end) end)
    function s.stop() local t = { done = false }; for id, c in table.clone(s.joined) do c.leave(true) end within(s, function() task_.spawn(function() local from = N.now; if s.close then s.close() end t.done, t.took = true, N.now - from end) end); N.after(30, function() if not t.done then t.killed = true end s.dead = true end); return t end
    return s end
  -- The server's side of ReplicatedStorage, copied to a client.
  local function sync(c)
    local s = c.server; local from, to = s.game:GetService("ReplicatedStorage"), c.game:GetService("ReplicatedStorage")
    for _, item in from:GetChildren() do if not c.have[item] and not (item:IsA("ModuleScript") or item.Name == "Logic" or item.Name == "Data" or item.Name == "Shared") then c.have[item] = true; if item.Name == "Maps" then local f = Instance.new("Folder"); f.Name = "Maps"; f.Parent = to; c.shelf = f else local k = item:Clone(); k.Parent = to end end end
    local shelf = from:FindFirstChild("Maps"); if shelf and c.shelf then for _, m in shelf:GetChildren() do if not c.have[m] then c.have[m] = true; local k = m:Clone(); k.Parent = c.shelf end end end
    for k, v in from:GetAttributes() do if to:GetAttribute(k) ~= v then to:SetAttribute(k, v) end end
    for id, p in s.players do if c.players[id] then for k, v in p:GetAttributes() do if c.players[id]:GetAttribute(k) ~= v then c.players[id]:SetAttribute(k, v) end end end if not c.players[id] then local q = Instance.new("Player"); q.Name = p.Name; q.__UserId, q.__DisplayName = id, p.__DisplayName; c.players[id] = q; q.Parent = c.game:GetService("Players"); signal(c.game:GetService("Players"), "PlayerAdded"):Fire(q) end end
    for id, q in c.players do if not s.players[id] then signal(c.game:GetService("Players"), "PlayerRemoving"):Fire(q); q.Parent = nil; c.players[id] = nil end end
  end
  --- raw: no client script, only a hand on the remotes (a cheater).
  function N.join(s, id, name, raw)
    local c = world((name or "P" .. id) .. "@" .. s.name, "client"); c.id, c.server, c.have = id, s, {}
    local p = Instance.new("Player"); p.Name = name or "P" .. id; p.__UserId, p.__DisplayName = id, name or "P" .. id
    assert(not s.players[id], "is still there"); s.players[id] = p; s.joined[id] = c; p.Parent = s.game:GetService("Players"); within(s, function() signal(s.game:GetService("Players"), "PlayerAdded"):Fire(p) end)
    within(c, function() sync(c); local me = c.players[id]; c.game:GetService("Players").__LocalPlayer = me; local g = Instance.new("PlayerGui"); g.Name = "PlayerGui"; g.Parent = me; c.gui = g end)
    if not raw then within(c, function() task_.spawn(function() run(c, c.game:GetService("StarterPlayer").StarterPlayerScripts.Client, "client")() end) end) end
    --- What the player's machine sent before he left still arrives; then he is gone.
    function c.leave(now) if c.dead then return end c.dead = true; local function gone() if s.dead or s.players[id] ~= p then return end within(s, function() signal(s.game:GetService("Players"), "PlayerRemoving"):Fire(p) end); s.players[id] = nil; s.joined[id] = nil; p.Parent = nil end if now then gone() else push(N.now + N.ping + N.jitter + 0.01, gone) end end
    function c.fire(name_, ...) local a = table.pack(...); within(c, function() c.game:GetService("ReplicatedStorage")[name_]:FireServer(table.unpack(a, 1, a.n)) end) end
    function c.invoke(name_, ...) local a = table.pack(...); local out = {}; within(c, function() task_.spawn(function() out.r = table.pack(pcall(function() return c.game:GetService("ReplicatedStorage")[name_]:InvokeServer(table.unpack(a, 1, a.n)) end)) end) end); return out end
    local UIS = c.game:GetService("UserInputService")
    function c.key(k, on) within(c, function() signal(UIS, if on then "InputBegan" else "InputEnded"):Fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard }, false) end) end
    function c.tap(k, t) c.key(k, true); N.after(t or 0.08, function() c.key(k, false) end, c) end
    function c.act(f, ...) return within(c, f, ...) end
    function c.bodies() local o = {}; for _, f in c.game:GetService("Workspace"):GetChildren() do local n = string.match(f.Name, "^Skater (%d+)$"); if n then o[tonumber(n)] = f end end return o end
    function c.at() local h = c.H.G.pose.p[0]; return roblox.Vector3.new(h[0], h[1], h[2]) end
    return c
  end
  local tick = 0
  function N.step(seconds, each)
    for _ = 1, math.max(1, math.floor(seconds * 60 + 0.5)) do
      N.now += 1 / 60; tick += 1; if each then each() end
      while queue[1] and queue[1].at <= N.now do pop().run() end
      for _, w in table.clone(N.worlds) do if not w.dead then
        if w.side == "client" then if not w.server.dead then sync(w) end if w.bound then within(w, w.bound, 1 / 60) end end
        within(w, function() signal(w.game:GetService("RunService"), "Heartbeat"):Fire(1 / 60) end)
        for _, m in w.marks do local v = m.i:GetAttribute(m.n); if v ~= m.v then m.v = v; within(w, function() m.s:Fire() end) end end
      end end
    end
    for i = #N.worlds, 1, -1 do if N.worlds[i].dead then table.remove(N.worlds, i) end end
  end
  --- Until f() says so. Gives back how long it took, or nil.
  function N.till(f, most) local from = N.now; while not f() do if N.now - from > (most or 60) then return nil end N.step(1 / 60) end return N.now - from end
  return N
end
