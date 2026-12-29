-- Plays the built place file: lune run tests/place.luau "SK8TE.rbxl" [packs.json to pretend the models are uploaded]
local process, fs, serde, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local info = if process.args[2] then serde.decode("json", fs.readFile(process.args[2])) else nil
local bad = 0; local function check(ok, what) print((if ok then "  ok    " else "  FAIL  ") .. what); if not ok then bad += 1 end end
local V, CF = roblox.Vector3, roblox.CFrame
local function assets(id) -- uploads come back turned and at another size
  for _, w in info do for _, p in w.packs do if p.Id == id then local m = roblox.Instance.new("Model"); local turn = CF.Angles(0, math.pi / 2 * (id % 4), 0); for _, q in w.pieces do if q.Pack == p.name then local part = roblox.Instance.new("MeshPart"); part.Name, part.Size, part.CFrame = q.Id, V.new(table.unpack(q.Size)) * 0.37, CF.new(5, 9, 2) * turn * CF.new(V.new(table.unpack(q.Middle)) * 0.37); part.Parent = m end end return m end end end return nil
end
local E = require("./engine")(process.args[1], { assets = if info then assets else nil })
E.server(); E.join(); E.client(); E.step(if info then 4 else 30); local RS, ws = E.game:GetService("ReplicatedStorage"), E.game:GetService("Workspace")
local gui = E.gui:FindFirstChild("Skate"); check(gui ~= nil and gui:FindFirstChild("Score") ~= nil, "the screen is there"); local body = ws:FindFirstChild("Skater"); check(body ~= nil and #body:GetChildren() > 40, "the skater is there, " .. (if body then #body:GetChildren() else 0) .. " pieces")
if info then
  check(RS:GetAttribute("Park") == "here", "the park loaded"); print("  the detailed skater is " .. tostring(RS:GetAttribute("Skater")))
  local off, n = 0, 0; for _, q in info.park.pieces do local part = not q.plant and ws.Park:FindFirstChild(q.Id); if part then n += 1; off = math.max(off, (part.CFrame.Position - V.new(table.unpack(q.Middle)) * 3.5).Magnitude, (part.Size - V.new(table.unpack(q.Size)) * 3.5).Magnitude) end end check(n > 90 and off < 0.02, string.format("%d pieces in their places, off by %.4f studs at most", n, off))
  check(#ws.Park:GetChildren() > 450, #ws.Park:GetChildren() .. " park pieces") end
for _, w in E.warnings do print("  warning: " .. string.sub(w, 1, 300)) end; local seen = #E.warnings
local function text(n) for _, d in gui.Score:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, n) then return true end end return false end
local eye0 = E.camera.CFrame.Position
E.finger(1, "TouchStarted", 100, 280); E.finger(1, "TouchMoved", 100, 200); E.step(3); check((E.camera.CFrame.Position - eye0).Magnitude > 20, "the stick makes him roll")
local b = {}; for _, d in gui.Touch:GetChildren() do if d:IsA("TextLabel") then b[d.Name] = d end end
local function tap(n, t, extra) local p = b[n].Position; E.finger(2, "TouchStarted", p.X.Offset, p.Y.Offset); E.step(t or 0.1, extra); E.finger(2, "TouchEnded", p.X.Offset, p.Y.Offset) end
E.finger(1, "TouchEnded", 100, 200); local Menu, card = gui.Menu, gui.Menu:FindFirstChildOfClass("Frame")
local function go(...) if not Menu.Visible then E.press(gui.Score:FindFirstChildOfClass("TextButton")) end for _, name in { ... } do for _, t in card:GetDescendants() do if t:IsA("TextButton") and string.find(t.Text, name, 1, true) then E.press(t); E.step(0.05); break end end end end
local function roll() go("Spots", "Street east"); E.finger(1, "TouchStarted", 100, 280); E.finger(1, "TouchMoved", 100, 200); E.step(1.1); E.finger(1, "TouchEnded", 100, 200) end
-- How long from the thumb to the jump, in frames.
local function low() local y = math.huge; for _, p in body:GetChildren() do y = math.min(y, p.CFrame.Y) end return y end
local function delay(f, most, what) local y, n, at = low(), 0, nil; local function look() n += 1; if not at and low() > y + 0.06 then at = n end end f(look); E.step(0.4, look); check(at ~= nil and at <= most, string.format("%s: off the ground after %s frames", what, tostring(at))) end
-- Flicks: every one does the trick it says.
local FL = {}; for from, list in { [5] = "Ollie,Kickflip,Heelflip,Pop shove-it,Frontside pop shove-it", [6] = "Hardflip,Varial kickflip,Laser flip,Impossible,Frontside 360 shove-it", [4] = "Inward heelflip,360 flip,Varial heelflip,360 shove-it,360 inward heelflip" } do local k = 0; for name in string.gmatch(list, "[^,]+") do k += 1; table.insert(FL, { from, ({ 1, 8, 2, 7, 3 })[k], name }) end end
local function flickTo(a, z, look) local c = b.flickPad.Position; local x, y = c.X.Offset, c.Y.Offset; local function at(s, r) local q = (s - 1) * math.pi / 4; return x + math.sin(q) * r, y - math.cos(q) * r end
  E.finger(3, "TouchStarted", x, y); E.step(0.02); E.finger(3, "TouchMoved", at(a, 34)); E.step(0.3); E.finger(3, "TouchMoved", x, y); E.step(0.016, look); E.finger(3, "TouchMoved", at(z, 34)); E.step(0.05, look); E.finger(3, "TouchEnded", at(z, 34)) end
for _, f in FL do roll(); local seen, says = false, {}; local want = string.gsub(string.lower(f[3]), "%-", " "); local function look() for _, d in gui.Score:GetDescendants() do if d:IsA("TextLabel") and d.Visible then local t = string.gsub(string.lower(d.Text), "%-", " "); says[t] = true; if string.find(t, want, 1, true) then seen = true end end end end
  if f[3] == "Ollie" or f[3] == "Kickflip" then delay(function(l) flickTo(f[1], f[2], l) end, 5, "flick, " .. string.lower(f[3])) else flickTo(f[1], f[2]) end E.step(1, look); check(seen, "flick: " .. f[3]); if not seen then for t in says do if #t > 3 then print("       " .. t) end end end end
go("Settings", "Flick</b>"); check(b.flip.Visible and not b.flickPad.Visible, "buttons can be chosen"); roll(); delay(function(l) tap("flip", 0.03, l) end, 6, "FLIP button"); E.step(0.4); check(text("[Kk]ickflip"), "a kickflip is named"); roll(); E.key("J", true); delay(function() end, 7, "J key"); E.key("J", false); roll(); tap("ollie", 0.3); delay(function() end, 3, "OLLIE let go"); E.step(0.6); check(text("Ollie"), "an ollie is named"); E.step(2)
tap("board"); E.step(1); check(b.board.Text == "GET ON", "the board button picks it up"); tap("board"); E.step(1.2); check(b.board.Text == "PICK UP", "and gets back on")
local save; E.press(gui.Score:FindFirstChildOfClass("TextButton")); check(gui.Menu.Visible, "the menu opens")
local pages = 0; local all = {}; for _, t in card:GetDescendants() do if t:IsA("TextButton") and ({ Goals = 1, Tricks = 1, Settings = 1, ["How to play"] = 1, Spots = 1 })[t.Text] then table.insert(all, t) end end table.sort(all, function(a, b) return a.Text < b.Text end); for _, t in all do E.press(t); E.step(0.05); pages += 1 end for _, t in all do if t.Text == "Spots" then E.press(t) end end check(pages == 5, "five pages open")
for _, t in card:GetDescendants() do if t:IsA("TextButton") and string.find(t.Text, "Vert ramp") then E.press(t); break end end check(not gui.Menu.Visible, "a spot can be chosen")
E.finger(1, "TouchStarted", 100, 280); E.finger(1, "TouchMoved", 100, 200); local high, places = 0, true; E.step(25, function() for _, p in body:GetChildren() do high = math.max(high, p.CFrame.Y / 3.5); break end end); E.finger(1, "TouchEnded", 100, 200); check(high > 3, string.format("pumps the vert ramp, %.1f m up", high))
E.key("E", true); E.step(0.1); E.key("E", false); E.step(1); check(b.board.Text == "GET ON", "keys work too"); E.step(22); check(E.saved.p7 ~= nil, "progress is kept"); check(E.bursts > 0, "dust")
E.friend = roblox.Instance.new("Player"); E.friend.Name = "Friend"; E.step(1); check(#E.sent > 5, "poses are sent: " .. (if E.sent[1] then buffer.len(E.sent[1][2]) else 0) .. " bytes"); if E.sent[1] then E.signal(RS.Others, "OnClientEvent"):Fire(8, E.sent[1][2]); E.step(0.5); check(ws:FindFirstChild("Skater 8") ~= nil, "a friend is drawn") end
for i = seen + 1, #E.warnings do print("  warning: " .. string.sub(E.warnings[i], 1, 400)) end; check(#E.warnings == seen, "no warnings while skating"); print(if bad == 0 then "all good" else bad .. " FAILED"); process.exit(if bad == 0 then 0 else 1)
