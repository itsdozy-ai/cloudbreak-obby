-- Tricks by flicking: pull the stick back to crouch, then flick it. Where the pull started and where the flick ends pick the trick.
local Flick = {}
-- Sectors: 1 up, 2 up right, 3 right, 4 down right, 5 down, 6 down left, 7 left, 8 up left. Each result: name, direction of the flip button, taps. No direction: a plain ollie.
local LIST = {
	[5] = { [1] = { "Ollie" }, [8] = { "Kickflip", 7, 1 }, [2] = { "Heelflip", 3, 1 }, [7] = { "Pop shove-it", 5, 1 }, [3] = { "Frontside pop shove-it", 1, 1 } },
	[6] = { [1] = { "Hardflip", 8, 1 }, [8] = { "Varial kickflip", 6, 1 }, [2] = { "Laser flip", 2, 2 }, [7] = { "Impossible", 0, 2 }, [3] = { "Frontside 360 shove-it", 1, 2 } },
	[4] = { [1] = { "Inward heelflip", 4, 1 }, [8] = { "360 flip", 6, 2 }, [2] = { "Varial heelflip", 2, 1 }, [7] = { "360 shove-it", 5, 2 }, [3] = { "360 inward heelflip", 4, 2 } },
}
Flick.LIST = LIST
local AIR = { [1] = { 1, 1 }, [2] = { 2, 1 }, [3] = { 3, 1 }, [4] = { 4, 1 }, [5] = { 5, 1 }, [6] = { 6, 1 }, [7] = { 7, 1 }, [8] = { 8, 1 } }
local MIRROR = { 5, 4, 3, 2, 1, 8, 7, 6 }
local function sector(v) return (math.floor(math.atan2(v.X, v.Y) / (math.pi / 4) + 0.5) + 8) % 8 + 1 end
local function half(s) return if s >= 4 and s <= 6 then 1 elseif s == 1 or s == 2 or s == 8 then -1 else 0 end

--- out: hold(), drop() (stand up without a jump), ollie(), flip(dir, taps), nose(on), air() -> boolean
function Flick.new(out)
	local me = {}
	local phase, from, side, t, best, far, away = "rest", 5, 1, 0, 0, 0, 0
	local function fire()
		local start, stop = if side < 0 then MIRROR[from] else from, if side < 0 then MIRROR[best] else best
		local r = LIST[start][stop]; phase = "done"
		if not r then out.drop() elseif r[2] then out.flip(r[2], r[3]) else out.ollie() end
	end
	--- v: where the stick is, up is +Y, at most 1 long. on: a thumb is on it.
	function me.step(v, on, dt)
		local len = v.Magnitude; local s = if len > 0.01 then sector(v) else 0; t += dt
		if phase == "rest" then
			if len > 0.62 then
				if out.air() then phase = "done"; local a = AIR[s]; out.flip(a[1], a[2])
				elseif half(s) ~= 0 then phase, from, side, away = "pulled", s, half(s), 0; out.nose(side < 0); out.hold() end
			end
		elseif phase == "pulled" then
			if len > 0.55 and half(s) == side then from, away = s, 0
			elseif len > 0.55 and s ~= 0 then phase, best, far, t = "flicked", s, len, 0
			else away += dt; if away > 0.16 or not on then phase = "rest"; out.drop() end end
		elseif phase == "flicked" then
			if len > 0.55 and half(s) ~= side and len >= far - 0.15 then best, far = s, math.max(far, len) end
			-- A clean flick upwards counts at once. A sideways one may still be on its way round the rim.
			if t > 0.04 or not on or far > 0.9 and half(best) ~= 0 then fire() end
		elseif len < 0.35 then phase = "rest" end
		if phase == "done" and not on then phase = "rest" end
	end
	function me.reset() if phase == "pulled" or phase == "flicked" then out.drop() end phase = "rest" end
	return me
end
return Flick
