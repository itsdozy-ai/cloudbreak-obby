-- Everybody in the story: the four friends, three officers, the neighbor and the
-- driver, each made of a few hundred rounded parts. Where the parts go comes from
-- crew/<name>.json, which models/clay.py shapes after the detailed people.
-- Feet are at y = 0 and people face -Z, so their right hand is on +X.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local Kit = require("./kit")
local CFrame, Vector3, Instance, Enum = roblox.CFrame, roblox.Vector3, roblox.Instance, roblox.Enum
local rgb = Kit.rgb

local People = {}
People.Friends = { "Kyree", "Damari", "Mike", "Raman" }

-- The colors of the plain body a player has underneath, before the look is drawn.
local COLORS = {
	Kyree = { Skin = rgb(196, 138, 100), Shirt = rgb(240, 233, 212), Sleeve = rgb(240, 233, 212), Forearm = rgb(196, 138, 100), Pants = rgb(62, 78, 108), Shoe = rgb(245, 245, 245) },
	Damari = { Skin = rgb(164, 106, 74), Shirt = rgb(26, 26, 31), Sleeve = rgb(26, 26, 31), Forearm = rgb(26, 26, 31), Pants = rgb(46, 46, 54), Shoe = rgb(196, 202, 214), Sole = rgb(236, 236, 240) },
	Mike = { Skin = rgb(116, 72, 50), Shirt = rgb(24, 25, 29), Sleeve = rgb(24, 25, 29), Forearm = rgb(116, 72, 50), Pants = rgb(84, 86, 74), Shoe = rgb(180, 44, 44) },
	Raman = { Skin = rgb(210, 158, 122), Shirt = rgb(25, 25, 29), Sleeve = rgb(25, 25, 29), Forearm = rgb(25, 25, 29), Pants = rgb(118, 104, 84), Shoe = rgb(40, 40, 46), Sole = rgb(230, 226, 214) },
}

-- An upright round shape. Cylinders are always round, so an oval is a few in a row.
local function tube(parent, o, at, size)
	local wide, deep = size.X, size.Z
	local narrow = math.min(wide, deep)
	local extra = math.max(wide, deep) - narrow
	local count = if extra < narrow * 0.1 then 1 elseif extra < narrow * 0.35 then 2 else 3
	local made = {}
	for i = 1, count do
		local off = if count == 1 then 0 else ((i - 1) / (count - 1) - 0.5) * extra
		local copy = table.clone(o)
		copy.shape = "Cylinder"
		copy.size = Vector3.new(size.Y, if count == 1 then (wide + deep) / 2 else narrow, if count == 1 then (wide + deep) / 2 else narrow)
		copy.at = at * CFrame.new(if wide > deep then off else 0, 0, if wide > deep then 0 else off) * CFrame.Angles(0, 0, math.rad(90))
		table.insert(made, Kit.part(parent, copy))
	end
	return made
end

local function build(who, all)
	local look = serde.decode("json", fs.readFile("course/crew/" .. string.lower(who) .. ".json"))
	local figure = Kit.group(look.Name, all)
	for joint, at in look.Joints do
		figure:SetAttribute(joint, Vector3.new(at[1], at[2], at[3]))
	end
	for key, value in COLORS[look.Name] or {} do
		figure:SetAttribute(key, value)
	end
	for _, piece in look.Parts do
		local size, t = Vector3.new(piece.size[1], piece.size[2], piece.size[3]), piece.turn
		local at = CFrame.new(piece.at[1], piece.at[2], piece.at[3], t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9])
		local big = size.X * size.Y * size.Z > 0.006
		local o = { name = piece.n, size = size, at = at, color = rgb(piece.color[1], piece.color[2], piece.color[3]), material = Enum.Material[piece.material or "SmoothPlastic"], solid = false, shadow = big and not piece.Face }
		local parts
		if piece.shape == "Tube" or piece.shape == "Cylinder" then
			parts = tube(figure, o, at, size)
		elseif piece.shape == "Sign" then
			o.clear = 1
			parts = { Kit.part(figure, o) }
			local gui = Kit.sign(parts[1], piece.Side, piece.Text, o.color, 76)
			gui.PixelsPerStud = 500
			if piece.Side == "Front" then gui.TextLabel.TextSize = 38 end
		else
			parts = { Kit.part(figure, o) }
			if piece.shape == "Egg" then
				local round = Instance.new("SpecialMesh")
				round.MeshType = Enum.MeshType.Sphere
				round.Parent = parts[1]
			end
		end
		for _, p in parts do
			p:SetAttribute("Joint", piece.j)
			if piece.Face then
				p:SetAttribute("Face", piece.Face)
				if piece.Face ~= "Rest" then p.Transparency = 1 end
			end
			if piece.Fist then
				p:SetAttribute("Fist", true)
				p.Transparency = 1
			end
			if piece.Fine then p:SetAttribute("Fine", true) end
		end
	end
end

-- One model per person.
function People.models()
	local all = Kit.group("Crew", nil, "Folder")
	for _, who in { "Kyree", "Damari", "Mike", "Raman", "OfficerA", "OfficerB", "OfficerC", "Neighbor", "Driver" } do
		build(who, all)
	end
	return all
end

return People
