--!strict
-- What moves when nobody does anything: trees that sway, leaves coming down, moths at
-- the lamps. All of it is only on this screen, and only near the camera.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Air = {}

local LEAVES, MOTHS, REACH, MOST = 22, 8, 70, 10
local GAP = 0.55 -- between the wires of a fence
local COLORS = { Color3.fromRGB(150, 92, 42), Color3.fromRGB(172, 120, 52), Color3.fromRGB(120, 70, 38), Color3.fromRGB(112, 114, 58) }

type Leaf = { part: BasePart, at: Vector3, floor: number, age: number, lasts: number, spin: Vector3, phase: number }
type Tree = { base: CFrame, parts: { BasePart }, from: { CFrame }, phase: number, slow: number }

local rng = Random.new()
local leaves: { Leaf } = {}
local trees: { Tree } = {}
local moths: { BasePart } = {}
local lamps: { Vector3 } = {}
local near: { Tree }, close: { Vector3 } = {}, {}
local clock, looked = 0, -1
local rays: RaycastParams

local function speck(folder: Instance, size: Vector3, color: Color3): BasePart
	local part = Instance.new("Part")
	part.Size, part.Color, part.Material = size, color, Enum.Material.Fabric
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.CFrame = CFrame.new(0, -500, 0)
	part.Parent = folder
	return part
end

-- Starts a leaf again, somewhere up ahead of the camera.
local function drop(leaf: Leaf, eye: CFrame)
	local ahead = eye.LookVector * Vector3.new(1, 0, 1)
	local from = eye.Position + ahead * rng:NextNumber(0, 42) + Vector3.new(rng:NextNumber(-34, 34), rng:NextNumber(9, 22), rng:NextNumber(-34, 34))
	local hit = workspace:Raycast(from, Vector3.new(0, -70, 0), rays)
	leaf.at, leaf.age, leaf.phase = from, 0, rng:NextNumber(0, 6.28)
	leaf.floor = if hit then hit.Position.Y + 0.05 else from.Y - 40
	leaf.lasts = (from.Y - leaf.floor) / 3.1
	leaf.spin = Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(-1.4, 1.4), rng:NextNumber(-2, 2))
end

-- Finds the trees and lamps.
local function look(map: Instance)
	table.clear(trees)
	table.clear(lamps)
	table.clear(near)
	looked = -1
	local still = ReplicatedStorage:GetAttribute("ModelsReady") ~= true -- until every tree has been swapped
	for _, item in map:GetDescendants() do
		if item:IsA("Model") and item.Name == "Tree" and not still then
			local base = item:GetAttribute("Base")
			if typeof(base) == "CFrame" then
				local tree: Tree = { base = base, parts = {}, from = {}, phase = rng:NextNumber(0, 6.28), slow = rng:NextNumber(0.55, 0.85) }
				for _, part in item:GetChildren() do
					if part:IsA("BasePart") and part.Name ~= "Trunk" and part.Transparency < 1 then
						table.insert(tree.parts, part)
						table.insert(tree.from, base:ToObjectSpace(part.CFrame))
					end
				end
				table.insert(trees, tree)
			end
		elseif item:IsA("BasePart") and item.Name == "Lantern" then
			table.insert(lamps, item.CFrame.Position)
		end
	end
end

-- Chain-link: crossed wires over each clear panel. Too fine to be worth making from parts.
local function wires(panel: BasePart)
	local size = panel.Size
	local long, tall, along = math.max(size.X, size.Z), size.Y, size.X > size.Z
	local points: { Vector3 } = {}
	local function at(x: number, y: number)
		table.insert(points, if along then Vector3.new(x - long / 2, y - tall / 2, 0) else Vector3.new(0, y - tall / 2, x - long / 2))
	end
	for from = -tall, long, GAP do
		local low, high = math.max(0, -from), math.min(tall, long - from)
		if high > low then
			at(from + low, low)
			at(from + high, high)
			at(from + low, tall - low)
			at(from + high, tall - high)
		end
	end
	local net = Instance.new("WireframeHandleAdornment")
	net.Name = "Wires"
	net.Adornee = panel
	net.Color3, net.Transparency = Color3.fromRGB(104, 112, 116), 0.35
	net.AlwaysOnTop = false
	net:AddLines(points)
	net.Parent = panel
end

function Air.start(map: Instance)
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	for _, panel in map:GetDescendants() do
		if panel:IsA("BasePart") and panel.Name == "Fence" then
			local ok, problem = pcall(wires, panel)
			if not ok then
				warn("The fence has no wires:", problem)
				break
			end
		end
	end
	rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Include
	rays.FilterDescendantsInstances = { workspace.Terrain, map:WaitForChild("Ground") }
	look(map)
	-- The detailed trees can come late.
	ReplicatedStorage:GetAttributeChangedSignal("ModelsReady"):Connect(function()
		look(map)
	end)
	local folder = Instance.new("Folder")
	folder.Name = "Air"
	for i = 1, LEAVES do
		local size = rng:NextNumber(0.24, 0.42)
		local part = speck(folder, Vector3.new(size, 0.03, size * 0.7), COLORS[i % #COLORS + 1])
		table.insert(leaves, { part = part, at = Vector3.new(0, -500, 0), floor = 0, age = rng:NextNumber(0, 7), lasts = 0, spin = Vector3.zero, phase = 0 })
	end
	for _ = 1, MOTHS do
		table.insert(moths, speck(folder, Vector3.new(0.13, 0.03, 0.09), Color3.fromRGB(226, 214, 190)))
	end
	folder.Parent = workspace
end

function Air.step(delta: number)
	local camera = workspace.CurrentCamera
	if not camera or #leaves == 0 then
		return
	end
	clock += delta
	local eye = camera.CFrame
	if clock - looked > 0.7 then
		looked = clock
		table.clear(near)
		table.clear(close)
		for _, tree in trees do
			if (tree.base.Position - eye.Position).Magnitude < REACH and #near < MOST then
				table.insert(near, tree)
			end
		end
		for _, lamp in lamps do
			if (lamp - eye.Position).Magnitude < 46 and #close < MOTHS // 2 then
				table.insert(close, lamp)
			end
		end
	end

	local parts: { BasePart }, places: { CFrame } = {}, {}
	local gust = 0.6 + 0.4 * math.sin(clock * 0.31) * math.sin(clock * 0.17)
	for _, tree in near do
		local t = clock * tree.slow * 2 + tree.phase
		local lean = tree.base * CFrame.Angles((math.sin(t) * 0.006 + 0.004) * gust, 0, math.sin(t * 0.83 + 1) * 0.006 * gust)
		for i, part in tree.parts do
			table.insert(parts, part)
			table.insert(places, lean * tree.from[i])
		end
	end
	for _, leaf in leaves do
		leaf.age += delta
		if leaf.age > leaf.lasts + 7 then
			drop(leaf, eye)
		end
		local falling = math.min(leaf.age, leaf.lasts)
		local sway = falling * 1.7 + leaf.phase
		local at = leaf.at + Vector3.new(math.sin(sway) * 1.3 + falling * 0.9, -3.1 * falling, math.cos(sway * 0.8) * 1.1 + falling * 0.5)
		-- Out of sight when it would be right in front of the camera, or inside the ride.
		if (at - eye.Position).Magnitude < 9 then
			at = Vector3.new(0, -500, 0)
		end
		table.insert(parts, leaf.part)
		table.insert(places, CFrame.new(at) * CFrame.Angles(leaf.spin.X * (leaf.lasts - falling), leaf.phase + leaf.spin.Y * falling, leaf.spin.Z * (leaf.lasts - falling)))
	end
	for i, moth in moths do
		local lamp = close[(i - 1) // 2 + 1]
		local t = clock * (2.3 + i * 0.21) + i * 2
		table.insert(parts, moth)
		table.insert(places, if lamp then CFrame.new(lamp + Vector3.new(math.sin(t) * 1.2, math.sin(t * 1.7) * 0.8, math.cos(t * 1.3) * 1.2)) * CFrame.Angles(0, t, math.sin(clock * 24 + i) * 0.7) else CFrame.new(0, -500, 0))
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return Air
