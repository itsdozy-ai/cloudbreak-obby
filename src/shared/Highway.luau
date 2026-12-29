-- The road out of town for the getaway: where it runs, how it rises and falls, and the
-- lie of the land beside it. Plain numbers, so the map builder can use it too. It is a
-- long way east of Lakeside, and always heads north (-Z).

local Highway = {}

Highway.Step = 8 -- studs between points
Highway.Length = 5600
Highway.Half = 18 -- from the middle of the road to its edge
Highway.Cross = 4000 -- how far along the railroad is
Highway.House = { 5040, 70 } -- where the safe house is: how far along, and how far to the right
Highway.Portal = 114 -- how far out the train tunnels are on either side
Highway.Reach = 132 -- how far out the land goes on either side
local LEFT, TOP, BASE = 6000, 2600, 60

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function bend(s: number): number
	local calm = 1 - smooth((s - 3600) / 280) -- straight and level over the tracks
	local away = smooth((s - 4260) / 420) * 0.5
	-- (It runs straight past the safe house.)
	return (0.5 * math.sin(s / 260) + 0.28 * math.sin(s / 111 + 1.3)) * calm + away
end

local function rise(s: number): number
	local calm = 1 - smooth((s - 3600) / 280)
	return BASE + (9 * math.sin(s / 330) + 4 * math.sin(s / 147 + 0.7)) * calm
end

-- One point every step: x, height, z, and which way it heads (0 is north).
Highway.Points = {} :: { { number } }
do
	local x, z = LEFT, TOP
	for i = 0, Highway.Length // Highway.Step do
		local s = i * Highway.Step
		local turn = bend(s)
		Highway.Points[i + 1] = { x, rise(s), z, turn }
		x += math.sin(turn) * Highway.Step
		z -= math.cos(turn) * Highway.Step
	end
end
local points = Highway.Points

-- The place `s` along and `side` to the right: x, height, z, heading.
function Highway.at(s: number, side: number?): (number, number, number, number)
	local along = math.clamp(s / Highway.Step, 0, #points - 1.001)
	local i = math.floor(along)
	local t = along - i
	local a, b = points[i + 1], points[i + 2]
	local turn = a[4] + (b[4] - a[4]) * t
	local out = side or 0
	return a[1] + (b[1] - a[1]) * t + math.cos(turn) * out, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t + math.sin(turn) * out, turn
end

-- Where the road is at this z: how far along, x, and heading.
local function row(z: number): (number, number, number)
	local low, high = 1, #points - 1
	while low < high do
		local middle = (low + high + 1) // 2
		if points[middle][3] >= z then
			low = middle
		else
			high = middle - 1
		end
	end
	local a, b = points[low], points[low + 1]
	local t = math.clamp((a[3] - z) / (a[3] - b[3]), 0, 1)
	return (low - 1 + t) * Highway.Step, a[1] + (b[1] - a[1]) * t, a[4] + (b[4] - a[4]) * t
end

function Highway.middle(z: number): (number, number)
	local _, x, turn = row(z)
	return x, turn
end

-- How far along, and how far to the right, the ground at x, z is.
function Highway.find(x: number, z: number): (number, number)
	local s, middle, turn = row(z)
	local off = x - middle
	-- Slide along to where the road is square with this spot.
	return s + off * math.sin(turn), off * math.cos(turn)
end

-- The height of the land, and "road" (under the asphalt), "edge" (gravel) or "grass".
function Highway.land(x: number, z: number): (number, string)
	local s, side = Highway.find(x, z)
	local _, y = Highway.at(s)
	local away = math.abs(side)
	local lumps = math.noise(x / 46, z / 46, 3.7) * 7 + math.noise(x / 17, z / 17, 9.1) * 1.6
	local hill = smooth((away - 74) / 50) * (24 + math.noise(x / 80, z / 80, 1.3) * 12)
	local out = smooth((away - 24) / 34)
	local height = y - 0.7 - smooth((away - 19) / 6) * (1 - smooth((away - 27) / 9)) * 1.3 + out * (lumps + 0.6) + hill
	-- A level cut through the hills for the tracks.
	local cut = 1 - smooth((math.abs(s - Highway.Cross) - 13) / 26)
	local tunnel = smooth((away - Highway.Portal) / 6)
	height += (y - 0.7 - height) * cut * (1 - tunnel) + 9 * cut * tunnel
	-- A level yard for the safe house.
	local yard = 1 - smooth((math.max(math.abs(s - Highway.House[1]) - 44, math.abs(side - Highway.House[2]) - 46) - 0) / 26)
	height += (y - 0.5 - height) * yard * smooth((away - 20) / 4)
	return height, if away < Highway.Half + 0.5 then "road" elseif away < Highway.Half + 5 or math.abs(s - Highway.Cross) < 9 then "edge" else "grass"
end

return Highway
