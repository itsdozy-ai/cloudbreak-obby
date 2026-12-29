-- Score, trick names, balance, goals and the menu.
local J = require(game:GetService("ReplicatedStorage").Logic.js)
local GuiService = game:GetService("GuiService")
local Flick = require(script.Parent.Flick)
local Body = require(script.Parent.Body)
local Screen = {}
local HEAVY, BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy), Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local PAPER, INK, MINT, GOLD, RED = Color3.fromRGB(255, 244, 220), Color3.fromRGB(18, 17, 22), Color3.fromRGB(98, 214, 165), Color3.fromRGB(242, 181, 68), Color3.fromRGB(228, 87, 46)
local function make(class, parent, props) local g = Instance.new(class); if g:IsA("GuiObject") then g.BorderSizePixel = 0 end for k, v in props do g[k] = v end g.Parent = parent; return g end
local function round(g, r) make("UICorner", g, { CornerRadius = UDim.new(0, r or 10) }) end
local function words(parent, props) local g = make("TextLabel", parent, { BackgroundTransparency = 1, FontFace = HEAVY, TextColor3 = PAPER, TextSize = 18, Text = "" }); for k, v in props do g[k] = v end make("UIStroke", g, { Color = INK, Thickness = 2, Transparency = 0.25 }); return g end
local function commas(n) local s = string.format("%d", math.round(n)); while true do local t, c = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2"); s = t; if c == 0 then return s end end end

--- act: what the menu can do: spawn(i), set(name, value), reset(), maps, here(), travel(id), locker, wear(id), and for the owner of the game powers, power(name, value), bring(), visit(player).
function Screen.new(gui, G, park, controls, act, sounds)
  local me, rules, S, hud = { open = false }, G.rules, G.S, G.rules.hud
  local layer = make("Frame", gui, { Name = "Score", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
  local score = words(layer, { Position = UDim2.fromOffset(64, 8), Size = UDim2.fromOffset(200, 30), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, Text = "0" })
  local bar = make("Frame", layer, { Position = UDim2.fromOffset(64, 42), Size = UDim2.fromOffset(130, 9), BackgroundColor3 = INK, BackgroundTransparency = 0.4 }); round(bar, 5); local fill = make("Frame", bar, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = MINT }); round(fill, 5)
  local found = words(layer, { Position = UDim2.fromOffset(64, 74), Size = UDim2.fromOffset(200, 18), TextSize = 14, RichText = true, TextXAlignment = Enum.TextXAlignment.Left })
  local nextBoard = words(layer, { Position = UDim2.fromOffset(64, 56), Size = UDim2.fromOffset(230, 16), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 0.15 })
  local goal = make("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(290, 46), BackgroundColor3 = INK, BackgroundTransparency = 0.35, Visible = false }); round(goal)
  local goalText = make("TextLabel", goal, { Size = UDim2.new(1, -16, 1, -6), Position = UDim2.fromOffset(8, 3), BackgroundTransparency = 1, FontFace = BOLD, TextColor3 = PAPER, TextSize = 14, TextWrapped = true, RichText = true })
  local line = words(layer, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -58), Size = UDim2.new(0.5, 0, 0, 44), TextSize = 19, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom })
  local sum = words(layer, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28), Size = UDim2.new(0.5, 0, 0, 28), TextSize = 25, TextColor3 = GOLD })
  local note = words(layer, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 0), Size = UDim2.new(0.8, 0, 0, 34), TextSize = 25, TextColor3 = MINT })
  local meter = make("Frame", layer, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(190, 12), BackgroundColor3 = INK, BackgroundTransparency = 0.35, Visible = false }); round(meter, 6)
  for _, x in { 0, 0.86 } do local r = make("Frame", meter, { Position = UDim2.fromScale(x, 0), Size = UDim2.fromScale(0.14, 1), BackgroundColor3 = RED }); round(r, 6) end make("Frame", meter, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.14, 1), BackgroundColor3 = MINT })
  local needle = make("Frame", meter, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 28), BackgroundColor3 = PAPER }); round(needle, 3)
  local tip = make("TextLabel", layer, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.fromOffset(330, 58), BackgroundColor3 = PAPER, BackgroundTransparency = 0.05, FontFace = BOLD, TextColor3 = INK, TextSize = 15, TextWrapped = true, Visible = false }); round(tip)
  local burger = make("TextButton", layer, { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = INK, BackgroundTransparency = 0.35, Text = "", AutoButtonColor = true }); round(burger); for i = -1, 1 do make("Frame", burger, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, i * 8), Size = UDim2.fromOffset(22, 3), BackgroundColor3 = PAPER }) end

  -- ---------------------------------------------------------------- short messages, one after another
  local wait, noteT, was = {}, 0, ""
  local function say(text, color, t) if #wait > 3 then table.remove(wait, 1) end table.insert(wait, { text, color or MINT, t or 1.8 }) end
  me.say = say
  local held, heldText, heldSum, heldColor = 0, "", "", GOLD
  G.bus.on("combo", function(c) if c.points and c.points > 0 then held, heldSum, heldColor = 1.5, "+" .. commas(c.points), MINT end end)
  G.bus.on("comboLost", function() held, heldSum, heldColor = 0.9, "LOST IT", RED end)
  G.bus.on("land", function(l) if l.quality == "sketchy" then say("Sketchy", RED, 1) end end)
  G.bus.on("challenge", function(c) say("Goal done: " .. c.name, GOLD, 2.6) end)
  G.bus.on("letter", function(l) say("Letter " .. l.letter .. "!", GOLD, 1.8) end)
  G.bus.on("newTrick", function(d) if d.def then say("New trick: " .. d.def.name, PAPER, 1.3) end end)

  -- ---------------------------------------------------------------- the menu
  local shade = make("Frame", gui, { Name = "Menu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.35, Visible = false, ZIndex = 10, Active = true })
  local card = make("Frame", shade, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.94, 0, 0.92, 0), BackgroundColor3 = Color3.fromRGB(30, 28, 36) }); round(card, 16); make("UISizeConstraint", card, { MaxSize = Vector2.new(760, 560) })
  local title = words(card, { Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -40, 0, 36), TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left, Text = "SK8TE", TextColor3 = GOLD })
  local go = make("TextButton", card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(110, 38), BackgroundColor3 = MINT, FontFace = HEAVY, TextSize = 18, TextColor3 = INK, Text = "SKATE" }); round(go)
  local tabs = make("ScrollingFrame", card, { Position = UDim2.fromOffset(16, 58), Size = UDim2.new(1, -32, 0, 38), BackgroundTransparency = 1, ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.X }); make("UIListLayout", tabs, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
  local page = make("ScrollingFrame", card, { Position = UDim2.fromOffset(16, 104), Size = UDim2.new(1, -32, 1, -118), BackgroundTransparency = 1, ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() })
  local function clear(grid) for _, c in page:GetChildren() do c:Destroy() end page.CanvasPosition = Vector2.zero; if grid then make("UIGridLayout", page, { CellSize = UDim2.new(0.5, -10, 0, 52), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }) else make("UIListLayout", page, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) end end
  local order = 0
  local function row(text, color, press) order += 1; local b = make(if press then "TextButton" else "TextLabel", page, { LayoutOrder = order, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = color or Color3.fromRGB(46, 43, 54), FontFace = BOLD, TextColor3 = PAPER, TextSize = 15, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, Text = text }); round(b, 8); make("UIPadding", b, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }); if press then b.Activated:Connect(function() sounds.ui("move"); press() end) end return b end
  local function head(text) local h = row(text, nil); h.BackgroundTransparency, h.FontFace, h.TextColor3, h.TextSize = 1, HEAVY, GOLD, 18 end
  local dim = '<font color="#b9b2c6">'
  local settings, pages, show = act.settings, {}, nil
  local function grid(size) order += 1; local f = make("Frame", page, { LayoutOrder = order, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }); make("UIGridLayout", f, { CellSize = size, CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }); return f end
  function pages.Maps()
    clear(); local here = act.here(); for _, m in act.maps do local on = m.id == here; row((if on then "✓ " else "") .. "<b>" .. m.name .. "</b>  " .. dim .. m.about .. "</font>", if on then Color3.fromRGB(38, 74, 60) else nil, function() if on then me.close() else me.close(); act.travel(m.id) end end) end
    head("Spots here"); local f = grid(UDim2.new(0.5, -4, 0, 46)); for i, s in J.each(park.spawns) do local b = row("<b>" .. s.name .. "</b>", nil, function() act.spawn(i - 0); me.close() end); b.AutomaticSize, b.Size, b.Parent = Enum.AutomaticSize.None, UDim2.new(), f end
  end
  local FLAT = CFrame.Angles(0.10, 0, 0) * CFrame.Angles(0, -0.32, 0) * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis) * CFrame.new(0, -0.27, 0) -- the underside towards you, nose to the right
  function pages.Boards()
    clear(); local L, d, more = act.locker, act.locker.next(); local wears = L.deck()
    row("You have scored <b>" .. commas(L.points()) .. "</b> points in all. " .. (if L.owner then "Every board is yours." elseif d then "Next: <b>" .. d.name .. "</b>, " .. commas(more) .. " to go." else "Every board is yours. Respect."), Color3.fromRGB(40, 70, 60))
    local f = grid(UDim2.new(1 / 3, -6, 0, 112))
    for i, k in L.list do
      if not k.need and not L.owner then continue end
      local own, on = L.has(k), k == wears; local b = make("TextButton", f, { LayoutOrder = i, Name = k.id, Text = "", BackgroundColor3 = if on then Color3.fromRGB(38, 74, 60) else Color3.fromRGB(46, 43, 54), AutoButtonColor = own }); round(b, 10)
      local see = make("ViewportFrame", b, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -40), BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 190, 200), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.4, -0.7, -1), ImageColor3 = if own then Color3.new(1, 1, 1) else Color3.fromRGB(70, 68, 80) })
      local cam = Instance.new("Camera"); cam.FieldOfView, cam.CFrame, cam.Parent = 24, CFrame.new(0, 0, 4.6), see; see.CurrentCamera = cam; for _, e in Body.board(k, see) do e.part.CFrame = FLAT * e.at end
      make("TextLabel", b, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -5), Size = UDim2.new(1, -12, 0, 32), BackgroundTransparency = 1, FontFace = BOLD, TextColor3 = PAPER, TextSize = 13, RichText = true, TextWrapped = true, Text = "<b>" .. k.name .. "</b><br/>" .. (if on then '<font color="#62d6a5">Riding it</font>' elseif own then dim .. "Tap to ride</font>" else '<font color="#f2b544">' .. commas(k.need) .. " points</font>") })
      if own then b.Activated:Connect(function() sounds.ui("move"); act.wear(k.id); pages.Boards() end) end
    end
  end
  function pages.Creator()
    clear(); local P = act.powers; row("Only you see this page, because this is your game.", Color3.fromRGB(70, 60, 90))
    for _, l in { { "never", "Never fall" }, { "fly", "Fly", "Stick to steer, OLLIE up, GRIND down, SPECIAL fast" }, { "high", "Jump three times as high" }, { "moon", "Moon gravity" }, { "fast", "Push twice as fast" }, { "special", "Special always full" } } do
      row((if P[l[1]] then "✓ " else "") .. "<b>" .. l[2] .. "</b>  " .. dim .. (if P[l[1]] then "on" else "off") .. (if l[3] then ".  " .. l[3] else "") .. "</font>", if P[l[1]] then Color3.fromRGB(38, 74, 60) else nil, function() act.power(l[1], not P[l[1]]); pages.Creator() end) end
    local SLOW = { { 1, "off" }, { 0.5, "half speed" }, { 0.25, "quarter speed" } }; local at = 1; for i, s in SLOW do if s[1] == P.slow then at = i end end row("<b>Slow motion</b>  " .. dim .. SLOW[at][2] .. "</font>", if at > 1 then Color3.fromRGB(38, 74, 60) else nil, function() act.power("slow", SLOW[at % #SLOW + 1][1]); pages.Creator() end)
    head("Everybody"); local n = 0; row("<b>Bring everybody to me</b>", nil, function() act.bring(); me.close() end); for _, p in game:GetService("Players"):GetPlayers() do if p ~= game:GetService("Players").LocalPlayer then n += 1; row("Go to <b>" .. p.DisplayName .. "</b>", nil, function() if act.visit(p) then me.close() end end) end end if n == 0 then row(dim .. "Nobody else is here right now.</font>") end
  end
  function pages.Goals()
    clear(); local group, done, all = nil, 0, 0; for _, g in J.each(rules.challenges) do all += 1; if g.done then done += 1 end end row(string.format("%d of %d goals done. Best line: %s points.", done, all, commas(hud.best or 0)), Color3.fromRGB(40, 70, 60))
    for _, g in J.each(rules.challenges) do if g.group ~= group then group = g.group; head(group) end row((if g.done then "✓ " else "") .. "<b>" .. g.name .. "</b>  " .. dim .. g.text .. (if g.goal > 1 and not g.done then string.format("  (%d of %d)", math.floor(g.progress), g.goal) else "") .. "</font>", if g.done then Color3.fromRGB(38, 74, 60) else nil) end
  end
  function pages.Tricks()
    clear(); row(string.format("You have landed %d of %d tricks. Tap a group to open it.", rules.landedCount, J.len(rules.tricks)), Color3.fromRGB(40, 70, 60))
    local NAME = { basic = "Jumps and turns", flip = "Flip tricks", grab = "Grabs", grind = "Grinds", slide = "Slides", manual = "Manuals", lip = "Lip tricks", air = "Air tricks", footplant = "Foot plants", freestyle = "Freestyle", stance = "Freestyle stands", plant = "Hand plants" }
    local groups, names = {}, {}; for _, t in J.each(rules.tricks) do local f = t.family or "basic"; if not groups[f] then groups[f] = {}; table.insert(names, f) end table.insert(groups[f], t) end
    for _, f in names do
      local list, n = groups[f], 0; for _, t in list do if rules.landed(t.id) then n += 1 end end
      row("<b>" .. (NAME[f] or string.upper(string.sub(f, 1, 1)) .. string.sub(f, 2)) .. "</b>  " .. dim .. n .. " of " .. #list .. "</font>", nil, function()
        clear(); row("<b>Back to all groups</b>", Color3.fromRGB(70, 60, 90), pages.Tricks)
        for i, t in list do local how = ""; pcall(function() how = rules.howTo(t.id) end); row((if rules.landed(t.id) then "✓ " else "") .. "<b>" .. t.name .. "</b>\n" .. dim .. (if t.how then t.how .. "\n" else "") .. "</font>" .. how, if rules.landed(t.id) then Color3.fromRGB(38, 74, 60) else nil); if i % 25 == 0 then task.wait() end end
      end)
    end
  end
  pages["How to play"] = function()
    clear(); local keys, pad = controls.kind == "keys", controls.kind == "pad"; local function key(t, k, p) return "<b>" .. (if keys then k elseif pad then p else t) .. "</b>  " .. dim end
    row(key("Left thumb", "W A S D", "Left stick") .. "Push forward, steer and brake. On ramps, hold up to pump higher.</font>")
    if settings.flick then
      row(key("FLICK pad", "Left mouse button", "Right stick") .. (if controls.kind == "keys" then "Hold it and drag: " else "") .. "Pull down to crouch, then flick. Pull up first to pop off the nose. In the air, flick once more for a late trick.</font>")
      local WHERE = { [1] = "up", [2] = "up right", [3] = "right", [7] = "left", [8] = "up left" }
      for _, p in { { 5, "Pull down" }, { 6, "Pull down left" }, { 4, "Pull down right" } } do local t = "<b>" .. p[2] .. ", then flick</b>  " .. dim; for i, d in { 1, 8, 2, 7, 3 } do t ..= (if i > 1 then ", " else "") .. WHERE[d] .. ": " .. Flick.LIST[p[1]][d][1] end row(t .. "</font>") end
    end
    row(key("OLLIE", "Space", "A") .. "Hold to crouch, let go to jump. Longer is higher.</font>")
    row(key("FLIP", "J", "X") .. "Flip the board. Add a direction for another trick, tap twice for more. On touch you can also swipe from the button.</font>"); row(key("GRAB", "K", "B") .. "In the air: hold to grab the board. On the ground: foot tricks.</font>"); row(key("GRIND", "L", "Y") .. "Near a rail or ledge: grind it. On flat ground: a manual. At the edge of a ramp: a stall. Steer against the needle to stay up.</font>")
    row(key("PICK UP", "E", "R1") .. "The board jumps into your hand, and back under your feet. Lost it? It teleports back to you from anywhere.</font>", Color3.fromRGB(40, 70, 60)); row(key("STANCE", "Q", "L1") .. "Swap which end of the board you pop from.</font>"); row(key("SPECIAL", "F", "R2") .. "When the green bar is full: signature tricks, with a direction.</font>")
    if not (settings.flick and controls.kind == "pad") then row(key("Right thumb", "Right mouse button", "Right stick") .. "Look around.</font>") end if keys then row("<b>C</b>  " .. dim .. "camera</font>    <b>R</b>  " .. dim .. "start again</font>    <b>P</b>  " .. dim .. "menu</font>") end
  end
  function pages.Settings()
    clear(); local list = { { "flick", "Tricks", { { true, "Flick" }, { false, "Buttons" } } }, { "assists", "Help", { { "easy", "Easy" }, { "normal", "Normal" }, { "real", "Real" } } }, { "stance", "Front foot", { { "regular", "Left (regular)" }, { "goofy", "Right (goofy)" } } }, { "camera", "Camera", { { "close", "Close" }, { "normal", "Normal" }, { "far", "Far" }, { "filmer", "Low" } } }, { "invert", "Look up and down", { { false, "Normal" }, { true, "Turned round" } } }, { "music", "Music", { { true, "On" }, { false, "Off" } } }, { "sound", "Skate sounds", { { true, "On" }, { false, "Off" } } } }
    for _, l in list do local at = 1; for i, o in l[3] do if o[1] == settings[l[1]] then at = i end end row(l[2] .. ":  <b>" .. l[3][at][2] .. "</b>", nil, function() local o = l[3][at % #l[3] + 1]; settings[l[1]] = o[1]; act.set(l[1], o[1]); pages.Settings() end) end
    row("Start my progress again", Color3.fromRGB(96, 42, 34), function() clear(); row("This forgets your goals, landed tricks and best line. Are you sure?"); row("<b>Yes, start again</b>", Color3.fromRGB(150, 50, 36), function() act.reset(); pages.Settings() end); row("<b>No, keep it</b>", nil, pages.Settings) end)
  end
  local marks = {}
  function show(name) for n, b in marks do b.BackgroundColor3 = if n == name then GOLD else Color3.fromRGB(60, 56, 70); b.TextColor3 = if n == name then INK else PAPER end pages[name]() end
  for i, n in if act.powers then { "Maps", "Boards", "Goals", "Tricks", "Creator", "How to play", "Settings" } else { "Maps", "Boards", "Goals", "Tricks", "How to play", "Settings" } do local b = make("TextButton", tabs, { LayoutOrder = i, Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, FontFace = HEAVY, TextSize = 15, Text = n }); make("UIPadding", b, { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }); round(b, 18); marks[n] = b; b.Activated:Connect(function() sounds.ui("move"); show(n) end) end
  function me.menu(name) me.open = true; controls.drop(); controls.menu = true; shade.Visible, layer.Visible = true, false; show(name or "Maps"); if controls.kind == "pad" then GuiService.SelectedObject = go end end
  function me.close() if not me.open then return end me.open = false; controls.menu = false; shade.Visible, layer.Visible = false, true; GuiService.SelectedObject = nil; sounds.ui("back") end
  function me.toggle() if me.open then me.close() else me.menu() end end
  go.Activated:Connect(function() me.close() end); burger.Activated:Connect(function() me.menu() end)

  -- ---------------------------------------------------------------- the first minute: one short hint at a time
  local STEPS = {
    { "Hold up on the stick to push off and roll.", "Hold W to push off and roll.", function() return (S.speed or 0) > 3 end }, { "Hold OLLIE, then let go to jump.", "Hold Space, then let go to jump.", "pop", "Pull FLICK down, then flick it up to ollie." }, { "Tap FLIP to kickflip. Add a direction for other tricks.", "Press J to kickflip. Add a direction for other tricks.", "catch", "Pull FLICK down, then flick it up and left to kickflip. Every angle is another trick." },
    { "Hold GRIND on flat ground for a manual, or near a rail to grind.", "Hold L on flat ground for a manual, or near a rail to grind.", { "manualStart", "grindStart", "lipStart" } }, { "Tap PICK UP: the board jumps into your hand. Tap again to get back on.", "Press E: the board jumps into your hand. Press again to get back on.", "boardHand" },
  }
  local step, stepT, passed = 1, 0, false
  for i, s in STEPS do local e = s[3]; if type(e) ~= "function" then for _, n in if type(e) == "table" then e else { e } do G.bus.on(n, function() if step == i then passed = true end end) end end end
  function me.teach(on) step = if on then 1 else #STEPS + 1 end

  -- ---------------------------------------------------------------- every frame
  local shown, goalId, goalT, angle, letterKey, boardWord = 0, nil, 0, 0, "", ""
  function me.update(dt)
    shown = if math.abs(hud.score - shown) < 3 then hud.score else shown + (hud.score - shown) * (1 - math.exp(-9 * dt)); local text = commas(shown); if score.Text ~= text then score.Text = text end
    local d, more = act.locker.next(); local t = if d and not act.locker.owner then d.name .. " board in " .. commas(more) else ""; if nextBoard.Text ~= t then nextBoard.Text = t end
    fill.Size = UDim2.fromScale(math.clamp(hud.special or 0, 0, 1), 1); fill.BackgroundColor3 = if (hud.special or 0) >= 1 then GOLD else MINT
    local names, all = {}, J.len(hud.combo); for i = math.max(0, all - 3), all - 1 do table.insert(names, hud.combo[i].name) end if all > 3 then table.insert(names, 1, "+" .. (all - 3)) end
    if hud.live and hud.live ~= "" and names[#names] ~= hud.live then table.insert(names, hud.live) end
    if #names > 0 then local t = table.concat(names, "  +  "); if line.Text ~= t then line.Text = t end heldText = t; if held <= 0 then sum.TextColor3 = GOLD; sum.Text = if hud.base > 0 then commas(hud.base) .. "  x" .. (if hud.mult % 1 > 0 then string.format("%.1f", hud.mult) else tostring(hud.mult)) else "" end
    elseif held > 0 then line.Text = heldText elseif line.Text ~= "" then line.Text = ""; sum.Text = "" end
    if held > 0 then held -= dt; sum.Text, sum.TextColor3 = heldSum, heldColor; if held <= 0 then sum.Text = "" end end
    if hud.message ~= was then was = hud.message or ""; if was ~= "" and not string.find(was, "^Goal done") and not string.find(was, "^Letter") then say(was) end end
    noteT -= dt; if noteT <= 0 then local n = table.remove(wait, 1); if n then note.Text, note.TextColor3, noteT = n[1], n[2], n[3] elseif note.Text ~= "" then note.Text = "" end end
    local key = ""; for _, l in J.each(hud.letters) do key ..= if l.got then "1" else "0" end if key ~= letterKey then letterKey = key; local t = ""; for _, l in J.each(hud.letters) do t ..= '<font color="' .. (if l.got then "#f2b544" else "#777080") .. '">' .. l.letter .. "</font> " end found.Text = if string.find(key, "1") then t else "" end
    local next_ = rules.next; if next_ and next_.id ~= goalId and step > #STEPS then goalId, goalT = next_.id, 9; goalText.Text = "<b>Next goal</b>  " .. next_.text end goalT -= dt; goal.Visible = goalT > 0
    local m = S.mode; local on = m == "grind" or m == "manual" or m == "lip" or m == "plant"; meter.Visible = on; if on then local b = math.clamp(S.balance or 0, -1, 1); angle += (b - angle) * (1 - math.exp(-30 * dt)); needle.Position = UDim2.fromScale(0.5 + angle * 0.48, 0.5); needle.BackgroundColor3 = if math.abs(angle) > 0.72 then RED else PAPER end
    local b = if S.mode == "bail" then "GET UP" elseif S.board == "hand" or S.board == "fly" then "GET ON" elseif S.board == "loose" then "CALL IT" else "PICK UP"; if b ~= boardWord then boardWord = b; controls.buttons.board.gui.Text = b end
    if step <= #STEPS then
      local s = STEPS[step]; stepT += dt; tip.Visible = true; tip.Text = if controls.kind == "keys" then s[2] elseif settings.flick and s[4] then (if controls.kind == "pad" then string.gsub(s[4], "FLICK", "the right stick") else s[4]) else s[1]; if type(s[3]) == "function" and s[3]() then passed = true end
      if passed and stepT > 1.2 or stepT > 40 then step += 1; stepT, passed = 0, false; if step > #STEPS then tip.Visible = false; settings.taught = true; act.set("taught", true); say("Nice. Go skate!", MINT, 2) end end
    elseif tip.Visible then tip.Visible = false end
  end
  return me
end
return Screen
