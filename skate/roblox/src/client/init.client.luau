-- SK8TE. All the skating happens here, on the player's own machine; the server only brings models and keeps progress.
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local K = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Scale"))

local gui = Instance.new("ScreenGui"); gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.ScreenInsets = "Skate", false, true, Enum.ScreenInsets.DeviceSafeInsets; gui.Parent = player:WaitForChild("PlayerGui")
local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
local cover = Instance.new("TextLabel"); cover.Size, cover.BackgroundColor3, cover.TextColor3, cover.TextSize, cover.ZIndex = UDim2.fromScale(1, 1), Color3.fromRGB(24, 22, 30), Color3.fromRGB(242, 181, 68), 34, 50; cover.FontFace, cover.RichText = FONT, true; cover.Parent = gui
local function tell(t) cover.Text = 'SK8TE<br/><font size="16" color="#fff4dc">' .. t .. "</font>" end tell("Lacing up")
for _, t in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.PlayerList } do pcall(function() StarterGui:SetCoreGuiEnabled(t, false) end) end

pcall(function() game:GetService("GuiService").TouchControlsEnabled = false end)

-- ---------------------------------------------------------------- getting ready, a little at a time
local J = require(ReplicatedStorage.Logic:WaitForChild("js"))
local from = os.clock(); local function pause() if os.clock() - from > 0.012 then RunService.Heartbeat:Wait(); from = os.clock() end end
-- Lists count from 0 in the game's logic and from 1 in Roblox's own text format.
local function out(v) if type(v) ~= "table" then return v end local o = {}; if J.isArray(v) then for i = 0, J.len(v) - 1 do o[i + 1] = out(v[i]) end else for k, x in v do o[tostring(k)] = out(x) end end return o end
local function back(v) if type(v) ~= "table" then return v end local o = {}; if v[1] ~= nil then for i, x in v do o[i - 1] = back(x) end else for k, x in v do o[k] = back(x) end end return o end
function J.stringify(t) return HttpService:JSONEncode(out(t)) end
function J.parse(s) return back(HttpService:JSONDecode(s)) end
local info = require(ReplicatedStorage.Data:WaitForChild("Park")); pause()
local park = { solid = require(ReplicatedStorage.Logic.unpack).solid(info.solid, function(n) pause(); return require(ReplicatedStorage.Data:WaitForChild(n)) end, pause), edges = info.edges, spawns = info.spawns, zones = info.zones, bounds = info.bounds }
tell("Fetching your progress")
local kept = { settings = { assists = "easy", flick = true, stance = "regular", camera = "normal", invert = false, sound = true, taught = false }, rules = nil }
do local ok, text = pcall(function() return ReplicatedStorage:WaitForChild("Load", 20):InvokeServer() end); if ok and type(text) == "string" then local fine, t = pcall(function() return HttpService:JSONDecode(text) end); if fine and type(t) == "table" then for k in kept.settings do if type(t.settings) == "table" and type(t.settings[k]) == type(kept.settings[k]) then kept.settings[k] = t.settings[k] end end kept.rules = if type(t.rules) == "string" then t.rules else nil end end end
local function keep() ReplicatedStorage.Save:FireServer(HttpService:JSONEncode(kept)) end
local store = { getItem = function() return kept.rules or "null" end, setItem = function(_, text) kept.rules = text; keep() end }
tell("Waxing the ledges"); pause()
local G = require(ReplicatedStorage.Logic.play.main).createPlay({ park = park, store = store }); local S = G.S; pause()

local Body, Controls, Screen, Sounds = require(script.Body), require(script.Controls), require(script.Screen), require(script.Sounds)
local settings, screen = kept.settings, nil
local controls = Controls.new(gui, function() if screen then screen.toggle() end end)
controls.state = function() return S.mode == "air", S.pop or 1 end
local sounds = Sounds.new(G)
local function set(name, value) if name == "assists" then G.sim.set({ assists = value }) elseif name == "stance" then G.sim.set({ stance = value }) elseif name == "camera" then G.cam.set(value) elseif name == "invert" then controls.invert = value elseif name == "flick" then controls.setFlick(value) elseif name == "sound" then sounds.on = value end end
for k, v in settings do set(k, v) end
local function spawn_(i) G.sim.respawn(i); G.cam.reset(S) end
screen = Screen.new(gui, G, park, controls, { settings = settings, spawn = spawn_, set = function(n, v) set(n, v); keep() end, reset = function() G.rules.resetProgress() end }, sounds)
screen.teach(not settings.taught)
local first = 0; for i, s in J.each(park.spawns) do if string.find(string.lower(s.name), "street east") then first = i end end
spawn_(first)
local me, others = Body.new("Skater"), {}

-- The letters S, K, A, T and E stand around the park.
local letters = {}
for _, l in J.each(G.rules.hud.letters) do
  local p = Instance.new("Part"); p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = Vector3.one, 1, true, false, false, false; p.CFrame = CFrame.new(Vector3.new(l.pos[0], l.pos[1], l.pos[2]) * K)
  local b = Instance.new("BillboardGui"); b.Size, b.LightInfluence, b.MaxDistance = UDim2.fromScale(3.4, 3.4), 0, 260; local t = Instance.new("TextLabel"); t.Size, t.BackgroundTransparency, t.TextScaled, t.Text, t.TextColor3, t.FontFace = UDim2.fromScale(1, 1), 1, true, l.letter, Color3.fromRGB(242, 181, 68), FONT; local s = Instance.new("UIStroke"); s.Color, s.Thickness, s.Parent = Color3.fromRGB(24, 22, 30), 3, t; t.Parent = b; b.Parent = p; p.Parent = Workspace; table.insert(letters, { part = p, letter = l })
end
-- Dust and sparks.
local puff = Instance.new("Part"); puff.Size, puff.Transparency, puff.Anchored, puff.CanCollide, puff.CanQuery, puff.CanTouch, puff.Parent = Vector3.one * 0.2, 1, true, false, false, false, Workspace
local dust = Instance.new("ParticleEmitter"); dust.Enabled, dust.Lifetime, dust.Speed, dust.SpreadAngle, dust.Drag = false, NumberRange.new(0.3, 0.7), NumberRange.new(1, 4), Vector2.new(70, 70), 4; dust.Color, dust.Size, dust.Transparency = ColorSequence.new(Color3.fromRGB(200, 188, 170)), NumberSequence.new(0.3, 1.6), NumberSequence.new(0.75, 1); dust.Parent = puff
local spark = Instance.new("ParticleEmitter"); spark.Enabled, spark.Lifetime, spark.Speed, spark.SpreadAngle, spark.Acceleration = false, NumberRange.new(0.12, 0.35), NumberRange.new(8, 18), Vector2.new(35, 35), Vector3.new(0, -60, 0); spark.Color, spark.Size, spark.LightEmission, spark.Orientation = ColorSequence.new(Color3.fromRGB(255, 196, 110)), NumberSequence.new(0.12, 0.02), 1, Enum.ParticleOrientation.VelocityParallel; spark.Parent = puff
local function burst(e, p, n) puff.CFrame = CFrame.new(Vector3.new(p[0], p[1], p[2]) * K); e:Emit(n) end
G.bus.on("land", function(l) if (l.v or 0) > 1.5 then burst(dust, S.pos, math.min(14, 4 + math.floor(l.v))) end end)
G.bus.on("bodyHit", function(h) if h.pos and (h.v or 0) > 1.5 then burst(dust, h.pos, 6) end end)

-- ---------------------------------------------------------------- everybody else in the park
ReplicatedStorage:WaitForChild("Others").OnClientEvent:Connect(function(id, b)
  local pose, wheel = Body.unpack(b); if not pose then return end local o = others[id]
  if not o then local who = Players:GetPlayerByUserId(id); if not who then return end o = { body = Body.new("Skater " .. id), pose = pose }; others[id] = o
    local tag = Instance.new("Part"); tag.Size, tag.Transparency, tag.Anchored, tag.CanCollide, tag.CanQuery, tag.CanTouch, tag.Parent = Vector3.one * 0.1, 1, true, false, false, false, o.body.folder; local bb = Instance.new("BillboardGui"); bb.Size, bb.StudsOffset, bb.MaxDistance = UDim2.fromOffset(160, 22), Vector3.new(0, 1.6, 0), 180; local t = Instance.new("TextLabel"); t.Size, t.BackgroundTransparency, t.Text, t.TextColor3, t.TextSize, t.FontFace = UDim2.fromScale(1, 1), 1, who.DisplayName, Color3.fromRGB(255, 244, 220), 15, FONT; t.Parent = bb; bb.Parent = tag; o.tag = tag end
  o.want, o.wheel, o.seen = pose, wheel, os.clock()
end)
Players.PlayerRemoving:Connect(function(p) local o = others[p.UserId]; if o then others[p.UserId] = nil; o.body.gone() end end)

-- ---------------------------------------------------------------- every frame
local camera = Workspace.CurrentCamera; local sent, time_, sparkT, wrong = 0, 0, 0, 0
local function frame(dt)
  time_ += dt; local I = controls.read(dt); camera = Workspace.CurrentCamera; camera.CameraType = Enum.CameraType.Scriptable
  if not screen.open then
    local size = camera.ViewportSize; G.cam.aspect = size.X / math.max(1, size.Y); G.frame(dt, I); me.set(G.pose, G.wheel, G.eyes); screen.update(dt); sounds.update(dt)
    if S.mode == "grind" and math.abs(S.speed or 0) > 1 then sparkT += dt; if sparkT > 0.04 then sparkT = 0; local t = S.grind and S.grind.edge and S.grind.edge.type; burst(if t == "rail" or t == "coping" then spark else dust, S.pos, 2) end end
    sent += dt; if sent > 1 / 15 and #Players:GetPlayers() > 1 then sent = 0; ReplicatedStorage.Pose:FireServer(Body.pack(G.pose, G.wheel)) end
  else sounds.quiet(dt) end
  local v = G.view
  if v then
    local eye, at, up = Vector3.new(v.eye[0], v.eye[1], v.eye[2]) * K, Vector3.new(v.at[0], v.at[1], v.at[2]) * K, Vector3.new(v.up[0], v.up[1], v.up[2])
    camera.CFrame, camera.FieldOfView = CFrame.lookAt(eye, at, up), math.clamp(math.deg(v.fovY), 1, 120); camera.Focus = CFrame.new(at)
  end
  for id, o in others do if os.clock() - o.seen > 20 then others[id] = nil; o.body.gone() elseif o.want then local far = (o.want.p[0][0] - o.pose.p[0][0]) ^ 2 + (o.want.p[0][2] - o.pose.p[0][2]) ^ 2 > 9; Body.near(o.pose, o.want, if far then 1 else 1 - math.exp(-14 * dt)); o.body.set(o.pose, o.wheel, 0); local h = o.pose.p[4]; o.tag.CFrame = CFrame.new(Vector3.new(h[0], h[1], h[2]) * K) end end
  for _, l in letters do l.part.CFrame = CFrame.new(Vector3.new(l.letter.pos[0], l.letter.pos[1] + math.sin(time_ * 2) * 0.08, l.letter.pos[2]) * K); l.part.BillboardGui.Enabled = not l.letter.got end
end
frame(1 / 60)
RunService:BindToRenderStep("Skate", Enum.RenderPriority.Camera.Value, function(dt)
  local ok, problem = pcall(frame, math.clamp(dt, 1 / 480, 0.1))
  if ok then wrong = 0 else wrong += 1; if wrong <= 3 then warn("Skate:", problem) end if wrong == 3 then pcall(spawn_, first) end end
end)

-- Wait for the park, but not for ever.
tell("Building the park"); local t0 = os.clock()
while not ReplicatedStorage:GetAttribute("Park") and os.clock() - t0 < 60 do task.wait(0.1) end
if ReplicatedStorage:GetAttribute("Park") ~= "here" then require(script.Sketch)(park, K, pause) end
for i = 1, 12 do cover.BackgroundTransparency, cover.TextTransparency = i / 12, i / 12; task.wait(0.03) end cover:Destroy()
