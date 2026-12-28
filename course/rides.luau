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

-- Everything faces -Z, wheels on y = 0.
function Rides.car(parent, frame, color, lights)
	local m = Kit.group("Car", parent)
	local add = Kit.within(m, frame, false)
	local quiet = { shadow = false }
	local function q(o) o = o or {}; o.shadow = false; return o end
	add("Body", 0, 1.9, 0, 5.6, 1.7, 13.6, color, { solid = true, material = M.Metal })
	add("Bumper", 0, 1.3, -6.9, 5.4, 0.8, 0.5, BLACK, q())
	add("Bumper", 0, 1.3, 6.9, 5.4, 0.8, 0.5, BLACK, q())
	add("Cabin", 0, 3.4, 0.5, 4.9, 1.5, 6.4, GLASS, { solid = true, material = M.Glass })
	add("Top", 0, 4.2, 0.6, 4.7, 0.22, 5.2, color, q({ material = M.Metal }))
	add("Windshield", 0, 3.36, -3.1, 4.7, 0.16, 2.1, GLASS, q({ turn = CFrame.Angles(math.rad(-46), 0, 0), material = M.Glass }))
	for _, side in { -1, 1 } do
		add("Headlight", side * 2.1, 2.2, -6.84, 1.1, 0.46, 0.1, lights and rgb(255, 246, 214) or rgb(206, 210, 214), q({ material = lights and M.Neon or M.Glass }))
		add("Taillight", side * 2.1, 2.2, 6.84, 1.1, 0.46, 0.1, rgb(150, 26, 26), q({ material = lights and M.Neon or M.Glass }))
	end
	wheels(m, frame, 2.55, 4.3, 2.2)
	return m, add, q
end

-- A cruiser with a light bar. The two halves of the bar flash in the game.
function Rides.cruiser(parent)
	local m, add, q = Rides.car(parent, CFrame.new(), rgb(236, 238, 242), true)
	m.Name = "Cruiser"
	for _, side in { -1, 1 } do
		add("Door", side * 2.82, 2, 0.4, 0.06, 1.5, 6.2, BLACK, q())
		Kit.sign(add("Badge", side * 2.86, 2.1, 0.4, 0.04, 1.1, 5, BLACK, q()), side < 0 and "Left" or "Right", "POLICE", rgb(255, 255, 255), 46)
		local bar = add(side < 0 and "Red" or "Blue", side * 1, 4.6, 0.4, 1.9, 0.5, 0.9, side < 0 and rgb(255, 40, 40) or rgb(60, 110, 255), q({ material = M.Neon }))
		Kit.light(bar, side < 0 and rgb(255, 40, 40) or rgb(60, 110, 255), 50, 3)
	end
	add("Push", 0, 1.8, -7.3, 3.6, 1.6, 0.3, BLACK, q())
	return m
end

-- The ride: a big van with seats facing each other. Parts marked Shell come off
-- one side when the camera looks in.
function Rides.van(parent)
	local m = Kit.group("Ride", parent)
	local add = Kit.within(m, CFrame.new(), false)
	local paint, trim, glow = rgb(26, 30, 44), rgb(14, 16, 24), rgb(70, 230, 180)
	local function piece(shell, ...)
		local p = add(...)
		if shell then p:SetAttribute("Shell", true) end
		return p
	end
	add("Floor", 0, 1.5, 0.6, 7.4, 0.5, 17.6, trim)
	piece(false, "Rug", 0, 1.8, 2.6, 6.8, 0.1, 11.6, rgb(58, 48, 84), { material = M.Fabric })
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
		add("Headlight", side * 2.7, 3.5, -10.64, 1.3, 0.7, 0.1, rgb(255, 248, 220), { material = M.Neon })
		add("Taillight", side * 3.2, 4.4, 9.6, 0.6, 1.8, 0.1, rgb(220, 30, 40), { material = M.Neon })
	end
	-- The sliding door on the curb side.
	for _, bit in { { "Door", 3.6, 4.4, paint }, { "DoorGlass", 7.1, 2.8, GLASS } } do
		local door = add(bit[1], 3.9, bit[2], 0.2, 0.16, bit[3], 5.6, bit[4], { material = bit[1] == "Door" and M.Metal or M.Glass, clear = bit[1] == "Door" and 0 or 0.4 })
		door:SetAttribute("Shell", true)
		door:SetAttribute("Slides", true)
	end
	Kit.sign(piece(true, "Name", 3.99, 4.6, 0.2, 0.04, 1.4, 5, paint), "Right", "SWOOP", glow, 60, roblox.Enum.Font.FredokaOne)
	Kit.sign(add("Name", -3.99, 4.6, 0.2, 0.04, 1.4, 5, paint), "Left", "SWOOP", glow, 60, roblox.Enum.Font.FredokaOne)
	local sign = add("RoofSign", 0, 9.9, -3, 3.4, 1, 1.2, glow, { material = M.Neon })
	Kit.light(sign, glow, 34, 1.6)
	-- Two bench seats facing each other, a driver's seat, and party lights.
	for _, seat in { { 0.4, 1 }, { 5.8, -1 } } do
		add("Seat", 0, 3.1, seat[1], 6.6, 1, 2.6, rgb(92, 70, 150), { material = M.Leather })
		add("SeatFoot", 0, 2.2, seat[1], 6, 0.9, 2, trim)
		add("SeatBack", 0, 5.3, seat[1] - seat[2] * 1.3, 6.6, 3.8, 0.6, rgb(106, 82, 168), { material = M.Leather })
	end
	add("DriverSeat", -1.8, 3.1, -4.6, 2.6, 1, 2.4, trim, { material = M.Leather })
	add("DriverBack", -1.8, 5.1, -3.4, 2.6, 3.6, 0.5, trim, { material = M.Leather })
	add("Dash", 0, 4.2, -6.8, 6.8, 1.2, 1, trim)
	add("Wheel", -1.8, 4.9, -6.1, 1.7, 1.7, 0.2, BLACK, { turn = CFrame.Angles(math.rad(-20), 0, 0) })
	for i = 0, 6 do
		add("PartyLight", (i % 2 * 2 - 1) * 3.1, 8.8, -1.6 + i * 1.5, 0.3, 0.2, 1.2, i % 2 == 0 and rgb(255, 92, 190) or rgb(90, 200, 255), { material = M.Neon })
	end
	Kit.light(add("Dome", 0, 8.9, 2.8, 1.4, 0.16, 1.4, rgb(255, 226, 190), { material = M.Neon }), rgb(255, 214, 190), 20, 2.4)
	wheels(m, CFrame.new(), 3.4, 6, 3)
	return m
end

return Rides
