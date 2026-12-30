-- Plays the built place, stops at the moments worth looking at and writes the tree of screen objects down. tests/ui.mjs starts this and draws the pictures.
-- lune run tests/ui.luau SK8TE.rbxl out.json player|owner [only scenes whose name has this in it]
local process, fs, serde, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local file, out, who, only = process.args[1], process.args[2], process.args[3] or "player", process.args[4] or ""
local V2, Enum = roblox.Vector2, roblox.Enum
-- What is used most on each: width, height, how it is held, and what the notch and the home bar take: left, top, right, bottom.
local SIZES = {
  phonepad = { 844, 390, "pad", 47, 0, 47, 21 }, smallpad = { 667, 375, "pad" }, uprightpad = { 390, 844, "pad", 0, 47, 0, 34 },
  phone = { 844, 390, "touch", 47, 0, 47, 21 }, small = { 667, 375, "touch" }, wide = { 932, 430, "touch", 59, 0, 59, 21 }, upright = { 390, 844, "touch", 0, 47, 0, 34 },
  tablet = { 1180, 820, "touch", 0, 24, 0, 20 }, tall = { 820, 1180, "touch", 0, 24, 0, 20 }, window = { 1024, 600, "keys" }, computer = { 1920, 1080, "keys" }, ultra = { 2560, 1080, "keys" }, tv = { 1920, 1080, "pad" },
}
local ALL, FEW, ORDER = { "phone", "small", "wide", "upright", "tablet", "tall", "window", "computer", "ultra", "tv" }, { "phone", "small", "upright", "tablet", "computer", "tv" }, {}
local E = require("./engine")(file, { owner = who == "owner", screen = V2.new(750, 369), saved = { p7 = serde.encode("json", { points = 1240, settings = { taught = false } }) } })
local H = {}; roblox.implementMethod("DataModel", "Hand", function(_, k, v) H[k] = v end); local tv = false; roblox.implementMethod("GuiService", "IsTenFootInterface", function() return tv end)
roblox.implementProperty("GuiButton", "MouseButton1Down", function(i) return E.signal(i, "MouseButton1Down") end, function() end)
do local s = E.game:GetService("StarterPlayer").StarterPlayerScripts.Client:FindFirstChild("Screen"); local n; s.Source, n = string.gsub(s.Source, "(function Screen%.new%b()\n)", "%1  game:Hand('G', G); game:Hand('controls', controls); game:Hand('act', act)\n", 1); assert(n == 1, "Screen.new looks different"); s.Source, n = string.gsub(s.Source, "\n  return me\nend\nreturn Screen", "\n  game:Hand('screen', me)\n  return me\nend\nreturn Screen", 1); assert(n == 1, "the end of Screen looks different") end
E.server(); E.join(); E.client(); local function covered() local g = E.gui:FindFirstChild("Skate"); local c = g and g:FindFirstChildOfClass("TextLabel"); return not H.screen or c and c.Visible end for _ = 1, 60 do E.step(1); if not covered() then break end end assert(not covered(), "still loading")
H.act.play(); E.step(1.5) -- out of the opening
local G, screen, controls, act = H.G, H.screen, H.controls, H.act; local hud = G.rules.hud; local gui = E.gui:FindFirstChild("Skate"); local UIS, GuiS = E.game:GetService("UserInputService"), E.game:GetService("GuiService")

-- ---------------------------------------------------------------- writing it down
local PROPS = {
  GuiObject = { "Position", "Size", "AnchorPoint", "AutomaticSize", "BackgroundColor3", "BackgroundTransparency", "ZIndex", "LayoutOrder", "Rotation", "ClipsDescendants", "Active" },
  Text = { "Text", "TextSize", "TextColor3", "TextTransparency", "FontFace", "TextXAlignment", "TextYAlignment", "TextWrapped", "TextScaled", "RichText", "TextTruncate", "LineHeight" },
  ScrollingFrame = { "CanvasSize", "AutomaticCanvasSize", "CanvasPosition", "ScrollBarThickness", "ScrollBarImageColor3", "ScrollBarImageTransparency", "ScrollingDirection" }, ViewportFrame = { "ImageColor3", "ImageTransparency", "Ambient" }, ImageLabel = { "Image", "ImageTransparency", "ImageColor3", "ScaleType" },
  UICorner = { "CornerRadius" }, UIStroke = { "Color", "Thickness", "Transparency", "ApplyStrokeMode" }, UIPadding = { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" }, UIScale = { "Scale" }, UISizeConstraint = { "MaxSize", "MinSize" }, UITextSizeConstraint = { "MaxTextSize", "MinTextSize" }, UIAspectRatioConstraint = { "AspectRatio", "AspectType", "DominantAxis" },
  UIListLayout = { "FillDirection", "Padding", "SortOrder", "HorizontalAlignment", "VerticalAlignment", "Wraps" }, UIGridLayout = { "CellSize", "CellPadding", "SortOrder", "HorizontalAlignment", "VerticalAlignment", "FillDirectionMaxCells" }, UIGradient = { "Color", "Transparency", "Rotation" },
}
local function plain(v)
  local t = typeof(v); if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } elseif t == "UDim" then return { v.Scale, v.Offset } elseif t == "Vector2" then return { if v.X == math.huge then 1e9 else v.X, if v.Y == math.huge then 1e9 else v.Y } elseif t == "Color3" then return { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) } elseif t == "EnumItem" then return v.Name
  elseif t == "Font" then return { v.Family, v.Weight.Name } elseif t == "ColorSequence" then local o = {}; for _, k in v.Keypoints do table.insert(o, { k.Time, plain(k.Value) }) end return o elseif t == "NumberSequence" then local o = {}; for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value }) end return o end return v
end
-- A board in its little window: the deck's corners (underneath) and every other piece, seen by the window's own camera, in parts of the window's height from its middle.
local function board(g)
  local cam = g.__CurrentCamera; if not cam then return nil end local f = 0.5 / math.tan(math.rad(cam.FieldOfView) / 2); local function see(p) local q = cam.CFrame:PointToObjectSpace(p); return { q.X / -q.Z * f, -q.Y / -q.Z * f, -q.Z } end
  local o, V = { id = g.Parent.Name, deck = {}, bits = {} }, roblox.Vector3.new; if g:GetAttribute("Deck") then o.id = g:GetAttribute("Deck") end
  for i, p in g:GetChildren() do if not p:IsA("BasePart") then continue end local a = p.Size / 2
    if i <= 1 or #o.deck == 0 then for _, c in { { -1, 1 }, { 1, 1 }, { 1, -1 }, { -1, -1 } } do table.insert(o.deck, see(p.CFrame * V(c[1] * a.X, -a.Y, c[2] * a.Z * 1.6))) end o.under = (p.CFrame:VectorToWorldSpace(V(0, -1, 0))):Dot(cam.CFrame.Position - p.CFrame.Position) > 0
    else local b = { color = { math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) }, at = {}, grip = p.Size.Z > 0.5 }; for _, x in { -1, 1 } do for _, y in { -1, 1 } do for _, z in { -1, 1 } do table.insert(b.at, see(p.CFrame * V(x * a.X, y * a.Y, z * a.Z))) end end end table.insert(o.bits, b) end
  end return o
end
local function tree(g)
  local o = { class = g.ClassName, name = g.Name, kids = {} }; if g == GuiS.__SelectedObject then o.chosen = true end
  local function take(list) for _, k in list do o[k] = plain(g[k]) end end
  if g:IsA("GuiObject") then take(PROPS.GuiObject) end if g:IsA("TextLabel") or g:IsA("TextButton") then take(PROPS.Text) end if PROPS[g.ClassName] then take(PROPS[g.ClassName]) end if g:IsA("ScreenGui") then o.ZIndexBehavior, o.ClipToDeviceSafeArea = g.ZIndexBehavior.Name, g.ClipToDeviceSafeArea end if g:IsA("GuiButton") then o.button = true end
  if g.ClassName == "ViewportFrame" then o.board = board(g) else for _, c in g:GetChildren() do if not c:IsA("GuiObject") or c.Visible then table.insert(o.kids, tree(c)) end end end return o
end
-- Where he stands in the picture: every joint, in parts of the screen's height from its middle.
local function man()
  local v, p, o = G.view, G.pose, {}; if not v then return o end local function V(a) return roblox.Vector3.new(a[0], a[1], a[2]) end local cf = roblox.CFrame.lookAt(V(v.eye), V(v.at), V(v.up)); local f = 0.5 / math.tan(v.fovY / 2)
  local function at(a) local q = cf:PointToObjectSpace(V(a)); return { q.X / -q.Z * f, -q.Y / -q.Z * f } end for i = 0, 24 do o[i + 1] = at(p.p[i]) end local fwd = cf.LookVector; table.insert(o, { 0, math.tan(math.asin(math.clamp(fwd.Y, -1, 1))) * f }); return o
end

-- ---------------------------------------------------------------- the moments
local shots = {}
local function hold(kind) if kind == "touch" then E.finger(9, "TouchStarted", 400, 100); E.finger(9, "TouchEnded", 400, 100) else E.signal(UIS, "InputBegan"):Fire({ KeyCode = if kind == "keys" then Enum.KeyCode.LeftShift else Enum.KeyCode.ButtonL3, UserInputType = if kind == "keys" then Enum.UserInputType.Keyboard else Enum.UserInputType.Gamepad1 }, false) end end
local function resize(n) local z = SIZES[n]; tv = n == "tv"; hold(z[3]); E.screen = V2.new(z[1] - (z[4] or 0) - (z[6] or 0), z[2] - (z[5] or 0) - (z[7] or 0)); for _, g in gui:GetDescendants() do if g:IsA("GuiObject") then E.signal(g, "changedAbsoluteSize"):Fire() end end end
local function shot(name, sizes, before)
  if only ~= "" and not string.find(name, only, 1, true) then return end
  for _, n in sizes do local z = SIZES[n]; resize(n); if before then before(z[3], n) end table.insert(shots, { name = name .. "-" .. n .. (if who == "owner" then "-owner" else ""), w = z[1], h = z[2], kind = z[3], safe = { z[4] or 0, z[5] or 0, z[6] or 0, z[7] or 0 }, man = man(), gui = tree(gui) }) end
end
local function list(...) local o = {}; for i, n in { ... } do o[i - 1] = { name = n, points = 100 } end return o end
local function still(f) return function(k) if screen.open then screen.close() end if screen.title and screen.titled then screen.title(false) end f(k); for _ = 1, 3 do screen.update(1 / 60) end end end -- shows something without the game going on
local kept = { combo = hud.combo }
local function quiet() hud.combo, hud.base, hud.mult, hud.live, hud.message = kept.combo, 0, 1, "", ""; for i = 0, 9 do kept.combo[i] = nil end screen.teach(false); for _ = 1, 30 do screen.update(0.5) end end
local function roll() controls.drop(); E.finger(1, "TouchStarted", 100, 280); E.finger(1, "TouchMoved", 100, 200); E.step(1.6); E.finger(1, "TouchEnded", 100, 200) end

if who == "player" then
  if screen.title then
    shot("title", ALL, function() screen.title(true); E.step(1.2) end); if screen.titled then screen.title(false); E.step(0.4) end
    shot("film", { "phone", "upright", "computer", "tv" }, function() screen.bars(true); screen.skip(true, function() end); E.step(0.6) end); if screen.bars then screen.bars(false); screen.skip(false); E.step(0.6) end
  end
  screen.teach(true); shot("hint 1", ALL, function() E.step(0.05) end); roll(); shot("hint 2", ALL, function() E.step(0.05) end)
  for i = 3, 6 do screen.teach(i); shot("hint " .. i, { "phone", "upright", "computer", "tv" }, function() screen.update(1 / 60) end) end quiet()
  hold("touch"); roll(); quiet()
  local function run(names, base, mult, live) return still(function() quiet(); hud.combo, hud.base, hud.mult, hud.live = names, base, mult, live or "" end) end
  hud.score, hud.special = 48210, 0.6; shot("line", ALL, run(list("Kickflip", "Manual", "Pop shove-it", "50-50 grind", "Frontside 360 shove-it", "Nose manual"), 2350, 6, "Varial kickflip"))
  shot("grind", FEW, still(function() quiet(); G.S.mode, G.S.balance = "grind", -0.8; hud.combo, hud.base, hud.mult, hud.live = list("Kickflip"), 450, 2, "Backside crooked grind" end)); G.S.mode = "ride"
  shot("landed", ALL, still(function() quiet(); local names = list("Kickflip", "Manual", "Varial kickflip"); hud.combo = names; hud.base, hud.mult = 1240, 3; screen.update(1 / 60); hud.combo = {}; hud.base = 0; G.bus.emit("combo", { points = 3720, names = {} }); hud.message = "Best line!" end))
  shot("new board", { "phone", "small", "upright", "computer" }, still(function() quiet(); screen.say("New board: Bare Maple!", roblox.Color3.fromRGB(242, 181, 68), 3); for _ = 1, 60 do screen.update(1 / 60) end end)); quiet()
  hud.score, hud.special = 123456789, 1; shot("big score", ALL, still(function() quiet(); hud.message = "Special ready!" end)); hud.score, hud.special = 48210, 0.6
  shot("board lost", FEW, still(function() quiet(); G.S.board = "loose" end)); G.S.board = "feet"
  shot("everything at once", { "phone", "small", "upright", "tablet", "phonepad", "smallpad", "uprightpad" }, still(function() quiet(); screen.teach(5); screen.say("New board: Bare Maple!", roblox.Color3.fromRGB(242, 181, 68), 3); for _ = 1, 20 do screen.update(1 / 60) end G.S.mode, G.S.balance = "grind", 0.3; hud.special = 1; hud.combo, hud.base, hud.mult, hud.live = list("Pop shove-it", "Late frontside pop shove-it"), 800, 2, "Manual"; hud.message = "Gap! 15.3 m" end)); G.S.mode = "ride"; hud.special = 0.6; quiet()
  screen.teach(true); screen.teach(false); local next_ = G.rules.next; shot("goal", FEW, still(function(k) G.rules.next = { id = k .. #shots, text = "Hold the stick on a slant and land a Smith, a feeble or a crooked grind." } end)); G.rules.next = next_; quiet()
else E.friend = roblox.Instance.new("Player"); E.friend.Name = "Friend"; E.friend.__DisplayName = "WWWWWWWWWWWWWWWWWWWW"; quiet() end
local card = gui.Menu
local function page(n, more) return function(k) if screen.open then screen.close() end screen.menu(n); E.step(0.7); if more then more(k) end E.step(0.1) end end
local function press(text) for _, t in card:GetDescendants() do if t:IsA("TextButton") and string.find(t.Text, text, 1, true) then E.press(t); return end end error("no button says " .. text) end
if who == "player" then
  for _, n in { "Maps", "Boards", "Goals", "Tricks", "How to play", "Settings" } do shot("menu " .. n, if n == "Boards" or n == "Maps" then ALL else FEW, page(n)) end
  shot("menu Tricks put", { "phone", "upright", "tablet", "computer", "phonepad", "uprightpad" }, page("Tricks", function() press("Flip tricks"); E.step(1.5); press("Double Kickflip") end)); shot("menu Tricks place", { "phone", "upright", "computer" }, page("Tricks", function() press("Manuals"); E.step(0.5); press("<b>Manual") end))
  shot("menu Tricks open", FEW, page("Tricks", function() press("Flip tricks") end)); shot("menu Boards end", { "phone", "computer" }, page("Boards", function() for _, d in card:GetDescendants() do if d:IsA("ScrollingFrame") and d.Name == "Page" then d.CanvasPosition = V2.new(0, 1e5) end end end))
else for _, n in { "Creator", "Boards" } do shot("menu " .. n, FEW, page(n)) end end
fs.writeFile(out, serde.encode("json", shots)); for _, w in E.warnings do if not string.find(w, "models did not load") then print("warning: " .. w) end end print(#shots .. " moments")
process.exit(0)
