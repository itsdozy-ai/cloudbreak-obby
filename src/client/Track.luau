--!strict
-- The way out of Lakeside as a line you can measure along: where it is, which
-- way it heads, how high the ground is, and where the sharp turns are.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Route = require(ReplicatedStorage.Shared.Route) :: any

local Track = {}

export type Line = { points: { Vector3 }, along: { number }, total: number, heights: { [number]: { number } } }
export type Turn = { at: number, side: number } -- side is 1 for right, -1 for left

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Include
rays.IgnoreWater = true
local aimed = false

-- The height of the ground here, or `fallback` where there is none.
function Track.ground(x: number, z: number, fallback: number): number
	if not aimed then
		aimed = true
		rays.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("Map"):WaitForChild("Ground") }
	end
	local hit = workspace:Raycast(Vector3.new(x, fallback + 14, z), Vector3.new(0, -40, 0), rays)
	return if hit then hit.Position.Y else fallback
end

local function line(list: { { number } }): Line
	local points, along = {}, { 0 }
	for i, p in list do
		points[i] = Vector3.new(p[1], p[2], p[3])
		if i > 1 then
			along[i] = along[i - 1] + (points[i] - points[i - 1]).Magnitude
		end
	end
	return { points = points, along = along, total = along[#along], heights = {} }
end

-- A smooth line through some places on the ground, given as x and z, with a point
-- about every two studs.
function Track.through(places: { Vector2 }, near: number): Line
	local list = {}
	for i = 1, #places - 1 do
		local a, b = places[i], places[i + 1]
		local before, after = places[i - 1] or a * 2 - b, places[i + 2] or b * 2 - a
		local steps = math.max(1, math.floor((b - a).Magnitude / 2))
		for k = 0, if i == #places - 1 then steps else steps - 1 do
			local t = k / steps
			local p = (a * 2 + (b - before) * t + (before * 2 - a * 5 + b * 4 - after) * t * t + (a * 3 - before - b * 3 + after) * t * t * t) / 2
			near = Track.ground(p.X, p.Y, near)
			table.insert(list, { p.X, near, p.Y })
		end
	end
	return line(list)
end

Track.run = line(Route.Run)
Track.drive = line(Route.Drive)

local function find(path: Line, s: number): (number, number)
	local low, high = 1, #path.points - 1
	while low < high do
		local middle = (low + high + 1) // 2
		if path.along[middle] <= s then
			low = middle
		else
			high = middle - 1
		end
	end
	local length = path.along[low + 1] - path.along[low]
	return low, if length > 0 then math.clamp((s - path.along[low]) / length, 0, 1) else 0
end

local function point(path: Line, s: number): Vector3
	local i, t = find(path, s)
	return path.points[i]:Lerp(path.points[i + 1], t)
end

-- Which way the line heads at `s`, level.
function Track.heading(path: Line, s: number): Vector3
	local ahead = point(path, math.min(path.total, s + 4)) - point(path, math.max(0, s - 4))
	return (ahead * Vector3.new(1, 0, 1)).Unit
end

-- Works out the ground under the middle, left and right of the line, once.
function Track.measure(path: Line, wide: number)
	if path.heights[0] then
		return
	end
	for lane = -1, 1 do
		local raw = {}
		for i, p in path.points do
			local heading = Track.heading(path, path.along[i])
			local side = heading:Cross(Vector3.yAxis) * lane * wide
			raw[i] = Track.ground(p.X + side.X, p.Z + side.Z, p.Y)
		end
		local smooth = {}
		for i, height in raw do
			smooth[i] = ((raw[i - 1] or height) + height * 2 + (raw[i + 1] or height)) / 4
		end
		path.heights[lane] = smooth
	end
end

-- Standing at `s`, `x` studs to the right of the line, facing along it.
function Track.at(path: Line, s: number, x: number?): CFrame
	local i, t = find(path, s)
	local p = path.points[i]:Lerp(path.points[i + 1], t)
	local heading = Track.heading(path, s)
	local out = x or 0
	local y = p.Y
	if path.heights[0] then
		local lane = math.clamp(out / Config.Chase.Lane, -1, 1)
		local function height(which: number): number
			local list = path.heights[which]
			return list[i] + (list[i + 1] - list[i]) * t
		end
		y = height(0) + (height(if lane < 0 then -1 else 1) - height(0)) * math.abs(lane)
	end
	local side = heading:Cross(Vector3.yAxis) * out
	local feet = Vector3.new(p.X + side.X, y, p.Z + side.Z)
	return CFrame.lookAt(feet, feet + heading)
end

-- Every corner sharp enough that the player has to turn.
function Track.turns(path: Line): { Turn }
	local turns: { Turn } = {}
	local best: Turn?, bestAngle = nil, 0
	for s = 24, path.total - 40, 2 do
		local before, after = Track.heading(path, s - 11), Track.heading(path, s + 11)
		local angle = math.atan2(before:Cross(after).Y, before:Dot(after))
		if math.abs(angle) > 0.72 then
			if math.abs(angle) > bestAngle then
				best, bestAngle = { at = s, side = if angle < 0 then 1 else -1 }, math.abs(angle)
			end
		elseif best then
			table.insert(turns, best)
			best, bestAngle = nil, 0
		end
	end
	return turns
end

return Track
