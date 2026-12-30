-- Thumbs, keys, mouse and controllers, all turned into one small table that the skating reads each frame.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local NAMES = { "ollie", "flip", "grab", "grind", "board", "stanceKey", "special", "camera", "respawn" }
local C = Enum.KeyCode
local KEYS = { [C.Space] = "ollie", [C.J] = "flip", [C.K] = "grab", [C.L] = "grind", [C.E] = "board", [C.Q] = "stanceKey", [C.F] = "special", [C.C] = "camera", [C.R] = "respawn", [C.P] = "pause", [C.M] = "pause", [C.B] = "pause", [C.Tab] = "pause",
  [C.ButtonA] = "ollie", [C.ButtonX] = "flip", [C.ButtonB] = "grab", [C.ButtonY] = "grind", [C.ButtonR1] = "board", [C.ButtonL1] = "stanceKey", [C.ButtonL2] = "stanceKey", [C.ButtonR2] = "special", [C.ButtonR3] = "camera", [C.ButtonSelect] = "respawn", [C.DPadUp] = "pause" }
local MOVES = { [C.W] = { 0, 1 }, [C.S] = { 0, -1 }, [C.A] = { -1, 0 }, [C.D] = { 1, 0 }, [C.Up] = { 0, 1 }, [C.Down] = { 0, -1 }, [C.Left] = { -1, 0 }, [C.Right] = { 1, 0 } }
local WAIT, SWIPE = 0.085, 15 -- how long a trick button waits to see whether a swipe comes, and how far one goes

local Flick = require(script.Parent.Flick)
local Controls = {}
--- gui: the layer the touch buttons are drawn on. onPause: called for the menu button.
--- The screen may set onKind(kind): somebody took up another device; onLayout(): the touch buttons moved; onKey(input, taken): true keeps a key for itself; and menu = true while nothing may skate (then it calls dress).
function Controls.new(gui, onPause)
  local held, queue, moves = {}, {}, {}
  local stick, pad, look, keyDir, flick, flickT = Vector2.zero, Vector2.zero, Vector2.zero, Vector2.zero, 0, 0
  local sofa = pcall(function() assert(GuiService:IsTenFootInterface()) end)
  local me = { menu = false, invert = false, kind = if sofa then "pad" elseif UserInputService.KeyboardEnabled then "keys" elseif UserInputService.TouchEnabled then "touch" elseif UserInputService.GamepadEnabled then "pad" else "keys", buttons = {}, free = { top = 0, tall = false } } -- free: where the board button starts, and whether the screen is upright
  local function dirOf(x, y, dead) if math.sqrt(x * x + y * y) < dead then return 0 end return (math.floor(math.atan2(x, y) / (math.pi / 4) + 0.5) + 8) % 8 + 1 end
  local function press(name, who, on)
    if name == "pause" then if on and not (me.menu and who == C.DPadUp) then onPause() end return end -- in the menu the cross goes from line to line
    local h = held[name] or {}; held[name] = h; local was = next(h) ~= nil; h[who] = on or nil; local is = next(h) ~= nil
    if is ~= was and not (me.menu and is) then table.insert(queue, { name, is }) end
  end

  -- ---------------------------------------------------------------- tricks by flicking
  local later, taps, trickPad, mouse = 0, 0, Vector2.zero, nil
  me.flick, me.state = true, function() return false, 1 end -- state: in the air?, and 1 for the tail or -1 for the nose
  local function quiet(name, who) local h = held[name]; if h then h[who] = nil end end
  local gesture = Flick.new({
    hold = function() press("ollie", "flick", true) end, drop = function() quiet("ollie", "flick") end, ollie = function() press("ollie", "flick", false) end,
    flip = function(d, n) flick, flickT, taps = d, 0.05, n; press("flip", "flick", true); press("flip", "flick", false); later = 0.16 end,
    nose = function(on) local _, pop = me.state(); if (pop < 0) ~= on then press("stanceKey", "flick", true); press("stanceKey", "flick", false) end end,
    air = function() return (me.state()) end,
  })

  -- ---------------------------------------------------------------- touch: buttons on the right, a stick wherever the left thumb lands
  local layer = Instance.new("Frame"); layer.Name = "Touch"; layer.Size, layer.BackgroundTransparency = UDim2.fromScale(1, 1), 1; layer.Parent = gui
  local LOOK = { ollie = { "OLLIE", Color3.fromRGB(98, 214, 165) }, flip = { "FLIP", Color3.fromRGB(242, 181, 68) }, grab = { "GRAB", Color3.fromRGB(228, 87, 46) }, grind = { "GRIND", Color3.fromRGB(120, 160, 240) }, flickPad = { "FLICK", Color3.fromRGB(98, 214, 165) }, board = { "PICK UP", Color3.fromRGB(255, 244, 220) }, special = { "SPECIAL", Color3.fromRGB(214, 90, 170) }, stanceKey = { "STANCE", Color3.fromRGB(200, 200, 205) } }
  local made = {}
  for name, l in LOOK do
    local b = Instance.new("TextLabel"); b.Name, b.Text, b.AnchorPoint = name, l[1], Vector2.new(0.5, 0.5); b.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy); b.TextColor3 = l[2]; b.BackgroundColor3, b.BackgroundTransparency = Color3.fromRGB(16, 16, 20), 0.45
    local r = Instance.new("UICorner"); r.CornerRadius = if name == "board" then UDim.new(0.3, 0) else UDim.new(1, 0); r.Parent = b; local s = Instance.new("UIStroke"); s.ApplyStrokeMode, s.Color, s.Thickness = Enum.ApplyStrokeMode.Border, l[2], 2.5; s.Parent = b; b.Parent = layer; made[name] = { gui = b, stroke = s, x = 0, y = 0, w = 1, h = 1 }
  end
  me.buttons = made
  local dot = Instance.new("Frame"); dot.AnchorPoint, dot.Size, dot.Position, dot.BackgroundColor3, dot.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.36, 0.36), UDim2.fromScale(0.5, 0.5), Color3.fromRGB(98, 214, 165), 0.45; do local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = dot end dot.Parent = made.flickPad.gui
  do -- the word above, and the way down and up through the middle
    local g, track, name = made.flickPad.gui, Instance.new("Frame"), Instance.new("TextLabel"); g.Text = ""; made.flickPad.word = name
    track.AnchorPoint, track.Position, track.Size, track.BackgroundColor3, track.BackgroundTransparency, track.BorderSizePixel, track.ZIndex, track.Parent = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.56), UDim2.new(0, 3, 0.5, 0), g.TextColor3, 0.6, 0, 0, g
    name.AnchorPoint, name.Position, name.Size, name.BackgroundTransparency, name.Text, name.FontFace, name.TextColor3, name.Parent = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.17), UDim2.fromScale(0.6, 0.16), 1, "FLICK", g.FontFace, g.TextColor3, g
  end
  local reach = 34
  local ring, knob = Instance.new("Frame"), Instance.new("Frame")
  for _, f in { ring, knob } do f.AnchorPoint = Vector2.new(0.5, 0.5); local r = Instance.new("UICorner"); r.CornerRadius = UDim.new(1, 0); r.Parent = f end
  ring.BackgroundColor3, ring.BackgroundTransparency = Color3.fromRGB(16, 16, 20), 0.6; knob.BackgroundColor3, knob.BackgroundTransparency = Color3.fromRGB(255, 244, 220), 0.25; local line = Instance.new("UIStroke"); line.Color, line.Transparency, line.Thickness = Color3.fromRGB(255, 244, 220), 0.5, 2; line.Parent = ring; ring.Parent = layer; knob.Size, knob.Position, knob.Parent = UDim2.fromScale(0.44, 0.44), UDim2.fromScale(0.5, 0.5), ring
  local R, rest = 54, Vector2.new(90, 300)
  local function layout()
    local size = layer.AbsoluteSize; if size.X < 1 then return end
    local W, H, wide = size.X, size.Y, size.X > size.Y; local s = math.clamp(math.min(W, H) / 390, 0.8, 1.4); local k = math.min(s, W * 0.62 / 216, (H - 100) / 216)
    local side, bottom, d = if wide then 26 else 14, if wide then 16 else 30, 67 * k; local cx, cy = W - side - 104 * k, H - bottom - 104 * k
    local function put(n, x, y, w, h) local b = made[n]; b.x, b.y, b.w, b.h = x, y, w, h or w; b.gui.Position, b.gui.Size, b.gui.TextSize = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h or w), if n == "stanceKey" or n == "special" then math.max(13.5, 13 * k) else math.max(14, 15 * k) end
    put("ollie", cx, cy + d, 80 * k); put("grind", cx, cy - d, 70 * k); put("flip", cx + d, cy, 70 * k); put("grab", cx - d, cy, 70 * k)
    put("flickPad", cx + 28 * k, cy + 28 * k, 116 * k); made.flickPad.word.TextSize = math.max(14, 15 * k); reach = 32 * k; made.flickPad.gui.Visible, made.ollie.gui.Visible, made.flip.gui.Visible = me.flick, not me.flick, not me.flick
    local bw, bh, up, sw, sh = math.max(112, 124 * k), math.max(44, 48 * k), cy - 116 * k, math.max(80, 82 * k), math.max(44, 46 * k)
    if wide then put("board", W - side - bw / 2, math.max(bh / 2 + 56, up - bh / 2), bw, bh); local x = W - side - 212 * k - sw / 2; put("special", x, H - bottom - sh * 1.5 - 12 * k, sw, sh); put("stanceKey", x, H - bottom - sh / 2, sw, sh)
    else put("board", W - side - bw / 2, up - bh / 2, bw, bh); put("special", W - side - bw - 10 - sw / 2, up - bh / 2, sw, bh); put("stanceKey", W - side - bw - 20 - sw * 1.5, up - bh / 2, sw, bh) end
    R = 54 * s; ring.Size = UDim2.fromOffset(R * 2, R * 2); rest = Vector2.new(if wide then 100 * s else 76 * s, H - bottom - 88 * s); ring.Position = UDim2.fromOffset(rest.X, rest.Y)
    me.free = { top = made.board.x - bw / 2, tall = not wide }; if me.onLayout then me.onLayout() end
  end
  layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout); layout()
  function me.setFlick(on) me.flick = on; gesture.reset(); layout() end
  local fingers = {}
  local function at(input) return Vector2.new(input.Position.X, input.Position.Y) - layer.AbsolutePosition end
  local function show(name, on) made[name].gui.BackgroundTransparency = if on then 0.1 else 0.45 end
  local function near(p)
    local best, least = nil, 1; for n, b in made do if b.gui.Visible then local dx, dy = math.abs(p.X - b.x), math.abs(p.Y - b.y); local q = if b.w > b.h * 1.5 then math.max(dx / (b.w / 2 + 6), dy / (b.h / 2 + 6)) else math.sqrt(dx * dx + dy * dy) / (math.max(24, b.w * 0.55) + 5); if q < least then best, least = n, q end end end return best
  end
  local function aim(f, p)
    local d = p - f.base; local far = R * 0.86 * 1.45; if d.Magnitude > far then f.base += d.Unit * (d.Magnitude - far); d = p - f.base end -- the ring comes along with a long thumb
    if d.X < 0 then d = Vector2.new(d.X * f.left, d.Y) end if d.Y > 0 then d = Vector2.new(d.X, d.Y * f.down) end
    local v = math.clamp((d.Magnitude / (R * 0.86) - 0.13) / 0.87, 0, 1); stick = if d.Magnitude > 0 then Vector2.new(d.X, -d.Y) / d.Magnitude * v else Vector2.zero; ring.Position = UDim2.fromOffset(f.base.X, f.base.Y); knob.Position = UDim2.new(0.5, stick.X * R * 0.78, 0.5, -stick.Y * R * 0.78)
  end
  function me.dress() layer.Visible = me.kind == "touch" and not me.menu end
  local function kind(k) if me.kind ~= k then me.kind = k; me.dress(); if me.onKind then me.onKind(k) end end end
  me.dress()
  UserInputService.TouchStarted:Connect(function(input, taken)
    kind("touch"); if taken or me.menu then return end local p = at(input); local n = near(p)
    if n == "flickPad" then local f = { pad = true, base = p }; fingers[input] = f; show(n, true)
    elseif n then
      local f = { name = n, from = p, t = 0 }; fingers[input] = f; show(n, true)
      if (n == "flip" or n == "grab" or n == "grind") and stick.Magnitude < 0.45 then f.wait = true; if n == "flip" and not me.state() then press("ollie", "swipe", true) end else press(n, input, true) end
    elseif p.X < layer.AbsoluteSize.X / 2 and not me.thumb then 
      -- The stick starts where the thumb lands. Close to the edge of the screen there is less way to go, so there it goes further for the same way.
      local function room(way) return math.clamp(R * 0.86 / math.max(1, way), 1, 2.6) end
      local f = { stick = true, base = p, left = room(p.X), down = room(layer.AbsoluteSize.Y - p.Y) }; fingers[input] = f; me.thumb = f; aim(f, p)
    else fingers[input] = { look = p } end
  end)
  UserInputService.TouchMoved:Connect(function(input)
    local f = fingers[input]; if not f then return end local p = at(input)
    if f.pad then
      local d = p - f.base; if d.Magnitude > reach then f.base += d.Unit * (d.Magnitude - reach); d = p - f.base end trickPad = Vector2.new(d.X, -d.Y) / reach; dot.Position = UDim2.fromScale(0.5 + trickPad.X * 0.3, 0.5 - trickPad.Y * 0.3); gesture.step(trickPad, true, 0)
    elseif f.stick then aim(f, p) elseif f.look then look += (p - f.look); f.look = p
    elseif f.wait then local d = p - f.from; if d.Magnitude > SWIPE then f.wait = false; flick, flickT = dirOf(d.X, -d.Y, 0), 0.3; press(f.name, input, true); later = 0.1 end end
  end)
  local function lift(input)
    local f = fingers[input]; if not f then return end fingers[input] = nil
    if f.pad then gesture.step(trickPad, false, 0); trickPad = Vector2.zero; dot.Position = UDim2.fromScale(0.5, 0.5); show("flickPad", false)
    elseif f.stick then me.thumb = nil; stick = Vector2.zero; ring.Position, knob.Position = UDim2.fromOffset(rest.X, rest.Y), UDim2.fromScale(0.5, 0.5)
    elseif f.name then show(f.name, false); if f.wait then press(f.name, input, true); later = 0.1 end press(f.name, input, false) end
  end
  UserInputService.TouchEnded:Connect(lift)

  -- ---------------------------------------------------------------- keys, mouse and controllers
  local function add() local x, y = 0, 0; for _, m in moves do x += m[1]; y += m[2] end keyDir = Vector2.new(math.clamp(x, -1, 1), math.clamp(y, -1, 1)); if keyDir.Magnitude > 1 then keyDir = keyDir.Unit end end
  pcall(function() GuiService.AutoSelectGuiEnabled = false end) -- the Select button starts again here, it does not walk through the screen's buttons
  local looking = false
  -- Roblox tells how far the mouse went only while it is held in place.
  local function hold() UserInputService.MouseBehavior = if mouse or looking then Enum.MouseBehavior.LockCurrentPosition else Enum.MouseBehavior.Default end
  UserInputService.InputBegan:Connect(function(input, taken)
    local what = input.UserInputType; local pads, typed, click = string.find(what.Name, "Gamepad") ~= nil, what == Enum.UserInputType.Keyboard, what == Enum.UserInputType.MouseButton1 or what == Enum.UserInputType.MouseButton2
    if typed and taken or UserInputService:GetFocusedTextBox() then return end -- also what is typed in the chat
    if pads then kind("pad") elseif typed or click then kind("keys") end
    if me.onKey and me.onKey(input, taken) or taken and not KEYS[input.KeyCode] then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and me.flick and not me.menu then mouse = Vector2.zero; hold(); return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 and not me.menu then looking = true; hold(); return end
    if MOVES[input.KeyCode] then moves[input.KeyCode] = MOVES[input.KeyCode]; add() elseif KEYS[input.KeyCode] and not (me.menu and KEYS[input.KeyCode] ~= "pause") then press(KEYS[input.KeyCode], input.KeyCode, true) end
  end)
  UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 and mouse then gesture.step(mouse, false, 0); mouse = nil; hold() elseif input.UserInputType == Enum.UserInputType.MouseButton2 then looking = false; hold() elseif MOVES[input.KeyCode] then moves[input.KeyCode] = nil; add() elseif KEYS[input.KeyCode] and KEYS[input.KeyCode] ~= "pause" then press(KEYS[input.KeyCode], input.KeyCode, false) end end)
  UserInputService.InputChanged:Connect(function(input)
    if (input.KeyCode == C.Thumbstick1 or input.KeyCode == C.Thumbstick2) and input.Position.Magnitude > 0.5 then kind("pad") end
    if input.KeyCode == C.Thumbstick1 then pad = Vector2.new(input.Position.X, input.Position.Y) elseif input.KeyCode == C.Thumbstick2 then me.right = Vector2.new(input.Position.X, input.Position.Y); if me.flick and not me.menu then gesture.step(me.right, true, 0) end -- each move of the stick, also between two frames
    elseif input.UserInputType == Enum.UserInputType.MouseMovement and mouse then local v = mouse + Vector2.new(input.Delta.X, -input.Delta.Y) / 55; mouse = if v.Magnitude > 1 then v.Unit else v; gesture.step(mouse, true, 0)
    elseif input.UserInputType == Enum.UserInputType.MouseMovement and looking then look += Vector2.new(input.Delta.X, input.Delta.Y) end
  end)
  function me.drop() gesture.reset(); mouse, trickPad, later, looking = nil, Vector2.zero, 0, false; hold(); quiet("ollie", "flick"); quiet("ollie", "swipe"); show("flickPad", false); dot.Position = UDim2.fromScale(0.5, 0.5); for n, h in held do if next(h) ~= nil then table.clear(h); table.insert(queue, { n, false }) end end table.clear(moves); add(); for i, f in fingers do if f.name then show(f.name, false) end fingers[i] = nil end me.thumb = nil; stick, look = Vector2.zero, Vector2.zero; ring.Position, knob.Position = UDim2.fromOffset(rest.X, rest.Y), UDim2.fromScale(0.5, 0.5) end
  local function away() me.drop(); pad, me.right = Vector2.zero, nil end -- what is let go now is never told
  UserInputService.WindowFocusReleased:Connect(away); GuiService.MenuOpened:Connect(away)

  --- What is held now. A press shorter than a frame still counts.
  function me.read(dt)
    for input in fingers do local s = input.UserInputState; if s == Enum.UserInputState.End or s == Enum.UserInputState.Cancel then lift(input) end end -- the phone took a finger away without a word
    if me.flick and not me.menu then local finger = false; for _, f in fingers do if f.pad then finger = true end end
      local v = if finger then trickPad elseif mouse then mouse else me.right or Vector2.zero; gesture.step(v, finger or mouse ~= nil or me.kind == "pad", dt) end
    if later > 0 then later -= dt; if later <= 0 then quiet("ollie", "flick"); quiet("ollie", "swipe") end end
    for input, f in fingers do if f.wait then f.t += dt; if f.t > WAIT then f.wait = false; press(f.name, input, true); later = 0.1 end end end
    local I = { cx = 0, cy = 0, pressed = {}, released = {} }; for _, n in NAMES do I[n] = held[n] ~= nil and next(held[n]) ~= nil; I.pressed[n], I.released[n] = false, false end
    for _, q in queue do I[if q[2] then "pressed" else "released"][q[1]] = true end table.clear(queue)
    local m = if stick.Magnitude > 0 then stick elseif keyDir.Magnitude > 0 then keyDir elseif pad.Magnitude > 0.16 then pad.Unit * math.min(1, (pad.Magnitude - 0.16) / 0.8) else Vector2.zero
    I.x, I.y = m.X, m.Y; flickT -= dt; I.dir = if flickT > -dt and (flickT > 0 or I.pressed.flip) then flick else dirOf(m.X, m.Y, 0.38); if I.pressed.flip and taps > 0 then I.taps, taps = taps, 0 end
    local turn = if me.kind == "touch" then 0.0075 else 0.0052; I.cx, I.cy = look.X * turn, -look.Y * turn * 0.8 * (if me.invert then -1 else 1); look = Vector2.zero
    if not me.flick and me.right and me.right.Magnitude > 0.18 then I.cx += me.right.X * dt * 2.8; I.cy += me.right.Y * dt * 1.8 * (if me.invert then -1 else 1) end
    return I
  end
  return me
end
return Controls
