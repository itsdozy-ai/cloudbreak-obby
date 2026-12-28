--!strict
-- Everything between the player and Mr. Grumbley: hearts, lasers, the Draco, the
-- shield, the Nova Burst and the boss fights. It runs on the player's own device,
-- like the rest of the course, so each player has their own and never waits a turn.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Powers = require(ReplicatedStorage.Shared.Powers)
local Feedback = require(script.Parent.Feedback)
local Flair = require(script.Parent.Flair)
local Gun = require(script.Parent.Gun)
local Hud = require(script.Parent.Hud)
local Runner = require(script.Parent.Runner)
local Talk = require(script.Parent.Talk)
local Villain = require(script.Parent.Villain)

local Fight = {}
Fight.paused = false -- true while a menu is open

local player = Players.LocalPlayer
local FINISH = Config.StageCount + 1
local LASER = Color3.fromRGB(255, 62, 36)
local BOUNCED = Color3.fromRGB(96, 240, 230)

type Laser = { part: BasePart, position: Vector3, velocity: Vector3, wide: boolean, friendly: boolean, dies: number }
type Bullet = { part: BasePart, position: Vector3, velocity: Vector3, dies: number }
type Meteor = { mark: BasePart, rock: BasePart, at: Vector3, lands: number }

local stage = 1
local boss: Config.Boss? = nil
local arena: BasePart? = nil
-- What the character being played is better at than everybody else.
local function perk(key: string, usual: number): number
	for _, hero: any in Config.Heroes do
		if hero.Name == player:GetAttribute("Hero") then
			return hero[key] or usual
		end
	end
	return usual
end
local function fullHearts(): number
	return perk("Hearts", Config.Villain.Hearts)
end

local hearts = Config.Villain.Hearts
local safeUntil = 0 -- nothing hurts before this
local clock = 0 -- counts only while not paused, so menus freeze the fight
local real = 0 -- the same, but never slowed down by the slow motion

local health, fullHealth = 0, 0
local engaged = false -- standing in the arena with the boss alive
local beaten = false
local toldServer = 0
local orbit, orbitWay, turnAt = 0, 1, 0
local moveIndex, sweepSide = 0, 1
local nextMove = 0
local shots: { { at: number, move: string, yaw: number } } = {}
local goneUntil = 0 -- chased off until then
local fallingUntil = 0 -- spiralling down after losing
local nextBlast = 0 -- explosions on the way down
local angry = false -- below half health

local lasers: { Laser } = {}
local spareLasers: { BasePart } = {}
local bullets: { Bullet } = {}
local spareBullets: { BasePart } = {}
local meteors: { Meteor } = {}
local spareMarks: { BasePart } = {}
local spareRocks: { BasePart } = {}
local firing = false
local rounds, reloadUntil = Config.Draco.Magazine, 0
local lastHitSound = 0
local charge = 0 -- the Nova Burst, from 0 to 1
local novaAt: number? = nil -- when the one just set off goes bang
local beam: BasePart
local beamUntil = 0
local lastShot, shieldUntil, shieldReady = -10, 0, 0
local bubble: BasePart
local folder: Folder
local walls = RaycastParams.new()
local onBeaten: () -> () = function() end

------------------------------------------------------------------------ set up

local function makePart(name: string, shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = folder
	return part
end

function Fight.start(won: () -> ())
	onBeaten = won
	folder = Instance.new("Folder")
	folder.Name = "Fight"
	folder.Parent = workspace
	beam = makePart("NovaBeam", Enum.PartType.Cylinder, Vector3.one, Color3.fromRGB(214, 150, 255), Enum.Material.Neon)
	bubble = makePart("Bubble", Enum.PartType.Ball, Vector3.one * Config.Villain.ShieldRadius * 2, BOUNCED, Enum.Material.ForceField)
	local map = workspace:WaitForChild("Map")
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { map.Stages, map.Checkpoints }
	walls.RespectCanCollide = true
	Villain.start()
end

local function has(power: string): boolean
	return Powers.unlocked(power, stage)
end

local function clearLasers()
	for _, laser in lasers do
		laser.part.Transparency = 1
		table.insert(spareLasers, laser.part)
	end
	table.clear(lasers)
	table.clear(shots)
	for _, meteor in meteors do
		meteor.mark.Transparency, meteor.rock.Transparency = 1, 1
		table.insert(spareMarks, meteor.mark)
		table.insert(spareRocks, meteor.rock)
	end
	table.clear(meteors)
end

local function showBoss()
	Hud.setBoss(if engaged and boss then boss.Name else nil, health / math.max(1, fullHealth))
end

-- A new checkpoint, or a restart.
function Fight.setStage(new: number)
	stage = new
	boss = Config.Bosses[new]
	arena = nil
	if boss then
		for _, part in CollectionService:GetTagged("Arena") do
			if part:GetAttribute("Stage") == new then
				arena = part
			end
		end
	end
	-- After losing a boss fight he limps off for a while.
	goneUntil = if beaten then clock + Config.Villain.GoneSeconds else 0
	fallingUntil = 0
	hearts = fullHearts()
	fullHealth = if boss then boss.Hits else Config.Villain.ChaseHits
	health = fullHealth
	engaged, beaten, firing = false, false, false
	angry, novaAt = false, nil
	Villain.aura(false)
	rounds, reloadUntil = Powers.magazine(new), 0
	charge = if has("Nova") then charge else 0
	moveIndex, shieldUntil = 0, 0
	shieldReady = clock
	nextMove = clock + Config.Villain.FirstShotDelay
	clearLasers()
	Hud.setHearts(if new >= Config.Villain.FirstStage and new < FINISH then hearts else nil, fullHearts())
	Hud.setPrompt("Fire", has("Draco") and new < FINISH)
	Hud.setPrompt("Nova", has("Nova") and new < FINISH)
	Hud.setPrompt("Shield", has("Shield") and new < FINISH)
	showBoss()
end

-- Called every time the player is put back on the checkpoint.
function Fight.onRespawn()
	hearts = fullHearts()
	safeUntil = clock + 1
	shieldUntil = 0
	novaAt = nil
	Flair.dropCombo()
	nextMove = math.max(nextMove, clock + Config.Villain.FirstShotDelay)
	clearLasers()
	if boss and not beaten then
		-- He gets his breath back, but most of the damage stays done.
		health = math.min(fullHealth, health + math.ceil(fullHealth * Config.Villain.BossHeal))
	end
	engaged = false
	if stage >= Config.Villain.FirstStage and stage < FINISH then
		Hud.setHearts(hearts, fullHearts())
	end
	showBoss()
end

----------------------------------------------------------------- hurting things

local function hurtPlayer(fell: RemoteEvent)
	if clock < safeUntil or clock < shieldUntil then
		return
	end
	hearts -= 1
	safeUntil = clock + Config.Villain.MercySeconds
	Hud.setHearts(math.max(hearts, 0), fullHearts())
	Flair.dropCombo()
	Flair.shake(1)
	if hearts <= 0 then
		Runner.fail(fell)
	else
		Feedback.play("Hurt")
		Hud.hurt()
		Talk.villain("Hurt")
	end
end

-- Is he up there, and can he be hit right now?
local function open(): boolean
	return Villain.shown and health > 0 and clock >= goneUntil and (boss == nil or engaged)
end

local function hurtVillain(amount: number, from: Vector3, bossBeaten: RemoteEvent)
	if not open() then
		return
	end
	health = math.max(0, health - amount)
	Villain.flash(real)
	if real - lastHitSound > 0.13 then
		lastHitSound = real
		Feedback.play("Hit")
	end
	Flair.hit(Villain.position, from, amount > 1)
	showBoss()
	if health > 0 then
		if boss and not angry and health <= fullHealth / 2 then
			-- Half way: he powers up.
			angry = true
			Villain.aura(true)
			nextMove = math.max(nextMove, clock + 1.6)
			clearLasers()
			Feedback.play("Charge")
			Flair.nameCard("OH, IT'S ON!", boss.Name .. " is writing in capital letters", LASER, 0.9)
			Talk.villain("Angry", true)
			Flair.ring(Villain.position, LASER, 46)
			Flair.ring(Villain.position, Color3.fromRGB(255, 190, 70), 30, from - Villain.position)
			Flair.shake(0.7)
		end
		return
	end
	clearLasers()
	Villain.smoking(true)
	Villain.aura(false)
	if boss then
		beaten, engaged = true, false
		fallingUntil = clock + 4
		Villain.bailOut(clock)
		nextBlast = clock + 0.3
		toldServer = os.clock()
		bossBeaten:FireServer()
		showBoss()
		Feedback.play("Kablam")
		Flair.impactFrame()
		Flair.slow(0.9, 0.3)
		Flair.speedLines(0.9)
		Flair.punch(16)
		Flair.shake(1.3)
		Flair.boom(Villain.position, 22, "KABLAM!!")
		onBeaten()
	else
		goneUntil = clock + Config.Villain.GoneSeconds
		Feedback.play("Boom")
		Talk.villain("Chased", true)
		Flair.shake(0.7)
		Flair.punch(7)
		Flair.boom(Villain.position, 11, "BOOM!")
	end
end

---------------------------------------------------------------------- the Draco

function Fight.setFiring(on: boolean)
	firing = on
end

local function aim(from: Vector3): Vector3
	local camera = workspace.CurrentCamera
	local origin, look = camera.CFrame.Position, camera.CFrame.LookVector
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
		look = ray.Direction
	end
	if Villain.shown and health > 0 then
		local offset = Villain.position - origin
		if offset.Magnitude > 1 and offset.Unit:Dot(look) > math.cos(math.rad(Config.Draco.AimHelp)) then
			-- Close enough: aim where he is about to be.
			local time = (Villain.position - from).Magnitude / Config.Draco.Speed
			return (Villain.position + Villain.velocity * time - from).Unit
		end
	end
	return (origin + look * 140 - from).Unit
end

local function pull(root: BasePart)
	lastShot = clock
	rounds -= 1
	Feedback.play("Shoot")
	Flair.shake(0.42)
	Flair.punch(1.2)
	local gold = has("Gold")
	for i = 1, Powers.guns(stage) do
		local side = if i == 1 then "Right" else "Left"
		local from = Gun.muzzle(side, root)
		local direction = aim(from)
		local spread = math.rad(Config.Draco.Spread)
		local wobble = CFrame.Angles((math.random() - 0.5) * 2 * spread, (math.random() - 0.5) * 2 * spread, 0)
		direction = (CFrame.lookAt(from, from + direction) * wobble).LookVector
		Gun.fired(side, from, direction, root)
		local part = table.remove(spareBullets) or makePart("Bullet", Enum.PartType.Block, Vector3.new(0.24, 0.24, 7), LASER, Enum.Material.Neon)
		part.Color = if gold then Color3.fromRGB(255, 176, 40) else Color3.fromRGB(255, 240, 160)
		part.Transparency = 0.1
		part.CFrame = CFrame.lookAt(from + direction * 3, from + direction * 4)
		table.insert(bullets, { part = part, position = from, velocity = direction * Config.Draco.Speed, dies = clock + 0.7 })
	end
	if rounds <= 0 then
		reloadUntil = clock + Config.Draco.ReloadSeconds
		Feedback.play("Reload")
	end
end

local function stepGun(root: BasePart)
	local full = Powers.magazine(stage)
	if reloadUntil > 0 then
		if clock < reloadUntil then
			return
		end
		reloadUntil = 0
		rounds = full
	elseif rounds < full and not firing and clock - lastShot > Config.Draco.IdleReload then
		reloadUntil = clock + Config.Draco.ReloadSeconds
		Feedback.play("Reload")
		return
	end
	if firing and has("Draco") and stage < FINISH and not novaAt and clock - lastShot >= Config.Draco.Interval then
		pull(root)
	end
end

local function stepBullets(delta: number, root: BasePart, bossBeaten: RemoteEvent)
	for i = #bullets, 1, -1 do
		local bullet = bullets[i]
		-- How close it comes to him on this frame's stretch of the way.
		local stretch = bullet.velocity * delta
		local hit = false
		if Villain.shown and health > 0 then
			local along = math.clamp((Villain.position - bullet.position):Dot(stretch) / math.max(stretch:Dot(stretch), 1e-6), 0, 1)
			hit = (bullet.position + stretch * along - Villain.position).Magnitude < Config.Villain.HitRadius
		end
		bullet.position += stretch
		if hit or clock > bullet.dies then
			bullet.part.Transparency = 1
			table.remove(bullets, i)
			table.insert(spareBullets, bullet.part)
			if hit and open() then
				if has("Nova") then
					charge = math.min(1, charge + 1 / perk("NovaShots", Config.Draco.NovaShots))
				end
				hurtVillain(Powers.damage(stage), root.Position, bossBeaten)
			end
		else
			bullet.part.CFrame = CFrame.lookAt(bullet.position, bullet.position + bullet.velocity)
		end
	end
end

--------------------------------------------------------------------- Nova Burst

function Fight.nova()
	if Fight.paused or not has("Nova") or stage >= FINISH or charge < 1 or novaAt or not open() or not Runner.root() then
		return
	end
	charge = 0
	novaAt = real + 0.55
	safeUntil = clock + 2
	Feedback.play("Charge")
	Flair.slow(0.55, 0.08)
	Flair.speedLines(1.1)
	if has("Katana") then
		Flair.nameCard("NOVA SLASH", "One clean cut", Color3.fromRGB(255, 176, 206), 0.5)
	else
		Flair.nameCard("NOVA BURST", "Unleashed", Color3.fromRGB(214, 150, 255), 0.5)
	end
end

local function stepNova(root: BasePart, bossBeaten: RemoteEvent)
	if novaAt and real >= novaAt then
		novaAt = nil
		if open() then
			local from, to = root.Position + Vector3.new(0, 1, 0), Villain.position
			local length = (to - from).Magnitude
			beam.Size = Vector3.new(length, 5, 5)
			beam.CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
			beamUntil = real + 0.4
			clearLasers()
			Feedback.play("Kablam")
			Flair.impactFrame()
			Flair.shake(1.4)
			Flair.punch(20)
			Flair.ring(from, BOUNCED, 26)
			Flair.ring(from:Lerp(to, 0.5), Color3.fromRGB(214, 150, 255), 18, to - from)
			Flair.boom(to, 18, if has("Katana") then "SLASH!!" else "KABLAM!!")
			if has("Katana") then
				-- Two crossing arcs, like ink off a brush.
				for _, lean in { -1, 1 } do
					Flair.ring(to, Color3.fromRGB(255, 176, 206), 34, Vector3.new(lean, 0.6, 0.2))
				end
			end
			hurtVillain(math.ceil(fullHealth * (if boss then (if has("Katana") then Config.Draco.SlashShare else Config.Draco.NovaShare) else 1)), from, bossBeaten)
		end
	end
	local left = (beamUntil - real) / 0.4
	beam.Transparency = if left > 0 then 1 - 0.95 * left else 1
end

------------------------------------------------------------------------ shield

function Fight.shield()
	if Fight.paused or not has("Shield") or stage >= FINISH or clock < shieldReady or not Runner.root() then
		return
	end
	shieldUntil = clock + perk("ShieldSeconds", Config.Villain.ShieldSeconds)
	shieldReady = shieldUntil + perk("ShieldRecharge", Config.Villain.ShieldRecharge)
	Feedback.play("Shield")
end

------------------------------------------------------------------------ lasers

local function addLaser(from: Vector3, direction: Vector3, speed: number, wide: boolean)
	local size = if wide then Vector3.new(30, 1.1, 1) else Vector3.new(0.7, 0.7, 5)
	local part = table.remove(spareLasers) or makePart("Laser", Enum.PartType.Block, size, LASER, Enum.Material.Neon)
	part.Size = size
	part.Color = LASER
	part.Transparency = 0
	part.CFrame = CFrame.lookAt(from, from + direction)
	table.insert(lasers, { part = part, position = from, velocity = direction * speed, wide = wide, friendly = false, dies = clock + 6 })
end

local function shoot(move: string, yaw: number, root: BasePart)
	if move == "Meteor" then
		return -- those are already on their way down
	end
	Feedback.play("Laser")
	local speed = if boss then boss.LaserSpeed else Config.Villain.LaserSpeed
	if move == "Sweep" and arena then
		-- A long bar at shin height that crosses the whole floor. Jump it.
		sweepSide = -sweepSide
		local floor = arena.Position + Vector3.new(0, arena.Size.X / 2 + 1.2, 0)
		local flat = (Villain.position - floor) * Vector3.new(1, 0, 1)
		local side = flat.Unit
		addLaser(floor + side * 25, -side, 17, true)
		return
	end
	local from = (Villain.muzzle(1) + Villain.muzzle(2)) / 2
	local offset = root.Position - from
	addLaser(from, CFrame.Angles(0, math.rad(yaw), 0):VectorToWorldSpace(offset.Unit), speed, false)
end

local function touches(laser: Laser, root: BasePart, feet: number): boolean
	local low, high = root.Position.Y - feet, root.Position.Y + 1.8
	if laser.wide then
		local near = laser.part.CFrame:PointToObjectSpace(root.Position)
		return math.abs(near.X) < 15 and math.abs(near.Z) < 1 and laser.position.Y + 0.4 > low and laser.position.Y < high
	end
	local along = laser.velocity.Unit
	for step = -2, 2 do
		local point = laser.position + along * step
		local flat = (point - root.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude < 1.2 and point.Y > low - 0.2 and point.Y < high then
			return true
		end
	end
	return false
end

local function stepLasers(delta: number, root: BasePart, feet: number, safe: boolean, fell: RemoteEvent, bossBeaten: RemoteEvent)
	local shielded = clock < shieldUntil
	for i = #lasers, 1, -1 do
		local laser = lasers[i]
		if not laser then
			continue -- a hit just cleared them all
		end
		local done = clock > laser.dies
		if laser.friendly then
			local offset = Villain.position - laser.position
			laser.velocity = if offset.Magnitude > 0.1 then offset.Unit * 70 else laser.velocity
			if offset.Magnitude < Config.Villain.HitRadius then
				done = true
				hurtVillain(Config.Villain.MirrorDamage, root.Position, bossBeaten)
			end
		elseif not laser.wide then
			local wall = workspace:Raycast(laser.position, laser.velocity * delta + laser.velocity.Unit * 2.5, walls)
			done = done or wall ~= nil
			if shielded and (laser.position - root.Position).Magnitude < Config.Villain.ShieldRadius + 1.5 then
				if has("Mirror") and Villain.shown and health > 0 then
					laser.friendly = true
					laser.part.Color = BOUNCED
					laser.dies = clock + 3
					Feedback.play("Reflect")
					Flair.word(laser.position, "PING!", BOUNCED, 7)
				else
					done = true
				end
			end
		elseif arena then
			done = done or ((laser.position - arena.Position) * Vector3.new(1, 0, 1)).Magnitude > 27
		end
		if lasers[i] ~= laser then
			continue
		end
		if not done then
			laser.position += laser.velocity * delta
			laser.part.CFrame = CFrame.lookAt(laser.position, laser.position + laser.velocity)
			if not laser.friendly and not shielded and not safe and touches(laser, root, feet) then
				done = not laser.wide
				hurtPlayer(fell)
			end
		end
		if done and lasers[i] == laser then
			laser.part.Transparency = 1
			table.remove(lasers, i)
			table.insert(spareLasers, laser.part)
		end
	end
end

----------------------------------------------------------------------- meteors

-- Rings light up on the arena floor, then a burning rock lands in each.
local function callMeteors(root: BasePart)
	local ground = arena :: BasePart
	local floor = ground.Position.Y + ground.Size.X / 2
	local reach = (ground:GetAttribute("Radius") :: number) - Config.Villain.MeteorRadius
	local radius = Config.Villain.MeteorRadius
	for i = 1, if angry then 5 else 4 do
		local at = Vector3.new(root.Position.X, floor, root.Position.Z)
		if i > 1 then
			local turn, out = math.random() * 2 * math.pi, math.sqrt(math.random()) * reach
			at = Vector3.new(ground.Position.X + math.cos(turn) * out, floor, ground.Position.Z + math.sin(turn) * out)
		end
		local mark = table.remove(spareMarks) or makePart("MeteorMark", Enum.PartType.Cylinder, Vector3.new(0.2, radius * 2, radius * 2), LASER, Enum.Material.Neon)
		local rock = table.remove(spareRocks) or makePart("Meteor", Enum.PartType.Ball, Vector3.one * 5, Color3.fromRGB(255, 130, 40), Enum.Material.Neon)
		mark.CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
		mark.Transparency = 0.5
		table.insert(meteors, { mark = mark, rock = rock, at = at, lands = clock + Config.Villain.MeteorSeconds + (i - 1) * 0.16 })
	end
end

local function stepMeteors(root: BasePart, feet: number, fell: RemoteEvent)
	for i = #meteors, 1, -1 do
		local meteor = meteors[i]
		if not meteor then
			continue -- a hit just cleared them all
		end
		local left = meteor.lands - clock
		if left > 0 then
			local share = 1 - left / Config.Villain.MeteorSeconds
			meteor.mark.Transparency = math.clamp(0.7 - share * 0.5, 0, 1)
			if left < 0.5 then
				meteor.rock.Transparency = 0
				meteor.rock.CFrame = CFrame.new(meteor.at + Vector3.new(left * 60, left * 150, 0))
			end
			continue
		end
		meteor.mark.Transparency, meteor.rock.Transparency = 1, 1
		table.remove(meteors, i)
		table.insert(spareMarks, meteor.mark)
		table.insert(spareRocks, meteor.rock)
		Feedback.play("Boom")
		Flair.boom(meteor.at + Vector3.new(0, 1.5, 0), 9)
		Flair.shake(0.6)
		local offset = root.Position - Vector3.new(0, feet, 0) - meteor.at
		if (offset * Vector3.new(1, 0, 1)).Magnitude < Config.Villain.MeteorRadius and offset.Y < 6 then
			hurtPlayer(fell)
		end
	end
end

----------------------------------------------------------------- Mr. Grumbley

local function plan(root: BasePart)
	local settings = Config.Villain
	if boss then
		moveIndex = moveIndex % #boss.Moves + 1
		local move = boss.Moves[moveIndex]
		local at = clock + settings.ChargeSeconds
		if move == "Fan" then
			for _, yaw in { -13, 0, 13 } do
				table.insert(shots, { at = at, move = move, yaw = yaw })
			end
		elseif move == "Burst" then
			for i = 0, 2 do
				table.insert(shots, { at = at + i * 0.4, move = move, yaw = 0 })
			end
		else
			table.insert(shots, { at = at, move = move, yaw = 0 })
			if move == "Meteor" and arena then
				callMeteors(root)
			end
		end
		nextMove = clock + boss.Gap * (if angry then 0.75 else 1)
	else
		table.insert(shots, { at = clock + settings.ChargeSeconds, move = "Shot", yaw = 0 })
		local zone = Runner.pad(stage):GetAttribute("Zone") :: number
		nextMove = clock + settings.Gaps[zone]
		Talk.villain("Shoot")
	end
end

local function flightPath(root: BasePart, pad: BasePart): (Vector3, number)
	if boss and arena then
		if clock > turnAt then
			turnAt = clock + 5 + math.random() * 4
			orbitWay = -orbitWay
		end
		local height = 13 + 3 * math.sin(clock * 0.9)
		return arena.Position + Vector3.new(math.cos(orbit) * 36, height, math.sin(orbit) * 36), 2.5
	end
	-- Weave about ahead of the player, up the course.
	local look, right = pad.CFrame.LookVector, pad.CFrame.RightVector
	local side = math.sin(clock * 0.55) * 24
	return root.Position + look * (34 + 7 * math.sin(clock * 0.37)) + right * side + Vector3.new(0, 11 + 3 * math.sin(clock * 0.9), 0), 1.6
end

function Fight.step(delta: number, fell: RemoteEvent, bossBeaten: RemoteEvent)
	if Fight.paused then
		return
	end
	real += delta
	delta *= Flair.rate()
	clock += delta
	local root, feet = Runner.root()
	if not root then
		return
	end
	local pad = Runner.pad(stage)
	local offset = root.Position - pad.Position
	local safe = (offset * Vector3.new(1, 0, 1)).Magnitude < Config.CheckpointRadius and math.abs(offset.Y) < Config.CheckpointHeight

	-- The server opens the bridge. Ask again if the message went missing.
	if beaten and player:GetAttribute("Beaten") ~= stage and os.clock() - toldServer > 1.5 then
		toldServer = os.clock()
		bossBeaten:FireServer()
	end

	-- Stepping into the arena starts the fight. Going back to the checkpoint,
	-- where he cannot shoot, pauses it, so he cannot be beaten from there.
	if engaged and safe then
		engaged = false
		clearLasers()
		showBoss()
	end
	if boss and arena and not beaten and not engaged then
		local inside = (root.Position - arena.Position) * Vector3.new(1, 0, 1)
		if inside.Magnitude < (arena:GetAttribute("Radius") :: number) - 1 and math.abs(root.Position.Y - arena.Position.Y) < 14 then
			engaged = true
			nextMove = clock + Config.Villain.FirstShotDelay
			showBoss()
			if health == fullHealth then
				Feedback.play("Whoosh")
				Flair.nameCard(string.upper(boss.Name), boss.Title, LASER, 1.6)
				Hud.announce("Beat him to open the bridge", Color3.fromRGB(255, 209, 82), 3.5)
				Talk.villain("Meet", true)
			end
		end
	end

	-- Where he is, and whether he is around at all.
	local falling = clock < fallingUntil
	local gone = clock < goneUntil
	local present = stage >= Config.Villain.FirstStage and stage < FINISH and not (beaten and not falling) and not (gone and clock > goneUntil - Config.Villain.GoneSeconds + 3)
	if present and not Villain.shown then
		health = if boss then health else fullHealth
		Villain.show(true)
		Villain.place(root.Position + pad.CFrame.LookVector * 150 + Vector3.new(0, 60, 0))
	elseif not present then
		Villain.show(false)
	end
	if present then
		if boss then
			orbit += orbitWay * boss.Orbit * (if health <= fullHealth / 2 then 1.35 else 1) * delta
		end
		local target, haste = flightPath(root, pad)
		local tumble = 0
		if falling then
			target, haste = Villain.position + Vector3.new(0, -45, 0) + Villain.velocity * 0.4, 1.4
			tumble = 4 - (fallingUntil - clock)
			if clock >= nextBlast and tumble < 2.5 then
				-- One more bang, and then another.
				nextBlast = clock + 0.32
				Feedback.play("Boom")
				Flair.boom(Villain.position, 8 + tumble * 4, if tumble > 1.9 then "BOOM!" else nil)
				Flair.shake(0.8)
			end
		elseif gone then
			target, haste = Villain.position + pad.CFrame.LookVector * 80 + Vector3.new(0, 50, 0), 1.2
		end

		local ready = not falling and not gone and health > 0 and not safe and (not boss or engaged)
		if not ready then
			nextMove = math.max(nextMove, clock + 1)
			table.clear(shots)
		elseif clock >= nextMove then
			plan(root)
		end
		local glow = 0
		for i = #shots, 1, -1 do
			local shot = shots[i]
			glow = math.max(glow, 1 - math.max(0, shot.at - clock) / Config.Villain.ChargeSeconds)
			if clock >= shot.at then
				table.remove(shots, i)
				shoot(shot.move, shot.yaw, root)
			end
		end
		Villain.fly(target, root.Position, math.clamp(glow, 0, 1), clock, real, delta, haste, tumble)
	end

	stepGun(root)
	stepBullets(delta, root, bossBeaten)
	stepNova(root, bossBeaten)
	stepMeteors(root, feet, fell)
	stepLasers(delta, root, feet, safe, fell, bossBeaten)

	local shielded = clock < shieldUntil
	bubble.Transparency = if shielded then 0 else 1
	if shielded then
		bubble.CFrame = CFrame.new(root.Position)
	end
	if has("Draco") then
		Hud.setPromptText("Fire", if reloadUntil > 0 then "Reloading" else string.format("Fire  %d", rounds))
	end
	if has("Nova") then
		Hud.setPromptText("Nova", if charge >= 1 then "NOVA READY" else string.format("Nova  %d%%", math.floor(charge * 100)))
	end
	if has("Shield") then
		Hud.setPromptText("Shield", if shielded then "Shield up" elseif clock < shieldReady then string.format("Shield in %d", math.ceil(shieldReady - clock)) else "Shield")
	end

	-- A nudge at the edge of the screen when he is out of sight.
	local pointer = 0
	if present and not falling and not gone and has("Draco") and (engaged or not boss) then
		local seen = workspace.CurrentCamera.CFrame:PointToObjectSpace(Villain.position)
		if math.abs(math.atan2(seen.X, -seen.Z)) > math.rad(48) then
			pointer = if seen.X > 0 then 1 else -1
		end
	end
	Hud.point(pointer)
end

return Fight
