-- A small stand-in for Roblox: runs the real scripts from the built place file. Lune checks the names and kinds of properties.
local fs, luau, roblox, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde")
local LIVE = { "AbsoluteSize", "AbsolutePosition", "LocalPlayer", "UserId", "CurrentCamera", "ViewportSize", "IsPlaying", "SelectedObject", "DisplayName" }
return function(file, options)
  local E = { now = 100, warnings = {}, assets = options.assets, saved = options.saved or {}, sounds = {}, screen = options.screen or roblox.Vector2.new(844, 390), touch = options.touch ~= false, sent = {}, bursts = 0 }
  local game = roblox.deserializePlace(fs.readFile(file)); local Instance, Enum, V2 = roblox.Instance, roblox.Enum, roblox.Vector2; E.game = game
  local function service(n) return game:GetService(n) end
  -- ---- tasks
  local queue = {}
  local function resume(co, ...) local ok, e = coroutine.resume(co, ...); if not ok then error("script error: " .. tostring(e) .. "\n" .. debug.traceback(co), 0) end end
  local task_ = {}
  function task_.spawn(f, ...) local co = coroutine.create(f); resume(co, ...); return co end
  function task_.wait(t) local co = coroutine.running(); local from = E.now; table.insert(queue, { at = E.now + (t or 0) + 1e-6, run = function() resume(co, E.now - from) end }); return coroutine.yield() end
  function task_.delay(t, f, ...) local a = { ... }; table.insert(queue, { at = E.now + t, run = function() task_.spawn(f, table.unpack(a)) end }) end
  task_.defer = function(f, ...) task_.delay(0, f, ...) end
  -- ---- signals and slots
  local signals = {}
  local function signal(i, n) signals[i] = signals[i] or {}; local s = signals[i][n]; if not s then s = { list = {} }; signals[i][n] = s; function s:Connect(f) table.insert(self.list, f); return { Disconnect = function() end } end function s:Once(f) local function g(...) table.remove(self.list, table.find(self.list, g)); f(...) end return self:Connect(g) end function s:Wait() local co = coroutine.running(); self.once = self.once or {}; table.insert(self.once, co); return coroutine.yield() end function s:Fire(...) local o = self.once or {}; self.once = nil; for _, co in o do resume(co, ...) end for _, f in table.clone(self.list) do task_.spawn(f, ...) end end end return s end
  E.signal = signal
  for class, names in { Sound = { "Ended" }, Players = { "PlayerRemoving", "PlayerAdded" }, RemoteEvent = { "OnServerEvent", "OnClientEvent" }, UnreliableRemoteEvent = { "OnServerEvent", "OnClientEvent" }, RunService = { "Heartbeat" }, UserInputService = { "InputBegan", "InputEnded", "InputChanged", "TouchStarted", "TouchMoved", "TouchEnded", "WindowFocusReleased" }, GuiService = { "MenuOpened" }, GuiButton = { "Activated" } } do for _, n in names do roblox.implementProperty(class, n, function(i) return signal(i, n) end, function() error(n .. " is read only") end) end end
  local slots = {}
  local function property(class, name, get) roblox.implementProperty(class, name, function(i) local v = slots[i] and slots[i][name]; if v == nil then v = if type(get) == "function" then get(i) else get end return v end, function(i, v) slots[i] = slots[i] or {}; slots[i][name] = v end) end
  local function size(g) local p = g.Parent; if g:IsA("ScreenGui") then return E.screen end local P = if p and (p:IsA("GuiObject") or p:IsA("ScreenGui")) then size(p) else E.screen; local w, h = g.Size.X.Scale * P.X + g.Size.X.Offset, g.Size.Y.Scale * P.Y + g.Size.Y.Offset
    if (g.AutomaticSize == Enum.AutomaticSize.Y or g.AutomaticSize == Enum.AutomaticSize.XY) and w > 0 then -- about as high as its text or its cells
      if (g:IsA("TextLabel") or g:IsA("TextButton")) and g.Text ~= "" then h = math.max(h, 12 + math.ceil(#string.gsub(g.Text, "<.->", "") * g.TextSize * 0.55 / w) * g.TextSize * 1.2) end
      local cells = g:FindFirstChildOfClass("UIGridLayout"); if cells then local n = 0; for _, c in g:GetChildren() do if c:IsA("GuiObject") then n += 1 end end h = math.max(h, math.ceil(n / math.max(1, cells.FillDirectionMaxCells)) * (cells.CellSize.Y.Offset + cells.CellPadding.Y.Offset)) end
    end return V2.new(w, h) end
  E.size = size
  property("GuiObject", "__AbsoluteSize", size); property("GuiObject", "__AbsolutePosition", V2.new(0, 0)); property("Players", "__LocalPlayer", nil); property("Player", "__UserId", 7); property("Player", "__DisplayName", "Tester"); property("Sound", "__IsPlaying", false); property("GuiService", "__SelectedObject", nil); property("ViewportFrame", "__CurrentCamera", nil); service("UserInputService").MouseBehavior = Enum.MouseBehavior.Default
  local camera = Instance.new("Camera"); E.camera = camera; property("Workspace", "__CurrentCamera", function() return camera end); property("Camera", "__ViewportSize", function() return E.screen end)
  roblox.implementProperty("RemoteFunction", "OnServerInvoke", function(i) return slots[i].f end, function(i, f) slots[i] = { f = f } end)
  local function method(c, n, f) roblox.implementMethod(c, n, f) end
  local bound; method("ContentProvider", "PreloadAsync", function() task_.wait(0.1) end)
  local marks = {}; method("Instance", "GetAttributeChangedSignal", function(i, n) local s = signal(i, "attribute" .. n); marks[s] = { i, n, i:GetAttribute(n) }; return s end); method("DataModel", "IsLoaded", function() return true end); method("Trail", "Clear", function() E.cleared = (E.cleared or 0) + 1 end)
  method("Instance", "GetPropertyChangedSignal", function(i, n) return signal(i, "changed" .. n) end)
  method("Instance", "WaitForChild", function(i, n) for _ = 1, 200 do local c = i:FindFirstChild(n); if c then return c end task_.wait(0.05) end error("gave up on " .. n) end)
  method("DataModel", "BindToClose", function(_, f) E.close = f end); method("Players", "GetPlayers", function() return if E.player then if E.friend then { E.player, E.friend } else { E.player } else {} end); method("Players", "GetPlayerByUserId", function() return E.friend or E.player end)
  method("RemoteEvent", "FireServer", function(r, ...) signal(r, "OnServerEvent"):Fire(E.player, ...) end); method("RemoteEvent", "FireClient", function(r, who, ...) E.told = { ... } end); method("RemoteFunction", "InvokeServer", function(r, ...) return slots[r].f(E.player, ...) end)
  method("UnreliableRemoteEvent", "FireServer", function(r, ...) signal(r, "OnServerEvent"):Fire(E.player, ...) end); method("UnreliableRemoteEvent", "FireClient", function(r, who, ...) table.insert(E.sent, { ... }) end)
  method("GroupService", "GetGroupInfoAsync", function(_, id) assert(id == 55); task_.wait(0.1); return { Owner = if options.owner then { Id = 7 } else nil } end)
  method("StarterGui", "SetCoreGuiEnabled", function() end); method("RunService", "BindToRenderStep", function(_, _, _, f) bound = f end)
  method("UserInputService", "GetFocusedTextBox", function() return nil end); method("UserInputService", "IsMouseButtonPressed", function() return false end)
  method("WorldRoot", "BulkMoveTo", function(_, parts, places) assert(#parts == #places, "one place for each part"); for i, p in parts do assert(places[i].X == places[i].X, "a place is not a number"); p.CFrame = places[i] end end)
  method("Sound", "Play", function(s) slots[s] = slots[s] or {}; slots[s].__IsPlaying = true; table.insert(E.sounds, s.Name) end); method("Sound", "Stop", function(s) slots[s].__IsPlaying = false end); method("Sound", "Pause", function(s) slots[s].__IsPlaying = false end); method("Sound", "Resume", function(s) slots[s].__IsPlaying = true end); method("ParticleEmitter", "Emit", function(_, n) E.bursts += n end)
  method("DataStoreService", "GetDataStore", function() if options.unpublished then error("You must publish this place") end local function ask() E.asked = (E.asked or 0) + 1; task_.wait(options.slow or 0.05); if options.down then error("down") end end -- every call takes a while
    return { GetAsync = function(_, k) ask(); return E.saved[k] end, UpdateAsync = function(_, k, f) ask(); local v = f(E.saved[k]); if v ~= nil then assert(type(v) == "string" and #v < 4e6); E.saved[k] = v end return v end } end)
  method("HttpService", "JSONEncode", function(_, t) return serde.encode("json", t) end); method("HttpService", "JSONDecode", function(_, t) return serde.decode("json", t) end)
  E.mesh = { 0, 0 }; method("AssetService", "CreateEditableMesh", function() if options.nomesh then error("The Mesh / Image APIs are not allowed here") end local n, m, low, high = 0, 0, nil, nil; return { size = function() assert((low + high).Magnitude < 0.01, "the middle of the mesh is not at 0"); return high - low end, AddVertex = function(_, p) assert(p.X == p.X); n += 1; E.mesh[1] += 1; low, high = if low then low:Min(p) else p, if high then high:Max(p) else p; assert(n <= 60000); return n end, AddTriangle = function(_, a, b, c) assert(a <= n and b <= n and c <= n and a ~= b and b ~= c and a ~= c); m += 1; assert(m <= 20000); E.mesh[2] += 1 end } end)
  method("AssetService", "CreateMeshPartAsync", function(_, mesh) local p = Instance.new("MeshPart"); p.Size = mesh.size(); return p end)
  -- ---- scripts
  local kept, env = {}, nil
  local function run(s, side)
    local text = s.Source; local ours = side == "server" or s:IsDescendantOf(service("StarterPlayer")); for _, n in if ours then LIVE else {} do text = text:gsub("([%w_%)%]]+)%.(" .. n .. ")%f[^%w_]", "%1.__%2") end
    text = text:gsub("InsertService:LoadAsset", "loadAsset"):gsub("game%.CreatorType", if options.group then "Enum.CreatorType.Group" else "Enum.CreatorType.User"):gsub("game%.CreatorId", if options.group then "55" elseif options.owner then "7" else "99"):gsub("UserInputService%.TouchEnabled", tostring(E.touch)):gsub("UserInputService%.KeyboardEnabled", tostring(not E.touch)):gsub("UserInputService%.GamepadEnabled", "false")
    local e = table.clone(env); e.script = s; e.require = function(m) assert(typeof(m) == "Instance", "require wants a module"); kept[side] = kept[side] or {}; local k = kept[side]; if k[m] == nil then if m.ClassName ~= "ModuleScript" then error(m.Name .. " is a " .. m.ClassName) end k[m] = run(m, side)() end return k[m] end
    return luau.load(luau.compile(text, { optimizationLevel = 2, debugLevel = 1 }), { debugName = s.Name, environment = e, injectGlobals = true, codegenEnabled = true })
  end
  env = { DateTime = { now = function() return { UnixTimestampMillis = math.floor(1.7e12 + E.now * 1000) } end }, Content = { fromObject = function(o) return o end }, game = game, workspace = service("Workspace"), task = task_, Enum = Enum, Instance = Instance, os = setmetatable({ clock = function() return E.now end }, { __index = os }),
    Vector3 = setmetatable({ FromNormalId = function(s) local V = roblox.Vector3; return ({ Right = V.xAxis, Left = -V.xAxis, Top = V.yAxis, Bottom = -V.yAxis, Back = V.zAxis, Front = -V.zAxis })[s.Name] end }, { __index = roblox.Vector3 }),
    warn = function(...) local t = { ... }; for i, v in t do t[i] = tostring(v) end table.insert(E.warnings, table.concat(t, " ")) end, loadAsset = function(id) task_.wait(0.5); return assert(E.assets and E.assets(id), "asset " .. id .. " is not there") end }
  for _, n in { "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Font", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint" } do env[n] = roblox[n] end
  function E.server() task_.spawn(function() run(service("ServerScriptService").Server, "server")() end) end
  function E.join() local p = Instance.new("Player"); p.Name = "Tester"; E.player = p; service("Players").__LocalPlayer = p; local g = Instance.new("PlayerGui"); g.Name = "PlayerGui"; g.Parent = p; E.gui = g; p.Parent = service("Players"); signal(service("Players"), "PlayerAdded"):Fire(p) end
  function E.client() task_.spawn(function() run(service("StarterPlayer").StarterPlayerScripts.Client, "client")() end) end
  local function watch() for s, m in marks do local v = m[1]:GetAttribute(m[2]); if v ~= m[3] then m[3] = v; s:Fire() end end end
  function E.step(seconds, each) for _ = 1, math.max(1, math.floor(seconds * 60 + 0.5)) do E.now += 1 / 60; if each then each() end if bound then bound(1 / 60) end signal(service("RunService"), "Heartbeat"):Fire(1 / 60); watch(); table.sort(queue, function(a, b) return a.at < b.at end); while queue[1] and queue[1].at <= E.now do table.remove(queue, 1).run() end end end
  function E.key(k, on, taken) signal(service("UserInputService"), if on then "InputBegan" else "InputEnded"):Fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard }, taken == true) end -- taken: it was typed in the chat
  function E.pad(k, on) signal(service("UserInputService"), if on then "InputBegan" else "InputEnded"):Fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Gamepad1 }, false) end
  function E.stick(k, x, y) signal(service("UserInputService"), "InputChanged"):Fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Gamepad1, Position = roblox.Vector3.new(x, y, 0) }, false) end
  -- Roblox tells how far the mouse went only while it is held in place.
  function E.click(n, on) signal(service("UserInputService"), if on then "InputBegan" else "InputEnded"):Fire({ UserInputType = Enum.UserInputType["MouseButton" .. n] }, false) end
  function E.mouse(x, y) local free = service("UserInputService").MouseBehavior == Enum.MouseBehavior.Default; signal(service("UserInputService"), "InputChanged"):Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = roblox.Vector3.zero, Delta = roblox.Vector3.new(if free then 0 else x, if free then 0 else y, 0) }, false) end
  function E.finger(id, what, x, y) E.fingers = E.fingers or {}; local f = E.fingers[id] or { UserInputType = Enum.UserInputType.Touch }; E.fingers[id] = f; f.Position = { X = x, Y = y }; signal(service("UserInputService"), what):Fire(f, false); if what == "TouchEnded" then E.fingers[id] = nil end end
  -- A button that cannot be seen, or lies under something that takes the finger, cannot be pressed. Gives back whether it was.
  function E.press(b) local top, i = b, b; while i and i:IsA("GuiObject") do if not i.Visible then return false end top = i; i = i.Parent end
    assert(i and i.ZIndexBehavior == Enum.ZIndexBehavior.Sibling, "without Sibling the menu's shade lies over its own buttons"); for _, o in i:GetChildren() do if o ~= top and o:IsA("GuiObject") and o.Visible and o.Active and o.ZIndex > top.ZIndex then return false end end
    signal(b, "Activated"):Fire(); return true end
  function E.chosen(b) local g = service("GuiService"); if b == false then g.__SelectedObject = nil end return g.__SelectedObject end
  function E.leave() local p = E.player; signal(service("Players"), "PlayerRemoving"):Fire(p); p.Parent = nil; E.player = nil end
  function E.stop() local done = false; task_.spawn(function() if E.close then E.close() end done = true end); return function() return done end end
  return E
end
