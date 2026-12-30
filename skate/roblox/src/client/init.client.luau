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

local gui = Instance.new("ScreenGui"); gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.ScreenInsets, gui.ZIndexBehavior = "Skate", false, true, Enum.ScreenInsets.DeviceSafeInsets, Enum.ZIndexBehavior.Sibling; gui.Parent = player:WaitForChild("PlayerGui")
local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
local cover = Instance.new("TextLabel"); cover.Position, cover.Size, cover.BackgroundColor3, cover.TextColor3, cover.TextSize, cover.ZIndex = UDim2.fromOffset(-300, -300), UDim2.new(1, 600, 1, 600), Color3.fromRGB(24, 22, 30), Color3.fromRGB(242, 181, 68), 34, 50; cover.FontFace, cover.RichText, cover.Active = FONT, true, true; cover.Parent = gui -- Active: nothing under it can be pressed
local function tell(t) cover.Text = 'SK8TE<br/><font size="16" color="#fff4dc">' .. t .. "</font>" end tell("Lacing up")
for _, t in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.PlayerList } do pcall(function() StarterGui:SetCoreGuiEnabled(t, false) end) end
local function chat(on) pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, on) end) end chat(false) -- on a computer it lies where the title and the menu are
pcall(function() player.PlayerGui.ScreenOrientation = Enum.ScreenOrientation.Sensor end) -- a phone may be held either way

pcall(function() game:GetService("GuiService").TouchControlsEnabled = false end)
if not game:IsLoaded() then game.Loaded:Wait() end

-- ---------------------------------------------------------------- getting ready, a little at a time
local J = require(ReplicatedStorage.Logic:WaitForChild("js"))
local from = os.clock(); local function pause() if os.clock() - from > 0.012 then RunService.Heartbeat:Wait(); from = os.clock() end end
-- Lists count from 0 in the game's logic and from 1 in Roblox's own text format.
local function out(v) if type(v) ~= "table" then return v end local o = {}; if J.isArray(v) then for i = 0, J.len(v) - 1 do o[i + 1] = out(v[i]) end else for k, x in v do o[tostring(k)] = out(x) end end return o end
local function back(v) if type(v) ~= "table" then return v end local o = {}; if v[1] ~= nil then for i, x in v do o[i - 1] = back(x) end else for k, x in v do o[k] = back(x) end end return o end
function J.stringify(t) return HttpService:JSONEncode(out(t)) end
function J.parse(s) return back(HttpService:JSONDecode(s)) end
tell("Fetching your progress")
local kept = { settings = { assists = "easy", flick = true, stance = "regular", camera = "normal", invert = false, sound = true, music = true, map = "park", taught = false }, rules = nil, points = 0, deck = "dozy" }
local got, owner, sure, asked = nil, false, false, false -- the server says who owns the game, and whether it could look
local function ask() asked = false; task.spawn(function() local ok, text, own, all = pcall(function() return ReplicatedStorage:WaitForChild("Load", 20):InvokeServer() end); local fine, t = pcall(function() return HttpService:JSONDecode(text) end); got = if ok and fine and type(t) == "table" then t else nil; owner, sure, asked = owner or ok and own == true, ok and all == true, true end) end
ask(); local since = os.clock(); while not (asked and Players.LocalPlayer:GetAttribute("Owner") ~= nil) and os.clock() - since < 15 do task.wait() end local late, t = not sure, got; owner = owner or Players.LocalPlayer:GetAttribute("Owner") == true
local usual = table.clone(kept.settings)
if t then for k in kept.settings do if type(t.settings) == "table" and type(t.settings[k]) == type(kept.settings[k]) then kept.settings[k] = t.settings[k] end end kept.rules = if type(t.rules) == "string" then t.rules else nil; if type(t.points) == "number" then kept.points = t.points end if type(t.deck) == "string" then kept.deck = t.deck end end
local function keep() ReplicatedStorage.Save:FireServer(HttpService:JSONEncode(kept)) end
local store = { getItem = function() return kept.rules or "null" end, setItem = function(_, text) kept.rules = text; keep() end }
tell("Waxing the ledges"); pause()
local Place = require(script.Place); if not Place.find(kept.settings.map) then kept.settings.map = "park" end
local HOME = "park" -- the opening is always here; after it he goes to where he skated last
local park = Place.read(HOME, pause)
local G = require(ReplicatedStorage.Logic.play.main).createPlay({ park = park, store = store }); local S = G.S; pause()

local Body, Controls, Screen, Sounds, Locker, Intro = require(script.Body), require(script.Controls), require(script.Screen), require(script.Sounds), require(script.Locker), require(script.Intro)
local settings, screen = kept.settings, nil
local locker, busy, map = Locker.new(kept, owner), true, HOME
local scene, chosen = nil, false -- scene: the opening or the title, while it is up. chosen: a map or a spot picked in the title comes before the map of last time
local powers = { never = false, fly = false, high = false, moon = false, fast = false, special = false, slow = 1 }
local controls = Controls.new(gui, function() if screen and not busy then screen.toggle() end end)
controls.state = function() return S.mode == "air", -(S.pop or -1) end -- S.pop is -1 for the tail
local sounds = Sounds.new(G)
local function set(name, value) if name == "assists" then G.sim.set({ assists = value }) elseif name == "stance" then if not scene then G.sim.set({ stance = value }) end elseif name == "camera" then G.cam.set(value) elseif name == "invert" then controls.invert = value elseif name == "flick" then controls.setFlick(value and not powers.fly) elseif name == "sound" then sounds.on = value elseif name == "music" then sounds.setMusic(value) end end
for k, v in settings do set(k, v) end
local function spawn_(i) G.sim.respawn(i); G.cam.reset(S) end
local me, others = Body.new("Skater"), {}; me.ride(locker.deck().id)
local travel, visit
local function leave() local s = scene; scene = nil; if s then s.leave(); set("stance", settings.stance); controls.drop() end end -- the film has him stand its own way
local function stay() chosen = true; if settings.map ~= map then settings.map = map; keep() end end -- on this map, also after the title, which else goes on to the map of last time
local act = { settings = settings, stay = stay, spawn = function(i) leave(); stay(); spawn_(i) end, set = function(n, v) set(n, v); keep() end, reset = function() G.rules.resetProgress() end, maps = Place.list, here = function() return map end, travel = function(id) leave(); chosen = true; task.spawn(travel, id) end, locker = locker, wear = function(id) locker.choose(id); me.ride(id); keep() end }
--- From the title into the game, and back to it.
function act.play()
  if not scene then return end leave(); chosen = false; spawn_(park.start)
  if settings.map ~= map then task.defer(function() if not (busy or chosen or scene) and settings.map ~= map then travel(settings.map) end end) end
end
function act.home() if scene or busy then return end if powers.fly then act.power("fly", false) end if screen.open then screen.close() end task.spawn(function() if map ~= HOME then local was = settings.map; travel(HOME); settings.map = was; keep() end if not busy and map == HOME and not scene then scene = Intro.new(G, me, sounds, screen, false) end end) end
do local function logo() local l = ReplicatedStorage:GetAttribute("Logo"); act.logo = if type(l) == "string" then string.match(l, "%d+$") else nil end logo(); ReplicatedStorage:GetAttributeChangedSignal("Logo"):Connect(logo) end
if owner then
  act.powers = powers
  function act.power(name, value)
    if name == "fly" and value and (S.mode == "bail" or S.mode == "getup") then G.sim.place(S.pos, G.sim.m.yaw or 0) end -- up from the ground first
    powers[name] = value; if name == "special" then G.rules.always = value elseif name ~= "slow" then G.sim.power({ [name] = value }) end
    if name == "fly" then controls.setFlick(settings.flick and not value) end -- flying needs the OLLIE button
  end
  function act.bring() local p, m = S.pos, G.sim.m; ReplicatedStorage.Boss:FireServer("bring", map, p[0], p[1], p[2], if S.mode == "walk" then (m.yaw or 0) % (2 * math.pi) else math.atan2(m.dir[0], m.dir[2])) end
  function act.visit(p) local o = others[p.UserId]; if not o or not o.at then screen.say("No sign of " .. p.DisplayName .. " yet", nil, 1.5); return false end task.spawn(visit, Place.list[o.at.map].id, o.at.p); return true end
end
screen = Screen.new(gui, G, park, controls, act, sounds); screen.onDress = function(free) chat(free) end
screen.teach(not settings.taught)
spawn_(park.start)

-- The letters S, K, A, T and E stand around every map.
local letters = {}
local function spell() for _, l in letters do l.part:Destroy() end table.clear(letters); for _, l in J.each(G.rules.hud.letters) do
  local p = Instance.new("Part"); p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = Vector3.one, 1, true, false, false, false; p.CFrame = CFrame.new(Vector3.new(l.pos[0], l.pos[1], l.pos[2]) * K)
  local b = Instance.new("BillboardGui"); b.Size, b.LightInfluence, b.MaxDistance = UDim2.fromScale(3.4, 3.4), 0, 260; local t = Instance.new("TextLabel"); t.Size, t.BackgroundTransparency, t.TextScaled, t.Text, t.TextColor3, t.FontFace = UDim2.fromScale(1, 1), 1, true, l.letter, Color3.fromRGB(242, 181, 68), FONT; local s = Instance.new("UIStroke"); s.Color, s.Thickness, s.Parent = Color3.fromRGB(24, 22, 30), 3, t; t.Parent = b; b.Parent = p; p.Parent = Workspace; table.insert(letters, { part = p, letter = l })
end end
spell()
-- Dust and sparks.
local puff = Instance.new("Part"); puff.Size, puff.Transparency, puff.Anchored, puff.CanCollide, puff.CanQuery, puff.CanTouch, puff.Parent = Vector3.one * 0.2, 1, true, false, false, false, Workspace
local dust = Instance.new("ParticleEmitter"); dust.Enabled, dust.Lifetime, dust.Speed, dust.SpreadAngle, dust.Drag = false, NumberRange.new(0.3, 0.7), NumberRange.new(1, 4), Vector2.new(70, 70), 4; dust.Color, dust.Size, dust.Transparency = ColorSequence.new(Color3.fromRGB(200, 188, 170)), NumberSequence.new(0.3, 1.6), NumberSequence.new(0.75, 1); dust.Texture, dust.Rotation = "rbxasset://textures/particles/smoke_main.dds", NumberRange.new(0, 360); dust.Parent = puff -- a soft cloud that Roblox brings along; without it dust is little stars
local spark = Instance.new("ParticleEmitter"); spark.Enabled, spark.Lifetime, spark.Speed, spark.SpreadAngle, spark.Acceleration = false, NumberRange.new(0.12, 0.35), NumberRange.new(8, 18), Vector2.new(35, 35), Vector3.new(0, -60, 0); spark.Color, spark.Size, spark.LightEmission, spark.Orientation = ColorSequence.new(Color3.fromRGB(255, 196, 110)), NumberSequence.new(0.12, 0.02), 1, Enum.ParticleOrientation.VelocityParallel; spark.Parent = puff
local function burst(e, p, n) puff.CFrame = CFrame.new(Vector3.new(p[0], p[1], p[2]) * K); e:Emit(n) end
G.bus.on("land", function(l) if (l.v or 0) > 1.5 then burst(dust, S.pos, math.min(14, 4 + math.floor(l.v))) end end)
-- The board that comes when it is called: a flash where it was, and one in the hand.
local flash = Instance.new("ParticleEmitter"); flash.Enabled, flash.Lifetime, flash.Speed, flash.SpreadAngle, flash.Drag = false, NumberRange.new(0.25, 0.6), NumberRange.new(3, 9), Vector2.new(180, 180), 5; flash.Size, flash.Transparency, flash.LightEmission, flash.Rotation = NumberSequence.new(0.5, 0), NumberSequence.new(0.1, 1), 1, NumberRange.new(0, 360); flash.Parent = puff
G.bus.on("blink", function(b) local d = locker.deck(); flash.Color = ColorSequence.new(Color3.fromHex(d.glow or d.wheel), Color3.new(1, 1, 1)); burst(flash, b.from, 26); task.delay(0.03, burst, flash, b.to, 26) end)
-- Points for landed lines: they open boards.
G.bus.on("combo", function(c) if (c.points or 0) > 0 then for _, d in locker.add(c.points) do screen.say("New board: " .. d.name .. "!", Color3.fromRGB(242, 181, 68), 3); sounds.win() end keep() end end)
G.bus.on("bodyHit", function(h) if h.pos and (h.v or 0) > 1.5 then burst(dust, h.pos, 6) end end)

-- ---------------------------------------------------------------- everybody else in the park
ReplicatedStorage:WaitForChild("Others").OnClientEvent:Connect(function(id, b)
  local pose, wheel, at, deck = Body.unpack(b); if not pose then return end local o = others[id]
  if not Place.list[at] then return end if Place.list[at].id ~= map or busy or scene or deck == 0 then -- on another map: not drawn here
    if o and o.body then o.body.gone() end others[id] = { at = { map = at, p = pose.p[0] }, seen = os.clock() }; return end
  if not o or not o.body then local who = Players:GetPlayerByUserId(id); if not who then return end o = { body = Body.new("Skater " .. id), pose = pose }; others[id] = o
    local tag = Instance.new("Part"); tag.Size, tag.Transparency, tag.Anchored, tag.CanCollide, tag.CanQuery, tag.CanTouch, tag.Parent = Vector3.one * 0.1, 1, true, false, false, false, o.body.folder; local bb = Instance.new("BillboardGui"); bb.Size, bb.StudsOffset, bb.MaxDistance = UDim2.fromOffset(160, 22), Vector3.new(0, 1.6, 0), 180; local t = Instance.new("TextLabel"); t.Size, t.BackgroundTransparency, t.Text, t.TextColor3, t.TextSize, t.FontFace = UDim2.fromScale(1, 1), 1, who.DisplayName, Color3.fromRGB(255, 244, 220), 15, FONT; t.Parent = bb; bb.Parent = tag; o.tag = tag end
  o.want, o.wheel, o.seen, o.at = pose, wheel, os.clock(), { map = at, p = pose.p[0] }; if Body.list[deck] then o.body.ride(Body.list[deck].id) end
end)
Players.PlayerRemoving:Connect(function(p) local o = others[p.UserId]; if o then others[p.UserId] = nil; if o.body then o.body.gone() end end end)

-- ---------------------------------------------------------------- every frame
local camera = Workspace.CurrentCamera; local sent, time_, sparkT, wrong, rests = 0, 0, 0, 0, false
local function look(v)
  local eye, at, up = Vector3.new(v.eye[0], v.eye[1], v.eye[2]) * K, Vector3.new(v.at[0], v.at[1], v.at[2]) * K, Vector3.new(v.up[0], v.up[1], v.up[2])
  camera.CFrame, camera.FieldOfView = CFrame.lookAt(eye, at, up), math.clamp(math.deg(v.fovY), 1, 120); camera.Focus = CFrame.new(at)
end
local function frame(dt)
  time_ += dt; local I = controls.read(dt); camera = Workspace.CurrentCamera; camera.CameraType = Enum.CameraType.Scriptable
  if busy then return end
  if scene then
    for id, o in others do if o.body then o.body.gone(); others[id] = { at = o.at, seen = o.seen } end end -- the stage is his alone
    sent += dt; if sent > 1 and #Players:GetPlayers() > 1 then sent = 0; local _, a = Place.find(map); ReplicatedStorage.Pose:FireServer(Body.pack(G.pose, 0, a, 0)) end -- board 0: he is in the title, nobody sees him skate
    local size = camera.ViewportSize; look(scene.frame(dt, size.X / math.max(1, size.Y))); if screen.update then screen.update(dt) end sounds.update(dt)
    for _, l in letters do l.part.BillboardGui.Enabled = false end return
  end
  if not screen.open then rests = false
    local size = camera.ViewportSize; G.cam.aspect = size.X / math.max(1, size.Y); G.frame(dt * powers.slow, I); if G.cam.mode ~= settings.camera then settings.camera = G.cam.mode; keep(); screen.say("Camera: " .. ({ close = "close", normal = "normal", far = "far", filmer = "low" })[G.cam.mode], nil, 1.2) end me.set(G.pose, G.wheel, G.eyes); me.streak(S.board == "feet" and math.abs(S.speed or 0) > 2.5 or S.mode == "air" or S.mode == "grind"); screen.update(dt); sounds.update(dt)
    if S.mode == "grind" and math.abs(S.speed or 0) > 1 then sparkT += dt; if sparkT > 0.04 then sparkT = 0; local t = S.grind and S.grind.edge and S.grind.edge.type; burst(if t == "rail" or t == "coping" then spark else dust, S.pos, 2) end end
  else if not rests then rests = true; G.rules.save() end sounds.quiet(dt) end -- whoever leaves from the menu has everything saved
  sent += dt; if sent > (if screen.open then 2 else 1 / 15) and #Players:GetPlayers() > 1 then sent = 0; local _, a = Place.find(map); local _, d = locker.deck(); ReplicatedStorage.Pose:FireServer(Body.pack(G.pose, G.wheel, a, d)) end -- in the menu he stands still, but is not gone
  if G.view then look(G.view) end
  for id, o in others do if os.clock() - o.seen > 20 then others[id] = nil; if o.body then o.body.gone() end elseif o.want then local far = (o.want.p[0][0] - o.pose.p[0][0]) ^ 2 + (o.want.p[0][2] - o.pose.p[0][2]) ^ 2 > 9; Body.near(o.pose, o.want, if far then 1 else 1 - math.exp(-14 * dt)); o.body.set(o.pose, o.wheel, 0); local b0 = o.pose.board.p; local bx, bz = b0[0], b0[2]; if o.bx then o.pace = (o.pace or 0) * 0.9 + 0.1 * math.sqrt((bx - o.bx) ^ 2 + (bz - o.bz) ^ 2) / math.max(dt, 1e-3) end o.bx, o.bz = bx, bz; o.body.streak((o.pace or 0) > 2.5); local h = o.pose.p[4]; o.tag.CFrame = CFrame.new(Vector3.new(h[0], h[1], h[2]) * K) end end
  for _, l in letters do l.part.CFrame = CFrame.new(Vector3.new(l.letter.pos[0], l.letter.pos[1] + math.sin(time_ * 2) * 0.08, l.letter.pos[2]) * K); l.part.BillboardGui.Enabled = not l.letter.got end
end
-- ---------------------------------------------------------------- from one map to another
local drawn, later = 0, nil -- later: where he was called to while on the way
local function curtain(title, text) drawn += 1; cover.BackgroundTransparency, cover.TextTransparency, cover.Visible, cover.Active = 0, 0, true, true; cover.Text = title .. '<br/><font size="16" color="#fff4dc">' .. text .. "</font>" end
local function open_() local mine = drawn; cover.Active = false; for i = 1, 12 do cover.BackgroundTransparency, cover.TextTransparency = i / 12, i / 12; task.wait(0.03); if drawn ~= mine then return end end cover.Visible = false end
--- He is there, or was called on to somewhere else meanwhile.
local function arrive() busy = false; local l = later; later = nil; if l then leave() end if l and l[1] ~= map and Place.find(l[1]) then return travel(l[1], l[2], l[3]) elseif l and l[2] then visit(l[1], l[2], l[3]) end open_() end
--- p.near: a little beside it, where there is room, so that not everybody stands in one spot.
local function stand(p, yaw)
  local x, z = p[0], p[2]; if p.near then for _ = 1, 12 do local a, r = math.random() * 2 * math.pi, 0.9 + math.random() * 1.2; local dx, dz = math.cos(a) * r, math.sin(a) * r; if G.sim.beside(p, dx, dz) then x += dx; z += dz; break end end end
  G.sim.place({ [0] = x, p[1], z }, yaw or 0); G.cam.reset(S)
end
--- back: on the way back from a map that did not load.
function travel(id, p, yaw, back)
  if busy or not Place.find(id) then return end busy = true; local m, was, up = Place.find(id), map, false; curtain(m.name, m.about); controls.drop(); sounds.quiet(1); task.wait(); from = os.clock()
  for who, o in others do if o.body then o.body.gone() end others[who] = { at = o.at, seen = o.seen } end
  local ok, problem = pcall(function() local new = Place.read(id, pause); table.clear(park); for k, v in new do park[k] = v end G.setPark(park); map, settings.map = id, id; spell(); up = Place.show(id, park, pause) end)
  if not ok then warn("Skate:", problem) end
  if not up then screen.say(m.name .. " did not load", nil, 3); if not back and was ~= id then busy = false; return travel(was, nil, nil, true) end end
  if p then stand(p, yaw) else spawn_(park.start) end keep(); arrive()
end
function visit(id, p, yaw) leave(); if busy then later = { id, p, yaw } elseif id ~= map then travel(id, p, yaw) else stand(p, yaw) end end
ReplicatedStorage:WaitForChild("Boss").OnClientEvent:Connect(function(what, who, id, x, y, z, yaw) if what == "bring" then if screen.open then screen.close() end screen.say(who .. " called everybody over", nil, 2.5); visit(id, { [0] = x, y + 0.3, z, near = true }, yaw) end end)

RunService:BindToRenderStep("Skate", Enum.RenderPriority.Camera.Value, function(dt)
  local ok, problem = pcall(frame, math.clamp(dt, 1 / 480, 0.1))
  if ok then wrong = 0 else wrong += 1; if wrong <= 3 then warn("Skate:", problem) end if wrong == 3 then pcall(leave); pcall(spawn_, park.start) end end
end)

tell("Building the park"); do local ok, up = pcall(Place.show, map, park, pause); if not ok then warn("Skate:", up) end if not (ok and up) then screen.say("The park did not load. Please join again", nil, 5) end end
-- The film wants all of him: wait for his model and its pictures, but not for ever.
do
  local since = os.clock(); while not ReplicatedStorage:GetAttribute("Skater") and os.clock() - since < 15 do task.wait(0.1) end pcall(me.dress)
  local done = false; task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ me.folder }) end); done = true end); since = os.clock(); while not done and os.clock() - since < 8 do task.wait(0.05) end
  local ok, problem = pcall(function() scene = Intro.new(G, me, sounds, screen, true) end); if not ok then warn("Skate:", problem); leave(); spawn_(park.start) end
end
sounds.start(); arrive()
-- What the last server wrote down only after he had come here.
ReplicatedStorage.Save.OnClientEvent:Connect(function(more, text) for _, d in locker.add(more) do screen.say("New board: " .. d.name .. "!", Color3.fromRGB(242, 181, 68), 3) end if type(text) == "string" then kept.rules = text; G.rules.load(); G.rules.save() end end)
-- The progress that could not be fetched: asked for again, and put together with what was won meanwhile.
if late then
  screen.say("Your progress is still on its way", nil, 4); while not sure do if asked then task.wait(20); ask() end task.wait(1) end
  local t = got; if t then
    for k, v in if type(t.settings) == "table" then t.settings else {} do if type(v) == type(settings[k]) and settings[k] == usual[k] then settings[k] = v; if k ~= "map" then set(k, v) elseif not Place.find(v) then settings.map = usual.map end end end -- what he has changed meanwhile stays
    if type(t.points) == "number" then locker.add(t.points) end if type(t.deck) == "string" and kept.deck == "dozy" then locker.choose(t.deck); me.ride(locker.deck().id) end
    if type(t.rules) == "string" then kept.rules = t.rules; G.rules.load(); G.rules.save() end keep(); screen.say("Your progress is here", nil, 3)
  end
end
