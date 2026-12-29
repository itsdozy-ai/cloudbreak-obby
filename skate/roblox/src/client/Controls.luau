-- Thumbs, keys, mouse and controllers, all turned into one small table that the skating reads each frame.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local NAMES = { "ollie", "flip", "grab", "grind", "board", "stanceKey", "special", "camera", "respawn" }
local C = Enum.KeyCode
local KEYS = { [C.Space] = "ollie", [C.J] = "flip", [C.K] = "grab", [C.L] = "grind", [C.E] = "board", [C.Q] = "stanceKey", [C.F] = "special", [C.C] = "camera", [C.R] = "respawn", [C.P] = "pause", [C.Tab] = "pause",
  [C.ButtonA] = "ollie", [C.ButtonX] = "flip", [C.ButtonB] = "grab", [C.ButtonY] = "grind", [C.ButtonR1] = "board", [C.ButtonL1] = "stanceKey", [C.ButtonL2] = "stanceKey", [C.ButtonR2] = "special", [C.ButtonR3] = "camera", [C.ButtonSelect] = "respawn", [C.DPadUp] = "pause" }
local MOVES = { [C.W] = { 0, 1 }, [C.S] = { 0, -1 }, [C.A] = { -1, 0 }, [C.D] = { 1, 0 }, [C.Up] = { 0, 1 }, [C.Down] = { 0, -1 }, [C.Left] = { -1, 0 }, [C.Right] = { 1, 0 } }
local WAIT, SWIPE = 0.085, 15 -- how long a trick button waits to see whether a swipe comes, and how far one goes

local Controls = {}
--- gui: the layer the touch buttons are drawn on. onPause: called for the menu button.
function Controls.new(gui, onPause)
  local held, queue, moves = {}, {}, {}
  local stick, pad, look, keyDir, flick, flickT = Vector2.zero, Vector2.zero, Vector2.zero, Vector2.zero, 0, 0
  local me = { menu = false, invert = false, kind = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys", buttons = {} }
  local function dirOf(x, y, dead) if math.sqrt(x * x + y * y) < dead then return 0 end return (math.floor(math.atan2(x, y) / (math.pi / 4) + 0.5) + 8) % 8 + 1 end
  local function press(name, who, on)
    if name == "pause" then if on then onPause() end return end
    local h = held[name] or {}; held[name] = h; local was = next(h) ~= nil; h[who] = on or nil; local is = next(h) ~= nil
    if is ~= was and not (me.menu and is) then table.insert(queue, { name, is }) end
  end

  -- ---------------------------------------------------------------- touch: buttons on the right, a stick wherever the left thumb lands
  local layer = Instance.new("Frame"); layer.Name = "Touch"; layer.Size, layer.BackgroundTransparency = UDim2.fromScale(1, 1), 1; layer.Parent = gui
  local LOOK = { ollie = { "OLLIE", Color3.fromRGB(98, 214, 165) }, flip = { "FLIP", Color3.fromRGB(242, 181, 68) }, grab = { "GRAB", Color3.fromRGB(228, 87, 46) }, grind = { "GRIND", Color3.fromRGB(120, 160, 240) }, board = { "PICK UP", Color3.fromRGB(255, 244, 220) }, special = { "SPECIAL", Color3.fromRGB(214, 90, 170) }, stanceKey = { "STANCE", Color3.fromRGB(200, 200, 205) } }
  local made = {}
  for name, l in LOOK do
    local b = Instance.new("TextLabel"); b.Name, b.Text, b.AnchorPoint = name, l[1], Vector2.new(0.5, 0.5); b.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy); b.TextColor3 = l[2]; b.BackgroundColor3, b.BackgroundTransparency = Color3.fromRGB(16, 16, 20), 0.45
    local r = Instance.new("UICorner"); r.CornerRadius = if name == "board" then UDim.new(0.3, 0) else UDim.new(1, 0); r.Parent = b; local s = Instance.new("UIStroke"); s.ApplyStrokeMode, s.Color, s.Thickness = Enum.ApplyStrokeMode.Border, l[2], 2.5; s.Parent = b; b.Parent = layer; made[name] = { gui = b, stroke = s, x = 0, y = 0, w = 1, h = 1 }
  end
  me.buttons = made
  local ring, knob = Instance.new("Frame"), Instance.new("Frame")
  for _, f in { ring, knob } do f.AnchorPoint = Vector2.new(0.5, 0.5); local r = Instance.new("UICorner"); r.CornerRadius = UDim.new(1, 0); r.Parent = f end
  ring.BackgroundColor3, ring.BackgroundTransparency = Color3.fromRGB(16, 16, 20), 0.6; knob.BackgroundColor3, knob.BackgroundTransparency = Color3.fromRGB(255, 244, 220), 0.25; local line = Instance.new("UIStroke"); line.Color, line.Transparency, line.Thickness = Color3.fromRGB(255, 244, 220), 0.5, 2; line.Parent = ring; ring.Parent = layer; knob.Size, knob.Position, knob.Parent = UDim2.fromScale(0.44, 0.44), UDim2.fromScale(0.5, 0.5), ring
  local R, rest = 54, Vector2.new(90, 300)
  local function layout()
    local size = layer.AbsoluteSize; if size.X < 1 then return end
    local W, H, wide = size.X, size.Y, size.X > size.Y; local s = math.clamp(math.min(W, H) / 390, 0.8, 1.4); local k = math.min(s, W * 0.62 / 216, (H - 100) / 216)
    local side, bottom, d = if wide then 26 else 14, if wide then 16 else 30, 67 * k; local cx, cy = W - side - 104 * k, H - bottom - 104 * k
    local function put(n, x, y, w, h) local b = made[n]; b.x, b.y, b.w, b.h = x, y, w, h or w; b.gui.Position, b.gui.Size, b.gui.TextSize = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h or w), if n == "stanceKey" or n == "special" then 10 * k else 15 * k end
    put("ollie", cx, cy + d, 80 * k); put("grind", cx, cy - d, 70 * k); put("flip", cx + d, cy, 70 * k); put("grab", cx - d, cy, 70 * k)
    local bw, bh, up = math.max(112, 124 * k), math.max(44, 48 * k), cy - 116 * k
    if wide then put("board", W - side - bw / 2, math.max(bh / 2 + 56, up - bh / 2), bw, bh); local x = W - side - 242 * k; put("special", x, H - bottom - 96 * k, 60 * k); put("stanceKey", x, H - bottom - 27 * k, 52 * k)
    else put("board", W - side - bw / 2, up - bh / 2, bw, bh); put("special", W - side - bw - 40 * k, up - bh / 2, 58 * k); put("stanceKey", W - side - bw - 104 * k, up - bh / 2, 52 * k) end
    R = 54 * s; ring.Size = UDim2.fromOffset(R * 2, R * 2); rest = Vector2.new(if wide then 100 * s else 76 * s, H - bottom - 88 * s); ring.Position = UDim2.fromOffset(rest.X, rest.Y)
  end
  layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout); layout()
  local fingers = {}
  local function at(input) return Vector2.new(input.Position.X, input.Position.Y) - layer.AbsolutePosition end
  local function show(name, on) made[name].gui.BackgroundTransparency = if on then 0.1 else 0.45 end
  local function near(p)
    local best, least = nil, 1; for n, b in made do if b.gui.Visible then local dx, dy = math.abs(p.X - b.x), math.abs(p.Y - b.y); local q = if b.w > b.h * 1.5 then math.max(dx / (b.w / 2 + 6), dy / (b.h / 2 + 6)) else math.sqrt(dx * dx + dy * dy) / (math.max(24, b.w * 0.55) + 5); if q < least then best, least = n, q end end end return best
  end
  local function aim(f, p)
    local d = p - f.base; local far = R * 0.86 * 1.45; if d.Magnitude > far then f.base += d.Unit * (d.Magnitude - far); d = p - f.base end -- the ring comes along with a long thumb
    local v = math.clamp((d.Magnitude / (R * 0.86) - 0.13) / 0.87, 0, 1); stick = if d.Magnitude > 0 then Vector2.new(d.X, -d.Y) / d.Magnitude * v else Vector2.zero; ring.Position = UDim2.fromOffset(f.base.X, f.base.Y); knob.Position = UDim2.new(0.5, stick.X * R * 0.78, 0.5, -stick.Y * R * 0.78)
  end
  local function kind(k) if me.kind ~= k then me.kind = k; layer.Visible = k == "touch"; if me.onKind then me.onKind(k) end end end
  layer.Visible = me.kind == "touch"
  UserInputService.TouchStarted:Connect(function(input, taken)
    kind("touch"); if taken or me.menu then return end local p = at(input); local n = near(p)
    if n then
      local f = { name = n, from = p, t = 0 }; fingers[input] = f; show(n, true)
      if (n == "flip" or n == "grab" or n == "grind") and stick.Magnitude < 0.45 then f.wait = true else press(n, input, true) end
    elseif p.X < layer.AbsoluteSize.X / 2 and not me.thumb then local f = { stick = true, base = Vector2.new(math.clamp(p.X, R + 8, math.huge), math.clamp(p.Y, R + 50, math.max(R + 50, layer.AbsoluteSize.Y - R - 8))) }; fingers[input] = f; me.thumb = f; aim(f, p)
    else fingers[input] = { look = p } end
  end)
  UserInputService.TouchMoved:Connect(function(input)
    local f = fingers[input]; if not f then return end local p = at(input)
    if f.stick then aim(f, p) elseif f.look then look += (p - f.look); f.look = p
    elseif f.wait then local d = p - f.from; if d.Magnitude > SWIPE then f.wait = false; flick, flickT = dirOf(d.X, -d.Y, 0), 0.3; press(f.name, input, true) end end
  end)
  UserInputService.TouchEnded:Connect(function(input)
    local f = fingers[input]; if not f then return end fingers[input] = nil
    if f.stick then me.thumb = nil; stick = Vector2.zero; ring.Position, knob.Position = UDim2.fromOffset(rest.X, rest.Y), UDim2.fromScale(0.5, 0.5)
    elseif f.name then show(f.name, false); if f.wait then press(f.name, input, true) end press(f.name, input, false) end
  end)

  -- ---------------------------------------------------------------- keys, mouse and controllers
  local function add() local x, y = 0, 0; for _, m in moves do x += m[1]; y += m[2] end keyDir = Vector2.new(math.clamp(x, -1, 1), math.clamp(y, -1, 1)); if keyDir.Magnitude > 1 then keyDir = keyDir.Unit end end
  UserInputService.InputBegan:Connect(function(input, taken)
    local pads = string.find(input.UserInputType.Name, "Gamepad") ~= nil; if pads then kind("pad") elseif input.UserInputType == Enum.UserInputType.Keyboard then kind("keys") end
    if taken and not KEYS[input.KeyCode] or UserInputService:GetFocusedTextBox() then return end
    if MOVES[input.KeyCode] then moves[input.KeyCode] = MOVES[input.KeyCode]; add() elseif KEYS[input.KeyCode] and not (me.menu and KEYS[input.KeyCode] ~= "pause") then press(KEYS[input.KeyCode], input.KeyCode, true) end
  end)
  UserInputService.InputEnded:Connect(function(input) if MOVES[input.KeyCode] then moves[input.KeyCode] = nil; add() elseif KEYS[input.KeyCode] and KEYS[input.KeyCode] ~= "pause" then press(KEYS[input.KeyCode], input.KeyCode, false) end end)
  UserInputService.InputChanged:Connect(function(input, taken)
    if input.KeyCode == C.Thumbstick1 then pad = Vector2.new(input.Position.X, input.Position.Y) elseif input.KeyCode == C.Thumbstick2 then me.right = Vector2.new(input.Position.X, input.Position.Y)
    elseif input.UserInputType == Enum.UserInputType.MouseMovement and not taken and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then look += Vector2.new(input.Delta.X, input.Delta.Y) end
  end)
  function me.drop() for n, h in held do if next(h) ~= nil then table.clear(h); table.insert(queue, { n, false }) end end table.clear(moves); add(); for i, f in fingers do if f.name then show(f.name, false) end fingers[i] = nil end me.thumb = nil; stick, look = Vector2.zero, Vector2.zero; ring.Position, knob.Position = UDim2.fromOffset(rest.X, rest.Y), UDim2.fromScale(0.5, 0.5) end
  UserInputService.WindowFocusReleased:Connect(function() me.drop() end)
  GuiService.MenuOpened:Connect(function() me.drop() end)

  --- What is held now. A press shorter than a frame still counts.
  function me.read(dt)
    for input, f in fingers do if f.wait then f.t += dt; if f.t > WAIT then f.wait = false; press(f.name, input, true) end end end
    local I = { cx = 0, cy = 0, pressed = {}, released = {} }; for _, n in NAMES do I[n] = held[n] ~= nil and next(held[n]) ~= nil; I.pressed[n], I.released[n] = false, false end
    for _, q in queue do I[if q[2] then "pressed" else "released"][q[1]] = true end table.clear(queue)
    local m = if stick.Magnitude > 0 then stick elseif keyDir.Magnitude > 0 then keyDir elseif pad.Magnitude > 0.16 then pad.Unit * math.min(1, (pad.Magnitude - 0.16) / 0.8) else Vector2.zero
    I.x, I.y = m.X, m.Y; flickT -= dt; I.dir = if flickT > 0 then flick else dirOf(m.X, m.Y, 0.38)
    local turn = if me.kind == "touch" then 0.0075 else 0.0052; I.cx, I.cy = look.X * turn, -look.Y * turn * 0.8 * (if me.invert then -1 else 1); look = Vector2.zero
    if me.right and me.right.Magnitude > 0.18 then I.cx += me.right.X * dt * 2.8; I.cy += me.right.Y * dt * 1.8 * (if me.invert then -1 else 1) end
    return I
  end
  return me
end
return Controls
