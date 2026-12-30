-- What testers found on the screens, so that it stays mended: lune run tests/screen.luau SK8TE.rbxl [one of the names below]
-- With no name it runs them all, each in a process of its own.
local process, fs, serde, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local file, which = process.args[1], process.args[2]; local V2, Enum = roblox.Vector2, roblox.Enum
local bad = 0; local function check(ok, what) if not ok then bad += 1 end print((if ok then "  ok   " else "  FAIL ") .. what) end

--- Starts the game up to the title. save: what is kept of this player.
local function game_(o)
  local E = require("./engine")(file, { touch = o.touch, owner = o.owner, assets = o.assets, slow = o.slow, screen = o.screen or V2.new(750, 369), saved = { p7 = serde.encode("json", { points = 0, settings = o.settings or { taught = true } }) } })
  local H = { E = E, RS = E.game:GetService("ReplicatedStorage"), ws = E.game:GetService("Workspace") }; roblox.implementMethod("DataModel", "Hand", function(_, k, v) H[k] = v end); roblox.implementMethod("GuiService", "IsTenFootInterface", function() return false end)
  roblox.implementProperty("GuiButton", "MouseButton1Down", function(i) return E.signal(i, "MouseButton1Down") end, function() end)
  local s = E.game:GetService("StarterPlayer").StarterPlayerScripts.Client:FindFirstChild("Screen"); local n; s.Source, n = string.gsub(s.Source, "(function Screen%.new%b()\n)", "%1  game:Hand('G', G); game:Hand('controls', controls); game:Hand('act', act)\n", 1); assert(n == 1)
  function H.key(k) E.key(k, true); E.step(0.05); E.key(k, false); E.step(0.05) end
  function H.tap(x, y) E.finger(9, "TouchStarted", x, y); E.step(0.05); E.finger(9, "TouchEnded", x, y); E.step(0.05) end
  function H.click(text, where) for _, t in where:GetDescendants() do if t:IsA("TextButton") and string.find(t.Text, text, 1, true) then E.press(t); E.step(0.1); return end end error("no button says " .. text) end
  function H.look() H.gui = E.gui.Skate; H.card = H.gui.Menu:FindFirstChildOfClass("Frame"); H.page = H.card.Page; H.title = H.gui.Title end
  function H.start() E.server(); E.join(); E.client(); for _ = 1, 600 do local g = E.gui:FindFirstChild("Skate"); if g and g:FindFirstChild("Film") and g.Film.Skip.Visible and not g:FindFirstChildOfClass("TextLabel").Active then break end E.step(0.1) end H.look(); H.key("Space"); E.step(1) end
  function H.play() E.press(H.title.Desk.Play); E.step(1) end
  return H, E
end
local info = serde.decode("json", fs.readFile("src/server/Packs.json"))
local function uploads(name) -- the uploads as Roblox gives them back; name: what a piece is called there
  return function(id) for _, w in info do for _, p in w.packs do if p.Id == id then local m = roblox.Instance.new("Model"); for _, q in w.pieces do if q.Pack == p.name then local part = roblox.Instance.new("MeshPart"); part.Name = name(q.Id); part.Size = roblox.Vector3.new(q.Size[1], q.Size[2], q.Size[3]); part.CFrame = roblox.CFrame.new(q.Middle[1], q.Middle[2], q.Middle[3]); part.Parent = m end end return m end end end return nil end
end

local TESTS = {}
TESTS["the map chosen in the title"] = function()
  local H, E = game_({ settings = { map = "school", taught = true } }); H.start(); H.click("Maps", H.title); H.click("Dozy Park", H.page); E.step(12); check(H.act.here() == "park", "Dozy Park, picked in the title, is where he skates, also when he was at the school last time")
end
TESTS["the front foot chosen in the title"] = function()
  local H, E = game_({}); H.start(); H.click("Settings", H.title); H.click("Right (goofy)", H.page); H.key("P"); H.click("BACK", H.card); H.play(); check(H.G.S.stance == "goofy", "it counts after PLAY")
  H.key("C"); check(H.act.settings.camera == H.G.cam.mode and H.G.cam.mode ~= "normal", "the camera key is written down in the settings")
end
TESTS["called over while the game still loads"] = function()
  local H, E = game_({ slow = 0.5, assets = uploads(function(n) return n end) }); E.server(); E.join(); E.client(); for _ = 1, 600 do E.step(0.05); local g = E.gui:FindFirstChild("Skate"); local c = g and g:FindFirstChildOfClass("TextLabel"); if c and string.find(c.Text, "Building the park") then break end end
  E.signal(H.RS.Boss, "OnClientEvent"):Fire("bring", "Boss", "school", 3, 0, 12, 0); E.step(12); H.look(); check(H.act.here() == "school" and not H.title.Visible and not H.gui.Film.Skip.Visible and H.gui.Score.Visible, "he stands beside the one who called, without film or title")
end
TESTS["calling everybody from the title"] = function()
  local H, E = game_({ owner = true, settings = { map = "school", taught = true } }); H.start(); E.friend = roblox.Instance.new("Player"); E.friend.Name = "Friend"; H.click("Settings", H.title); H.click("Creator", H.card.Tabs); H.click("Bring everybody", H.page); E.step(10); check(E.told[3] == H.act.here(), "the owner stays where the others are called to")
end
TESTS["the trick book"] = function()
  local H, E = game_({}); H.start(); H.play(); H.tap(700, 60); check(H.controls.kind == "touch" and not H.controls.buttons.flip.gui.Visible, "a phone with flicks has no FLIP button"); local wrong, rows, free = {}, 0, 0
  local groups = {}; H.act.settings.taught = true; E.press(H.gui.Score.More); H.click("Tricks", H.card.Tabs); for _, t in H.page:GetDescendants() do if t:IsA("TextButton") then table.insert(groups, (string.match(t.Text, "<b>(.-)</b>"))) end end
  for _, g in groups do H.click("Tricks", H.card.Tabs); H.click(g, H.page); E.step(1.5); for _, t in H.page:GetChildren() do if (t:IsA("TextButton") or t:IsA("TextLabel")) and string.find(t.Text, "<br/>", 1, true) then rows += 1; if string.find(t.Text, "slot first") or string.find(t.Text, "[Ff]lip, stick") or string.find(t.Text, "Hold ollie") then table.insert(wrong, t.Text) elseif string.find(t.Text, "Press here") then free += 1; if not t:IsA("TextButton") then table.insert(wrong, t.Text) end end end end end
  check(rows > 280 and #wrong == 0, rows .. " tricks, none names a button that is not there" .. (if wrong[1] then ", but: " .. wrong[1] else "")); check(free > 50, free .. " more can be put on a button")
  H.click("Tricks", H.card.Tabs); H.click("Flip tricks", H.page); E.step(1.5); H.click("Double Kickflip", H.page); local first; for _, f in H.page:GetChildren() do if f:IsA("Frame") and f:FindFirstChildOfClass("UIGridLayout") then for _, b in f:GetChildren() do if b:IsA("TextButton") and b.LayoutOrder == 1 then first = b end end end end
  E.press(first); E.step(25); local s = H.G.rules.slots.flip[7][0]; check(s == "double-kickflip" and string.find(serde.decode("json", E.saved.p7).rules, "double%-kickflip") ~= nil, "a double kickflip is put on the flick up and left, and kept")
  H.click("Goals", H.card.Tabs); local seen = false; for _, t in H.page:GetChildren() do if t:IsA("TextLabel") or t:IsA("TextButton") then if string.find(t.Text, "[Hh]old ollie") or string.find(t.Text, "Flip button") then seen = true end end end check(not seen, "the goals do not either"); H.key("P")
end
TESTS["a crowded phone"] = function()
  local H, E = game_({ settings = { taught = false } }); H.start(); H.play(); H.tap(700, 60); local top; for _, f in H.gui.Score:GetChildren() do if f:IsA("Frame") and f:FindFirstChildOfClass("UIListLayout") and f.AnchorPoint == V2.new(0.5, 0) then top = f end end
  local hud, most = H.G.rules.hud, 0; H.act.locker.add(100000); H.G.bus.emit("combo", { points = 10, names = {} }); for i = 1, 200 do E.step(1 / 60); local n = 0; for _, c in top:GetChildren() do if c:IsA("GuiObject") and c.Visible and c.Size.Y.Offset >= 48 and c.LayoutOrder <= 5 then n += 1 end end most = math.max(most, n) end check(most == 1, "one card at a time in the middle of the screen (" .. most .. ")")
end
TESTS["the left thumb at the edge"] = function()
  local H, E = game_({}); H.start(); H.play(); H.tap(700, 60); local worst = 0; for _, p in { { 20, 200 }, { 12, 300 }, { 150, 355 }, { 30, 350 } } do E.finger(1, "TouchStarted", p[1], p[2]); local I = H.controls.read(1 / 60); worst = math.max(worst, math.abs(I.x), math.abs(I.y)); E.finger(1, "TouchEnded", p[1], p[2]) end check(worst < 0.01, "it steers nothing before it moves")
  E.finger(1, "TouchStarted", 24, 200); E.finger(1, "TouchMoved", 2, 200); local I = H.controls.read(1 / 60); check(I.x < -0.9, string.format("and can still go all the way (%.2f)", I.x)); E.finger(1, "TouchEnded", 2, 200)
end
TESTS["pieces called _Node"] = function()
  local H, E = game_({ assets = uploads(function(n) return n .. "_Node" end) }); H.start(); check(H.RS:GetAttribute("Map_park") == "here" and H.ws:FindFirstChild("park") ~= nil, "Roblox may add _Node to the names in an upload")
  local widest = 0; for _, p in H.ws.park:GetDescendants() do if p:IsA("BasePart") then widest = math.max(widest, p.Size.X, p.Size.Y, p.Size.Z) end end check(widest > 1000 and widest <= 2048, string.format("no piece is wider than Roblox allows (%.0f studs)", widest))
end
TESTS["pieces that come late"] = function()
  local H, E = game_({ assets = uploads(function(n) return n end) }); E.server(); E.step(5); local kept = {}; for i, p in H.RS.Maps.park:GetChildren() do if i > 5 then p.Parent = nil; table.insert(kept, p) end end
  E.join(); E.client(); E.step(4); check(H.ws:FindFirstChild("park") == nil, "the map is not shown while pieces are missing"); for _, p in kept do p.Parent = H.RS.Maps.park end E.step(8); check(H.ws:FindFirstChild("park") ~= nil and #H.ws.park:GetChildren() > 50, "it is as soon as they are all there")
end

if which then local ok, problem = pcall(TESTS[which]); if not ok then check(false, tostring(problem)) end process.exit(if bad > 0 then 1 else 0) end
local names, all = {}, 0; for n in TESTS do table.insert(names, n) end table.sort(names)
for _, n in names do print(n); local r = process.exec("lune", { "run", "tests/screen.luau", file, n }); print((string.gsub(r.stdout, "\n$", ""))); if not r.ok then all += 1; if r.stderr ~= "" then print(r.stderr) end end end
print(if all > 0 then all .. " FAILED" else "all good"); process.exit(if all > 0 then 1 else 0)
