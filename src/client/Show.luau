--!strict
-- The floating concert: Kyree on the mic, Damari on the decks, Mike on the keys, breakdancers and a crowd that grows as
-- you climb, all moving to whatever Music.luau is playing. The whole stage glides
-- along so it is always in view of the next climb, and every zone has its own set.
-- It also keeps the neighbours waving.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Music = require(script.Parent.Music)

local Show = {}

type Limb = { part: BasePart, rest: CFrame, joint: string }
type Dancer = { home: CFrame, scale: number, zone: number, style: string, offset: number, limbs: { Limb }, shown: boolean }
type Prop = { part: BasePart, rest: CFrame, index: number }
type Piece = { prop: Prop, zone: number, solid: number, gui: SurfaceGui? }

local GLIDE = 4 -- seconds to float to the next spot

local dancers: { Dancer } = {}
local props: { Prop } = {} -- things that never move on the stage
local bars: { Prop } = {}
local shafts: { Prop } = {}
local trims: { BasePart } = {}
local sets: { Piece } = {} -- scenery that belongs to one zone
local arms: { Prop } = {} -- the neighbours' waving arms
local shoulders: { [Prop]: CFrame } = {}
local currentSet = 0
local slices: { BasePart } = {} -- the Golden Record

local from, to = CFrame.new(), CFrame.new()
local glide = 1
local clock, sinceDraw, cheerUntil, level = 0, 0, 0, 0
local beats = 0 -- how many beats have gone by, at the speed of the current track

function Show.start()
	local model = CollectionService:GetTagged("Concert")[1]
	for _, figure in model:GetChildren() do
		if figure:IsA("Model") then
			local home = CFrame.new(figure:GetAttribute("At") :: Vector3) * CFrame.Angles(0, figure:GetAttribute("Turn") :: number, 0)
			local dancer: Dancer = {
				home = home,
				scale = figure:GetAttribute("Scale") :: number,
				zone = figure:GetAttribute("Zone") :: number,
				style = figure:GetAttribute("Style") :: string,
				offset = #dancers * 0.13 % 0.4,
				limbs = {},
				shown = true,
			}
			for _, part in figure:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(dancer.limbs, { part = part, rest = home:ToObjectSpace(part.CFrame), joint = part:GetAttribute("Joint") :: string })
				end
			end
			table.insert(dancers, dancer)
		elseif figure:IsA("BasePart") then
			local prop: Prop = { part = figure, rest = figure.CFrame, index = (figure:GetAttribute("Index") :: number?) or 0 }
			if figure:HasTag("ShowBar") then
				table.insert(bars, prop)
			elseif figure:HasTag("ShowShaft") then
				table.insert(shafts, prop)
			elseif figure:GetAttribute("Set") then
				table.insert(sets, { prop = prop, zone = figure:GetAttribute("Set") :: number, solid = figure.Transparency, gui = figure:FindFirstChildOfClass("SurfaceGui") })
			else
				table.insert(props, prop)
			end
			if figure:GetAttribute("Slice") then
				table.insert(slices, figure)
			end
			if figure:HasTag("ShowLight") then
				table.insert(trims, figure)
			end
		end
	end
	Show.meet()
end

-- Neighbours stand on the course, so they only need their waving arm moved.
function Show.meet()
	for _, neighbour in CollectionService:GetTagged("Neighbour") do
		local stand = CFrame.new(neighbour:GetAttribute("At") :: Vector3) * CFrame.Angles(0, neighbour:GetAttribute("Turn") :: number, 0)
		local size = neighbour:GetAttribute("Scale") :: number
		for _, part in neighbour:GetChildren() do
			if part:IsA("BasePart") and part:GetAttribute("Joint") == "ArmL" then
				local prop: Prop = { part = part, rest = part.CFrame, index = neighbour:GetAttribute("Zone") :: number }
				local shoulder = stand * CFrame.new(-1.43 * size, 3.85 * size, 0)
				prop.rest = shoulder:ToObjectSpace(part.CFrame)
				shoulders[prop] = shoulder
				table.insert(arms, prop)
			end
		end
	end
end

-- How many pieces of the Golden Record are back.
function Show.setRecord(pieces: number)
	for _, slice in slices do
		slice.Transparency = if (slice:GetAttribute("Slice") :: number) <= pieces then 0 else 1
	end
end

function Show.cheer()
	cheerUntil = clock + 6
end

-- Float over to the spot picked for this checkpoint.
function Show.setStage(pad: BasePart, zone: number, instant: boolean)
	from = from:Lerp(to, glide)
	to = CFrame.new(pad:GetAttribute("ShowAt") :: Vector3) * CFrame.Angles(0, pad:GetAttribute("ShowTurn") :: number, 0)
	glide = 0
	if instant then
		from = to
	end
	for _, trim in trims do
		trim.Color = Config.Zones[zone].Accent
	end
	if zone ~= currentSet then
		currentSet = zone
		for _, piece in sets do
			local here = piece.zone == zone
			piece.prop.part.Transparency = if here then piece.solid else 1
			if piece.gui then
				piece.gui.Enabled = here
			end
		end
	end
	for _, dancer in dancers do
		local shown = dancer.zone <= zone
		if dancer.shown ~= shown then
			dancer.shown = shown
			for _, limb in dancer.limbs do
				limb.part.Transparency = if shown then 0 else 1
				local face = limb.part:FindFirstChildOfClass("Decal")
				if face then
					face.Transparency = if shown then 0 else 1
				end
			end
		end
	end
end

local function armTurn(style: string, side: number, beat: number, cheering: boolean): CFrame
	local pulse = math.abs(math.sin(math.pi * beat))
	if style == "Rapper" then
		if side > 0 then
			return CFrame.Angles(math.rad(98 + pulse * 5), 0, 0) * CFrame.Angles(0, 0, math.rad(-38)) -- holding the mic
		end
		return CFrame.Angles(math.rad(50 + 55 * math.sin(math.pi * beat / 2)), 0, math.rad(-20 - 25 * pulse))
	elseif style == "DJ" then
		-- One hand on the record, one on his headphones or in the air.
		if side > 0 then
			return CFrame.Angles(math.rad(62 + 9 * math.sin(math.pi * beat * 2)), 0, math.rad(-12 + 10 * math.sin(math.pi * beat * 2)))
		end
		return CFrame.Angles(math.rad(if beat % 16 < 8 then 62 else 150 + 14 * pulse), 0, math.rad(12))
	elseif style == "Keys" then
		return CFrame.Angles(math.rad(66 + 12 * math.sin(math.pi * beat * 2 + side)), 0, math.rad(side * -6 + 8 * math.sin(math.pi * beat / 2)))
	elseif style == "Break" then
		return CFrame.Angles(0, 0, math.rad(side * (70 + 25 * pulse)))
	elseif cheering or style == "Wave" then
		return CFrame.Angles(math.rad(168), 0, math.rad(side * 10 + 22 * math.sin(math.pi * beat / 2)))
	elseif style == "Fist" then
		return CFrame.Angles(math.rad(if side > 0 then 125 + 45 * pulse else 14 * math.sin(math.pi * beat)), 0, 0)
	end
	return CFrame.Angles(math.rad(95), 0, math.rad(-side * (8 + 22 * pulse))) -- clapping
end

function Show.step(delta: number)
	clock += delta
	sinceDraw += delta
	if sinceDraw < 1 / 32 then
		return -- plenty for something this far away
	end
	local passed = sinceDraw
	sinceDraw = 0

	local moving = glide < 1
	glide = math.min(1, glide + passed / GLIDE)
	local eased = glide * glide * (3 - 2 * glide)
	local base = from:Lerp(to, eased)

	-- Dance to how loud the track is right now, or just to the beat.
	local loud = math.clamp(Music.loudness() / 350, 0, 1)
	level += (loud - level) * math.min(1, passed * 10)
	local energy = 0.4 + 0.6 * level
	local cheering = clock < cheerUntil

	beats += passed * Music.beatsPerMinute() / 60

	local parts, places = {}, {}
	local function put(part: BasePart, place: CFrame)
		table.insert(parts, part)
		table.insert(places, place)
	end
	if moving then
		for _, prop in props do
			put(prop.part, base * prop.rest)
		end
		for _, piece in sets do
			if piece.zone == currentSet then
				put(piece.prop.part, base * piece.prop.rest)
			end
		end
	end
	for _, arm in arms do
		if arm.index == currentSet then
			put(arm.part, shoulders[arm] * CFrame.Angles(math.rad(10), 0, math.rad(-150 + 18 * math.sin(clock * 6))) * arm.rest)
		end
	end
	for _, dancer in dancers do
		if not dancer.shown and not moving then
			continue
		end
		local beat = beats + dancer.offset
		local size = dancer.scale
		local pulse = math.abs(math.sin(math.pi * beat))
		local lift = pulse * size * (if cheering then 1.7 else 0.32 * energy)
		local body = base * dancer.home
		if dancer.style == "Rapper" then
			body *= CFrame.new(math.sin(clock * 0.45) * 7, lift * 0.6, 0) * CFrame.Angles(0, math.sin(clock * 0.6) * 0.35, math.sin(math.pi * beat / 2) * 0.05)
		elseif dancer.style == "Break" then
			-- Eight beats of windmills, then eight of footwork.
			if beat % 16 < 8 then
				body *= CFrame.new(0, 1.3 * size, 0) * CFrame.Angles(0, beat * math.pi, 0) * CFrame.Angles(math.rad(78), 0, beat * math.pi / 2) * CFrame.new(0, -2.4 * size, 0)
			else
				body *= CFrame.new(math.sin(math.pi * beat / 2) * 1.2, lift * 1.6, 0) * CFrame.Angles(0, math.sin(math.pi * beat / 2) * 0.8, math.sin(math.pi * beat) * 0.22)
			end
		else
			body *= CFrame.new(0, lift, 0) * CFrame.Angles(0, 0, math.sin(math.pi * beat / 2) * 0.07)
		end
		local shoulder = Vector3.new(1.43, 3.85, 0) * size
		local left = body * CFrame.new(-shoulder.X, shoulder.Y, 0) * armTurn(dancer.style, -1, beat, cheering) * CFrame.new(shoulder.X, -shoulder.Y, 0)
		local right = body * CFrame.new(shoulder) * armTurn(dancer.style, 1, beat, cheering) * CFrame.new(-shoulder)
		for _, limb in dancer.limbs do
			put(limb.part, (if limb.joint == "ArmL" then left elseif limb.joint == "ArmR" then right else body) * limb.rest)
		end
	end
	for _, bar in bars do
		local height = 1.5 + 11 * energy * math.abs(math.sin(clock * (2.1 + bar.index % 4 * 0.7) + bar.index * 1.9))
		bar.part.Size = Vector3.new(bar.part.Size.X, height, bar.part.Size.Z)
		put(bar.part, base * CFrame.new(bar.rest.X, 5.5 + height / 2, bar.rest.Z))
	end
	local still = GuiService.ReducedMotionEnabled
	for _, shaft in shafts do
		local swing = if still then 0 else math.sin(clock * 0.8 + shaft.index * 1.3) * 0.5
		put(shaft.part, base * CFrame.new(shaft.rest.X, 25, shaft.rest.Z) * CFrame.Angles(0.35, 0, swing) * CFrame.new(0, -12.5, 0))
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return Show
