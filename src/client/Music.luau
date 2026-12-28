--!strict
-- Nonstop music. Songs of one genre play in a shuffled order, each one fading
-- into the next, and after a while the whole thing moves on to the next genre.
-- Two decks take turns, so the next song is always loaded before it is needed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local Songs = require(ReplicatedStorage.Shared.Songs)

local Music = {}

local decks: { Sound } = {}
local live = 1 -- which deck is playing
local genre = 1
local heard = 0 -- seconds spent on this genre
local queue: { Songs.Song } = {}
local song: Songs.Song
local upNext: Songs.Song? = nil -- loaded on the other deck
local fade = 1
local waiting, stuck, lastPosition = 0, 0, 0
local loading = 0 -- how long the next song has been loading
local volume = Config.Music.Volume
local quietUntil = 0
local level = 1
local push = false
local onSong: (song: Songs.Song, genre: string) -> () = function() end

-- Every song in the genre once, in a new order, then again.
local function take(): Songs.Song
	if #queue == 0 then
		queue = table.clone(Songs[genre].Songs)
		for i = #queue, 2, -1 do
			local j = math.random(i)
			queue[i], queue[j] = queue[j], queue[i]
		end
		if #queue > 1 and queue[#queue] == song then
			queue[1], queue[#queue] = queue[#queue], queue[1] -- never the same song twice running
		end
	end
	return table.remove(queue) :: Songs.Song
end

local function cue()
	local other = decks[3 - live]
	other:Stop()
	local following = take()
	other.SoundId = following.Id
	upNext = following
	loading = 0
end

local function change()
	if not upNext then
		cue()
	end
	live = 3 - live
	song = upNext :: Songs.Song
	upNext = nil
	fade, waiting, stuck, lastPosition = 0, 0, 0, 0
	decks[live].Volume = 0
	decks[live]:Play()
	onSong(song, Songs[genre].Name)
end

function Music.start(on: boolean, changed: (song: Songs.Song, genre: string) -> ())
	onSong = changed
	Music.set(on)
	for i = 1, 2 do
		local deck = Instance.new("Sound")
		deck.Name = "Deck" .. i
		deck.Volume = 0
		deck.Parent = SoundService
		decks[i] = deck
	end
	change()
end

function Music.set(on: boolean)
	volume = if on then Config.Music.Volume else 0
end

-- Turns the music down while somebody is speaking.
function Music.duck(seconds: number)
	quietUntil = math.max(quietUntil, os.clock() + seconds)
end

-- Something with more push for the chase, or back to the usual rotation.
function Music.chase(on: boolean)
	push = on
	if on then
		table.clear(queue)
		for _, track in Songs[1].Songs do
			if track.Name == "Run" or track.Name == "Get Em" then
				table.insert(queue, track)
			end
		end
		upNext = nil
		change()
	end
end

function Music.step(delta: number)
	heard += delta
	if heard >= Config.Music.GenreMinutes * 60 then
		-- The song that is on plays out, then the new genre begins.
		heard = 0
		genre = genre % #Songs + 1
		table.clear(queue)
		if upNext then
			cue()
		end
	end

	fade = math.min(1, fade + delta / Config.Music.FadeSeconds)
	local deck = decks[live]
	local goal = if os.clock() < quietUntil then 0.35 elseif push then 1.35 else 1
	level += (goal - level) * math.min(1, delta * 5)
	deck.Volume = volume * level * fade
	decks[3 - live].Volume = volume * level * (1 - fade)
	if fade >= 1 and not upNext then
		cue()
	elseif upNext and not decks[3 - live].IsLoaded then
		loading += delta
		if loading > Config.Music.LoadSeconds then
			cue() -- this one is not coming, so line up another
		end
	end

	-- Watch the song rather than trust it to say when it ends, so one that will
	-- not load, or stops halfway, never leaves the place silent.
	if not deck.IsLoaded then
		waiting += delta
		if waiting > Config.Music.LoadSeconds then
			change()
		end
		return
	end
	local position = deck.TimePosition
	stuck = if position == lastPosition then stuck + delta else 0
	lastPosition = position
	local ending = deck.TimeLength > 0 and position >= deck.TimeLength - Config.Music.FadeSeconds
	if ending or stuck > 5 or (stuck > 1 and not deck.IsPlaying) then
		change()
	end
end

return Music
