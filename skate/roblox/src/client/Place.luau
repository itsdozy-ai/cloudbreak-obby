-- The place to skate: reads the ground of a map, puts its models up, and sets the light. One map is up at a time.
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local K = require(ReplicatedStorage.Shared.Scale)
local whole = require(ReplicatedStorage.Shared.Whole)
local Maps = require(ReplicatedStorage.Shared.Maps)
local unpack_ = require(ReplicatedStorage.Logic.unpack)
local Place = { list = Maps, at = nil }
local shown, lamps, sketches = nil, nil, {}

function Place.find(id) for i, m in Maps do if m.id == id then return m, i end end return nil, 0 end
--- The ground, the edges and the starting points of a map. pause: lets the game draw a frame now and then.
function Place.read(id, pause)
  local folder = ReplicatedStorage.Data:WaitForChild(id); local info = require(folder:WaitForChild("Park")); pause()
  local park = table.clone(info); park.solid = unpack_.solid(info.solid, function(n) pause(); return require(folder:WaitForChild(n)) end, pause); return park
end
local function rgb(c) return Color3.fromRGB(c[0], c[1], c[2]) end
local function light(look)
  for _, k in { "ClockTime", "GeographicLatitude", "Brightness", "ExposureCompensation" } do Lighting[k] = look[k] end Lighting.Ambient, Lighting.OutdoorAmbient = rgb(look.Ambient), rgb(look.OutdoorAmbient)
  local air, grade = Lighting:FindFirstChildOfClass("Atmosphere"), Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
  if air then air.Density, air.Haze, air.Glare, air.Color, air.Decay = look.air.Density, look.air.Haze, look.air.Glare, rgb(look.air.Color), rgb(look.air.Decay) end if grade then grade.Contrast, grade.Saturation, grade.TintColor = look.grade.Contrast, look.grade.Saturation, rgb(look.grade.TintColor) end
end
--- Puts a map up and takes the last one down. Waits for the models, but not for ever; without them the ground itself is drawn, until they come. Gives back whether there is anything to see.
function Place.show(id, park, pause)
  local store, note, from = ReplicatedStorage:WaitForChild("Maps", 10), "Map_" .. id, os.clock(); local function here() return whole(note, store and store:FindFirstChild(id)) end
  while not here() and ReplicatedStorage:GetAttribute(note) ~= "missing" and os.clock() - from < 45 do task.wait(0.1) end
  if shown then shown.Parent = store end if lamps then lamps:Destroy(); lamps = nil end light(park.look)
  local folder = store and store:FindFirstChild(id); if not here() or not folder then
    if not sketches[id] then sketches[id] = require(script.Parent.Sketch)(park, K, pause) end folder = sketches[id]
    local drawn = sketches[id]; task.spawn(function() repeat task.wait(1) until Place.at ~= id or shown ~= drawn or here(); if Place.at == id and shown == drawn then Place.show(id, park, pause) end end)
  end
  shown, Place.at = folder, id; folder.Parent = Workspace
  if #park.lights > 0 or park.lights[0] then
    lamps = Instance.new("Folder"); lamps.Name = "Lamps"
    for i = 0, #park.lights do local l = park.lights[i]; local p = Instance.new("Part"); p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = Vector3.one * 0.2, 1, true, false, false, false, false; p.CFrame = CFrame.new(Vector3.new(l.pos[0], l.pos[1], l.pos[2]) * K); local s = Instance.new("PointLight"); s.Color, s.Range, s.Brightness, s.Shadows = rgb(l.color), math.min(60, l.range), l.bright, false; s.Parent = p; p.Parent = lamps end
    lamps.Parent = Workspace
  end
  -- Pictures and shapes first, so that nothing pops up while skating.
  local done = false; task.spawn(function() pcall(function() ContentProvider:PreloadAsync({ folder }) end); done = true end); from = os.clock(); while not done and os.clock() - from < 12 do task.wait(0.05) end
  return #folder:GetChildren() > 0
end
return Place
