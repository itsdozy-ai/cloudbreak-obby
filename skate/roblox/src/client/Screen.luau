-- Score, trick names, balance, goals, prompts, the menu, the title and what lies over the opening film.
local J = require(game:GetService("ReplicatedStorage").Logic.js)
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Flick = require(script.Parent.Flick)
local Body = require(script.Parent.Body)
local Screen = {}
local C = Enum.KeyCode
local HEAVY, BOLD = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy), Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local PAPER, INK, MINT, GOLD, RED = Color3.fromRGB(255, 244, 220), Color3.fromRGB(18, 17, 22), Color3.fromRGB(98, 214, 165), Color3.fromRGB(242, 181, 68), Color3.fromRGB(228, 87, 46)
local PLUM, ROW, EDGE, GREEN, WINE = Color3.fromRGB(30, 28, 36), Color3.fromRGB(48, 44, 57), Color3.fromRGB(70, 65, 82), Color3.fromRGB(38, 74, 60), Color3.fromRGB(96, 42, 34)
local LEFT, RIGHT, MIDDLE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Vector2.new(0.5, 0.5)
local at, part = UDim2.fromOffset, UDim2.fromScale
local function make(class, parent, props) local g = Instance.new(class); if g:IsA("GuiObject") then g.BorderSizePixel = 0 end for k, v in props do g[k] = v end g.Parent = parent; return g end
local function round(g, r) make("UICorner", g, { CornerRadius = UDim.new(0, r or 10) }); return g end
local function box(parent, props) props.BackgroundColor3 = props.BackgroundColor3 or INK; return make("Frame", parent, props) end
local function empty(parent, props) props.BackgroundTransparency = 1; return make("Frame", parent, props) end
local function label(parent, props) props.BackgroundTransparency = props.BackgroundTransparency or 1; local g = make("TextLabel", parent, { FontFace = BOLD, TextColor3 = PAPER, TextSize = 14, Text = "", TextWrapped = true, RichText = true, TextXAlignment = LEFT }); for k, v in props do g[k] = v end return g end
local function words(parent, props) local g = make("TextLabel", parent, { BackgroundTransparency = 1, FontFace = HEAVY, TextColor3 = PAPER, TextSize = 18, Text = "" }); for k, v in props do g[k] = v end make("UIStroke", g, { Color = INK, Thickness = 2, Transparency = 0.25 }); return g end
local function border(g, color, thick) return make("UIStroke", g, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = thick or 2 }) end
local function pad(g, x, y) return make("UIPadding", g, { PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, y or 0), PaddingBottom = UDim.new(0, y or 0) }) end
local function stack(g, gap, props) local l = make("UIListLayout", g, { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }); for k, v in props or {} do l[k] = v end return l end
local function commas(n) local s = string.format("%d", math.round(n)); while true do local t, c = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2"); s = t; if c == 0 then return s end end end
--- Fills a grid with so many cells side by side. Offsets are whole pixels: a cell too wide by half of one would fall into the next row.
local function cells(g, columns, gap, height) return make("UIGridLayout", g, { CellSize = UDim2.new(1 / columns, -math.ceil(gap * (columns - 1) / columns) - 1, height.Scale, height.Offset), CellPadding = at(gap, gap), FillDirectionMaxCells = columns, SortOrder = Enum.SortOrder.LayoutOrder }) end
--- What only the real Roblox can tell, or nil.
local function ask(f) local ok, v = pcall(f); return if ok then v else nil end
--- Does something as soon as the mouse or a finger comes down, also a second one; one that only slides over it does not count. Activated is there for controllers. f must not mind being called twice.
local function press(b, f)
  b.Activated:Connect(f); ask(function() b.MouseButton1Down:Connect(f) end)
  ask(function() b.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch and i.UserInputState == Enum.UserInputState.Begin then f() end end) end)
end
--- A bar that fills up.
local function gauge(parent, props, color) local g = round(box(parent, props), 8); return round(box(g, { Size = part(0, 1), BackgroundColor3 = color }), 8), g end
--- A gesture on the FLICK pad or a stick: pulled to one side, through the middle and out at the other. Sides: 1 up, 2 up right and so on round; 0 starts in the middle, or stays there.
--- Drawn with dots: Roblox does not cut off turned lines at the edge of a page.
local function gesture(parent, from, to, props)
  props.BackgroundTransparency = 0.25; local p = box(parent, props); make("UICorner", p, { CornerRadius = UDim.new(1, 0) }); make("UIAspectRatioConstraint", p, {}); local pale = EDGE:Lerp(PAPER, 0.45)
  local function dot(side, r, size, color) local q = (side - 1) * math.pi / 4; make("UICorner", box(p, { AnchorPoint = MIDDLE, Position = part(0.5 + math.sin(q) * r, 0.5 - math.cos(q) * r), Size = part(size, size), BackgroundColor3 = color }), { CornerRadius = UDim.new(1, 0) }) end
  if from > 0 then dot(from, 0.32, 0.2, pale); dot(from, 0.2, 0.11, pale); dot(from, 0.1, 0.11, pale) end dot(1, 0, 0.12, if from > 0 then pale else MINT); if to == 0 then return p end dot(to, 0.09, 0.13, MINT); dot(to, 0.18, 0.15, MINT); dot(to, 0.31, 0.3, MINT); return p
end
--- A little picture of a map, like a photo stuck on the card.
local SCENE = {
  park = { { 142, 200, 232 }, { 0.68, 0.10, 0.2, 0.26, { 255, 226, 130 }, 1 }, { -0.2, 0.52, 0.9, 0.9, { 104, 168, 96 }, 1 }, { 0.35, 0.60, 0.9, 0.8, { 84, 146, 88 }, 1 }, { 0, 0.82, 1, 0.18, { 196, 190, 178 } }, { 0.14, 0.62, 0.34, 0.2, { 226, 220, 206 } }, { 0.56, 0.66, 0.34, 0.03, { 228, 87, 46 } }, { 0.60, 0.68, 0.025, 0.15, { 228, 87, 46 } }, { 0.84, 0.68, 0.025, 0.15, { 228, 87, 46 } } },
  school = { { 255, 214, 170 }, { 0.10, 0.12, 0.18, 0.24, { 255, 244, 200 }, 1 }, { 0.30, 0.26, 0.62, 0.44, { 206, 104, 74 } }, { 0.36, 0.34, 0.1, 0.12, { 255, 236, 190 } }, { 0.52, 0.34, 0.1, 0.12, { 255, 236, 190 } }, { 0.68, 0.34, 0.1, 0.12, { 255, 236, 190 } }, { 0.53, 0.52, 0.12, 0.18, { 92, 52, 48 } }, { 0, 0.70, 1, 0.3, { 214, 204, 186 } }, { 0.36, 0.76, 0.48, 0.07, { 236, 228, 212 } }, { 0.30, 0.83, 0.60, 0.08, { 196, 186, 168 } }, { 0.24, 0.91, 0.72, 0.09, { 236, 228, 212 } } },
  roofs = { { 44, 32, 92 }, { 0, 0.42, 1, 0.58, { 92, 44, 122 } }, { 0.72, 0.10, 0.17, 0.23, { 250, 240, 214 }, 1 }, { 0.04, 0.44, 0.26, 0.56, { 26, 22, 48 } }, { 0.34, 0.58, 0.28, 0.42, { 34, 28, 60 } }, { 0.68, 0.38, 0.28, 0.62, { 22, 18, 42 } }, { 0.04, 0.42, 0.26, 0.035, { 255, 92, 196 } }, { 0.34, 0.56, 0.28, 0.035, { 60, 226, 220 } }, { 0.68, 0.36, 0.28, 0.035, { 255, 196, 84 } }, { 0.09, 0.56, 0.05, 0.08, { 255, 214, 120 } }, { 0.19, 0.70, 0.05, 0.08, { 255, 214, 120 } }, { 0.42, 0.72, 0.05, 0.08, { 255, 214, 120 } }, { 0.75, 0.52, 0.05, 0.08, { 255, 214, 120 } }, { 0.86, 0.66, 0.05, 0.08, { 255, 214, 120 } } },
  ditch = { { 236, 118, 84 }, { 0, 0.30, 1, 0.3, { 250, 168, 92 } }, { 0.36, 0.20, 0.3, 0.42, { 255, 232, 160 }, 1 }, { 0, 0.52, 1, 0.48, { 176, 140, 122 } }, { 0.30, 0.52, 0.4, 0.48, { 120, 92, 92 } }, { 0.46, 0.52, 0.08, 0.48, { 108, 168, 186 } }, { 0, 0.52, 1, 0.03, { 236, 206, 176 } } },
}
local function scene(parent, id, props)
  local s = SCENE[id] or SCENE.park; local function rgb(c) return Color3.fromRGB(c[1], c[2], c[3]) end props.BackgroundColor3, props.ClipsDescendants = rgb(s[1]), true
  local f = box(parent, props); border(f, PAPER, 3); for i = 2, #s do local q = s[i]; local b = box(f, { Position = part(q[1], q[2]), Size = part(q[3], q[4]), BackgroundColor3 = rgb(q[5]) }); if q[6] then make("UICorner", b, { CornerRadius = UDim.new(1, 0) }) end end return f
end
local TURN = CFrame.Angles(0.10, 0, 0) * CFrame.Angles(0, -0.32, 0) * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.fromMatrix(Vector3.zero, Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis) -- the underside towards you, nose to the right
--- A board in a window of its own. Gives back the window and show(turn): how far it has flipped round.
local function window(parent, deck, far, props)
  local see = make("ViewportFrame", parent, { BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 190, 200), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.4, -0.7, -1) }); for k, v in props do see[k] = v end
  local cam = Instance.new("Camera"); cam.FieldOfView, cam.CFrame, cam.Parent = 24, CFrame.new(0, 0, far), see; see.CurrentCamera = cam; see:SetAttribute("Deck", deck.id); local list = Body.board(deck, see)
  local function show(sway, flip) local f = CFrame.Angles(0, sway, 0) * TURN * CFrame.Angles(0, 0, flip) * CFrame.new(0, -0.27, 0); for _, e in list do e.part.CFrame = f * e.at end end show(0, 0); return see, show
end
local function lock(parent, props) local f = empty(parent, props); local a = round(empty(f, { AnchorPoint = Vector2.new(0.5, 0), Position = part(0.5, 0.06), Size = part(0.5, 0.7) }), 6); make("UIStroke", a, { Color = GOLD, Thickness = 2 }); round(box(f, { AnchorPoint = Vector2.new(0.5, 1), Position = part(0.5, 1), Size = part(0.86, 0.58), BackgroundColor3 = GOLD }), 3); return f end

--- act: what the menu can do: spawn(i), set(name, value), reset(), maps, here(), travel(id), locker, wear(id), play() and home() for the title, logo (a picture's number), and for the owner of the game powers, power(name, value), bring(), visit(player).
function Screen.new(gui, G, park, controls, act, sounds)
  local me, rules, S, hud = { open = false, titled = false }, G.rules, G.S, G.rules.hud
  gui.ZIndexBehavior, gui.ClipToDeviceSafeArea = Enum.ZIndexBehavior.Sibling, false -- children lie on their parents; dark sheets may go behind the notch
  ask(function() GuiService.AutoSelectGuiEnabled = false end) -- the view button is for starting again
  local ring = empty(nil, { Name = "Chosen", Position = at(-4, -4), Size = UDim2.new(1, 8, 1, 8) }); round(ring, 14); border(ring, GOLD, 4); ask(function() gui.Parent.SelectionImageObject = ring end)
  local settings, locker = act.settings, act.locker
  local area = empty(gui, { Name = "Area", Size = part(1, 1) })
  local s, W, H, tv, narrow, high, barSpace, letterKey = 1, 750, 369, false, false, true, 230, nil -- one step of the drawing in pixels, the screen in steps, a television, not wide enough for one row, upright

  -- ---------------------------------------------------------------- names of keys and buttons
  local function touch() return controls.kind == "touch" end
  local function cap(code) -- as it is printed on this keyboard or controller
    local own = ask(function() return UserInputService:GetStringForKeyCode(code) end); local pads = string.find(code.Name, "^Button") ~= nil
    if own and own ~= "" and (pads or #own == 1 and own ~= " ") then return (string.gsub(own, "^Button", "")) end return (string.gsub(code.Name, "^Button", ""))
  end
  local KEY = { ollie = { "OLLIE", C.Space, C.ButtonA }, flip = { "FLIP", C.J, C.ButtonX }, grab = { "GRAB", C.K, C.ButtonB }, grind = { "GRIND", C.L, C.ButtonY }, board = { "PICK UP", C.E, C.ButtonR1 }, stance = { "STANCE", C.Q, C.ButtonL1 }, special = { "SPECIAL", C.F, C.ButtonR2 }, menu = { "MENU", C.P, "D-pad up" }, move = { "Left thumb", "W A S D", "Left stick" }, flick = { "FLICK", "Left mouse button", "Right stick" }, look = { "Right thumb", "Right mouse button", "Right stick" }, maps = { "MAPS", C.M, "D-pad up" } }
  local function name(n) local v = KEY[n][if touch() then 1 elseif controls.kind == "pad" then 3 else 2]; return if type(v) == "string" then v else cap(v) end
  local function keycap(parent, text, props) local k = make("TextLabel", parent, { AutomaticSize = Enum.AutomaticSize.X, Size = at(28, 26), BackgroundColor3 = PAPER, FontFace = HEAVY, TextColor3 = INK, TextSize = 14, Text = text }); for a, b in props or {} do k[a] = b end round(k, 7); pad(k, 8); return k end

  -- ---------------------------------------------------------------- things that move by themselves
  local moves = {}
  local function glide(key, seconds, step, done) moves[key] = { t = 0, s = seconds, step = step, done = done }; step(0) end
  local function out(t) return 1 - (1 - t) ^ 3 end

  -- ---------------------------------------------------------------- while skating
  local layer = empty(gui, { Name = "Score" }); local zoom = make("UIScale", layer, {})
  local burger = round(make("TextButton", layer, { Name = "More", Size = at(48, 44), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "" })); for i = -1, 1 do round(box(burger, { AnchorPoint = MIDDLE, Position = UDim2.new(0.5, 0, 0.5, i * 8), Size = at(22, 3), BackgroundColor3 = PAPER }), 2) end
  local maps = round(make("TextButton", layer, { Name = "Maps", Size = at(70, 44), BackgroundColor3 = INK, BackgroundTransparency = 0.25, FontFace = HEAVY, TextColor3 = PAPER, TextSize = 14, Text = "MAPS" }))
  local chip = round(make("TextButton", layer, { Name = "Boards", Size = at(172, 44), BackgroundColor3 = INK, BackgroundTransparency = 0.25, Text = "" })); local chipText = label(chip, { Position = at(10, 4), Size = UDim2.new(1, -20, 0, 20), FontFace = HEAVY, TextColor3 = GOLD, TextScaled = true }); make("UITextSizeConstraint", chipText, { MaxTextSize = 14 }); local chipFill, chipBar = gauge(chip, { Position = UDim2.new(0, 10, 1, -15), Size = UDim2.new(1, -20, 0, 8), BackgroundColor3 = EDGE }, GOLD)
  local score = words(layer, { TextScaled = true, TextXAlignment = LEFT, Text = "0" }); make("UITextSizeConstraint", score, { MaxTextSize = 28 })
  local fill, bar = gauge(layer, { Size = at(150, 8), BackgroundTransparency = 0.4 }, MINT)
  local found = words(layer, { Size = at(66, 18), TextSize = 14, RichText = true, TextXAlignment = LEFT })
  local top = empty(layer, { AnchorPoint = Vector2.new(0.5, 0) }); stack(top, 5, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
  local prize = round(make("TextButton", top, { LayoutOrder = 1, Size = at(300, 78), BackgroundColor3 = PAPER, Text = "", Visible = false }), 14)
  local tip = round(box(top, { LayoutOrder = 2, Size = at(360, 62), BackgroundColor3 = PAPER, BackgroundTransparency = 0.04, Visible = false }), 14); local tipSign = empty(tip, { Position = at(8, 7), Size = at(48, 48) }); local tipText = label(tip, { TextColor3 = INK, TextSize = 15 }); local tipDots = empty(tip, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = at(80, 5) }); stack(tipDots, 5, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center })
  local goal = round(box(top, { LayoutOrder = 3, Size = at(320, 48), BackgroundTransparency = 0.25, Visible = false })); local goalText = label(goal, { Size = UDim2.new(1, -20, 1, -6), Position = at(10, 3), TextXAlignment = Enum.TextXAlignment.Center })
  local balance = empty(top, { LayoutOrder = 4, Size = at(200, 16), Visible = false })
  local meter = round(box(balance, { AnchorPoint = MIDDLE, Position = part(0.5, 0.5), Size = at(196, 12), BackgroundTransparency = 0.25 }), 6); for _, x in { 0, 0.86 } do round(box(meter, { Position = part(x, 0), Size = part(0.14, 1), BackgroundColor3 = RED }), 6) end box(meter, { AnchorPoint = Vector2.new(0.5, 0), Position = part(0.5, 0), Size = part(0.14, 1), BackgroundColor3 = MINT })
  local needle = round(box(meter, { AnchorPoint = MIDDLE, Position = part(0.5, 0.5), Size = at(6, 24), BackgroundColor3 = PAPER }), 3)
  local talk = empty(top, { LayoutOrder = 5, Visible = false }); local talkList = stack(talk, 2, { HorizontalAlignment = Enum.HorizontalAlignment.Center }); local line = words(talk, { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 18 }); local sumBox = empty(talk, { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 28) }); local sum = words(sumBox, { AnchorPoint = MIDDLE, Position = part(0.5, 0.5), Size = part(1, 1), TextSize = 26, TextColor3 = GOLD }); local pop = make("UIScale", sum, {})
  local note = words(top, { LayoutOrder = 6, Size = UDim2.new(1, 0, 0, 25), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 23, TextWrapped = true, TextColor3 = MINT, Visible = false })
  local help = empty(layer, { AnchorPoint = Vector2.new(1, 1), AutomaticSize = Enum.AutomaticSize.XY }); stack(help, 8, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center })
  local function prompt(order) local f = round(box(help, { LayoutOrder = order, Size = at(0, 38), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0.35 }), 10); pad(f, 7); stack(f, 7, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center }); local k = keycap(f, "", { LayoutOrder = 1 }); return { box = f, key = k, text = label(f, { LayoutOrder = 2, Size = at(0, 26), AutomaticSize = Enum.AutomaticSize.X, FontFace = HEAVY, TextWrapped = false }) } end
  local pSpecial, pBoard, pMenu = prompt(1), prompt(2), prompt(3); pSpecial.text.Text, pMenu.text.Text = "Special", "Menu"

  -- ---------------------------------------------------------------- short messages, one after another
  local wait, noteT, was = {}, 0, ""
  local prizeT, prizeShow, prizeSee, prizes = 0, nil, nil, {}; local prizeName = label(prize, { Position = at(132, 10), Size = UDim2.new(1, -142, 1, -20), TextColor3 = INK, TextSize = 21, FontFace = HEAVY })
  --- A new board: a card with the board on it. Press it to go and ride it.
  function me.won(d) table.insert(prizes, d) end
  local function present(d) if prizeSee then prizeSee:Destroy() end prizeSee, prizeShow = window(prize, d, 5.4, { Position = at(6, 6), Size = at(122, 66) }); prizeName.Text = '<font size="14" color="#c2410f">NEW BOARD</font><br/>' .. d.name; prizeT, prize.Visible = 5, true end
  local function say(text, color, t) if string.find(text, "^New board: ") then for _, d in locker.list do if text == "New board: " .. d.name .. "!" then return me.won(d) end end end if #wait > 3 then table.remove(wait, 1) end table.insert(wait, { text, color or MINT, t or 1.8 }) end
  me.say = say
  local held, heldText, heldSum, heldColor = 0, "", "", GOLD
  G.bus.on("combo", function(c) if c.points and c.points > 0 then held, heldSum, heldColor = 1.5, "+" .. commas(c.points), MINT; glide("pop", 0.3, function(t) pop.Scale = 1 + 0.45 * (1 - t) ^ 2 end) end end)
  G.bus.on("comboLost", function() held, heldSum, heldColor = 0.9, "LOST IT", RED end)
  G.bus.on("land", function(l) if l.quality == "sketchy" then say("Sketchy", RED, 1) end end)
  G.bus.on("challenge", function(c) say("Goal done: " .. c.name, GOLD, 2.6) end)
  G.bus.on("letter", function(l) say("Letter " .. l.letter .. "!", GOLD, 1.8) end)
  G.bus.on("newTrick", function(d) if d.def then say("New trick: " .. d.def.name, PAPER, 1.3) end end)

  -- ---------------------------------------------------------------- the menu: pages on the left (or on top of an upright screen), one page on the right
  local shade = empty(gui, { Name = "Menu", Size = part(1, 1), Visible = false, ZIndex = 10, Active = true })
  local card = make("Frame", shade, { AnchorPoint = MIDDLE, Position = part(0.5, 0.5), BackgroundColor3 = PLUM }); local cardRound = make("UICorner", card, {}); local cardZoom = make("UIScale", card, {})
  local back = box(shade, { ZIndex = 0, Position = at(-300, -300), Size = UDim2.new(1, 600, 1, 600), Active = true })
  local go = round(make("TextButton", card, { Name = "Go", AnchorPoint = Vector2.new(1, 0), Size = at(104, 44), BackgroundColor3 = MINT, FontFace = HEAVY, TextSize = 18, TextColor3 = INK, Text = "SKATE" }), 12)
  local brand = words(card, { Position = at(18, 12), Size = at(130, 36), TextSize = 30, TextXAlignment = LEFT, Text = "SK8TE", TextColor3 = GOLD })
  local heading = label(card, { TextSize = 24, FontFace = HEAVY, TextWrapped = false }); local hint = empty(card, { AnchorPoint = Vector2.new(1, 0), AutomaticSize = Enum.AutomaticSize.X, Size = at(0, 44) }); stack(hint, 6, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Right })
  local tabs = make("ScrollingFrame", card, { Name = "Tabs", BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }); local tabGrid = nil
  local page = make("ScrollingFrame", card, { Name = "Page", BackgroundTransparency = 1, ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, ScrollBarImageTransparency = 0.3, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y })
  -- How long the page is. Measured here, because Roblox's own way (AutomaticCanvasSize) goes wrong inside a UIScale.
  local pageLong = 0
  local function measure() local y, n = 10, 0; for _, c in page:GetChildren() do if c:IsA("GuiObject") and c.Visible then y += c.AbsoluteSize.Y / cardZoom.Scale; n += 1 end end y = math.ceil(y + 8 * math.max(0, n - 1)); if y ~= pageLong then pageLong = y; page.CanvasSize = at(0, y) end end
  local wide, turn, order, aim, up, tick, current = 560, 0, 0, nil, nil, nil, nil -- wide: the page in steps. turn: counts pages, so that a slow one can stop. aim: what a controller starts on. up: what B does before it closes. tick: what moves on the page
  local function clear() turn += 1; order, aim, up, tick = 0, nil, nil, nil; for _, c in page:GetChildren() do c:Destroy() end page.CanvasPosition = Vector2.zero; stack(page, 8); pad(page, 5, 5) end
  local typing = false -- he goes through the menu with the arrow keys
  local function choose(g) if controls.kind == "pad" or typing then GuiService.SelectedObject = g end end
  local function pick(b, f) b.Activated:Connect(function() sounds.ui("move"); f() end) end
  local dim = '<font color="#c9c1d4">'
  local function row(text, color, act_) order += 1; local b = round(make(if act_ then "TextButton" else "TextLabel", page, { LayoutOrder = order, Size = UDim2.new(1, -10, 0, if act_ then 46 else 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = color or ROW, FontFace = BOLD, TextColor3 = PAPER, TextSize = 15, TextWrapped = true, RichText = true, TextXAlignment = LEFT, Text = text, Selectable = true })); pad(b, 12, 9); if act_ then pick(b, act_) end return b end
  local function head(text) local h = row(text, nil); h.BackgroundTransparency, h.FontFace, h.TextColor3, h.TextSize, h.Selectable = 1, HEAVY, GOLD, 18, false; return h end
  local function block(height, color) order += 1; return round(make("Frame", page, { LayoutOrder = order, Size = UDim2.new(1, -10, 0, height), BackgroundColor3 = color or ROW, BackgroundTransparency = if color then 0 else 1 }), 12) end
  local function grid(columns, height) order += 1; local f = empty(page, { LayoutOrder = order, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }); cells(f, columns, 8, UDim.new(0, height)); return f end
  local function button(parent, props, f) local b = round(make("TextButton", parent, { BackgroundColor3 = ROW, FontFace = BOLD, TextColor3 = PAPER, TextSize = 15, TextWrapped = true, RichText = true, TextXAlignment = LEFT })); for k, v in props do b[k] = v end if f then pick(b, f) end return b end
  local pages, sub, first = {}, {}, nil
  local function turnTo(f) return function() f(); choose(first()) end end
  --- From the title a map, a spot or a friend starts the game.
  local function off() local start = me.titled; if start then me.title(false) end me.close(); if start and act.play then act.play() end end

  function pages.Maps()
    clear(); local here = act.here(); local two = wide >= 500; local f = grid(if two then 2 else 1, if two then 104 else 88)
    for i, m in act.maps do local on = m.id == here; local b = button(f, { LayoutOrder = i, Name = m.id, BackgroundColor3 = if on then GREEN else ROW, Text = '<font size="18"><b>' .. m.name .. "</b></font><br/>" .. (if on then '<font color="#62d6a5">You are here</font>' else dim .. m.about .. "</font>"), TextSize = 14 }, function() local start = me.titled; off(); if not on then act.travel(m.id) elseif start then act.stay() end end)
      make("UIPadding", b, { PaddingLeft = UDim.new(0, 112), PaddingRight = UDim.new(0, 8) }); scene(b, m.id, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -100, 0.5, 0), Size = at(88, if two then 78 else 66) }); if on then border(b, MINT, 2); aim = b end end
    head("Spots here"); f = grid(math.max(2, math.floor(wide / 170)), 46); for i, p in J.each(park.spawns) do local b = button(f, { LayoutOrder = i, Text = "<b>" .. p.name .. "</b>" }, function() off(); act.spawn(i - 0) end); pad(b, 12) end
  end

  function pages.Boards()
    clear(); local cards, looked = {}, nil; local L = locker
    local big = block(if wide >= 480 then 136 else 124, ROW); local glow = make("UIGradient", big, {}); big.BackgroundColor3 = Color3.new(1, 1, 1); local mid = if wide >= 480 then 0.46 else 0.42
    local above = label(big, { Position = UDim2.new(mid, 8, 0, 12), Size = UDim2.new(1 - mid, -18, 0, 16), FontFace = HEAVY, TextColor3 = GOLD, TextWrapped = false }); local title = label(big, { Position = UDim2.new(mid, 8, 0, 29), Size = UDim2.new(1 - mid, -18, 0, 32), FontFace = HEAVY, TextSize = 26, TextScaled = true }); make("UITextSizeConstraint", title, { MaxTextSize = if wide >= 480 then 28 else 22 })
    local got, track = gauge(big, { Position = UDim2.new(mid, 8, 0, 68), Size = UDim2.new(1 - mid, -24, 0, 16), BackgroundTransparency = 0.3 }, Color3.new(1, 1, 1)); local paint = make("UIGradient", got, {}); local below = label(big, { Position = UDim2.new(mid, 8, 0, 88), Size = UDim2.new(1 - mid, -14, 0, 36), TextYAlignment = Enum.TextYAlignment.Top })
    local see, show, clock, flip, want, have
    local function look(d) -- one board large
      if see then see:Destroy() end see, show = window(big, d, if wide >= 480 then 4.8 else 5.8, { Position = at(4, 0), Size = UDim2.new(mid, 0, 1, 0) }); looked, clock, flip, have = d, 0, 0, 0
      local own, points = L.has(d), L.points(); want = if own then 1 else math.clamp(points / math.max(1, d.need or 1), 0.02, 1); local tone = Color3.fromHex(d.glow or (d.trail and d.trail[#d.trail]) or d.wheel); glow.Color = ColorSequence.new(PLUM:Lerp(tone, 0.45), ROW)
      local far = d.trail or { d.wheel, d.wheel }; paint.Color = ColorSequence.new(Color3.fromHex(far[#far]):Lerp(PAPER, 0.15), Color3.fromHex(far[1])); title.Text = d.name; track.Visible = not own
      above.Text = if d == L.deck() then "RIDING IT" elseif own then "YOURS" elseif d == L.next() then "NEXT BOARD" else "LOCKED"
      if own then below.Position = UDim2.new(mid, 8, 0, 66); below.Text = dim .. "You have " .. commas(points) .. " points in all." .. (if L.next() and not L.owner then " Press a locked board to see how far it is.</font>" else " Every board is yours. Respect.</font>") else below.Position = UDim2.new(mid, 8, 0, 88); below.Text = '<font size="16"><b>' .. commas(d.need - points) .. " points to go</b></font><br/>" .. dim .. commas(points) .. " of " .. commas(d.need) .. "</font>" end
    end
    local function colour() for d, q in cards do local own, on, next_ = L.has(d), d == L.deck(), d == L.next() and not L.owner
      q.box.BackgroundColor3 = if on then GREEN elseif own then EDGE else ROW; q.see.ImageColor3 = if own or next_ then Color3.new(1, 1, 1) else Color3.fromRGB(128, 122, 146); q.lock.Visible = not own; q.edge.Color, q.edge.Transparency = if on then MINT else GOLD, if on or next_ then 0 else 1
      q.text.Text = "<b>" .. d.name .. "</b><br/>" .. (if on then '<font color="#62d6a5">Riding it</font>' elseif own then dim .. "Ride it</font>" else '<font color="#f2b544">' .. commas(d.need) .. " points</font>") end end
    local f = grid(math.max(2, math.floor((wide - 2) / 134)), 112)
    for i, d in L.list do
      if not d.need and not L.owner then continue end
      local b = button(f, { LayoutOrder = i, Name = d.id, Text = "" }, function() if L.has(d) then act.wear(d.id) end look(d); colour(); page.CanvasPosition = Vector2.zero end); local own = L.has(d)
      cards[d] = { box = b, edge = border(b, MINT, 3), see = window(b, d, 4.6, { Position = at(4, 4), Size = UDim2.new(1, -8, 1, -46) }), lock = lock(b, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = at(16, 20) }), text = label(b, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, if own then -5 else -9), Size = UDim2.new(1, -14, 0, 34) }) }
      if not own then local g = gauge(b, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 9, 1, -5), Size = UDim2.new(1, -18, 0, 4) }, GOLD); g.Size = part(math.clamp(L.points() / d.need, 0, 1), 1) end if d == L.deck() then aim = b end
    end
    look(if L.owner then L.deck() else (L.next() or L.deck())); colour()
    function tick(dt) clock += dt; if flip < 1 then flip = math.min(1, flip + dt * 1.6) end have += (want - have) * (1 - math.exp(-5 * dt)); got.Size = part(have, 1); show(math.sin(clock * 0.9) * 0.28, (1 - out(flip)) * math.pi * 2) end
  end

  local function switch(parent, on) local p = round(box(parent, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 62, 0.5, 0), Size = at(48, 26) }), 13); local k = round(box(p, { AnchorPoint = Vector2.new(0, 0.5), Size = at(20, 20), BackgroundColor3 = PAPER }), 10); local function set(v) p.BackgroundColor3, k.Position = if v then MINT else INK, UDim2.new(0, if v then 25 else 3, 0.5, 0) end set(on); return set end
  --- One question with all its answers side by side. get: the answer now, set: takes another one.
  local function choice(text, answers, get, set)
    local tight = wide < 480; local f = block(if tight then 78 else 54, ROW); f.Name = text; label(f, { Position = at(12, 0), Size = if tight then UDim2.new(1, -24, 0, 30) else UDim2.new(0.3, -12, 1, 0), Text = "<b>" .. text .. "</b>", TextSize = 15 })
    local line_ = empty(f, { Position = if tight then at(6, 28) else UDim2.new(0.3, 0, 0, 5), Size = if tight then UDim2.new(1, -12, 0, 44) else UDim2.new(0.7, -5, 0, 44) }); cells(line_, #answers, 6, UDim.new(1, 0)); local all = {}
    local function paint() for i, b in all do local on = answers[i][1] == get(); b.BackgroundColor3, b.TextColor3, b.FontFace = if on then GOLD else EDGE, if on then INK else PAPER, if on then HEAVY else BOLD end end
    for i, a in answers do all[i] = button(line_, { LayoutOrder = i, Text = a[2], TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center }, function() set(a[1]); paint() end); if a[1] == get() then aim = aim or all[i] end end paint()
  end

  function pages.Creator()
    clear(); local P = act.powers; row("Only you see this page, because this is your game.", Color3.fromRGB(70, 60, 90)).Selectable = false
    for _, l in { { "never", "Never fall" }, { "fly", "Fly", name("move") .. " to steer, " .. name("ollie") .. " up, " .. name("grind") .. " down, " .. name("special") .. " fast" }, { "high", "Jump three times as high" }, { "moon", "Moon gravity" }, { "fast", "Push twice as fast" }, { "special", "Special always full" } } do
      local set; local b; b = row("<b>" .. l[2] .. "</b>" .. (if l[3] then "<br/>" .. dim .. l[3] .. "</font>" else ""), if P[l[1]] then GREEN else nil, function() act.power(l[1], not P[l[1]]); set(P[l[1]]); b.BackgroundColor3 = if P[l[1]] then GREEN else ROW end); set = switch(b, P[l[1]]); b:FindFirstChildOfClass("UIPadding").PaddingRight = UDim.new(0, 76); aim = aim or b
    end
    choice("Slow motion", { { 1, "Off" }, { 0.5, "Half speed" }, { 0.25, "Quarter" } }, function() return P.slow end, function(v) act.power("slow", v) end)
    head("Everybody"); local n = 0; row("<b>Bring everybody to me</b>", nil, function() act.bring(); off(); act.stay() end); for _, p in Players:GetPlayers() do if p ~= Players.LocalPlayer then n += 1; row("Go to <b>" .. p.DisplayName .. "</b>", nil, function() if act.visit(p) then off() end end) end end if n == 0 then row(dim .. "Nobody else is here right now.</font>") end
  end

  local goalWords
  function pages.Goals()
    clear(); local group, done, all, count, first = nil, 0, 0, {}, rules.next; for _, g in J.each(rules.challenges) do all += 1; local c = count[g.group] or { 0, 0 }; count[g.group] = c; c[2] += 1; if g.done then done += 1; c[1] += 1 end end
    local f = block(58, GREEN); label(f, { Position = at(12, 6), Size = UDim2.new(1, -24, 0, 24), TextSize = 15, Text = string.format("<b>%d of %d goals</b> done. Best line: <b>%s</b> points.", done, all, commas(hud.best or 0)) }); gauge(f, { Position = UDim2.new(0, 12, 1, -20), Size = UDim2.new(1, -24, 0, 10) }, MINT).Size = part(done / math.max(1, all), 1)
    local function text(g) return "<b>" .. g.name .. "</b><br/>" .. goalWords(g) .. (if g.goal > 1 and not g.done then string.format("  <b>%d of %d</b>", math.floor(g.progress), g.goal) else "") end
    if first then local r = row('<font color="#c2410f"><b>NEXT</b></font>  ' .. text(first), PAPER); r.TextColor3, aim = INK, r end
    for _, g in J.each(rules.challenges) do if g.group ~= group then group = g.group; head(group .. "  " .. '<font size="14" color="#c9c1d4">' .. count[group][1] .. " of " .. count[group][2] .. "</font>") end row((if g.done then '<font color="#62d6a5"><b>✓</b></font> ' else "") .. text(g), if g.done then GREEN else nil) end
  end

  -- Without a FLIP button the flicks pick the trick: every flick stands for a direction and a number of taps of that button.
  local SIDE = { "up", "up and right", "right", "down and right", "down", "down and left", "left", "up and left" }
  local function flicking() return settings.flick and controls.kind ~= "keys" end
  local flicks = {}; for from, l in Flick.LIST do for to, r in l do if r[2] then flicks[r[2] * 2 + r[3]] = { from, to } end end end flicks[1] = flicks[15] -- the stick left alone is the same kickflip
  local function flickOf(dir, bank) return flicks[dir * 2 + bank + 1] end
  local function pull(f) return "pull " .. (if touch() then "FLICK" else "the right stick") .. " " .. SIDE[f[1]] .. ", flick " .. SIDE[f[2]] end
  local function big(t) return string.upper(string.sub(t, 1, 1)) .. string.sub(t, 2) end
  local function base(t) return if t.variant then t.variant.of else t.id end
  local function placesFor(t) local l = {}; for _, c in J.each(rules.contexts) do if rules.fits(c, base(t)) then table.insert(l, c) end end return l end
  --- What the trick book says, with the flicks in it if those are what he has.
  local function howTo(t)
    local how = ask(function() return rules.howTo(t.id) end) or ""; if string.find(how, "^Put it on") then return "Press here to put it on " .. (if flicking() and string.find(how, "flip slot") then "a flick." else "a button.") end
    if not flicking() then return how end how = string.gsub(how, "^Hold ollie, then let go", "Pull " .. (if touch() then "FLICK" else "the right stick") .. " down, then flick it up")
    for bank = 1, 0, -1 do for d = 0, 8 do local say = "lip, stick " .. (if d == 0 then "free" else rules.dirs[d]) .. (if bank == 1 then ", two quick taps" else ""); local a, b = string.find(how, "[Ff]" .. string.gsub(say, "%-", "%%-")); local after = b and string.sub(how, b + 1, b + 1)
      if a and after ~= "-" and not (bank == 0 and string.sub(how, b + 1, b + 5) == ", two") then local f = flickOf(d, bank); if not f then return if #placesFor(t) > 0 then "Press here to put it on a flick." else "With <b>Buttons</b> instead of flicks, see Settings: " .. how end local w = pull(f); return string.sub(how, 1, a - 1) .. (if a == 1 then big(w) else w) .. string.sub(how, b + 1) end end end
    return how
  end
  --- The goals talk about buttons too.
  local GOALS = { ["first-ollie"] = "%s down, then flick it up.", ["high-ollie"] = "%s down, hold it there for longer, then flick up: get 50 centimetres off the ground.", kickflip = "Land a kickflip: %s down, flick up and left.", heelflip = "Land a heelflip: %s down, flick up and right.", tre = "Land a 360 flip: %s down and right, flick up and left." }
  function goalWords(g) local t = flicking() and GOALS[g.id]; if not t then return g.text end local w = "pull " .. (if touch() then "FLICK" else "the right stick"); return string.format(t, if string.sub(t, 1, 1) == "%" then big(w) else w) end

  local FAMILY = { basic = "Jumps and turns", flip = "Flip tricks", grab = "Grabs", grind = "Grinds", slide = "Slides", manual = "Manuals", lip = "Lip tricks", air = "Air tricks", footplant = "Foot plants", freestyle = "Freestyle", stance = "Freestyle stands", plant = "Hand plants" }
  local PLACE = { flip = "Flip", grab = "Grab, in the air", grind = "Grind, on a rail or ledge", manual = "Grind, on flat ground", lip = "Grind, at the edge of a ramp", foot = "Grab, on the ground", stance = "Grab, nearly standing still", special = "Special" }
  --- Every button and direction holds a trick. Here he picks which one makes room for this one.
  function sub.put(t, back_, where)
    clear(); up = back_; aim = row("<b>Back to the tricks</b>", Color3.fromRGB(70, 60, 90), turnTo(back_)); choose(aim); local id, all = base(t), placesFor(t); where = where or all[1]; head("Put " .. t.name .. " in place of:")
    if #all > 1 then local f = grid(math.max(1, math.floor(wide / 220)), 46); for i, c in all do pad(button(f, { LayoutOrder = i, Text = "<b>" .. PLACE[c] .. "</b>", BackgroundColor3 = if c == where then GOLD else EDGE, TextColor3 = if c == where then INK else PAPER }, function() sub.put(t, back_, c) end), 12) end end
    local boxes = {}; local function paint() for _, q in boxes do local now = rules.slots[where][q.d][q.b]; local d = rules.byId[now]; q.box.BackgroundColor3 = if now == id then GREEN else ROW; q.text.Text = (if q.say then dim .. q.say .. "</font><br/>" else "") .. "<b>" .. (if d then d.name else "Free") .. "</b>" end end
    local function slot(f, order_, d, b, say, from, to)
      local q = button(f, { LayoutOrder = order_, Text = "" }, function() if rules.setSlot(where, d, b, id) then paint() end end)
      gesture(q, from, to, { Position = at(8, 8), Size = at(44, 44), BackgroundColor3 = INK }); boxes[#boxes + 1] = { d = d, b = b, say = say, text = label(q, { Position = at(60, 2), Size = UDim2.new(1, -66, 1, -4) }) }; boxes[#boxes].box = q
    end
    local across = math.max(1, math.floor(wide / 190))
    if where == "flip" and flicking() then local f, n = grid(across, 60), 0; for _, from in { 5, 6, 4 } do for _, to in { 1, 8, 2, 7, 3 } do local r = Flick.LIST[from][to]; if r[2] then n += 1; slot(f, n, r[2], r[3] - 1, nil, from, to) end end end
    else for b = 0, 1 do head(if where == "special" then (if b == 0 then "High above a ramp" else "On the street, a rail or an edge") elseif b == 0 then "One tap" else "Two quick taps"); local f = grid(across, 60); for d = 0, 8 do slot(f, d, d, b, if d == 0 then "no direction" else SIDE[d], 0, d) end end end
    paint(); row("<b>Put these buttons back as they were</b>", WINE, function() rules.resetSlots(where); paint() end)
  end
  function sub.tricks(f, list)
    clear(); local mine = turn; up = pages.Tricks; aim = row("<b>Back to all groups</b>", Color3.fromRGB(70, 60, 90), turnTo(pages.Tricks)); choose(aim); head(FAMILY[f] or f)
    for i, t in list do local how = howTo(t); row((if rules.landed(t.id) then '<font color="#62d6a5"><b>✓</b></font> ' else "") .. "<b>" .. t.name .. "</b><br/>" .. dim .. (if t.how then t.how .. "<br/>" else "") .. "</font>" .. how, if rules.landed(t.id) then GREEN else nil, if #placesFor(t) > 0 then function() sub.put(t, function() sub.tricks(f, list) end) end else nil); if i % 25 == 0 then task.wait(); if turn ~= mine then return end end end
  end
  function pages.Tricks()
    clear(); local f = block(58, GREEN); local all = J.len(rules.tricks); label(f, { Position = at(12, 6), Size = UDim2.new(1, -24, 0, 24), TextSize = 15, Text = string.format("<b>%d of %d tricks</b> landed.", rules.landedCount, all) }); gauge(f, { Position = UDim2.new(0, 12, 1, -20), Size = UDim2.new(1, -24, 0, 10) }, MINT).Size = part(rules.landedCount / math.max(1, all), 1)
    local groups, names = {}, {}; for _, t in J.each(rules.tricks) do local k = t.family or "basic"; if not groups[k] then groups[k] = {}; table.insert(names, k) end table.insert(groups[k], t) end
    f = grid(math.max(2, math.floor(wide / 220)), 62)
    for i, k in names do
      local list, n = groups[k], 0; for _, t in list do if rules.landed(t.id) then n += 1 end end
      local b = button(f, { LayoutOrder = i, Text = "<b>" .. (FAMILY[k] or string.upper(string.sub(k, 1, 1)) .. string.sub(k, 2)) .. "</b><br/>" .. dim .. n .. " of " .. #list .. "</font>" }, function() sub.tricks(k, list) end); make("UIPadding", b, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) }); gauge(b, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 1), Size = UDim2.new(1, 0, 0, 5) }, MINT).Size = part(n / #list, 1); aim = aim or b
    end
  end

  pages["How to play"] = function()
    clear(); local fingers, keys = touch(), controls.kind == "keys"; local three = wide >= 480
    local f = grid(if three then 3 else 1, if three then 150 else 84); local pull = if keys then "Hold the left mouse button, pull down, flick up" elseif fingers then "Pull FLICK down, flick it up" else "Pull the right stick down, flick it up"
    for i, q in { { "Do a trick", if settings.flick then pull .. ": an ollie. Up and left: a kickflip." else "Hold " .. name("ollie") .. " and let go: an ollie. " .. name("flip") .. ": a kickflip." }, { "Lost your board?", "Press " .. (if fingers then "CALL IT" else name("board")) .. ". It jumps back to you from anywhere." }, { "Another map", if fingers then "Press MAPS at the top. There are four places to skate." else "Press " .. name("maps") .. ". There are four places to skate." } } do
      local b = round(box(f, { LayoutOrder = i, BackgroundColor3 = PAPER, Selectable = true }), 12); local sign = empty(b, { Position = at(10, 10), Size = if three then UDim2.new(1, -20, 0, 48) else at(74, 64) }); local mid = { AnchorPoint = Vector2.new(0, 0.5), Position = part(0, 0.5) }; aim = aim or b
      if i == 1 then mid.Size = part(1, 1); mid.BackgroundColor3 = PLUM; gesture(sign, 5, 8, mid) elseif i == 2 then keycap(sign, if fingers then "CALL IT" else name("board"), { AnchorPoint = mid.AnchorPoint, Position = mid.Position, Size = at(44, 40), BackgroundColor3 = GOLD }) else mid.Size = at(66, 46); border(scene(sign, "roofs", mid), INK, 2) end
      label(b, { Position = if three then at(10, 62) else at(92, 6), Size = if three then UDim2.new(1, -16, 1, -66) else UDim2.new(1, -100, 1, -12), TextColor3 = INK, TextYAlignment = if three then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center, Text = '<font size="17"><b>' .. q[1] .. "</b></font><br/>" .. q[2] })
    end
    if settings.flick then
      head(if fingers then "The FLICK pad" elseif keys then "Flicks: hold the left mouse button and drag" else "Flicks: the right stick"); f = grid(if three then 3 else 1, 5 * 46 + 34)
      for i, p in { { 5, "Pull down" }, { 6, "Down and left" }, { 4, "Down and right" } } do
        local b = round(box(f, { LayoutOrder = i, BackgroundColor3 = ROW, Selectable = true }), 12); label(b, { Position = at(10, 4), Size = UDim2.new(1, -20, 0, 26), FontFace = HEAVY, TextColor3 = GOLD, Text = p[2] .. ", then" })
        for n, d in { 1, 8, 2, 7, 3 } do gesture(b, p[1], d, { Position = at(8, 32 + (n - 1) * 46), Size = at(40, 40), BackgroundColor3 = INK }); label(b, { Position = at(56, 32 + (n - 1) * 46), Size = UDim2.new(1, -60, 0, 40), Text = "<b>" .. (function() local r = Flick.LIST[p[1]][d]; local t = r[2] and rules.byId[rules.slots.flip[r[2]][r[3] - 1]]; return if t then t.name else r[1] end)() .. "</b>" }) end
      end
      row(dim .. "Pull <b>up</b> first to pop off the nose. In the air, flick once more for a late trick.</font>")
    end
    head("Everything else")
    local function key(n, text, color) local b = row(text, color); local p = b:FindFirstChildOfClass("UIPadding"); p.PaddingLeft = UDim.new(0, 134); b.Size = UDim2.new(1, -10, 0, 46); keycap(b, name(n), { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -124, 0.5, 0), Size = at(112, 28), AutomaticSize = Enum.AutomaticSize.None, TextScaled = true }):FindFirstChildOfClass("UIPadding").PaddingTop = UDim.new(0, 5) end
    key("move", "Push forward, steer and brake. On ramps, hold up to pump higher.")
    if not (fingers and settings.flick) then key("ollie", "Hold to crouch, let go to jump. Longer is higher."); key("flip", "Flip the board. Add a direction for another trick, tap twice for more." .. (if fingers then " You can also swipe from the button." else "")) end
    key("grab", "In the air: hold to grab the board. On the ground: foot tricks."); key("grind", "Near a rail or ledge: grind it. On flat ground: a manual. At the edge of a ramp: a stall. Steer against the needle to stay up.")
    key("board", "The board jumps into your hand, and back under your feet. Lost it? It comes back to you from anywhere.", GREEN); key("stance", "Swap which end of the board you pop from."); key("special", "When the bar under your score is full: signature tricks, with a direction.")
    if not (settings.flick and controls.kind == "pad") then key("look", "Look around.") end if not fingers then key("menu", "The menu." .. (if keys then "  <b>B</b> boards.  <b>C</b> camera.  <b>R</b> start again." else "")) end
  end

  function pages.Settings()
    clear(); local ON = { { true, "On" }, { false, "Off" } }
    for _, l in { { "flick", "Tricks", { { true, "Flick" }, { false, "Buttons" } } }, { "assists", "Help", { { "easy", "Easy" }, { "normal", "Normal" }, { "real", "Real" } } }, { "stance", "Front foot", { { "regular", "Left (regular)" }, { "goofy", "Right (goofy)" } } }, { "camera", "Camera", { { "close", "Close" }, { "normal", "Normal" }, { "far", "Far" }, { "filmer", "Low" } } }, { "invert", "Look up and down", { { false, "Normal" }, { true, "Turned round" } } }, { "music", "Music", ON }, { "sound", "Skate sounds", ON } } do
      choice(l[2], l[3], function() return settings[l[1]] end, function(v) settings[l[1]] = v; act.set(l[1], v) end) end
    row("<b>Start my progress again</b>", WINE, function() clear(); up = pages.Settings; row("This forgets your goals, landed tricks and best line. Your boards stay. Are you sure?"); aim = row("<b>No, keep it</b>", nil, turnTo(pages.Settings)); row("<b>Yes, start again</b>", Color3.fromRGB(150, 50, 36), turnTo(function() act.reset(); pages.Settings() end)); choose(aim) end)
    if act.home and not me.titled then row("<b>Title screen</b>", nil, function() me.close(); act.home() end) end
  end

  local LIST, marks = if act.powers then { "Maps", "Boards", "Goals", "Tricks", "Creator", "How to play", "Settings" } else { "Maps", "Boards", "Goals", "Tricks", "How to play", "Settings" }, {}
  function first() if aim and aim.Parent then return aim end for _, d in page:GetDescendants() do if d:IsA("GuiObject") and d.Selectable and d.ClassName ~= "ScrollingFrame" then return d end end return go end
  local function show(n) current = n; for k, b in marks do b.BackgroundColor3 = if k == n then GOLD else ROW; b.TextColor3 = if k == n then INK else PAPER end heading.Text = n; pages[n](); choose(first()) end
  for i, n in LIST do marks[n] = button(tabs, { LayoutOrder = i, Name = n, FontFace = HEAVY, TextSize = 15, Text = n }, function() show(n) end) end
  local function beside(d) local i = table.find(LIST, current) or 1; sounds.ui("move"); show(LIST[(i - 1 + d) % #LIST + 1]) end

  -- ---------------------------------------------------------------- what may be seen, and what the thumbs may do
  local title, film = empty(gui, { Name = "Title", Size = part(1, 1), Visible = false, ZIndex = 8 }), empty(gui, { Name = "Film", Size = part(1, 1), ZIndex = 30 })
  local filming, skipping, playButton, open_ = false, nil, nil, nil
  local function dress() local free = not (me.open or me.titled or filming or skipping); if me.onDress then me.onDress(free) end controls.menu = not free; layer.Visible, shade.Visible = free, me.open; if me.titled then title.Visible = not me.open end controls.dress(); if not me.open then choose(if me.titled then playButton else nil) end end
  function me.menu(n) if skipping or filming then return end if not me.open then controls.drop() end me.open = true; go.Text = if me.titled then "BACK" else "SKATE"; dress(); show(n or "Maps") end
  function me.close() if not me.open then return end me.open = false; clear(); dress(); typing = false; sounds.ui("back") end
  local tight = false -- a phone held sideways: room for one thing at a time in the middle
  local wanted; function me.toggle() if me.open then me.close() elseif not me.titled then me.menu(wanted) end end
  local function step() if up then sounds.ui("back"); turnTo(up)() else me.close() end end
  go.Activated:Connect(function() me.close() end)
  for b, n in { [burger] = false, [maps] = "Maps", [chip] = "Boards", [prize] = "Boards" } do press(b, function() if not me.open then sounds.ui("move"); prizeT = 0; me.menu(n or nil) end end) end

  -- ---------------------------------------------------------------- the title: logo and big buttons on the left, the skater on the right
  local desk, veil, veilFade, sign, signZoom, small, signAt, homes, logo, since = nil, nil, nil, nil, nil, nil, Vector2.zero, {}, nil, 0
  local function start() if not me.titled or me.open or os.clock() - since < 0.3 then return end sounds.ui("move"); me.title(false); if act.play then act.play() end end
  local function build()
    title:ClearAllChildren(); logo = act.logo; veil = box(title, { Name = "Veil" }); veilFade = make("UIGradient", veil, {}); desk = empty(title, { Name = "Desk" }); make("UIScale", desk, {})
    if act.logo then sign = make("ImageLabel", desk, { Name = "Logo", AnchorPoint = MIDDLE, BackgroundTransparency = 1, Image = "rbxassetid://" .. act.logo, ScaleType = Enum.ScaleType.Fit })
    else sign = empty(desk, { Name = "Logo", AnchorPoint = MIDDLE }); for i, l in { { "S", { 244, 70, 42 }, -5 }, { "K", { 255, 186, 32 }, 3 }, { "8", { 46, 34, 88 }, -3 }, { "T", { 26, 168, 152 }, 4 }, { "E", { 244, 70, 42 }, -3 } } do local w = words(sign, { Name = l[1], AnchorPoint = MIDDLE, Position = part(0.1 + (i - 1) * 0.2, 0.5 + (if i % 2 == 0 then -0.05 else 0.03)), Size = part(0.26, 1), Text = l[1], TextColor3 = Color3.fromRGB(l[2][1], l[2][2], l[2][3]), Rotation = l[3], ZIndex = i }); local e = w:FindFirstChildOfClass("UIStroke"); e.Color, e.Thickness, e.Transparency = if l[1] == "8" then PAPER else INK, 4, 0 end end
    signZoom = make("UIScale", sign, {}); small = words(desk, { Name = "Points", TextSize = 15, FontFace = BOLD, TextXAlignment = LEFT })
    playButton = round(make("TextButton", desk, { Name = "Play", BackgroundColor3 = MINT, FontFace = HEAVY, TextSize = 30, TextColor3 = INK, Text = "PLAY" }), 16); press(playButton, start); homes = { { playButton } }
    for _, n in { "Maps", "Boards", "Tricks", "Settings" } do local b = round(make("TextButton", desk, { Name = n, BackgroundColor3 = PAPER, FontFace = HEAVY, TextSize = 17, TextColor3 = INK, Text = n }), 14); press(b, function() if me.titled and not me.open then sounds.ui("move"); me.menu(n) end end); table.insert(homes, { b }) end
  end
  local function place() -- the title for this screen
    local bar_ = if tv then 0 else 58 / s; local w = if high then math.min(W - 32, 420) else math.clamp(W * 0.45 - 24, 260, 520); local x = if high then (W - w) / 2 elseif tv then 0 else 24; local room = H - bar_ - 10; local big, less = math.clamp(room * 0.115, 60, 78), math.clamp(room * 0.085, 46, 58); local rest = big + 2 * less + 52; local lh = math.clamp(if high then H * 0.13 else room - rest, 72, w / 2.1); local all = lh + rest; local y = if high then H - all - 10 else bar_ + math.max(0, (room - all) / 2)
    sign.Size, signAt = at(lh * 2.1, lh), Vector2.new(x + (if high then w / 2 else lh * 1.05), y + lh / 2); sign.Position = at(signAt.X, signAt.Y); for _, l in sign:GetChildren() do if l:IsA("TextLabel") then l.TextSize = lh * 0.9 end end y += lh + 8
    local half = (w - 8) / 2; local y1, y2 = y + big + 8, y + big + less + 16; for i, p in { { x, y, w, big }, { x, y1, half, less }, { x + half + 8, y1, half, less }, { x, y2, half, less }, { x + half + 8, y2, half, less } } do local h = homes[i]; h[2], h[1].Position, h[1].Size, h[1].TextSize = Vector2.new(p[1], p[2]), at(p[1], p[2]), at(p[3], p[4]), if i == 1 then big * 0.52 else less * 0.36 end
    small.TextXAlignment, small.Position, small.Size = if high then Enum.TextXAlignment.Center else LEFT, at(x, y2 + less + 6), at(w, 20)
    local function keys(...) local q = {}; for _, k in { ... } do table.insert(q, NumberSequenceKeypoint.new(k[1], k[2])) end return NumberSequence.new(q) end -- dark only where there is something to read
    if high then veil.Position, veil.Size, veilFade.Rotation, veilFade.Transparency = UDim2.new(0, -300, 0.45, 0), UDim2.new(1, 600, 0.55, 300), 90, keys({ 0, 1 }, { 0.2, 0.55 }, { 0.4, 0.25 }, { 1, 0.1 }) else veil.Position, veil.Size, veilFade.Rotation, veilFade.Transparency = at(-300, -300), UDim2.new(0.58, 300, 1, 600), 0, keys({ 0, 0.1 }, { 0.5, 0.25 }, { 0.82, 0.6 }, { 1, 1 }) end
  end
  local fit
  local white = box(film, { Name = "Flash", Position = at(-300, -300), Size = UDim2.new(1, 600, 1, 600), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 5 })
  --- The title comes with a bang, and goes quickly.
  function me.title(on)
    on = on == true; if on == me.titled then return end me.titled = on; controls.drop()
    if on then
      -- since: the press that skipped the film does not play yet
      since = os.clock(); if me.open then me.open = false; clear() end if logo ~= act.logo then build(); fit() end place(); local d, more = locker.next(); small.Text = commas(locker.points()) .. " points" .. (if d and not locker.owner then ".  " .. d.name .. " in " .. commas(more) else ""); veil.BackgroundTransparency = 0; moves["title off"] = nil
      glide("flash", 0.25, function(t) white.BackgroundTransparency = t end)
      glide("logo", 0.42, function(t) local q = t * 0.42 / 0.18; signZoom.Scale = if q < 0.8 then 1.6 - 0.68 * (q / 0.8) ^ 2 elseif q < 1.2 then 0.92 + 0.08 * (q - 0.8) / 0.4 else 1; local r = if q < 0.8 then 0 else (1 - t) * 9; sign.Position = at(signAt.X + math.sin(t * 60) * r, signAt.Y + math.cos(t * 47) * r) end, function() sign.Position = at(signAt.X, signAt.Y) end)
      glide("buttons", 0.75, function(t) for i, h in homes do local q = out(math.clamp((t * 0.75 - 0.2 - i * 0.06) / 0.24, 0, 1)); h[1].Position = at(h[2].X - (1 - q) * (W + 300), h[2].Y) end small.TextTransparency = math.clamp(3 - t * 3.2, 0, 1) end)
      dress(); title.Visible = true
    else
      for _, k in { "logo", "buttons" } do local m = moves[k]; if m then m.step(1); moves[k] = nil end end local from = signAt; dress()
      if me.open then title.Visible = false else glide("title off", 0.2, function(t) local dx = -t * t * (W + 100); sign.Position = at(from.X + dx, from.Y); for _, h in homes do h[1].Position = at(h[2].X + dx, h[2].Y) end small.TextTransparency, veil.BackgroundTransparency = t, t end, function() title.Visible = false end) end
    end
  end

  -- ---------------------------------------------------------------- over the opening film: black bars and a way out
  local bars = {}; for i, a in { 0, 1 } do bars[i] = box(film, { Name = "Bar", AnchorPoint = Vector2.new(0, a), Position = UDim2.new(0, -300, a, if a == 0 then -300 else 300), Size = UDim2.new(1, 600, 0, 300), BackgroundColor3 = Color3.new(0, 0, 0), Visible = false }) end
  function me.bars(on) on = on == true; if on == filming then return end filming = on; dress(); for _, b in bars do b.Visible = true end glide("bars", 0.3, function(t) local q = if on then out(t) else 1 - out(t); for _, b in bars do b.Size = UDim2.new(1, 600, 0.09 * q, 300) end end, function() for _, b in bars do b.Visible = on end end) end
  local skip = round(box(film, { Name = "Skip", AnchorPoint = Vector2.new(1, 1), Size = at(0, 44), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = EDGE, BackgroundTransparency = 0.15, Visible = false, ZIndex = 3 }), 22); local skipZoom = make("UIScale", skip, {}); pad(skip, 16); stack(skip, 8, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center }); local skipKey = keycap(skip, "", { LayoutOrder = 1 }); label(skip, { LayoutOrder = 2, Size = at(0, 26), AutomaticSize = Enum.AutomaticSize.X, FontFace = HEAVY, TextSize = 16, TextWrapped = false, Text = "Skip" })
  --- A tap anywhere, Space, Enter, Escape or A, B and Start on a controller call f, once.
  function me.skip(on, f) skipping = if on then f or function() end else nil; skip.Visible = skipping ~= nil; dress() end
  local ARROWS = { [C.Up] = true, [C.Down] = true, [C.Left] = true, [C.Right] = true }
  local ENDS = { [C.Space] = true, [C.Return] = true, [C.KeypadEnter] = true, [C.Escape] = true, [C.ButtonA] = true, [C.ButtonB] = true, [C.ButtonStart] = true }
  --- Nothing is chosen for the controller, because Roblox or a page drawn anew took it away.
  local function lost(what, where) local g = GuiService.SelectedObject; return string.find(what.Name, "Gamepad") ~= nil and not (g and g:IsDescendantOf(where)) end
  function controls.onKey(input, taken)
    local k, what = input.KeyCode, input.UserInputType
    if skipping then if ENDS[k] and not UserInputService:GetFocusedTextBox() or not taken and (what == Enum.UserInputType.Touch or what == Enum.UserInputType.MouseButton1) then local f = skipping; me.skip(false); f() end return true end
    if UserInputService:GetFocusedTextBox() then return false end
    if me.open then if k == C.ButtonB then step() elseif k == C.ButtonL1 then beside(-1) elseif k == C.ButtonR1 then beside(1) elseif k == C.Q then beside(-1) elseif k == C.E then beside(1) elseif ARROWS[k] and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(card)) then typing = true; choose(first()) elseif lost(what, card) then choose(first()) else return false end return true end
    if me.titled then if k == C.Return or k == C.KeypadEnter or k == C.ButtonA and not GuiService.SelectedObject then start() elseif lost(what, desk) then choose(desk:FindFirstChild("Play")) end return true end
    wanted = if k == C.B then "Boards" else nil; return false -- opened by me.toggle, if he is not on the way to another map
  end

  -- ---------------------------------------------------------------- every size of screen
  function fit()
    local A = area.AbsoluteSize; if A.X < 1 or A.Y < 1 then return end
    tv = ask(function() return GuiService:IsTenFootInterface() end) == true; s = math.clamp(math.min(A.X, A.Y) / 720, 1, 1.9) * (if tv then 1.15 else 1); local edge = if tv then A * 0.05 else Vector2.zero; W, H = (A.X - 2 * edge.X) / s, (A.Y - 2 * edge.Y) / s; narrow, high = W < 600 and H > W, H > W * 1.1
    for _, l in { layer, desk } do l.Position, l.Size = at(edge.X, edge.Y), at(W, H); l:FindFirstChildOfClass("UIScale").Scale = s end place()
    -- Roblox keeps the top left corner for itself
    local free = ask(function() return GuiService.TopbarInset end); local known = free ~= nil and free.Width > 0; local x0 = (if tv then 0 elseif known then free.Min.X - area.AbsolutePosition.X else 164) / s + (if tv then 0 else 8); local x1 = W - (if tv then 0 else 10) - (if known and not tv then math.max(0, area.AbsolutePosition.X + A.X - free.Max.X) / s else 0)
    local y = if tv then 0 else 7; burger.Position = at(x1 - 48, y); local y2 = if narrow then y + 52 else y; local right = if narrow then x1 else x1 - 54; local cw_ = if narrow then 172 else math.clamp(W - 430, 110, 172); chip.Size, maps.Position, chip.Position = at(cw_, 44), at(right - 70, y2), at(right - 76 - cw_, y2)
    score.Position, score.Size = at(x0, y - 3), at((if narrow then x1 - 54 else right - 76 - cw_) - x0 - 8, 32); bar.Position = at(x0, y + 32); barSpace = math.min(230, (if narrow then x1 - 54 else right - 76 - cw_) - x0 - 8); letterKey = nil; found.Position = at(x0 + barSpace - 66, y + 27)
    local thumbs = controls.kind == "touch"; tight = thumbs and not high and H < 560; local room = if thumbs and not high then math.clamp(2 * (controls.free.top / s - 10 - W / 2), 250, 560) else math.min(W - 20, 560); top.Position, top.Size = UDim2.new(0.5, 0, 0, y2 + 52), at(room, 200); tip.Size, goal.Size = at(math.min(room, 372), 64), at(math.min(room, 340), 48)
    talk.Parent, balance.Parent = if thumbs then top else layer, if thumbs then top else layer; if not thumbs then local lift = if W < 1180 then 48 else 0; talk.AnchorPoint, talk.Position, talk.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -14 - lift), at(if W < 600 then W - 20 else math.min(W * 0.62, 760), 70); balance.AnchorPoint, balance.Position = MIDDLE, UDim2.new(0.5, 0, 1, -104 - lift) else talk.Size = UDim2.new(1, 0, 0, 68) end talkList.VerticalAlignment = if thumbs then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom; line.TextSize = if W < 720 then 17 else 19
    help.Position, help.Visible = UDim2.new(1, if tv then 0 else -14, 1, if tv then 0 else -14), not thumbs; skipZoom.Scale = s; skip.Position = UDim2.new(1, -(edge.X + 14 * s), 1, -(edge.Y + 14 * s))
    -- the menu: a sheet over a whole phone, a card on anything larger
    local sheet = H < 560 or narrow; local cw, ch = if sheet then W else math.min(W - 24, 960), if sheet then H else math.min(H - (if tv then 0 else 130 / s), 640); cardZoom.Scale, cardRound.CornerRadius, card.Size = s, UDim.new(0, if sheet then 0 else 18), at(cw, ch); back.BackgroundColor3, back.BackgroundTransparency = if sheet then PLUM else INK, if sheet then 0 else 0.35
    local topY = if sheet and not tv then 58 else 62; go.Position, hint.Position = UDim2.new(1, -10, 0, 7), UDim2.new(1, -124, 0, 7); brand.Visible = not sheet or tv; heading.Visible = not narrow
    if narrow then local across = if #LIST > 6 then 4 else 3; if tabGrid then tabGrid:Destroy() end tabGrid = cells(tabs, across, 6, UDim.new(0, 44)); tabs.CanvasSize = at(0, math.ceil(#LIST / across) * 50 - 6); tabs.Position, tabs.Size = at(10, topY), UDim2.new(1, -20, 0, 94); page.Position, page.Size = at(10, topY + 100), UDim2.new(1, -16, 1, -topY - 104); wide = cw - 36
    else local gap = math.clamp((ch - topY - 6 - 44 * #LIST) / (#LIST - 1), 0, 8); if tabGrid then tabGrid:Destroy() end tabGrid = cells(tabs, 1, math.floor(gap), UDim.new(0, 44)); tabs.CanvasSize = at(0, #LIST * (44 + math.floor(gap)) - math.floor(gap)); tabs.Position, tabs.Size = at(10, topY), UDim2.new(0, 134, 1, -topY - 4); page.Position, page.Size = at(152, topY - 4), UDim2.new(1, -158, 1, -topY); heading.Position, heading.Size = at(if sheet and not tv then math.max(158, x0) else 158, 7), at(220, 44); wide = cw - 178 end
    for _, b in marks do b.TextXAlignment = if narrow then Enum.TextXAlignment.Center else LEFT; local p = b:FindFirstChildOfClass("UIPadding") or pad(b, 0); p.PaddingLeft = UDim.new(0, if narrow then 2 else 14); p.PaddingRight = UDim.new(0, 2) end
  end

  -- ---------------------------------------------------------------- another device in the hand
  local tipKind, boardWord = nil, ""
  local function prompts()
    pSpecial.key.Text, pBoard.key.Text, pMenu.key.Text = name("special"), name("board"), name("menu"); skipKey.Visible = not touch(); skipKey.Text = if controls.kind == "pad" then cap(C.ButtonA) else "Space"; tipKind, boardWord = nil, ""
    for _, c in hint:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end if not touch() then local onPad = controls.kind == "pad"; keycap(hint, cap(if onPad then C.ButtonL1 else C.Q), { LayoutOrder = 1 }); keycap(hint, cap(if onPad then C.ButtonR1 else C.E), { LayoutOrder = 2 }); if narrow then return end label(hint, { LayoutOrder = 3, AutomaticSize = Enum.AutomaticSize.X, Size = at(0, 26), TextWrapped = false, Text = "Page  " }); keycap(hint, cap(if onPad then C.ButtonB else C.P), { LayoutOrder = 4 }); label(hint, { LayoutOrder = 5, AutomaticSize = Enum.AutomaticSize.X, Size = at(0, 26), TextWrapped = false, Text = "Back" }) end
  end
  function controls.onKind(kind)
    prompts(); fit(); if kind ~= "pad" then GuiService.SelectedObject = nil elseif me.open then choose(first()) elseif me.titled then choose(playButton) end
    if me.open and (current == "How to play" or current == "Creator" or current == "Goals") then local y = page.CanvasPosition; show(current); page.CanvasPosition = y end
  end
  local size = nil
  area:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() fit(); prompts(); if me.open and size ~= wide then show(current) end size = wide end); controls.onLayout = fit; ask(function() GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit) end); build(); fit(); prompts(); dress(); size = wide
  RunService.Heartbeat:Connect(function(dt)
    for k, m in moves do m.t += dt; local t = math.min(1, m.t / m.s); m.step(t); if t >= 1 and moves[k] == m then moves[k] = nil; if m.done then m.done() end end end
    if me.open then measure(); if tick then tick(dt) end local r = controls.right; if r and math.abs(r.Y) > 0.2 then page.CanvasPosition = Vector2.new(0, math.clamp(page.CanvasPosition.Y - r.Y * dt * 900 * s, 0, math.max(0, pageLong * s - page.AbsoluteSize.Y))) end end
  end)

  -- ---------------------------------------------------------------- the first minute: one short hint at a time
  local STEPS = {
    { function() return if touch() then "Hold the left stick <b>up</b> to push off and roll." elseif controls.kind == "pad" then "Hold the left stick <b>up</b> to push off and roll." else "Hold <b>" .. cap(C.W) .. "</b> to push off and roll." end, function() return (S.speed or 0) > 3 end, 1 },
    { function() return if not settings.flick then "Hold <b>" .. name("ollie") .. "</b>, then let go to jump." elseif touch() then "Pull <b>FLICK</b> down, then flick it <b>up</b> to ollie." elseif controls.kind == "pad" then "Pull the right stick down, then flick it <b>up</b> to ollie." else "Hold <b>" .. name("ollie") .. "</b> and let go to jump. Or hold the left mouse button, pull down, flick up." end, "pop", 1 },
    { function() return if not settings.flick then "Tap <b>" .. name("flip") .. "</b> to kickflip. Add a direction for other tricks." elseif touch() then "Now down, then <b>up and left</b>: a kickflip. Every angle is another trick." elseif controls.kind == "pad" then "Right stick down, then <b>up and left</b>: a kickflip. Every angle is another trick." else "Press <b>" .. name("flip") .. "</b> to kickflip, or pull down with the mouse and flick up and left." end, "catch", 8 },
    { function() return "Hold <b>" .. name("grind") .. "</b> on flat ground for a manual, or near a rail to grind." end, { "manualStart", "grindStart", "lipStart" }, nil },
    { function() local b = "<b>" .. (if touch() then boardWord else name("board")) .. "</b>"; return if boardWord == "CALL IT" then "Board gone? Press " .. b .. " and it jumps into your hand." elseif boardWord == "GET ON" then "Press " .. b .. " to get on again." elseif boardWord == "GET UP" then "Press " .. b .. " to get up at once." else "Press " .. b .. " to take the board in your hand. If it rolls away, the same button calls it back." end, "boardHand", nil },
    { function() return if touch() then "Points open new boards. Four maps to skate: press <b>MAPS</b>, top right." else "Points open new boards. Four maps to skate: press <b>" .. name("maps") .. "</b>." end, function() return false end, nil },
  }
  for i in STEPS do make("UICorner", box(tipDots, { LayoutOrder = i, Size = at(5, 5) }), { CornerRadius = UDim.new(1, 0) }) end
  local at_, stepT, passed = 1, 0, false
  for i, q in STEPS do local e = q[2]; if type(e) ~= "function" then for _, n in if type(e) == "table" then e else { e } do G.bus.on(n, function() if at_ == i then passed = true end end) end end end
  --- on: from the start, or from one of the steps.
  function me.teach(on) at_ = if type(on) == "number" then on elseif on then 1 else #STEPS + 1; stepT, passed, tipKind = 0, false, nil; tip.Visible = false end
  local function hintNow()
    local q = STEPS[at_]; tipKind = controls.kind .. tostring(settings.flick) .. at_ .. boardWord; tipText.Text = q[1](); local signed = q[3] ~= nil and (if at_ == 1 then controls.kind ~= "keys" else settings.flick); tipSign:ClearAllChildren(); if signed then gesture(tipSign, if at_ == 1 then 0 else 5, q[3], { Size = part(1, 1), BackgroundColor3 = PLUM }) end
    tipText.Position, tipText.Size, tipText.TextXAlignment = at(if signed then 66 else 12, 4), UDim2.new(1, if signed then -74 else -24, 1, -14), if signed then LEFT else Enum.TextXAlignment.Center; for _, d in tipDots:GetChildren() do if d:IsA("Frame") then d.BackgroundColor3, d.BackgroundTransparency = if d.LayoutOrder <= at_ then RED else INK, if d.LayoutOrder <= at_ then 0 else 0.75 end end
  end

  -- ---------------------------------------------------------------- every frame
  local shown, goalId, goalT, angle, chipKey, lineKey, chipHave = 0, nil, 0, 0, "", "", 0
  local function put(g, text) if g.Text ~= text then g.Text = text end end
  local function see(g, on) if g.Visible ~= on then g.Visible = on end end
  function me.update(dt)
    if me.titled or me.open then return end
    shown = if math.abs(hud.score - shown) < 3 then hud.score else shown + (hud.score - shown) * (1 - math.exp(-9 * dt)); put(score, commas(shown))
    local d, more = locker.next(); if locker.owner then d = nil end local key = if d then d.id .. more else "all"; if key ~= chipKey then chipKey = key; chipText.Text = if d then "New board in " .. commas(more) else "My boards" end
    local want = if d then math.clamp(locker.points() / d.need, 0.03, 1) else 1; if math.abs(want - chipHave) > 0.001 then chipHave += (want - chipHave) * (1 - math.exp(-4 * dt)); chipFill.Size = part(chipHave, 1) end
    local power = math.clamp(hud.special or 0, 0, 1); fill.Size = part(power, 1); fill.BackgroundColor3 = if power >= 1 then GOLD else MINT; see(pSpecial.box, power >= 1); local ready = controls.buttons.special.gui; if (ready.TextColor3 == INK) ~= (power >= 1) then local c = controls.buttons.special.stroke.Color; ready.TextColor3, ready.BackgroundColor3 = if power >= 1 then INK else c, if power >= 1 then c else INK end
    -- the line that runs, or the one that has just ended
    local all = J.len(hud.combo); key = all .. (hud.live or "") .. (if all > 0 then hud.combo[all - 1].name else "") .. W
    if all > 0 or hud.live and hud.live ~= "" then
      if key ~= lineKey then lineKey = key; local most = if W < 720 then 2 else 3; local names = {}; for i = math.max(0, all - most), all - 1 do table.insert(names, hud.combo[i].name) end if all > most then table.insert(names, 1, (all - most) .. " more") end if hud.live and hud.live ~= "" and names[#names] ~= hud.live then table.insert(names, hud.live) end heldText = table.concat(names, "  +  ") end put(line, heldText)
      if held <= 0 then sum.TextColor3 = GOLD; put(sum, if hud.base > 0 then commas(hud.base) .. "  x" .. (if hud.mult % 1 > 0 then string.format("%.1f", hud.mult) else tostring(hud.mult)) else "") end
    elseif held > 0 then put(line, heldText) else put(line, ""); put(sum, ""); lineKey = "" end
    if held > 0 then held -= dt; put(sum, heldSum); sum.TextColor3 = heldColor; if held <= 0 then put(sum, "") end end see(talk, line.Text ~= "" or sum.Text ~= ""); local hush = tight and talk.Visible -- the cards wait until the line is over
    if hud.message ~= was then was = hud.message or ""; if was ~= "" and not string.find(was, "^Goal done") and not string.find(was, "^Letter") then say(was) end end
    noteT -= dt; if noteT <= 0 then local n = table.remove(wait, 1); if n then note.Text, note.TextColor3, noteT = n[1], n[2], n[3] end see(note, n ~= nil) end
    if prizeT > 0 and hush then see(prize, false) elseif prizeT > 0 then see(prize, true); prizeT -= dt; prizeShow(math.sin(prizeT * 1.4) * 0.3, math.clamp(prizeT - 4.3, 0, 0.7) / 0.7 * math.pi * 2); if prizeT <= 0 then prize.Visible = false end elseif prizes[1] and not talk.Visible and not note.Visible then present(table.remove(prizes, 1)) elseif prize.Visible then prize.Visible = false end
    key = ""; for _, l in J.each(hud.letters) do key ..= if l.got then "1" else "0" end if key ~= letterKey then letterKey = key; local t = ""; for _, l in J.each(hud.letters) do t ..= '<font color="' .. (if l.got then "#f2b544" else "#8a8296") .. '">' .. l.letter .. "</font>" .. (if l.letter == "E" then "" else " ") end local some = string.find(key, "1") ~= nil; found.Text = if some then t else ""; bar.Size = at(math.min(150, barSpace - (if some then 74 else 0)), 8) end
    local next_ = rules.next; if next_ and next_.id ~= goalId and at_ > #STEPS then goalId, goalT = next_.id, 9; goalText.Text = '<font color="#f2b544"><b>Next goal</b></font>  ' .. goalWords(next_) end local free = not (hush or prize.Visible); if free then goalT -= dt end see(goal, free and goalT > 0)
    local m = S.mode; local on = m == "grind" or m == "manual" or m == "lip" or m == "plant"; see(balance, on); if on then local b = math.clamp(S.balance or 0, -1, 1); angle += (b - angle) * (1 - math.exp(-30 * dt)); needle.Position = part(0.5 + angle * 0.48, 0.5); needle.BackgroundColor3 = if math.abs(angle) > 0.72 then RED else PAPER else angle = 0 end
    -- the board button says what it does now, and calls out when the board is not under his feet
    local b = if S.mode == "bail" then "GET UP" elseif S.board == "hand" or S.board == "fly" then "GET ON" elseif S.board == "loose" then "CALL IT" else "PICK UP"
    if b ~= boardWord then boardWord = b; local g, loud = controls.buttons.board.gui, b ~= "PICK UP"; g.Text, g.TextColor3, g.BackgroundColor3 = b, if loud then INK else PAPER, if loud then GOLD else INK; pBoard.text.Text = if b == "CALL IT" then "Call the board back" elseif b == "GET ON" then "Get on" elseif b == "GET UP" then "Get up" else "Pick up"; pBoard.box.BackgroundColor3, pBoard.box.BackgroundTransparency, pBoard.text.TextColor3 = if loud then GOLD else INK, if loud then 0 else 0.35, if loud then INK else PAPER end
    if at_ <= #STEPS then
      local q = STEPS[at_]; if free or at_ < #STEPS then stepT += dt end if tipKind ~= controls.kind .. tostring(settings.flick) .. at_ .. boardWord then hintNow() end see(tip, free); if type(q[2]) == "function" and q[2]() then passed = true end
      if passed and stepT > 1.2 or stepT > (if at_ == #STEPS then 7 else 40) then at_ += 1; stepT, passed = 0, false; if at_ > #STEPS then tip.Visible = false; settings.taught = true; act.set("taught", true); say("Nice. Go skate!", MINT, 2) end end
    end
  end
  return me
end
return Screen
