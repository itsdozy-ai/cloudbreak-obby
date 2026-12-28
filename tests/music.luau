-- Listens to four and a half hours of music in fast forward.

local process = require("@lune/process")
local newEngine = require("./fake-engine")

local failed = false
local function expect(ok, what)
	print((ok and "  ok      " or "  FAILED  ") .. what)
	if not ok then failed = true end
end

local E = newEngine("Cloudbreak Obby.rbxl", {})
E.startServer()
E.join(1, "Listener")
E.step(0.5)
local Music = E.client("Music")
local started = {} -- what came on, and when
E.songLength = 145 -- close to the real average
local from = E.now
Music.start(true, function(song, genre) table.insert(started, { name = song.Name, id = song.Id, genre = genre, at = E.now - from }) end)

local decks = { E.game:GetService("SoundService").Deck1, E.game:GetService("SoundService").Deck2 }
local quiet, worst = 0, 0
local function listen(seconds)
	for _ = 1, seconds * 4 do
		E.now += 0.25
		Music.step(0.25)
		local heard = false
		for _, deck in decks do
			if deck.__IsPlaying and deck.__IsLoaded and deck.Volume > 0.02 then heard = true end
		end
		quiet = heard and 0 or quiet + 0.25
		worst = math.max(worst, quiet)
	end
end
listen(4.5 * 3600)

expect(#started > 110, #started .. " songs in four and a half hours, without anyone touching anything")
expect(worst <= 2, string.format("the longest silence was %.2f s", worst))
local genres, order, repeats, back = {}, {}, 0, 0
for i, one in started do
	if one.genre ~= order[#order] then table.insert(order, one.genre); genres[#order] = { at = one.at, seen = {}, count = 0 } end
	local here = genres[#order]
	if here.seen[one.id] then repeats += 1 end
	here.seen[one.id] = true
	here.count += 1
	if i > 1 and started[i - 1].id == one.id then back += 1 end
end
expect(table.concat(order, ", ") == "Old School Hip Hop, New Jack Swing, Smooth R&B, Trap, Lo-Fi, Old School Hip Hop", "the genres go round: " .. table.concat(order, ", "))
local late = 0
for i = 2, #genres do late = math.max(late, math.abs(genres[i].at - (i - 1) * 2700)) end
expect(late <= 150, string.format("each lasts 45 minutes, to the nearest song (at most %.0f s off)", late))
expect(repeats == 0, "no song comes round twice within a genre")
expect(back == 0, "never the same song twice running")
local unready = 0
for i, one in E.songs do if i > 1 and not one.ready then unready += 1 end end
expect(unready == 0, "the next song is always loaded before it starts")

-- A song that will not load is skipped, and so is one that dies halfway.
local count = #started
quiet, worst = 0, 0
local bad = 0
for _, one in started do
	if bad < 8 and not E.badSounds[one.id] and one.genre == "New Jack Swing" then E.badSounds[one.id] = true; bad += 1 end
end
listen(3600)
local broken = 0
for i = count + 1, #started do if E.badSounds[started[i].id] then broken += 1 end end
expect(#started > count + 20 and worst <= 2 and broken <= 1, string.format("songs that will not load are passed over (longest silence %.2f s, %d of %d tried were broken)", worst, broken, #started - count))
-- The network drops for five minutes.
quiet, worst = 0, 0
local real = E.badSounds
E.badSounds = setmetatable({}, { __index = function() return true end })
listen(300)
E.badSounds = real
listen(60)
expect(quiet == 0, "and the music comes back after the connection drops")

-- Off is silent, and the music carries on underneath.
Music.set(false)
listen(5)
expect(decks[1].Volume == 0 and decks[2].Volume == 0, "music off is silent")
count = #started
listen(400)
expect(#started > count, "and carries on where it should be when it comes back")
for _ = 1, 12 do Music.skip(); listen(0.5) end
Music.set(true)
listen(10)
expect(quiet == 0, "mashing Next song does not break it")
if failed then process.exit(1) end
