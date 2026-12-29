-- Stands in for the uploads: hands out blocks of the right size and place for every
-- piece of a pack, turned and shrunk the way a real upload can come back.
local fs, serde, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
return function(PACKS)
	local infos = {}
	for id, name in { "kyree", "damari", "mike", "raman", "officera", "officerb", "officerc", "neighbor", "driver", "cars", "town", "props" } do
		infos[id] = serde.decode("json", fs.readFile(PACKS .. "/" .. name .. ".json"))
	end
	return function(id)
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
end
