--!strict
-- Shapes the land when the server starts: hills, lakes, roads and woods, from the
-- survey packed into Land.luau.

local Highway = require(game:GetService("ReplicatedStorage").Shared.Highway)
local Land = require(script.Parent.Land) :: any

local Ground = {}

local CELL, DEEP, CHUNK = 4, 16, 48
local M = Enum.Material
local SURFACE = { a = M.Grass, b = M.Asphalt, c = M.Pavement, d = M.Cobblestone, e = M.Mud, f = M.Mud, g = M.Mud, h = M.LeafyGrass, i = M.LeafyGrass } :: { [string]: Enum.Material }

local function digit(line: string, i: number): number
	local n = string.byte(line, i)
	return if n > 92 then n - 36 else n - 35
end

function Ground.build()
	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(28, 62, 78)
	terrain.WaterTransparency = 0.35
	terrain.WaterReflectance = 0.8
	terrain.WaterWaveSize = 0.05
	terrain.WaterWaveSpeed = 6
	for material, color in {
		[M.Grass] = Color3.fromRGB(86, 122, 62), [M.LeafyGrass] = Color3.fromRGB(78, 98, 54), [M.Asphalt] = Color3.fromRGB(74, 75, 80),
		[M.Pavement] = Color3.fromRGB(184, 164, 134), [M.Cobblestone] = Color3.fromRGB(142, 140, 136), [M.Mud] = Color3.fromRGB(84, 74, 56),
	} do
		terrain:SetMaterialColor(material, color)
	end

	local rows, columns = #Land.Heights, #Land.Heights[1] // 2
	local heights = table.create(rows)
	for j, line in Land.Heights do
		local row = table.create(columns)
		for i = 1, columns do
			row[i] = (digit(line, i * 2 - 1) * 90 + digit(line, i * 2)) / 20 - 40
		end
		heights[j] = row
	end
	local covers: { { string } } = {}
	for j, line in Land.Covers do
		local row = {}
		for count, kind in string.gmatch(line, "(%d*)(%a)") do
			for _ = 1, tonumber(count) or 1 do
				table.insert(row, kind)
			end
		end
		covers[j] = row
	end
	local function height(x: number, z: number): number
		local a, b = math.clamp((x - Land.Left) / 8, 0, columns - 1.001), math.clamp((z - Land.Top) / 8, 0, rows - 1.001)
		local i, j = math.floor(a), math.floor(b)
		local u, v = a - i, b - j
		local top, under = heights[j + 1], heights[j + 2]
		return (top[i + 1] * (1 - u) + top[i + 2] * u) * (1 - v) + (under[i + 1] * (1 - u) + under[i + 2] * u) * v
	end
	local function cover(x: number, z: number): string
		local row = covers[math.floor((z - Land.Top) / 4) + 1]
		return row and row[math.floor((x - Land.Left) / 4) + 1] or "a"
	end
	-- The water level near here, so the lakes run right up under their banks.
	local function water(x: number, z: number): number?
		for dx = -8, 8, 4 do
			for dz = -8, 8, 4 do
				local level = Land.Levels[cover(x + dx, z + dz)]
				if level then
					return level
				end
			end
		end
		return nil
	end

	local left, top = math.ceil(Land.Left / CELL) * CELL, math.ceil(Land.Top / CELL) * CELL
	local wide, long = (columns - 1) * 8 // CELL, (rows - 1) * 8 // CELL
	for cz = 0, long - 1, CHUNK do
		for cx = 0, wide - 1, CHUNK do
			local nx, nz = math.min(CHUNK, wide - cx), math.min(CHUNK, long - cz)
			local h, w, kind = {}, {}, {}
			local low, high = math.huge, -math.huge
			for x = 1, nx do
				h[x], w[x], kind[x] = {}, {}, {}
				for z = 1, nz do
					local px, pz = left + (cx + x - 0.5) * CELL, top + (cz + z - 0.5) * CELL
					local ground, code = height(px, pz), cover(px, pz)
					if code == "i" then
						ground -= 1 -- the paths themselves are laid on top
					end
					h[x][z], kind[x][z], w[x][z] = ground, SURFACE[code], water(px, pz) or -1e4
					low, high = math.min(low, ground), math.max(high, ground, w[x][z])
				end
			end
			local bottom = math.floor((low - DEEP) / CELL) * CELL
			local ny = math.ceil((high + CELL - bottom) / CELL)
			local material, solid, liquid = table.create(nx), table.create(nx), table.create(nx)
			for x = 1, nx do
				local mx, sx, lx = table.create(ny), table.create(ny), table.create(ny)
				for y = 1, ny do
					local base = bottom + (y - 1) * CELL
					local my, sy, ly = table.create(nz), table.create(nz), table.create(nz)
					for z = 1, nz do
						local fill = math.clamp((h[x][z] - base) / CELL, 0, 1)
						my[z] = if fill > 0 then (if h[x][z] - base > CELL * 2 then M.Ground else kind[x][z]) else M.Air
						sy[z] = fill
						ly[z] = if fill >= 1 then 0 else math.clamp((w[x][z] - base) / CELL, 0, 1)
					end
					mx[y], sx[y], lx[y] = my, sy, ly
				end
				material[x], solid[x], liquid[x] = mx, sx, lx
			end
			local from = Vector3.new(left + cx * CELL, bottom, top + cz * CELL)
			terrain:WriteVoxelChannels(Region3.new(from, from + Vector3.new(nx, ny, nz) * CELL), CELL, { SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid })
			task.wait()
		end
	end
end

-- The hills either side of the road out of town, in slices from south to north.
function Ground.highway()
	local terrain = workspace.Terrain
	terrain:SetMaterialColor(M.Ground, Color3.fromRGB(96, 86, 72))
	local WHAT = { road = M.Asphalt, edge = M.Ground, grass = M.Grass }
	local points = Highway.Points
	local rows = 12 -- cells in each slice
	local first, last = points[#points][3], points[1][3]
	local slices = math.floor((last - first) / (rows * CELL))
	for slice = 0, slices - 1 do
		local top = math.floor(last / CELL) * CELL - (slice + 1) * rows * CELL
		local x, turn = Highway.middle(top + rows * CELL / 2)
		local wide = math.ceil((Highway.Reach / math.cos(turn) + 24) / CELL)
		local left = math.floor(x / CELL) * CELL - wide * CELL
		local nx, nz = wide * 2, rows
		local h, kind = {}, {}
		local low, high = math.huge, -math.huge
		for i = 1, nx do
			h[i], kind[i] = {}, {}
			for k = 1, nz do
				local height, what = Highway.land(left + (i - 0.5) * CELL, top + (k - 0.5) * CELL)
				h[i][k], kind[i][k] = height, WHAT[what]
				low, high = math.min(low, height), math.max(high, height)
			end
		end
		local bottom = math.floor((low - 8) / CELL) * CELL
		local ny = math.ceil((high + CELL - bottom) / CELL)
		local dry = table.create(ny, table.create(nz, 0))
		local material, solid, liquid = table.create(nx), table.create(nx), table.create(nx, dry)
		for i = 1, nx do
			local mx, sx = table.create(ny), table.create(ny)
			for y = 1, ny do
				local base = bottom + (y - 1) * CELL
				local my, sy = table.create(nz), table.create(nz)
				for k = 1, nz do
					local fill = math.clamp((h[i][k] - base) / CELL, 0, 1)
					my[k] = if fill > 0 then (if h[i][k] - base > CELL * 2 then M.Ground else kind[i][k]) else M.Air
					sy[k] = fill
				end
				mx[y], sx[y] = my, sy
			end
			material[i], solid[i] = mx, sx
		end
		local from = Vector3.new(left, bottom, top)
		terrain:WriteVoxelChannels(Region3.new(from, from + Vector3.new(nx, ny, nz) * CELL), CELL, { SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid })
		task.wait()
	end
end

return Ground
