--!strict
-- Brings in the maps, the boards and the skater, which are private models on the game owner's account, and says when they are here.
local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local packs = require(script.Parent.Packs) :: any
local SCALE = require(ReplicatedStorage.Shared.Scale) :: number

local Models = {}

-- The 24 ways an upload could have been turned.
local TURNS: { CFrame } = {}
for _, right in Enum.NormalId:GetEnumItems() do
	for _, up in Enum.NormalId:GetEnumItems() do
		local x, y = Vector3.FromNormalId(right), Vector3.FromNormalId(up)
		if math.abs(x:Dot(y)) < 0.5 then table.insert(TURNS, CFrame.fromMatrix(Vector3.zero, x, y)) end
	end
end

-- Works out how an upload was turned and scaled by where its pieces ended up.
local function fit(points: { { is: Vector3, was: Vector3 } }): (CFrame?, number)
	local is, was = Vector3.zero, Vector3.zero
	for _, p in points do is += p.is / #points; was += p.was / #points end
	local top, bottom = 0, 0
	for _, p in points do top += (p.is - is).Magnitude ^ 2; bottom += (p.was - was).Magnitude ^ 2 end
	if bottom < 1e-6 or top < 1e-9 then return nil, 1 end
	local scale, best, least = math.sqrt(top / bottom), nil :: CFrame?, math.huge
	for _, turn in TURNS do
		local off = 0
		for _, p in points do off += ((p.is - is) / scale - turn * (p.was - was)).Magnitude ^ 2 end
		if off < least then best, least = turn, off end
	end
	return if least > bottom * 0.0025 then nil else best, scale
end

local MATERIAL: { [string]: Enum.Material } = { glow = Enum.Material.Neon, steel = Enum.Material.Metal, post = Enum.Material.Metal, truck = Enum.Material.Metal, silver = Enum.Material.Metal, gold = Enum.Material.Metal, tee = Enum.Material.Fabric, denim = Enum.Material.Fabric, cloth = Enum.Material.Fabric, grass = Enum.Material.Grass, lawn = Enum.Material.Grass, concrete = Enum.Material.Concrete, asphalt = Enum.Material.Asphalt, road = Enum.Material.Asphalt, path = Enum.Material.Concrete, granite = Enum.Material.Granite, wood = Enum.Material.Wood }
local CUT = { fence = true, leaves = true, art = true, hair = true }

--- Puts one upload where it belongs, in studs.
function Models.assemble(tree: Instance, name: string, info: any, into: Instance)
	local found: { [string]: MeshPart }, mine, points = {}, {}, {}
	-- Roblox adds "_Node" to a name that a shape and its place share, on one of the two.
	for _, item in tree:GetDescendants() do if item:IsA("MeshPart") then for _, n in { item.Name, (item.Parent :: Instance).Name } do n = string.gsub(n, "_Node$", ""); found[n] = found[n] or item end end end
	for _, p in info.pieces do
		if p.Pack == name then
			local part = found[p.Id]
			if not part then local names = {}; for n in found do table.insert(names, n); if #names > 7 then break end end error("piece " .. p.Id .. " is missing; there are: " .. table.concat(names, ", ")) end
			table.insert(mine, { piece = p, part = part, middle = Vector3.new(p.Middle[1], p.Middle[2], p.Middle[3]) })
			table.insert(points, { is = part.CFrame.Position, was = mine[#mine].middle })
		end
	end
	local turn, scale = fit(points)
	if not turn then error("the pieces do not line up") end
	for _, m in mine do
		local part, p = m.part:Clone(), m.piece
		part.Name, part.Size = p.Id, part.Size / scale * SCALE
		local moved = if p.shift then Vector3.new(p.shift[1], p.shift[2], p.shift[3]) else Vector3.zero -- the boards were laid out side by side
		part.CFrame = CFrame.new((m.middle - moved) * SCALE) * turn:Inverse() * m.part.CFrame.Rotation
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, p.shadow ~= false
		part.Material = MATERIAL[p.mat] or Enum.Material.SmoothPlastic
		-- See-through edges of a picture only show on a part that is a little see-through itself.
		local coat = part:FindFirstChildOfClass("SurfaceAppearance"); if CUT[p.mat] then if coat then pcall(function() (coat :: any).AlphaMode = Enum.AlphaMode.Transparency end) else part.Transparency = 0.02 end end
		pcall(function() (part :: any).DoubleSided = true end) -- the upload asks for it; sleeves, hair and leaves are open at the back
		-- Lamps, wheels and trucks have one plain colour, and no picture.
		if p.rgb or p.mat == "wheel" or p.mat == "truck" then if coat then coat:Destroy() end part.TextureID = ""; part.Color = if p.rgb then Color3.fromRGB(p.rgb[1], p.rgb[2], p.rgb[3]) else Color3.new(1, 1, 1) end
		part:SetAttribute("Bone", p.bone)
		if p.lid and p.lid > 0 then part:SetAttribute("Lid", p.lid); part.Transparency = 1 end
		if p.smile then part:SetAttribute("Smile", p.smile); if p.smile > 0 then part.Transparency = 1 end end
		if p.plant then part:SetAttribute("Plant", true) end
		part.Parent = into
	end
end

-- Trees and bushes stand in many places; the upload has one of each.
local function plant(park: Instance, info: any)
	local n = 0
	for _, p in info.plants or {} do
		local one = park:FindFirstChild(p.name) :: BasePart?
		if one then
			local own, list = one.CFrame, p.matrices
			for i = 0, #list / 16 - 1 do
				local function at(k: number): number return list[i * 16 + k] end
				local x, y, z = Vector3.new(at(1), at(2), at(3)), Vector3.new(at(5), at(6), at(7)), Vector3.new(at(9), at(10), at(11))
				local copy, wide, tall = one:Clone(), x.Magnitude, y.Magnitude
				local a = own.Rotation:Inverse() * Vector3.new(wide, tall, wide)
				copy.Size = one.Size * Vector3.new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z))
				copy.CFrame = CFrame.fromMatrix(Vector3.new(at(13), at(14), at(15)) * SCALE, x.Unit, y.Unit, z.Unit) * CFrame.new(own.Position * Vector3.new(wide, tall, wide)) * own.Rotation
				copy.Parent = park
				n += 1; if n % 60 == 0 then task.wait() end
			end
			one:Destroy()
		end
	end
end

--- Loads one set: a map, "boards" or "skater", all its uploads side by side. Says on ReplicatedStorage how it went: "missing" after a few tries, "here" as soon as everything is.
function Models.load(what: string, parent: Instance, name: string, note: string)
	local info = packs[what]; local left = if info then #info.packs else 0
	local folder = Instance.new("Folder"); folder.Name = name
	if left == 0 then ReplicatedStorage:SetAttribute(note, "missing"); return end
	for _, pack in info.packs do
		task.spawn(function()
			for attempt = 1, 20 do
				local ok, problem = pcall(function() Models.assemble(InsertService:LoadAsset(pack.Id), pack.name, info, folder) end)
				if ok then
					left -= 1; if left > 0 then return end
					plant(folder, info); folder:SetAttribute("Pieces", #folder:GetChildren()); folder.Parent = parent -- how many a player's machine has to wait for
					ReplicatedStorage:SetAttribute(note, "here"); return
				end
				warn("The", pack.name, "models did not load:", problem)
				if attempt == 4 then ReplicatedStorage:SetAttribute(note, "missing") end -- nobody waits any longer, but they may still come
				task.wait(if attempt < 4 then attempt * 2 else 60)
			end
		end)
	end
end

return Models
