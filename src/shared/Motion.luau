--!strict
-- Pure timing maths for everything on the course that moves. Every player
-- evaluates these with the same shared server clock, so platforms line up for
-- everyone. The course checker uses the same functions to prove jumps are possible.

local Motion = {}

-- Ease back and forth. Returns progress 0..1 along the path, and how fast that
-- progress is changing per second (used to carry the player along).
function Motion.slide(t: number, period: number, phase: number): (number, number)
	local angle = 2 * math.pi * ((t / period + phase) % 1)
	return 0.5 - 0.5 * math.cos(angle), (math.pi / period) * math.sin(angle)
end

-- Angle in radians for something turning at a steady rate.
function Motion.spin(t: number, degreesPerSecond: number): number
	return math.rad((t * degreesPerSecond) % 360)
end

-- Is a blinking platform solid right now, and how long until that changes?
function Motion.blink(t: number, period: number, onTime: number, phase: number): (boolean, number)
	local position = ((t / period + phase) % 1) * period
	if position < onTime then
		return true, onTime - position
	end
	return false, period - position
end

-- Position 0..1 of something that travels one way and wraps round.
function Motion.loop(t: number, length: number, speed: number, phase: number): number
	return (t * speed / length + phase) % 1
end

-- Something rolling one way over and over: it drops in at the start, rolls the
-- length, and falls off the end. Returns how far along it is (-0.5 to 0.5) and
-- how high above the floor.
function Motion.roll(t: number, length: number, speed: number, phase: number): (number, number)
	local along = Motion.loop(t, length, speed, phase)
	local height = 0
	if along < 0.1 then
		height = 26 * (1 - along / 0.1) ^ 2
	elseif along > 0.92 then
		height = -30 * ((along - 0.92) / 0.08) ^ 2
	end
	return along - 0.5, height
end

-- Angle in radians of something hanging and swinging.
function Motion.swing(t: number, period: number, degrees: number, phase: number): number
	return math.rad(degrees) * math.sin(2 * math.pi * ((t / period + phase) % 1))
end

return Motion
