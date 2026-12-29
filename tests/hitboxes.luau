-- Lays out many runs and checks each one with numbers alone: there is always a way
-- through, nothing stands close to a corner, and nothing is hit where nothing is.
--
--     lune run tests/hitboxes.luau <place file> <how many runs> [<folder with the model packs>]
local process, roblox = require("@lune/process"), require("@lune/roblox")
local E = require("./fake-engine")(process.args[1], {})
local Vector3 = roblox.Vector3
if process.args[3] then E.assets = require("./packs")(process.args[3]) end
E.startServer(); E.step(1); E.join(1, "A"); E.step(0.5); E.startClient(); E.step(3)
for _ = 1, 40 do if E.game:GetService("ReplicatedStorage"):GetAttribute("ModelsReady") then break end E.step(0.5) end
local Obstacles, Track = E.client("Obstacles"), E.client("Track")
local folder = roblox.Instance.new("Folder")
folder.Parent = E.workspace
Track.measure(Track.run, 3.7)
local turns = Track.turns(Track.run)
local rows, tight, near, blocked, seen, widest = 0, 0, 0, 0, {}, {}
for run = 1, tonumber(process.args[2]) or 12 do
	folder:ClearAllChildren()
	local list, cards = Obstacles.lay(turns, folder)
	for _, o in list do
		seen[o.name] = (seen[o.name] or 0) + 1
		widest[o.name] = string.format("%.1f to %.1f, %d solid parts", o.left, o.right, #o.solids)
		for _, t in turns do
			local away = o.at - t.at
			if away > -30 and away < 50 then near += 1; print("close to a corner:", o.name, away) end
		end
	end
	-- Everything within a few studs is one row.
	local i = 1
	while i <= #list do
		local row = { list[i] }
		while list[i + 1] and list[i + 1].at - row[1].at < 10 do i += 1; table.insert(row, list[i]) end
		i += 1
		rows += 1
		local best, now, how = 0, 0, ""
		for x = -4.6, 4.6, 0.2 do
			-- Which ways past are open at this spot across the path?
			local ways = { run = true, jump = true, slide = true }
			for s = row[1].at - 12, row[#row].at + 12, 0.8 do
				local feet = Track.at(Track.run, s, x).Position
				for _, o in row do
					if math.abs(o.at - s) < o.long + 5 then
						if ways.run and Obstacles.touches(o, feet, 5.1) then ways.run = false end
						if ways.slide and Obstacles.touches(o, feet, 2.3) then ways.slide = false end
						-- A jump over the middle of the row, at an ordinary speed.
						local t = (s - row[1].at) / 30
						local up = 27 * (t + 0.33) - 41 * (t + 0.33) ^ 2
						if ways.jump and Obstacles.touches(o, feet + Vector3.new(0, math.max(0, up), 0), 5.1) then ways.jump = false end
					end
				end
			end
			if ways.run or ways.jump or ways.slide then
				now += 0.2
				if now > best then best = now; how = (ways.run and "run " or "") .. (ways.jump and "jump " or "") .. (ways.slide and "slide" or "") end
			else now = 0 end
		end
		if best < 1.6 then
			tight += 1
			local names = {}
			for _, o in row do table.insert(names, string.format("%s %.1f..%.1f", o.name, o.left, o.right)) end
			print(string.format("only %.1f studs open at %d: %s", best, row[1].at, table.concat(names, " | ")))
		end
		if best == 0 then blocked += 1 end
	end
	if run == 1 then print("obstacles", #list, "cards", #cards) end
end
for name, n in seen do print(name, n, widest[name]) end
print(string.format("%d rows, %d tight, %d blocked, %d close to a corner, %d warnings", rows, tight, blocked, near, #E.warnings))
