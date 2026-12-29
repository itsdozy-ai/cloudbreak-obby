-- If the detailed park cannot be loaded, the riding surface itself is drawn, in plain colours, so there is always a park to skate.
local AssetService = game:GetService("AssetService")
local Workspace = game:GetService("Workspace")
local LOOK = { concrete = { 176, 172, 164, "Concrete" }, asphalt = { 82, 84, 90, "Asphalt" }, grass = { 104, 128, 70, "Grass" }, lawn = { 104, 128, 70, "Grass" }, skatelite = { 176, 132, 92, "WoodPlanks" }, wood = { 186, 146, 100, "Wood" }, steel = { 200, 60, 52, "Metal" }, granite = { 160, 152, 146, "Granite" }, tile = { 120, 190, 210, "SmoothPlastic" }, post = { 60, 62, 68, "Metal" } }
return function(park, K, pause)
  local s, by = park.solid, {}
  for t = 0, #s.mat do local m = s.mats[s.mat[t]] or "concrete"; local l = by[m]; if not l or #l[#l] >= 15000 then l = l or {}; by[m] = l; table.insert(l, {}) end table.insert(l[#l], t) end
  local folder = Instance.new("Folder"); folder.Name = "Sketch"; folder.Parent = Workspace
  for name, sets in by do for _, list in sets do
    local ok, problem = pcall(function()
      local mesh, seen = AssetService:CreateEditableMesh(), {}
      local function v(i) local id = seen[i]; if not id then id = mesh:AddVertex(Vector3.new(s.pos[i * 3], s.pos[i * 3 + 1], s.pos[i * 3 + 2]) * K); seen[i] = id end return id end
      for n, t in list do local a, b, c = v(s.index[t * 3]), v(s.index[t * 3 + 1]), v(s.index[t * 3 + 2]); if a ~= b and b ~= c and a ~= c then mesh:AddTriangle(a, b, c) end if n % 400 == 0 then pause() end end
      local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh)); local look = LOOK[name] or LOOK.concrete
      part.Name, part.Color, part.Material = name, Color3.fromRGB(look[1], look[2], look[3]), (Enum.Material :: any)[look[4]]; part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false; part.Parent = folder
    end)
    if not ok then warn("Sketch:", problem) end
  end end
end
