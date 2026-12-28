-- Parked cars, the police cruiser and the ride home.

local roblox = require("@lune/roblox")
local Kit = require("./kit")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local rgb, M = Kit.rgb, Kit.M

local Rides = {}
local GLASS, BLACK = rgb(24, 30, 42), rgb(18, 18, 22)

local function wheels(m, frame, x, z, size)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			for i, ring in { { size, 0.9, BLACK }, { size * 0.62, 0.96, rgb(176, 182, 194) } } do
				Kit.part(m, { name = i == 1 and "Tire" or "Rim", shape = "Cylinder", size = Vector3.new(ring[2], ring[1], ring[1]), at = frame * CFrame.new(sx * x, size / 2, sz * z), color = ring[3], solid = false, shadow = false })
			end
		end
	end
end

-- Everything faces -Z, wheels on y = 0. Rounded off with wedges: a sloping hood,
-- raked glass front and back, arches, mirrors and door seams.
function Rides.car(parent, frame, color, lights, look)
	local m = Kit.group("Car", parent)
	if look then Kit.looks(m, look, frame) end
	local add = Kit.within(m, frame, false)
	local function q(o) o = o or {}; o.shadow = false; return o end
	local paint = { material = M.SmoothPlastic, shine = 0.12 }
	local function body(name, x, y, z, sx, sy, sz, extra)
		local o = table.clone(paint)
		for k, v in extra or {} do o[k] = v end
		local p = add(name, x, y, z, sx, sy, sz, color, o)
		p.Reflectance = 0.1
		return p
	end
	body("Body", 0, 1.72, 0, 5.3, 1.3, 12.6, { solid = true })
	body("Shoulder", 0, 2.5, 2.2, 5.1, 0.5, 8)
	body("Hood", 0, 2.5, -4.1, 5, 0.5, 4.4, { wedge = true, shadow = false })
	body("Nose", 0, 1.9, -6.4, 5, 0.9, 0.5, { shadow = false })
	add("Bumper", 0, 1.1, -6.6, 5.2, 0.7, 0.5, rgb(34, 35, 38), q())
	add("Bumper", 0, 1.1, 6.5, 5.2, 0.7, 0.5, rgb(34, 35, 38), q())
	add("Grille", 0, 1.72, -6.68, 2.4, 0.5, 0.06, rgb(22, 23, 26), q({ material = M.DiamondPlate }))
	-- The cabin: raked glass at both ends under a painted roof.
	add("Cabin", 0, 3.32, 0.7, 4.5, 1.2, 4, GLASS, { solid = true, material = M.Glass })
	add("Windshield", 0, 3.32, -2.3, 4.5, 1.2, 2, GLASS, q({ material = M.Glass, wedge = true }))
	add("RearGlass", 0, 3.32, 3.6, 4.5, 1.2, 1.8, GLASS, q({ material = M.Glass, wedge = true, turn = CFrame.Angles(0, math.pi, 0) }))
	body("Top", 0, 3.98, 0.75, 4.4, 0.16, 4.3)
	for _, side in { -1, 1 } do
		for _, z in { -1.3, 0.85, 2.7 } do body("Pillar", side * 2.24, 3.34, z, 0.08, 1.24, 0.24, { shadow = false }) end
		body("Mirror", side * 2.66, 2.98, -1.9, 0.5, 0.36, 0.26, { shadow = false })
		for _, z in { -1.9, 0.85, 3 } do add("Seam", side * 2.66, 1.95, z, 0.02, 1.5, 0.05, rgb(20, 20, 24), q()) end
		for _, z in { -0.1, 2.3 } do body("Handle", side * 2.68, 2.36, z, 0.06, 0.12, 0.5, { shadow = false }) end
		add("Sill", side * 2.62, 1.06, 0, 0.12, 0.26, 6.2, rgb(28, 28, 32), q())
		for _, z in { -4.1, 4.1 } do add("Arch", side * 2.42, 1.26, z, 0.52, 2.5, 2.5, rgb(16, 16, 18), q({ shape = "Cylinder" })) end
		local lamp = add("Headlight", side * 1.95, 1.98, -6.68, 1, 0.42, 0.1, lights and rgb(255, 244, 220) or rgb(186, 192, 198), q({ material = lights and M.Neon or M.Glass }))
		if lights then Kit.beam(lamp) end
		add("Taillight", side * 2, 2.1, 6.32, 1, 0.42, 0.1, rgb(134, 20, 22), q({ material = lights and M.Neon or M.Glass }))
	end
	add("Plate", 0, 1.7, 6.33, 1.2, 0.5, 0.05, rgb(226, 228, 230), q())
	wheels(m, frame, 2.42, 4.1, 2.05)
	return m, add, q
end

-- A cruiser with a light bar. The two halves of the bar flash in the game.
function Rides.cruiser(parent)
	local m, add, q = Rides.car(parent, CFrame.new(), rgb(228, 230, 234), true)
	m.Name = "Cruiser"
	for _, side in { -1, 1 } do
		add("Door", side * 2.68, 1.9, 0.4, 0.04, 1.5, 5.6, BLACK, q())
		Kit.sign(add("Badge", side * 2.71, 2, 0.4, 0.04, 1, 4.8, BLACK, q()), side < 0 and "Left" or "Right", "POLICE", rgb(255, 255, 255), 46)
		local bar = add(side < 0 and "Red" or "Blue", side * 1.02, 4.3, 0.4, 1.36, 0.26, 0.62, side < 0 and rgb(255, 40, 40) or rgb(60, 110, 255), q({ material = M.Neon }))
		Kit.light(bar, side < 0 and rgb(255, 40, 40) or rgb(60, 110, 255), 50, 3)
	end
	-- The bar they sit in: a black tray on feet, clear ends, and a white lamp in the middle.
	add("BarTray", 0, 4.14, 0.4, 4, 0.1, 0.96, BLACK, q({ material = M.Metal }))
	add("BarLid", 0, 4.46, 0.4, 3.7, 0.07, 0.8, BLACK, q())
	add("BarLamp", 0, 4.3, 0.4, 0.5, 0.22, 0.7, rgb(214, 216, 212), q({ material = M.Glass }))
	for _, side in { -1, 1 } do
		add("BarSplit", side * 0.31, 4.3, 0.4, 0.08, 0.28, 0.84, BLACK, q())
		add("BarSplit", side * 1.02, 4.3, 0.4, 0.05, 0.28, 0.66, BLACK, q())
		add("BarEnd", side * 1.84, 4.3, 0.4, 0.26, 0.28, 0.78, side < 0 and rgb(150, 30, 30) or rgb(34, 58, 140), q({ material = M.Glass }))
		add("BarFoot", side * 1.6, 4.05, 0.4, 0.22, 0.16, 0.6, BLACK, q())
	end
	add("Push", 0, 1.6, -7, 3, 1.5, 0.24, BLACK, q({ material = M.Metal }))
	add("Spotlight", -2.5, 3.1, -2.5, 0.4, 0.4, 0.5, rgb(200, 204, 210), q({ material = M.Metal }))
	return m
end

-- The ride: a big van with seats facing each other. Parts marked Shell come off
-- one side when the camera looks in.
function Rides.van(parent)
	local m = Kit.group("Ride", parent)
	local add = Kit.within(m, CFrame.new(), false)
	local paint, trim, glow = rgb(24, 26, 32), rgb(16, 17, 20), rgb(70, 214, 170)
	local function piece(shell, ...)
		local p = add(...)
		if shell then p:SetAttribute("Shell", true) end
		return p
	end
	add("Floor", 0, 1.5, 0.6, 7.4, 0.5, 17.6, trim)
	piece(false, "Rug", 0, 1.8, 2.6, 6.8, 0.1, 11.6, rgb(44, 42, 48), { material = M.Fabric })
	add("Roof", 0, 9.2, 1.6, 7.4, 0.4, 15.6, paint, { material = M.Metal })
	add("Hood", 0, 3.2, -8.6, 7.2, 2.4, 4, paint, { material = M.Metal })
	add("Windshield", 0, 6.7, -6.5, 6.9, 5.2, 0.2, GLASS, { material = M.Glass, clear = 0.35, turn = CFrame.Angles(math.rad(20), 0, 0) })
	add("Back", 0, 4, 9.4, 7.4, 5, 0.3, paint, { material = M.Metal })
	add("BackGlass", 0, 7.6, 9.4, 6.6, 2.8, 0.2, GLASS, { material = M.Glass, clear = 0.4 })
	add("Bumper", 0, 1.6, -10.7, 7.2, 1, 0.5, trim)
	add("Bumper", 0, 1.6, 9.7, 7.2, 1, 0.5, trim)
	for _, side in { -1, 1 } do
		local shell = side > 0
		piece(shell, "Side", side * 3.7, 3.6, 1.2, 0.3, 4.4, 16.4, paint, { material = M.Metal })
		piece(shell, "SideTop", side * 3.7, 8.9, 1.2, 0.3, 0.8, 16.4, paint, { material = M.Metal })
		piece(shell, "SideGlass", side * 3.7, 7.1, 1.2, 0.14, 2.8, 16.2, GLASS, { material = M.Glass, clear = 0.55 })
		for _, z in { -6.8, -2.9, 3.2, 9.2 } do piece(shell, "Pillar", side * 3.7, 7.1, z, 0.34, 2.8, 0.5, paint, { material = M.Metal }) end
		piece(shell, "Stripe", side * 3.88, 3.4, 1.2, 0.05, 0.24, 16, glow, { material = M.Neon })
		Kit.beam(add("Headlight", side * 2.7, 3.5, -10.64, 1.3, 0.7, 0.1, rgb(255, 248, 220), { material = M.Neon }))
		add("Taillight", side * 3.2, 4.4, 9.6, 0.6, 1.8, 0.1, rgb(220, 30, 40), { material = M.Neon })
	end
	-- The sliding door on the curb side.
	for _, bit in { { "Door", 3.6, 4.4, paint }, { "DoorGlass", 7.1, 2.8, GLASS } } do
		local door = add(bit[1], 3.9, bit[2], 0.2, 0.16, bit[3], 5.6, bit[4], { material = bit[1] == "Door" and M.Metal or M.Glass, clear = bit[1] == "Door" and 0 or 0.4 })
		door:SetAttribute("Shell", true)
		door:SetAttribute("Slides", true)
	end
	Kit.sign(piece(true, "Name", 3.99, 4.6, 0.2, 0.04, 1.4, 5, paint), "Right", "SWOOP", glow, 60, roblox.Enum.Font.GothamBlack)
	Kit.sign(add("Name", -3.99, 4.6, 0.2, 0.04, 1.4, 5, paint), "Left", "SWOOP", glow, 60, roblox.Enum.Font.GothamBlack)
	local sign = add("RoofSign", 0, 9.9, -3, 3.4, 1, 1.2, glow, { material = M.Neon })
	Kit.light(sign, glow, 34, 1.6)
	-- Two bench seats facing each other, a driver's seat, and party lights.
	for _, seat in { { 0.7, 1 }, { 5.5, -1 } } do
		add("Seat", 0, 2.85, seat[1], 6.6, 0.9, 1.9, rgb(54, 50, 54), { material = M.Leather })
		add("SeatFoot", 0, 2.1, seat[1] - seat[2] * 0.15, 6, 0.7, 1.4, trim)
		add("SeatBack", 0, 4.9, seat[1] - seat[2] * 1.1, 6.6, 3.6, 0.6, rgb(62, 57, 61), { material = M.Leather })
	end
	add("DriverSeat", -1.8, 2.85, -4.3, 2.4, 0.9, 1.9, trim, { material = M.Leather })
	add("DriverBack", -1.8, 4.9, -3.25, 2.4, 3.6, 0.5, trim, { material = M.Leather })
	add("Dash", 0, 4, -6.9, 6.8, 1.2, 1, trim)
	for _, side in { -1, 1 } do
		for _, z in { 0.7, 5.5 } do add("Stitch", side * 1.1, 3.31, z, 0.04, 0.02, 1.8, rgb(120, 112, 112), { shadow = false }) end
	end
	for i = 0, 11 do
		local a = i * math.pi / 6
		add("Wheel", -1.8 + math.cos(a) * 0.72, 4.5 + math.sin(a) * 0.72, -6.15 + math.sin(a) * 0.24, 0.42, 0.14, 0.14, BLACK, { turn = CFrame.Angles(0, 0, a + math.pi / 2), shadow = false })
	end
	add("WheelHub", -1.8, 4.5, -6.2, 1.3, 0.3, 0.1, BLACK, { turn = CFrame.Angles(math.rad(-20), 0, 0), shadow = false })
	for i = 0, 6 do
		add("PartyLight", (i % 2 * 2 - 1) * 3.1, 8.8, -1.6 + i * 1.5, 0.3, 0.2, 1.2, i % 2 == 0 and rgb(196, 84, 150) or rgb(78, 150, 206), { material = M.Neon, shadow = false })
	end
	Kit.light(add("Dome", 0, 8.9, 2.8, 1.4, 0.16, 1.4, rgb(255, 226, 190), { material = M.Neon }), rgb(255, 214, 190), 20, 2.4)
	wheels(m, CFrame.new(), 3.4, 6, 3)
	-- What the story needs to know: how high the floor is, where the
	-- driver and the two rows sit, and where people stand and step to get in.
	m:SetAttribute("Floor", 1.85)
	m:SetAttribute("Driver", Vector3.new(-1.8, 1.85, -4.6))
	m:SetAttribute("Rows", roblox.Vector2.new(0.75, 5.45))
	m:SetAttribute("Side", 1.7)
	m:SetAttribute("Curb", Vector3.new(6.6, 0, 1))
	m:SetAttribute("Step", Vector3.new(3, 1.6, 2))
	return m
end

return Rides
