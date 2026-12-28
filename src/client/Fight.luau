--!strict
-- Everything between the player and the squirrel: hearts, lasers, acorns, the
-- shield and the boss fights. It runs on the player's own device, like the rest
-- of the course, so each player has their own squirrel and never waits a turn.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Powers = require(ReplicatedStorage.Shared.Powers)
local Feedback = require(script.Parent.Feedback)
local Hud = require(script.Parent.Hud)
local Runner = require(script.Parent.Runner)
local Squirrel = require(script.Parent.Squirrel)

local Fight = {}
Fight.paused = false -- true while a menu is open

local player = Players.LocalPlayer
local FINISH = Config.StageCount + 1
local LASER = Color3.fromRGB(255, 62, 36)
local BOUNCED = Color3.fromRGB(96, 240, 230)

type Laser = { part: BasePart, position: Vector3, velocity: Vector3, wide: boolean, friendly: boolean, dies: number }
type Acorn = { nut: BasePart, cap: BasePart, position: Vector3, velocity: Vector3, dies: number }

local stage = 1
local boss: Config.Boss? = nil
local arena: BasePart? = nil
local hearts = Config.Squirrel.Hearts
local safeUntil = 0 -- nothing hurts before this
local clock = 0 -- counts only while not paused, so menus freeze the fight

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

local lasers: { Laser } = {}
local spareLasers: { BasePart } = {}
local acorns: { Acorn } = {}
local spareAcorns: { Acorn } = {}
local firing = false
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
	bubble = makePart("Bubble", Enum.PartType.Ball, Vector3.one * Config.Squirrel.ShieldRadius * 2, BOUNCED, Enum.Material.ForceField)
	local map = workspace:WaitForChild("Map")
	walls.FilterType = Enum.RaycastFilterType.Include
	walls.FilterDescendantsInstances = { map.Stages, map.Checkpoints }
	walls.RespectCanCollide = true
	Squirrel.start()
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
	goneUntil = if beaten then clock + Config.Squirrel.GoneSeconds else 0
	fallingUntil = 0
	hearts = Config.Squirrel.Hearts
	fullHealth = if boss then boss.Hits else Config.Squirrel.ChaseHits
	health = fullHealth
	engaged, beaten, firing = false, false, false
	moveIndex, shieldUntil = 0, 0
	shieldReady = clock
	nextMove = clock + Config.Squirrel.FirstShotDelay
	clearLasers()
	Hud.setHearts(if new >= Config.Squirrel.FirstStage and new < FINISH then hearts else nil)
	Hud.setPrompt("Fire", has("Blaster") and new < FINISH)
	Hud.setPrompt("Shield", has("Shield") and new < FINISH)
	showBoss()
end

-- Called every time the player is put back on the checkpoint.
function Fight.onRespawn()
	hearts = Config.Squirrel.Hearts
	safeUntil = clock + 1
	shieldUntil = 0
	nextMove = math.max(nextMove, clock + Config.Squirrel.FirstShotDelay)
	clearLasers()
	if boss and not beaten then
		-- He gets his breath back, but most of the damage stays done.
		health = math.min(fullHealth, health + math.ceil(fullHealth * Config.Squirrel.BossHeal))
	end
	engaged = false
	if stage >= Config.Squirrel.FirstStage and stage < FINISH then
		Hud.setHearts(hearts)
	end
	showBoss()
end

----------------------------------------------------------------- hurting things

local function hurtPlayer(fell: RemoteEvent)
	if clock < safeUntil or clock < shieldUntil then
		return
	end
	hearts -= 1
	safeUntil = clock + Config.Squirrel.MercySeconds
	Hud.setHearts(math.max(hearts, 0))
	if hearts <= 0 then
		Runner.fail(fell)
	else
		Feedback.play("Hurt")
		Hud.hurt()
	end
end

local function hurtSquirrel(amount: number, bossBeaten: RemoteEvent)
	if health <= 0 or clock < goneUntil or (boss and not engaged) then
		return
	end
	health = math.max(0, health - amount)
	Squirrel.flash(clock)
	Feedback.play("Hit")
	showBoss()
	if health > 0 then
		return
	end
	clearLasers()
	Squirrel.smoking(true)
	Feedback.play("Down")
	if boss then
		beaten, engaged = true, false
		fallingUntil = clock + 2.5
		toldServer = os.clock()
		bossBeaten:FireServer()
		showBoss()
		onBeaten()
	else
		goneUntil = clock + Config.Squirrel.GoneSeconds
	end
end

------------------------------------------------------------------------ acorns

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
	if Squirrel.shown and health > 0 then
		local offset = Squirrel.position - origin
		if offset.Magnitude > 1 and offset.Unit:Dot(look) > math.cos(math.rad(Config.Squirrel.AimHelp)) then
			-- Close enough: aim where he is about to be.
			local time = (Squirrel.position - from).Magnitude / Config.Squirrel.AcornSpeed
			return (Squirrel.position + Squirrel.velocity * time - from).Unit
		end
	end
	return (origin + look * 140 - from).Unit
end

local function throw(root: BasePart)
	lastShot = clock
	Feedback.play("Shoot")
	local from = root.Position + Vector3.new(0, 1.6, 0)
	local direction = aim(from)
	for i = 1, Powers.acorns(stage) do
		local yaw = math.rad(({ 0, -3.5, 3.5 })[i])
		local acorn = table.remove(spareAcorns)
		if not acorn then
			acorn = {
				nut = makePart("Acorn", Enum.PartType.Ball, Vector3.one * 1.3, Color3.fromRGB(196, 130, 62), Enum.Material.SmoothPlastic),
				cap = makePart("AcornCap", Enum.PartType.Cylinder, Vector3.new(0.7, 1.4, 1.4), Color3.fromRGB(98, 62, 36), Enum.Material.Wood),
				position = from,
				velocity = direction,
				dies = 0,
			}
		end
		local new = acorn :: Acorn
		new.position = from
		new.velocity = CFrame.Angles(0, yaw, 0):VectorToWorldSpace(direction) * Config.Squirrel.AcornSpeed
		new.dies = clock + 1.6
		new.nut.Transparency, new.cap.Transparency = 0, 0
		table.insert(acorns, new)
	end
end

local function stepAcorns(delta: number, bossBeaten: RemoteEvent)
	for i = #acorns, 1, -1 do
		local acorn = acorns[i]
		acorn.position += acorn.velocity * delta
		local hit = Squirrel.shown and health > 0 and (acorn.position - Squirrel.position).Magnitude < Config.Squirrel.HitRadius
		if hit or clock > acorn.dies then
			acorn.nut.Transparency, acorn.cap.Transparency = 1, 1
			table.remove(acorns, i)
			table.insert(spareAcorns, acorn)
			if hit then
				hurtSquirrel(1, bossBeaten)
			end
		else
			local spin = CFrame.lookAt(acorn.position, acorn.position + acorn.velocity) * CFrame.Angles(clock * 14, 0, 0)
			acorn.nut.CFrame = spin
			acorn.cap.CFrame = spin * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
end

------------------------------------------------------------------------ shield

function Fight.shield()
	if Fight.paused or not has("Shield") or stage >= FINISH or clock < shieldReady or not Runner.root() then
		return
	end
	shieldUntil = clock + Config.Squirrel.ShieldSeconds
	shieldReady = shieldUntil + Config.Squirrel.ShieldRecharge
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
	Feedback.play("Laser")
	local speed = if boss then boss.LaserSpeed else Config.Squirrel.LaserSpeed
	if move == "Sweep" and arena then
		-- A long bar at shin height that crosses the whole floor. Jump it.
		sweepSide = -sweepSide
		local floor = arena.Position + Vector3.new(0, arena.Size.X / 2 + 1.2, 0)
		local flat = (Squirrel.position - floor) * Vector3.new(1, 0, 1)
		local side = flat.Unit
		addLaser(floor + side * 25, -side, 17, true)
		return
	end
	local from = (Squirrel.muzzle(1) + Squirrel.muzzle(2)) / 2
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
			local offset = Squirrel.position - laser.position
			laser.velocity = if offset.Magnitude > 0.1 then offset.Unit * 70 else laser.velocity
			if offset.Magnitude < Config.Squirrel.HitRadius then
				done = true
				hurtSquirrel(Config.Squirrel.MirrorDamage, bossBeaten)
			end
		elseif not laser.wide then
			local wall = workspace:Raycast(laser.position, laser.velocity * delta + laser.velocity.Unit * 2.5, walls)
			done = done or wall ~= nil
			if shielded and (laser.position - root.Position).Magnitude < Config.Squirrel.ShieldRadius + 1.5 then
				if has("Mirror") and Squirrel.shown and health > 0 then
					laser.friendly = true
					laser.part.Color = BOUNCED
					laser.dies = clock + 3
					Feedback.play("Reflect")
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

----------------------------------------------------------------- the squirrel

local function plan()
	local settings = Config.Squirrel
	if boss then
		local angry = health <= fullHealth / 2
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
		end
		nextMove = clock + boss.Gap * (if angry then 0.75 else 1)
	else
		table.insert(shots, { at = clock + settings.ChargeSeconds, move = "Shot", yaw = 0 })
		local zone = Runner.pad(stage):GetAttribute("Zone") :: number
		nextMove = clock + settings.Gaps[zone]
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
			nextMove = clock + Config.Squirrel.FirstShotDelay
			showBoss()
			if health == fullHealth then
				Hud.announce(boss.Name .. "\nBeat him to open the bridge", LASER)
			end
		end
	end

	-- Where he is, and whether he is around at all.
	local falling = clock < fallingUntil
	local gone = clock < goneUntil
	local present = stage >= Config.Squirrel.FirstStage and stage < FINISH and not (beaten and not falling) and not (gone and clock > goneUntil - Config.Squirrel.GoneSeconds + 3)
	if present and not Squirrel.shown then
		health = if boss then health else fullHealth
		Squirrel.show(true)
		Squirrel.place(root.Position + pad.CFrame.LookVector * 150 + Vector3.new(0, 60, 0))
	elseif not present then
		Squirrel.show(false)
	end
	if present then
		if boss then
			orbit += orbitWay * boss.Orbit * (if health <= fullHealth / 2 then 1.35 else 1) * delta
		end
		local target, haste = flightPath(root, pad)
		local tumble = 0
		if falling then
			target, haste = Squirrel.position + Vector3.new(0, -45, 0) + Squirrel.velocity * 0.4, 1.4
			tumble = 2.5 - (fallingUntil - clock)
		elseif gone then
			target, haste = Squirrel.position + pad.CFrame.LookVector * 80 + Vector3.new(0, 50, 0), 1.2
		end

		local ready = not falling and not gone and health > 0 and not safe and (not boss or engaged)
		if not ready then
			nextMove = math.max(nextMove, clock + 1)
			table.clear(shots)
		elseif clock >= nextMove then
			plan()
		end
		local charge = 0
		for i = #shots, 1, -1 do
			local shot = shots[i]
			charge = math.max(charge, 1 - math.max(0, shot.at - clock) / Config.Squirrel.ChargeSeconds)
			if clock >= shot.at then
				table.remove(shots, i)
				shoot(shot.move, shot.yaw, root)
			end
		end
		Squirrel.fly(target, root.Position, math.clamp(charge, 0, 1), clock, delta, haste, tumble)
	end

	if firing and has("Blaster") and stage < FINISH and clock - lastShot >= Config.Squirrel.AcornCooldown then
		throw(root)
	end
	stepAcorns(delta, bossBeaten)
	stepLasers(delta, root, feet, safe, fell, bossBeaten)

	local shielded = clock < shieldUntil
	bubble.Transparency = if shielded then 0 else 1
	if shielded then
		bubble.CFrame = CFrame.new(root.Position)
	end
	if has("Shield") then
		Hud.setPromptText("Shield", if shielded then "Shield up" elseif clock < shieldReady then string.format("Shield in %d", math.ceil(shieldReady - clock)) else "Shield")
	end

	-- A nudge at the edge of the screen when he is out of sight.
	local pointer = 0
	if present and not falling and not gone and has("Blaster") and (engaged or not boss) then
		local seen = workspace.CurrentCamera.CFrame:PointToObjectSpace(Squirrel.position)
		if math.abs(math.atan2(seen.X, -seen.Z)) > math.rad(48) then
			pointer = if seen.X > 0 then 1 else -1
		end
	end
	Hud.point(pointer)
end

return Fight
