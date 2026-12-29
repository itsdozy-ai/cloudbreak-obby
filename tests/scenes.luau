-- Loads every scene once and writes what the camera sees, for stills. Nobody plays.
--
--     lune run tests/scenes.luau <place file> <output folder> <folder with the model packs>
local fs, serde, roblox, process = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox"), require("@lune/process")
local PLACE, OUT, PACKS = process.args[1], process.args[2], process.args[3]
local E = require("./fake-engine")(PLACE, {})
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local infos = {}
for id, name in { "kyree", "damari", "mike", "raman", "officera", "officerb", "officerc", "neighbor", "driver", "cars", "town" } do
	infos[id] = serde.decode("json", fs.readFile(PACKS .. "/" .. name .. ".json"))
end
E.assets = function(id)
	local info = infos[id]
	local tree = roblox.Instance.new("Model")
	local turn = CFrame.Angles(0, math.pi / 2 * id, 0) * CFrame.Angles(math.pi / 2 * (id % 3), 0, 0)
	for _, p in info do
		if not p.Block then
			local part = roblox.Instance.new("MeshPart")
			part.Name = p.Id
			part.Size = Vector3.new(table.unpack(p.Size)) * 0.37
			part.CFrame = CFrame.new(5, 9, 2) * turn * CFrame.new((Vector3.new(table.unpack(p.Middle)) + Vector3.new(table.unpack(p.Shift))) * 0.37)
			part:SetAttribute("Mesh", p.Id)
			part.Parent = tree
		end
	end
	return tree
end
local client = E.game:GetService("StarterPlayer").StarterPlayerScripts.Client
client.Chase.Source = client.Chase.Source:gsub("local function trip%(reason: string%)\n", "local function trip(reason: string)\n	if (_G :: any).glide then return end\n")
client.Drive.Source = client.Drive.Source:gsub("local function hurt%(line: string, why: { string }%)\n", "local function hurt(line: string, why: { string })\n	if (_G :: any).glide then return end\n")
local function unseen(p)
	local ok, v = pcall(function() return p.LocalTransparencyModifier end)
	return ok and v or 0
end
-- What is drawn on a part: boxes and words, in pixels from the top left of its face.
local function drawn(part)
	local out
	for _, gui in part:GetChildren() do
		if gui:IsA("SurfaceGui") then
			out = out or {}
			local s, k = part.Size, gui.PixelsPerStud
			local face = gui.Face.Name
			local wide = ((face == "Left" or face == "Right") and s.Z or s.X) * k
			local tall = ((face == "Top" or face == "Bottom") and s.Z or s.Y) * k
			local list = {}
			local function walk(parent, x, y, w, h)
				for _, item in parent:GetChildren() do
					if item:IsA("GuiObject") then
						local ok, set = pcall(function() return item.Position end)
						local place = ok and set or roblox.UDim2.new()
						local iw, ih = item.Size.X.Scale * w + item.Size.X.Offset, item.Size.Y.Scale * h + item.Size.Y.Offset
						local ix, iy = x + place.X.Scale * w + place.X.Offset - item.AnchorPoint.X * iw, y + place.Y.Scale * h + place.Y.Offset - item.AnchorPoint.Y * ih
						local words = item:IsA("TextLabel")
						local c = item.BackgroundColor3
						local t = words and item.TextColor3 or c
						table.insert(list, { x = ix + iw / 2, y = iy + ih / 2, w = iw, h = ih, turn = item.Rotation or 0, round = item:FindFirstChildOfClass("UICorner") ~= nil, back = item.BackgroundTransparency < 0.5 and { c.R, c.G, c.B } or nil, text = words and item.Text or nil, size = words and item.TextSize or nil, color = { t.R, t.G, t.B } })
						walk(item, ix, iy, iw, ih)
					end
				end
			end
			walk(gui, 0, 0, wide, tall)
			table.insert(out, { face = face, w = wide, h = tall, k = k, items = list })
		end
	end
	return out
end
local quiet = process.args[4] == "late" -- the second half of the story: no pictures until the car comes
local function dump(name)
	if quiet then return end
	local parts, lights = {}, {}
	local cam = E.camera
	local at, look = cam.CFrame.Position, cam.CFrame.LookVector
	for _, light in E.workspace:GetDescendants() do
		if light:IsA("Light") and light.Enabled and light.Parent:IsA("BasePart") then
			local p = light.Parent
			if (p.CFrame.Position - at).Magnitude < 160 then
				local ahead = p.CFrame.LookVector
				if light:IsA("SpotLight") then
					local side = ({ Front = -Vector3.zAxis, Back = Vector3.zAxis, Right = Vector3.xAxis, Left = -Vector3.xAxis, Top = Vector3.yAxis, Bottom = -Vector3.yAxis })[light.Face.Name]
					ahead = p.CFrame:VectorToWorldSpace(side)
				end
				table.insert(lights, { at = { p.CFrame.X, p.CFrame.Y, p.CFrame.Z }, range = light.Range, power = light.Brightness, color = { light.Color.R, light.Color.G, light.Color.B }, ahead = { ahead.X, ahead.Y, ahead.Z }, angle = light:IsA("SpotLight") and light.Angle or nil })
			end
		end
	end
	for _, p in E.workspace:GetDescendants() do
		if p:IsA("BasePart") and p.ClassName ~= "Terrain" and (p.Transparency < 1 or p:FindFirstChildOfClass("SurfaceGui")) then
			local away = p.CFrame.Position - at
			local reach = p.Size.Magnitude / 2
			if away.Magnitude - reach < 230 and away:Dot(look) + reach > 0 and unseen(p) ~= 1 then
				local light = p:FindFirstChildOfClass("PointLight")
				table.insert(parts, { n = p.Name, g = p.Parent.Name, mesh = p:GetAttribute("Mesh"), shape = p.ClassName == "WedgePart" and "Wedge" or p.ClassName == "MeshPart" and "Mesh" or p:FindFirstChildOfClass("SpecialMesh") and "Ball" or p.Shape.Name, size = { p.Size.X, p.Size.Y, p.Size.Z },
					cf = { p.CFrame:GetComponents() }, color = { p.Color.R, p.Color.G, p.Color.B }, material = p.Material.Name, clear = p.Transparency, drawn = away.Magnitude < 90 and drawn(p) or nil, light = light and light.Range or nil, bulb = p.Name == "Bulb" and p.Parent.Name:sub(1, 7) == "Officer" })
			end
		end
	end
	fs.writeFile(OUT .. "/" .. name .. ".json", serde.encode("json", { cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, parts = parts, lights = lights }))
	print(string.format("%-9s parts %d camera %s  warnings %d", name, #parts, cam.CameraType.Name, #E.warnings))
end
local function find(name) return E.gui:FindFirstChild(name, true) end
local function click(object) E.event(object, "Activated"):Fire() end
local function button(panel, text)
	for _, d in find(panel):GetDescendants() do if d:IsA("TextButton") and d.Text == text then return d end end
	error("no button " .. text)
end
for _, kid in E.game:GetService("ServerScriptService").Server:GetChildren() do io = kid.Name .. " " .. #((kid:IsA("ModuleScript") and kid.Source) or "") print(io) end
E.startServer(); E.step(1); E.join(1, "A"); E.step(0.5); E.startClient(); E.step(6)
for i = 1, math.min(6, #E.warnings) do print(E.warnings[i]) end
for _ = 1, 40 do if E.game:GetService("ReplicatedStorage"):GetAttribute("ModelsReady") then break end E.step(0.5) end
E.step(2)
print("models ready", E.game:GetService("ReplicatedStorage"):GetAttribute("ModelsReady"), "warnings", #E.warnings)
local mode = process.args[4]
local function clue() return E.workspace.Stage:FindFirstChild("Drive") end
local function finish()
	print("warnings", #E.warnings)
	for i = 1, math.min(8, #E.warnings) do print(E.warnings[i]) end
end
if mode == "slip" or mode == "slip2" then E.client("Table").play = function() return "leave" end end
if mode == "bust" then E.client("Table").play = function() return "interrupted" end end
if mode == "slip" or mode == "slip2" or mode == "drive" then _G.glide = true end
if mode == "drive" or mode == "crash" then
	E.client("Table").play = function() return "leave" end
	E.client("Chase").eye = function() return E.camera.CFrame end
	E.client("Chase").go = function() return { ok = true, reason = "", time = 61, cards = 17 } end
end
click(find(mode == "slip2" and "Mike" or "Kyree"))
-- The drive in and the walk to the gazebo, one still every second and a half.
if mode == "open" then
	E.step(0.6)
	for i = 1, 60 do
		dump("open" .. i)
		E.step(1.5)
		if not find("Skip").Visible then break end
	end
	E.step(1); dump("sat")
	finish()
	return
end
E.step(4); E.press(roblox.Enum.KeyCode.X); E.step(0.6)
local prompt
-- Only the police turning up: one still a second.
local function bust()
	for _ = 1, 240 do E.step(0.25) if E.workspace.Stage:FindFirstChild("Cruiser") then break end end
	for i = 1, 40 do
		dump("bust" .. i)
		for _ = 1, 10 do E.step(0.1) if E.workspace.Stage:FindFirstChild("Chase") then return end end
	end
end
-- Only Kyree going down on the hill, as him or (with "slip2") as somebody else.
if mode == "slip" or mode == "slip2" then
	for _ = 1, 900 do E.step(0.05) if E.played[#E.played] == "Slip" then break end end
	for i = 1, 16 do dump("slip" .. i); E.step(0.19) end
	E.step(1.5); dump("slip17")
	finish()
	return
end
-- From the door shutting to the couch at the safe house, or ("crash") to being boxed in.
if mode == "drive" or mode == "crash" then
	for _ = 1, 400 do E.step(0.1) if E.played[#E.played] == "Peel" then break end end
	for i = 1, 4 do E.step(1.1); dump("leave" .. i) end
	E.press(roblox.Enum.KeyCode.X)
	for _ = 1, 100 do E.step(0.1) if clue() then break end end
	for i = 1, mode == "drive" and 24 or 40 do
		E.step(i < 6 and 0.7 or 2.2); dump("road" .. i)
		if E.played[#E.played] == "Horn" or find("Mission failed").Visible then break end
	end
	if mode == "crash" then E.step(1); dump("boxed"); finish() return end
	for i = 1, 60 do E.step(0.45); dump("train" .. i) if not clue() then break end if find("Big").Visible and i > 12 then break end end
	E.step(2); dump("away"); E.step(3)
	for i = 1, 34 do E.step(1.6); dump("home" .. i) if find("Mission successful").Visible then break end end
	finish()
	return
end
if mode == "bust" then
	bust()
	finish()
	return
end
E.step(4); dump("snack1"); E.step(3.6); dump("snack2")
for _ = 1, 60 do if find("Spades").Visible then break end E.step(0.5) end
E.step(1.5); dump("deal")
for _ = 1, 80 do if find("Bids").Visible then break end E.step(0.5) end
E.step(1); click(find("Bid3"));
for _ = 1, 40 do E.step(0.25) if find("Ask").Visible then break end end
E.step(0.4); dump("turn")
_G.glide = true
E.press(roblox.Enum.KeyCode.ButtonY); E.step(1.5)
for i = 1, 12 do dump("run" .. i); E.step(i == 1 and 1 or 5.6) end
if mode == "all" then print("warnings", #E.warnings) for i = 1, math.min(8, #E.warnings) do print(E.warnings[i]) end return end
quiet = false
for _ = 1, 80 do if E.workspace.Stage:FindFirstChild("Ride") then break end E.step(0.25) end
for i = 1, 3 do E.step(0.8); dump("ride" .. i) end
E.step(2); E.press(roblox.Enum.KeyCode.X) -- the rest of the talking in the car
for _ = 1, 400 do if find("Big").Visible then break end E.step(0.25) end
E.step(1.2); dump("mission"); E.step(4)
for _ = 1, 300 do E.step(0.1) if #E.played > 0 and E.played[#E.played] == "Dap" then break end end
dump("dap")
for _ = 1, 100 do E.step(0.1) if E.played[#E.played] == "Cheer" then break end end
E.step(0.35); dump("cheer")
for _ = 1, 240 do E.step(0.25) if find("Mission successful").Visible then break end end
click(button("Mission successful", "Run it again")); _G.glide = false
for _ = 1, 200 do E.step(0.25) if find("Big").Visible then break end end
E.step(1); dump("caught")
for _ = 1, 80 do E.step(0.25) if find("Mission failed").Visible then break end end
click(button("Mission failed", "Back to the gazebo")); E.step(2)
do -- the player walking about, as they would see it
	local root = E.root()
	E.camera.CFrame = CFrame.lookAt(root.CFrame.Position + Vector3.new(9, 4, 9), root.CFrame.Position)
	E.camera.Focus = root.CFrame
	E.step(0.1); dump("walk")
end
for _, d in E.workspace.Stage:GetDescendants() do if d:IsA("ProximityPrompt") then prompt = d end end
E.client("Table").play = function() return "interrupted" end
E.event(prompt, "Triggered"):Fire(); E.step(0.5)
click(button("Pull up a seat", "Play the whole story"))
E.step(4); E.press(roblox.Enum.KeyCode.X) -- not the opening again
E.step(1.2); E.step(2); dump("window")
for _ = 1, 80 do E.step(0.25) if not E.workspace.Stage:FindFirstChild("Window") then break end end
E.step(1.5); dump("notice")
print("warnings", #E.warnings) for i = 1, math.min(8, #E.warnings) do print(E.warnings[i]) end
