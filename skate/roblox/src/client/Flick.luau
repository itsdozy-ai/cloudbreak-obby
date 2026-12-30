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
local function apart(a, b) local d = math.abs(a - b); return math.min(d, 8 - d) end
local function half(s) return if s >= 4 and s <= 6 then 1 elseif s == 1 or s == 2 or s == 8 then -1 else 0 end

--- out: hold(), drop() (stand up without a jump), ollie(), flip(dir, taps), nose(on), air() -> boolean
function Flick.new(out)
	local me = {}
	local phase, from, side, t, best, far, away, still, was, before, across = "rest", 5, 1, 0, 0, 0, 0, 0, Vector2.zero, 0, false -- before: the sector of the last picture. across: through the middle, not round the rim. still: how long the thumb has rested where it is; what it only slides through does not count
	local function fire()
		local start, stop = if side < 0 then MIRROR[from] else from, if side < 0 then MIRROR[best] else best
		local r = LIST[start][stop]; phase = "done"
		if not r then out.drop() elseif r[2] then out.flip(r[2], r[3]) else out.ollie() end
	end
	--- v: where the stick is, up is +Y, at most 1 long. on: a thumb is on it.
	function me.step(v, on, dt)
		local len = v.Magnitude; local s = if len > 0.01 then sector(v) else 0; t += dt; still = if (v - was).Magnitude < 2.5 * dt then still + dt else 0; was = v
		if phase == "done" and len > 0.62 and apart(s, best) >= 3 then phase = "rest" end -- straight through the middle, too quick to be seen there
		if phase == "rest" then
			if len > 0.62 then
				if half(s) == 1 and out.air() then phase, from, side, away, t = "early", s, 1, 0, 0 -- pulled back before he is down again
				elseif out.air() then phase, best = "done", s; local a = AIR[s]; out.flip(a[1], a[2])
				elseif half(s) ~= 0 then phase, from, side, away = "pulled", s, half(s), 0; out.nose(side < 0); out.hold() end
			end
		elseif phase == "early" then
			if len > 0.55 and half(s) == 1 then away = 0; if still > 0.03 then from = s end if not out.air() then phase = "pulled"; out.nose(false); out.hold() end
			elseif len > 0.55 and s ~= 0 then local r = LIST[from][s]; phase, best = "done", s; if not r[2] then r = { "", AIR[s][1], AIR[s][2] } end out.flip(r[2], r[3]) -- the whole flick up there
			else away += dt; if away > 0.05 or not on then if t < 0.22 and out.air() then local a = AIR[from]; out.flip(a[1], a[2]) end phase, best = "done", from end end -- only a short flick down
		elseif phase == "pulled" then
			if len > 0.55 and half(s) == side then away = 0; if still > 0.03 then from = s end
			elseif len > 0.55 and s ~= 0 then across = away > 0 or apart(s, before) >= 2; phase, best, far, t = "flicked", s, len, 0
			else away += dt; if away > (if still > 0.03 then 0.16 else 0.3) or not on then phase = "rest"; out.drop() end end
		elseif phase == "flicked" then
			if len > 0.55 and half(s) ~= side and len >= far - 0.15 then best, far = s, math.max(far, len) end
			-- A clean flick upwards counts at once. A sideways one, or one round the rim, may still be on its way: it counts when the thumb rests, comes back or lets go.
			if still > 0.025 or len < far - 0.2 or t > 0.3 or not on or across and far > 0.9 and half(best) ~= 0 then fire() end
		elseif len < 0.35 then phase = "rest" end
		if phase == "done" and not on then phase = "rest" end
		before = s
	end
	function me.reset() if phase == "pulled" or phase == "flicked" then out.drop() end phase = "rest" end
	return me
end
return Flick
