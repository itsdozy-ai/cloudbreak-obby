--!native
-- Draws a skater and the board from a pose: the detailed pieces when they are here, plain rounded ones until then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local rig = require(ReplicatedStorage.Logic.core.rig)
local K = require(ReplicatedStorage.Shared.Scale)
local whole = require(ReplicatedStorage.Shared.Whole)
local Body = {}
local COUNT, REST, BONES, PARENT = rig.COUNT, rig.REST, rig.BONES, rig.PARENT
local home = table.create(COUNT) -- takes a place in the standing model to a place on its bone
for i = 0, COUNT - 1 do home[i] = CFrame.new(-REST[i][0] * K, -REST[i][1] * K, -REST[i][2] * K) end
local WHEELS = { { 0.082, 0.18 }, { -0.082, 0.18 }, { 0.082, -0.18 }, { -0.082, -0.18 } }

local SKIN, TEE, JEANS, SHOE, HAIR, WHITE, MINT = Color3.fromRGB(214, 164, 132), Color3.fromRGB(28, 29, 31), Color3.fromRGB(126, 158, 194), Color3.fromRGB(30, 30, 32), Color3.fromRGB(20, 17, 16), Color3.fromRGB(236, 236, 232), Color3.fromRGB(98, 214, 165)
local function maker(folder, list) return function(bone, shape, size, cf, color, material) local p = Instance.new("Part"); p.Shape, p.Size, p.Color, p.Material = Enum.PartType[shape], size * K, color, material or Enum.Material.SmoothPlastic; p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth; p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false; p.Parent = folder; table.insert(list, { part = p, bone = bone, at = CFrame.new(cf.Position * K) * cf.Rotation }); return p end end
local function plain(folder)
	local list = {}; local put = maker(folder, list)
	local function v(b) return Vector3.new(REST[b][0], REST[b][1], REST[b][2]) end
	local function limb(bone, a, b, r, color) local d = b - a; local cf = CFrame.lookAt((a + b) / 2, b, if math.abs(d.Unit.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0); put(bone, "Cylinder", Vector3.new(d.Magnitude, r * 2, r * 2), cf, color); put(bone, "Ball", Vector3.one * r * 2, CFrame.new(a), color); put(bone, "Ball", Vector3.one * r * 2, CFrame.new(b), color) end
	local B = rig.B
	put(B.hips, "Ball", Vector3.one * 0.31, CFrame.new(0, 0.99, 0), JEANS); limb(B.spine, v(B.spine), Vector3.new(0, 1.24, -0.01), 0.155, TEE); limb(B.chest, Vector3.new(-0.10, 1.36, -0.01), Vector3.new(0.10, 1.36, -0.01), 0.15, TEE); limb(B.neck, v(B.neck), Vector3.new(0, 1.62, 0), 0.055, SKIN)
	put(B.head, "Ball", Vector3.one * 0.215, CFrame.new(0, 1.70, 0.02), SKIN); put(B.head, "Ball", Vector3.one * 0.19, CFrame.new(0, 1.655, 0.03), SKIN)
	for i = 0, 13 do local a = i * 2.399; local h = i / 13; local r = 0.095 * math.sqrt(1 - h * h * 0.8); put(B.head, "Ball", Vector3.one * 0.115, CFrame.new(math.cos(a) * r, 1.735 + h * 0.09, -0.012 + math.sin(a) * r * 0.95), HAIR, Enum.Material.Fabric) end
	for _, s in { 1, -1 } do
		put(B.head, "Cylinder", Vector3.new(0.05, 0.095, 0.095), CFrame.new(0.122 * s, 1.70, 0), WHITE); put(B.head, "Cylinder", Vector3.new(0.012, 0.06, 0.06), CFrame.new(0.152 * s, 1.70, 0), MINT)
		put(B.head, "Ball", Vector3.one * 0.024, CFrame.new(0.036 * s, 1.708, 0.118), HAIR)
		local L = if s > 0 then "L" else "R"
		limb(B["arm" .. L], v(B["arm" .. L]), v(B["fore" .. L]), 0.052, SKIN); limb(B["arm" .. L], v(B["arm" .. L]), v(B["arm" .. L]):Lerp(v(B["fore" .. L]), 0.55), 0.078, TEE); limb(B["fore" .. L], v(B["fore" .. L]), v(B["hand" .. L]), 0.04, SKIN); limb(B["hand" .. L], v(B["hand" .. L]), v(B["fingers" .. L]), 0.036, SKIN)
		limb(B["thigh" .. L], v(B["thigh" .. L]), v(B["shin" .. L]), 0.092, JEANS); limb(B["shin" .. L], v(B["shin" .. L]), Vector3.new(0.110 * s, 0.13, -0.015), 0.074, JEANS); limb(B["foot" .. L], Vector3.new(0.11 * s, 0.045, -0.06), Vector3.new(0.125 * s, 0.04, 0.10), 0.045, SHOE); limb(B["toe" .. L], Vector3.new(0.125 * s, 0.037, 0.11), Vector3.new(0.128 * s, 0.035, 0.15), 0.036, WHITE)
	end
	for i = 0, 10 do local a = math.pi * i / 10; put(B.head, "Ball", Vector3.one * 0.026, CFrame.new(math.cos(a) * 0.135, 1.72 + math.sin(a) * 0.145, 0), WHITE) end
	return list
end
local function fine(folder, source)
	local list, at = {}, {}; for i = 0, COUNT - 1 do at[BONES[i]] = i end
	for _, item in source:GetChildren() do if item:IsA("BasePart") then local p = item:Clone(); local bone = p:GetAttribute("Bone"); p.Parent = folder; table.insert(list, { part = p, bone = if at[bone] ~= nil then at[bone] else bone, at = item.CFrame, lid = p:GetAttribute("Lid"), smile = p:GetAttribute("Smile") }) end end
	return list
end

-- ---------------------------------------------------------------- the board
local Decks = require(ReplicatedStorage.Shared.Decks); Body.list = Decks
local SHEEN = { neon = Enum.Material.Neon, ice = Enum.Material.Ice, metal = Enum.Material.Metal, chrome = Enum.Material.Metal }
function Body.deck(id) for i, d in Decks do if d.id == id then return d, i end end return Decks[1], 1 end
local function colours(list) local q = {}; for i, c in list do q[i] = ColorSequenceKeypoint.new(if #list > 1 then (i - 1) / (#list - 1) else 0, Color3.fromHex(c)) end if #q == 1 then q[2] = ColorSequenceKeypoint.new(1, q[1].Value) end return ColorSequence.new(q) end
--- The pieces of one board, into a folder: { part, bone, at }. Also for the pictures in the menu.
function Body.board(design, folder)
	local list, source = {}, ReplicatedStorage:FindFirstChild("Boards"); if not whole("Boards", source) then source = nil end
	local wheel, truck = Color3.fromHex(design.wheel), Color3.fromHex(design.truck)
	if source and source:FindFirstChild("deck_" .. design.id) then
		for _, name in { "deck_" .. design.id, "truck", "wheel1", "wheel2", "wheel3", "wheel4" } do
			local item = source:FindFirstChild(name); if not item then continue end
			local p = item:Clone(); if name == "truck" then p.Color, p.Material, p.Reflectance = truck, Enum.Material.Metal, if design.metal then 0.35 else 0.05 elseif string.sub(name, 1, 5) == "wheel" then p.Color, p.Material = wheel, SHEEN[design.wheelLook or ""] or Enum.Material.SmoothPlastic end
			p.Parent = folder; table.insert(list, { part = p, bone = p:GetAttribute("Bone"), at = item.CFrame })
		end
		return list
	end
	local put, GRIP = maker(folder, list), if design.need == 0 then Color3.fromRGB(34, 34, 36) else wheel:Lerp(Color3.fromRGB(20, 20, 24), 0.8)
	put("board0", "Block", Vector3.new(0.205, 0.012, 0.50), CFrame.new(0, 0.099, 0), GRIP); for _, s in { 1, -1 } do put("board0", "Block", Vector3.new(0.195, 0.012, 0.155), CFrame.new(0, 0.124, 0.32 * s) * CFrame.Angles(-0.36 * s, 0, 0), GRIP); put("board0", "Cylinder", Vector3.new(0.13, 0.02, 0.02), CFrame.new(0, 0.03, 0.18 * s), truck, Enum.Material.Metal); put("board0", "Block", Vector3.new(0.05, 0.05, 0.06), CFrame.new(0, 0.062, 0.18 * s), truck, Enum.Material.Metal) end
	for i, w in WHEELS do put("board" .. i, "Cylinder", Vector3.new(0.032, 0.054, 0.054), CFrame.new(w[1], 0.027, w[2]), wheel, SHEEN[design.wheelLook or ""]) end
	return list
end
--- The light under a board and the streak behind it.
local function shine(design, folder)
	if not (design.trail or design.glow) then return nil end
	local p = Instance.new("Part"); p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "Shine", Vector3.one * 0.1, 1, true, false, false, false, false
	if design.glow then local l = Instance.new("PointLight"); l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex(design.glow), 9, 1.6, false; l.Parent = p end
	local trail; if design.trail then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment"); a.Position, b.Position = Vector3.new(0.085, 0.075, 0) * K, Vector3.new(-0.085, 0.075, 0) * K; a.Parent, b.Parent = p, p
		trail = Instance.new("Trail"); trail.Attachment0, trail.Attachment1, trail.Color, trail.Lifetime, trail.MinLength, trail.LightEmission, trail.LightInfluence, trail.FaceCamera, trail.Enabled = a, b, colours(design.trail), 0.45, 0.06, if design.glow then 0.8 else 0.35, 0, false, false
		trail.Transparency, trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.35) }); trail.Parent = p
	end
	p.Parent = folder; return { part = p, bone = "board0", at = CFrame.new(), trail = trail }
end

function Body.new(name)
	local folder = Instance.new("Folder"); folder.Name = name; folder.Parent = Workspace
	local person, wood, all, detailed, parts, places, turned, shut, blink = plain(folder), {}, {}, false, {}, {}, 0, 0, 0
	local design, real, light, at0 = nil, false, nil, nil
	local function sort() table.clear(all); for _, l in { person, wood } do for _, e in l do table.insert(all, e) end end if light then table.insert(all, light) end table.clear(parts); for i, e in all do parts[i] = e.part end table.clear(places) end
	local me = { folder = folder }
	local bones, boards = table.create(COUNT), {}
	function me.dress()
		if detailed then return end
		local source = ReplicatedStorage:FindFirstChild("Skater")
		if not whole("Skater", source) then return end
		for _, e in person do e.part:Destroy() end
		person, detailed = fine(folder, source), true; sort()
	end
	--- Puts another board under his feet. Without an id: the same one, in detail if that has come in since.
	function me.ride(id)
		local now = whole("Boards", ReplicatedStorage:FindFirstChild("Boards")); if (id == nil or design and design.id == id) and design and real == now then return end
		design = Body.deck(id or design and design.id); real = now
		for _, e in wood do e.part:Destroy() end if light then light.part:Destroy() end wood, light = Body.board(design, folder), shine(design, folder); sort()
	end
	--- The streak shows only when he is going somewhere.
	function me.streak(on) local t = light and light.trail; if t and t.Enabled ~= on then t.Enabled = on end end
	--- 0: his usual face, 1: a full smile.
	local grin = 0
	function me.smile(k) local g = math.clamp(math.round(k * 3), 0, 3); if g ~= grin then grin = g; for _, e in person do if e.smile then e.part.Transparency = if e.smile == g then 0 else 1 end end end end
	me.ride("dozy")
	--- pose: as in the logic (metres). wheel: how far the wheels have rolled. eyes: 1 when shut.
	function me.set(pose, wheel, eyes)
		me.dress(); me.ride()
		for i = 0, COUNT - 1 do local p, q = pose.p[i], pose.q[i]; bones[i] = CFrame.new(p[0] * K, p[1] * K, p[2] * K, q[0], q[1], q[2], q[3]) * home[i] end
		local p, q = pose.board.p, pose.board.q; local board = CFrame.new(p[0] * K, p[1] * K, p[2] * K, q[0], q[1], q[2], q[3]); boards.board0 = board; turned = wheel / 0.027
		for i, w in WHEELS do local c = Vector3.new(w[1], 0.027, w[2]) * K; boards["board" .. i] = board * CFrame.new(c) * CFrame.Angles(turned, 0, 0) * CFrame.new(-c) end
		for i, e in all do places[i] = (if type(e.bone) == "number" then bones[e.bone] else boards[e.bone]) * e.at end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		if light and light.trail and at0 and (board.Position - at0).Magnitude > 3 * K then light.trail:Clear() end at0 = board.Position -- no streak across the park after a jump to another place
		-- Eyelids: shut in a hard knock, and a blink now and then. Lid 1 is half way down, lid 2 all the way.
		local now = os.clock(); if now > blink + 0.2 then blink = now + 1.5 + math.random() * 4 end
		local since = now - blink; local lid = if eyes > 0.5 or since > 0.05 and since < 0.13 then 2 elseif since >= 0 and since <= 0.18 then 1 else 0
		if lid ~= shut then shut = lid; for _, e in person do if e.lid and e.lid > 0 then e.part.Transparency = if e.lid == lid then 0 else 1 end end end
	end
	function me.gone() folder:Destroy() end
	return me
end

-- ---------------------------------------------------------------- poses over the network: places to 2 mm around the hips, turns as four small numbers
local SIZE = 12 + (COUNT + 1) * 14
--- map and deck: their numbers in the lists of maps and boards.
function Body.pack(pose, wheel, map, deck)
	local b = buffer.create(SIZE + 6); buffer.writeu8(b, SIZE + 4, map or 1); buffer.writeu8(b, SIZE + 5, deck or 1); local h = pose.p[0]; for i = 0, 2 do buffer.writef32(b, i * 4, h[i]) end
	local function put(at, p, q) for i = 0, 2 do buffer.writei16(b, at + i * 2, math.clamp(math.round((p[i] - h[i]) * 500), -32767, 32767)) end for i = 0, 3 do buffer.writei16(b, at + 6 + i * 2, math.clamp(math.round(q[i] * 32767), -32767, 32767)) end end
	for i = 0, COUNT - 1 do put(12 + i * 14, pose.p[i], pose.q[i]) end put(12 + COUNT * 14, pose.board.p, pose.board.q); buffer.writef32(b, SIZE, wheel); return b
end
--- Gives back nothing for a pose that is not one: it comes from somebody else's machine.
function Body.unpack(b)
	if buffer.len(b) ~= SIZE + 6 then return nil end
	local h, wheel, fine = { buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8) }, buffer.readf32(b, SIZE), true
	for i = 1, 3 do if not (math.abs(h[i]) < 2000) then return nil end end if not (math.abs(wheel) < 1e5) then return nil end -- also when it is not a number
	local function get(at) local p, q = {}, {}; for i = 0, 2 do p[i] = h[i + 1] + buffer.readi16(b, at + i * 2) / 500 end for i = 0, 3 do q[i] = buffer.readi16(b, at + 6 + i * 2) / 32767 end if q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3] < 0.5 then fine = false end return p, q end
	local pose = { p = {}, q = {}, board = {} }; for i = 0, COUNT - 1 do pose.p[i], pose.q[i] = get(12 + i * 14) end pose.board.p, pose.board.q = get(12 + COUNT * 14); if not fine then return nil end return pose, wheel, buffer.readu8(b, SIZE + 4), buffer.readu8(b, SIZE + 5)
end
--- Moves a pose a part of the way to another.
function Body.near(a, b, k)
	local function go(p, q, p2, q2) for i = 0, 2 do p[i] += (p2[i] - p[i]) * k end local d = q[0] * q2[0] + q[1] * q2[1] + q[2] * q2[2] + q[3] * q2[3]; local s = if d < 0 then -1 else 1; local l = 0; for i = 0, 3 do q[i] += (q2[i] * s - q[i]) * k; l += q[i] * q[i] end l = math.sqrt(l); for i = 0, 3 do q[i] /= l end end
	for i = 0, COUNT - 1 do go(a.p[i], a.q[i], b.p[i], b.q[i]) end go(a.board.p, a.board.q, b.board.p, b.board.q)
end
return Body
