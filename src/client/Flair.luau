--!strict
-- The kablam: comic words, shockwaves, sparks, explosions, camera shake, speed
-- lines, name cards, slow motion and the hit counter. Nothing here decides
-- anything; Fight.luau says what happened and this makes it look good.
--
-- With Reduce Motion on in Roblox's settings, the shaking, zooming, streaks and
-- full-screen flashes all stay off.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)

local Flair = {}

local COMIC = Font.fromEnum(Enum.Font.Bangers)
local WHITE = Color3.new(1, 1, 1)
local HOT = Color3.fromRGB(255, 236, 150)
local FIRE = Color3.fromRGB(255, 146, 40)
local EMBER = Color3.fromRGB(255, 70, 40)
local WORDS = { "POW!", "BAM!", "BLAM!", "WHAM!", "CRACK!", "BOOM!" }
-- Hits in a row, and what the counter says.
local RANKS = {
	{ 0, "HITS", WHITE },
	{ 15, "FRESH", Color3.fromRGB(96, 240, 230) },
	{ 35, "DOPE", Color3.fromRGB(150, 255, 120) },
	{ 60, "COLD", Color3.fromRGB(120, 190, 255) },
	{ 100, "ON FIRE", FIRE },
	{ 160, "LEGENDARY", Color3.fromRGB(255, 110, 220) },
}
local COMBO_SECONDS = 2.2

type Effect = {
	part: BasePart,
	round: boolean,
	place: CFrame,
	from: number,
	to: number,
	thick: number, -- 0 for a ball, or how tall a ring is
	born: number,
	life: number,
	solid: number, -- transparency at the start
}
type Word = { gui: BillboardGui, label: TextLabel, holder: BasePart, born: number, life: number, tilt: number, width: number }
type Shell = { part: BasePart, position: Vector3, velocity: Vector3, spin: number, dies: number }

local clock = 0
local folder: Folder
local effects: { Effect } = {}
local spareBalls: { BasePart } = {}
local spareRings: { BasePart } = {}
local words: { Word } = {}
local nextWord = 1
local bursts: { { holder: BasePart, sparks: ParticleEmitter, smoke: ParticleEmitter } } = {}
local nextBurst = 1
local shells: { Shell } = {}
local spareShells: { BasePart } = {}

local shake, punch = 0, 0
local baseView: number? = nil
local slowUntil, slowRate = 0, 1
local linesUntil = 0
local lines: { { frame: Frame, angle: number } } = {}
local lineLayer: Frame
local impact: ColorCorrectionEffect
local impactUntil = 0

local card: Frame
local cardTitle: TextLabel
local cardNote: TextLabel
local cardBar: Frame
local cardFrom, cardSeconds = -10, 1

local combo, lastHit = 0, -10
local comboBox: Frame
local comboCount: TextLabel
local comboRank: TextLabel
local comboPop = 0

local function still(): boolean
	return GuiService.ReducedMotionEnabled
end

------------------------------------------------------------------------ set up

local function makePart(name: string, shape: Enum.PartType): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Parent = folder
	return part
end

local function buildScreen(playerGui: Instance)
	local root = Ui.layer("Flair", 3, playerGui)

	lineLayer = Ui.create("Frame", { Name = "SpeedLines", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = root })
	for i = 1, 30 do
		local angle = i / 30 * 2 * math.pi
		local frame = Ui.create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(460, 5 + i % 3 * 4),
			Rotation = math.deg(angle),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Parent = lineLayer,
		}, {
			Ui.create("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.75), NumberSequenceKeypoint.new(1, 0.25) }) }),
		})
		lines[i] = { frame = frame, angle = angle }
	end

	card = Ui.create("Frame", {
		Name = "NameCard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(-1, 0.4),
		Size = UDim2.new(1.7, 0, 0, 190),
		Rotation = -6,
		BackgroundColor3 = Color3.fromRGB(14, 10, 30),
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Visible = false,
		Parent = root,
	})
	cardBar = Ui.create("Frame", { Name = "Bar", Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, -20), BorderSizePixel = 0, Parent = card })
	Ui.create("Frame", { Name = "BarLow", Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 1, 12), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = card })
	cardTitle = Ui.text({ Name = "Title", FontFace = COMIC, TextSize = 128, Size = UDim2.new(1, 0, 0, 124), Position = UDim2.fromOffset(0, 6), Parent = card })
	cardNote = Ui.text({ Name = "Note", FontFace = COMIC, TextSize = 46, TextColor3 = WHITE, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromOffset(0, 130), Parent = card })

	comboBox = Ui.create("Frame", {
		Name = "Combo",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.16),
		Size = UDim2.fromOffset(300, 160),
		Rotation = -5,
		Visible = false,
		Parent = root,
	})
	comboCount = Ui.text({ Name = "Count", FontFace = COMIC, TextSize = 104, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 100), Parent = comboBox })
	comboRank = Ui.text({ Name = "Rank", FontFace = COMIC, TextSize = 50, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(4, 96), Parent = comboBox })
	for _, text in { cardTitle, comboCount, comboRank } do
		Ui.create("UIStroke", { Color = Color3.fromRGB(14, 10, 30), Thickness = 5, Parent = text })
	end
end

function Flair.start(playerGui: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Flair"
	folder.Parent = workspace
	buildScreen(playerGui)

	impact = Instance.new("ColorCorrectionEffect")
	impact.Name = "Impact"
	impact.Enabled = false
	impact.Saturation = -1
	impact.Contrast = 1.6
	impact.Parent = Lighting

	for i = 1, 8 do
		local holder = makePart("Burst", Enum.PartType.Ball)
		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "Sparks"
		sparks.Enabled = false
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(HOT, FIRE)
		sparks.Size = NumberSequence.new(1.3, 0)
		sparks.LightEmission = 1
		sparks.Lifetime = NumberRange.new(0.25, 0.55)
		sparks.Speed = NumberRange.new(26, 52)
		sparks.Drag = 3
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Parent = holder
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "Smoke"
		smoke.Enabled = false
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromRGB(110, 84, 120), Color3.fromRGB(40, 34, 56))
		smoke.Size = NumberSequence.new(3, 9)
		smoke.Transparency = NumberSequence.new(0.35, 1)
		smoke.Lifetime = NumberRange.new(0.7, 1.4)
		smoke.Speed = NumberRange.new(5, 14)
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.Parent = holder
		bursts[i] = { holder = holder, sparks = sparks, smoke = smoke }
	end

	for i = 1, 8 do
		local holder = makePart("WordHolder", Enum.PartType.Ball)
		local label = Ui.text({ FontFace = COMIC, TextScaled = true, Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Ui.create("UIStroke", { Color = Color3.fromRGB(14, 10, 30), Thickness = 4, Parent = label })
		local gui = Ui.create("BillboardGui", { Name = "Word", AlwaysOnTop = true, LightInfluence = 0, Enabled = false, Size = UDim2.fromScale(10, 5), Adornee = holder, Parent = holder }, { label })
		words[i] = { gui = gui, label = label, holder = holder, born = -10, life = 0, tilt = 0, width = 10 }
	end
end

------------------------------------------------------------------ in the world

local function burst(position: Vector3, sparks: number, smoke: number)
	local one = bursts[nextBurst]
	nextBurst = nextBurst % #bursts + 1
	one.holder.CFrame = CFrame.new(position)
	one.sparks:Emit(sparks)
	if smoke > 0 then
		one.smoke:Emit(smoke)
	end
end

function Flair.word(position: Vector3, text: string, color: Color3, width: number, life: number?)
	local word = words[nextWord]
	nextWord = nextWord % #words + 1
	word.holder.CFrame = CFrame.new(position)
	word.label.Text = text
	word.label.TextColor3 = color
	word.born, word.life, word.width = clock, life or 0.6, width
	word.tilt = math.random(-14, 14)
	word.label.Rotation = word.tilt
	word.gui.Enabled = true
end

local function grow(place: CFrame, from: number, to: number, thick: number, life: number, color: Color3, solid: number)
	local round = thick == 0
	local part = table.remove(if round then spareBalls else spareRings) or makePart(if round then "Blast" else "Shockwave", if round then Enum.PartType.Ball else Enum.PartType.Cylinder)
	part.Color = color
	part.Transparency = solid
	table.insert(effects, { part = part, round = round, place = place, from = from, to = to, thick = thick, born = clock, life = life, solid = solid })
end

-- A shockwave, flat to the ground unless given a direction to face.
function Flair.ring(position: Vector3, color: Color3, size: number, facing: Vector3?)
	local place = if facing and facing.Magnitude > 0.01
		then CFrame.lookAt(position, position + facing) * CFrame.Angles(0, math.rad(90), 0)
		else CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	grow(place, size * 0.15, size, 0.35, 0.45, color, 0.25)
end

-- size is roughly the width of the fireball in studs.
function Flair.boom(position: Vector3, size: number, text: string?)
	grow(CFrame.new(position), size * 0.3, size * 0.75, 0, 0.16, HOT, 0)
	grow(CFrame.new(position), size * 0.2, size, 0, 0.42, FIRE, 0.25)
	for _ = 1, 3 do
		local off = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * size * 0.9
		grow(CFrame.new(position + off), size * 0.1, size * 0.55, 0, 0.3 + math.random() * 0.25, EMBER, 0.3)
	end
	Flair.ring(position, HOT, size * 2.6)
	burst(position, 34, 14)
	if text then
		Flair.word(position + Vector3.new(0, size * 0.5, 0), text, HOT, size * 1.9, 1)
	end
end

-- One shot landing. Sparks every time, a word now and then.
function Flair.hit(position: Vector3, from: Vector3, strong: boolean)
	combo += 1
	lastHit = clock
	comboPop = 1
	burst(position, if strong then 12 else 7, 0)
	if combo % 3 == 1 then
		grow(CFrame.new(position), 0.6, if strong then 5 else 3.6, 0, 0.12, HOT, 0.2)
	end
	if combo % 7 == 0 then
		local away = (position - from) * Vector3.new(1, 0, 1)
		Flair.ring(position, WHITE, 11, away)
		local side = Vector3.new(math.random(-5, 5), math.random(3, 6), math.random(-5, 5))
		Flair.word(position + side, WORDS[math.random(#WORDS)], if combo % 14 == 0 then FIRE else HOT, 11)
	end
end

function Flair.dropCombo()
	combo = 0
end

-- A spent case flicking out of the gun.
function Flair.shell(position: Vector3, side: Vector3)
	if #shells >= 24 then
		return
	end
	local part = table.remove(spareShells) or makePart("Shell", Enum.PartType.Block)
	part.Size = Vector3.new(0.14, 0.14, 0.36)
	part.Color = Color3.fromRGB(255, 196, 84)
	part.Transparency = 0
	table.insert(shells, { part = part, position = position, velocity = side * (7 + math.random() * 4) + Vector3.new(0, 11, 0), spin = math.random() * 6, dies = clock + 0.7 })
end

----------------------------------------------------------- camera and the screen

function Flair.shake(amount: number)
	if not still() then
		shake = math.min(1.4, math.max(shake, amount))
	end
end

-- Kick the view wider for a moment, in degrees.
function Flair.punch(degrees: number)
	if not still() then
		punch = math.max(punch, degrees)
	end
end

function Flair.speedLines(seconds: number)
	if not still() then
		linesUntil = math.max(linesUntil, clock + seconds)
	end
end

-- One black-and-white comic frame. Kept for the biggest moments only.
function Flair.impactFrame()
	if not still() then
		impactUntil = clock + 0.09
		impact.Enabled = true
	end
end

-- Slow the fight down. The player's own character is never slowed.
function Flair.slow(seconds: number, rate: number)
	slowUntil, slowRate = clock + seconds, rate
end

function Flair.rate(): number
	return if clock < slowUntil then slowRate else 1
end

-- A name slashing across the screen, anime style.
function Flair.nameCard(title: string, note: string, color: Color3, seconds: number)
	cardTitle.Text = title
	cardNote.Text = note
	cardTitle.TextColor3 = color
	cardBar.BackgroundColor3 = color
	cardFrom, cardSeconds = clock, seconds
	card.Visible = true
end

------------------------------------------------------------------- every frame

local function stepWorld(delta: number)
	for i = #effects, 1, -1 do
		local effect = effects[i]
		local age = (clock - effect.born) / effect.life
		if age >= 1 then
			effect.part.Transparency = 1
			table.remove(effects, i)
			table.insert(if effect.round then spareBalls else spareRings, effect.part)
		else
			local out = 1 - (1 - age) ^ 3
			local size = effect.from + (effect.to - effect.from) * out
			effect.part.Size = if effect.round then Vector3.new(size, size, size) else Vector3.new(effect.thick, size, size)
			effect.part.CFrame = effect.place
			effect.part.Transparency = effect.solid + (1 - effect.solid) * age * age
		end
	end
	for _, word in words do
		if word.gui.Enabled then
			local age = clock - word.born
			if age >= word.life then
				word.gui.Enabled = false
			else
				local pop = if age < 0.07 then 0.4 + age / 0.07 * 0.85 elseif age < 0.14 then 1.25 - (age - 0.07) / 0.07 * 0.25 else 1
				word.gui.Size = UDim2.fromScale(word.width * pop, word.width * 0.5 * pop)
				word.gui.StudsOffset = Vector3.new(0, age * 3, 0)
				word.label.TextTransparency = math.clamp((age / word.life - 0.7) / 0.3, 0, 1)
			end
		end
	end
	for i = #shells, 1, -1 do
		local shell = shells[i]
		if clock > shell.dies then
			shell.part.Transparency = 1
			table.remove(shells, i)
			table.insert(spareShells, shell.part)
		else
			shell.velocity -= Vector3.new(0, 60 * delta, 0)
			shell.position += shell.velocity * delta
			shell.part.CFrame = CFrame.new(shell.position) * CFrame.Angles(shell.spin + clock * 20, clock * 13, 0)
		end
	end
end

local function stepCamera(delta: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	shake = math.max(0, shake - delta * 3.2)
	if humanoid then
		local reach = shake * shake * 0.9
		local wanted = if shake > 0
			then Vector3.new(math.noise(clock * 24, 1), math.noise(clock * 24, 7), math.noise(clock * 24, 13)) * 2 * reach
			else Vector3.zero
		if humanoid.CameraOffset ~= wanted then
			humanoid.CameraOffset = wanted
		end
	end
	local camera = workspace.CurrentCamera
	if punch > 0 then
		local view = baseView or camera.FieldOfView
		baseView = view
		punch = math.max(0, punch - delta * math.max(16, punch * 7))
		camera.FieldOfView = view + punch
		if punch == 0 then
			baseView = nil
		end
	end
	if impact.Enabled and clock > impactUntil then
		impact.Enabled = false
	end
end

local function stepScreen(delta: number)
	local lined = clock < linesUntil
	lineLayer.Visible = lined
	if lined then
		for i, line in lines do
			-- Steps ten times a second, like drawings on twos.
			local jump = (math.floor(clock * 10) * 7 + i * 13) % 10 / 10
			local reach = 0.56 + jump * 0.12
			line.frame.Position = UDim2.fromScale(0.5 + math.cos(line.angle) * reach, 0.5 + math.sin(line.angle) * reach)
		end
	end

	if card.Visible then
		local age = clock - cardFrom
		if age >= cardSeconds + 0.36 then
			card.Visible = false
		elseif still() then
			card.Position = UDim2.fromScale(0.5, 0.34)
		else
			local x = 0.47 + age / cardSeconds * 0.06
			if age < 0.18 then
				x = -1 + 1.47 * (1 - (1 - age / 0.18) ^ 3)
			elseif age > cardSeconds then
				x = 0.53 + 1.6 * ((age - cardSeconds) / 0.36) ^ 2
			end
			card.Position = UDim2.fromScale(x, 0.34)
		end
	end

	if clock - lastHit > COMBO_SECONDS then
		combo = 0
	end
	comboBox.Visible = combo >= 5
	if combo >= 5 then
		local rank = RANKS[1]
		for _, step in RANKS do
			if combo >= step[1] :: number then
				rank = step
			end
		end
		comboPop = math.max(0, comboPop - delta * 8)
		comboCount.Text = tostring(combo)
		comboCount.TextSize = 104 + 22 * comboPop
		comboCount.TextColor3 = rank[3] :: Color3
		comboRank.Text = rank[2] :: string
	end
end

function Flair.step(delta: number)
	clock += delta
	stepWorld(delta)
	stepCamera(delta)
	stepScreen(delta)
end

return Flair
