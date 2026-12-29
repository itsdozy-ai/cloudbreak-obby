--!native
-- Draws a skater and the board from a pose: the detailed pieces when they are here, plain rounded ones until then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local rig = require(ReplicatedStorage.Logic.core.rig)
local K = require(ReplicatedStorage.Shared.Scale)
local Body = {}
local COUNT, REST, BONES, PARENT = rig.COUNT, rig.REST, rig.BONES, rig.PARENT
local home = table.create(COUNT) -- takes a place in the standing model to a place on its bone
for i = 0, COUNT - 1 do home[i] = CFrame.new(-REST[i][0] * K, -REST[i][1] * K, -REST[i][2] * K) end
local WHEELS = { { 0.082, 0.18 }, { -0.082, 0.18 }, { 0.082, -0.18 }, { -0.082, -0.18 } }

local SKIN, TEE, JEANS, SHOE, HAIR, WHITE, MINT = Color3.fromRGB(214, 164, 132), Color3.fromRGB(28, 29, 31), Color3.fromRGB(126, 158, 194), Color3.fromRGB(30, 30, 32), Color3.fromRGB(20, 17, 16), Color3.fromRGB(236, 236, 232), Color3.fromRGB(98, 214, 165)
local function plain(folder)
	local list = {}
	local function put(bone, shape, size, cf, color, material) local p = Instance.new("Part"); p.Shape, p.Size, p.Color, p.Material = Enum.PartType[shape], size * K, color, material or Enum.Material.SmoothPlastic; p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth; p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false; p.Parent = folder; table.insert(list, { part = p, bone = bone, at = CFrame.new(cf.Position * K) * cf.Rotation }) end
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
	local GRIP = Color3.fromRGB(34, 34, 36)
	put("board0", "Block", Vector3.new(0.205, 0.012, 0.50), CFrame.new(0, 0.099, 0), GRIP); for _, s in { 1, -1 } do put("board0", "Block", Vector3.new(0.195, 0.012, 0.155), CFrame.new(0, 0.124, 0.32 * s) * CFrame.Angles(-0.36 * s, 0, 0), GRIP); put("board0", "Cylinder", Vector3.new(0.13, 0.02, 0.02), CFrame.new(0, 0.03, 0.18 * s), Color3.fromRGB(180, 182, 186), Enum.Material.Metal); put("board0", "Block", Vector3.new(0.05, 0.05, 0.06), CFrame.new(0, 0.062, 0.18 * s), Color3.fromRGB(180, 182, 186), Enum.Material.Metal) end
	for i, w in WHEELS do put("board" .. i, "Cylinder", Vector3.new(0.032, 0.054, 0.054), CFrame.new(w[1], 0.027, w[2]), WHITE) end
	return list
end
local function fine(folder, source)
	local list, at = {}, {}; for i = 0, COUNT - 1 do at[BONES[i]] = i end
	for _, item in source:GetChildren() do if item:IsA("BasePart") then local p = item:Clone(); local bone = p:GetAttribute("Bone"); p.Parent = folder; table.insert(list, { part = p, bone = if at[bone] ~= nil then at[bone] else bone, at = item.CFrame, lid = p:GetAttribute("Lid") }) end end
	return list
end

function Body.new(name)
	local folder = Instance.new("Folder"); folder.Name = name; folder.Parent = Workspace
	local list, detailed, parts, places, turned, shut, blink = plain(folder), false, {}, {}, 0, 0, 0
	local function sort() table.clear(parts); for i, e in list do parts[i] = e.part end table.clear(places) end
	sort()
	local me = { folder = folder }
	local bones, boards = table.create(COUNT), {}
	function me.dress()
		if detailed then return end
		local source = ReplicatedStorage:FindFirstChild("Skater")
		if not source or ReplicatedStorage:GetAttribute("Skater") ~= "here" then return end
		for _, e in list do e.part:Destroy() end
		list, detailed = fine(folder, source), true; sort()
	end
	--- pose: as in the logic (metres). wheel: how far the wheels have rolled. eyes: 1 when shut.
	function me.set(pose, wheel, eyes)
		me.dress()
		for i = 0, COUNT - 1 do local p, q = pose.p[i], pose.q[i]; bones[i] = CFrame.new(p[0] * K, p[1] * K, p[2] * K, q[0], q[1], q[2], q[3]) * home[i] end
		local p, q = pose.board.p, pose.board.q; local board = CFrame.new(p[0] * K, p[1] * K, p[2] * K, q[0], q[1], q[2], q[3]); boards.board0 = board; turned = wheel / 0.027
		for i, w in WHEELS do local c = Vector3.new(w[1], 0.027, w[2]) * K; boards["board" .. i] = board * CFrame.new(c) * CFrame.Angles(turned, 0, 0) * CFrame.new(-c) end
		for i, e in list do places[i] = (if type(e.bone) == "number" then bones[e.bone] else boards[e.bone]) * e.at end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		-- Eyelids: shut in a hard knock, and a blink now and then. Lid 1 is half way down, lid 2 all the way.
		local now = os.clock(); if now > blink + 0.2 then blink = now + 1.5 + math.random() * 4 end
		local since = now - blink; local lid = if eyes > 0.5 or since > 0.05 and since < 0.13 then 2 elseif since >= 0 and since <= 0.18 then 1 else 0
		if lid ~= shut then shut = lid; for _, e in list do if e.lid and e.lid > 0 then e.part.Transparency = if e.lid == lid then 0 else 1 end end end
	end
	function me.gone() folder:Destroy() end
	return me
end

-- ---------------------------------------------------------------- poses over the network: places to 2 mm around the hips, turns as four small numbers
local SIZE = 12 + (COUNT + 1) * 14
function Body.pack(pose, wheel)
	local b = buffer.create(SIZE + 4); local h = pose.p[0]; for i = 0, 2 do buffer.writef32(b, i * 4, h[i]) end
	local function put(at, p, q) for i = 0, 2 do buffer.writei16(b, at + i * 2, math.clamp(math.round((p[i] - h[i]) * 500), -32767, 32767)) end for i = 0, 3 do buffer.writei16(b, at + 6 + i * 2, math.clamp(math.round(q[i] * 32767), -32767, 32767)) end end
	for i = 0, COUNT - 1 do put(12 + i * 14, pose.p[i], pose.q[i]) end put(12 + COUNT * 14, pose.board.p, pose.board.q); buffer.writef32(b, SIZE, wheel); return b
end
function Body.unpack(b)
	if buffer.len(b) ~= SIZE + 4 then return nil end
	local h = { buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8) }
	local function get(at) local p, q = {}, {}; for i = 0, 2 do p[i] = h[i + 1] + buffer.readi16(b, at + i * 2) / 500 end for i = 0, 3 do q[i] = buffer.readi16(b, at + 6 + i * 2) / 32767 end return p, q end
	local pose = { p = {}, q = {}, board = {} }; for i = 0, COUNT - 1 do pose.p[i], pose.q[i] = get(12 + i * 14) end pose.board.p, pose.board.q = get(12 + COUNT * 14); return pose, buffer.readf32(b, SIZE)
end
--- Moves a pose a part of the way to another.
function Body.near(a, b, k)
	local function go(p, q, p2, q2) for i = 0, 2 do p[i] += (p2[i] - p[i]) * k end local d = q[0] * q2[0] + q[1] * q2[1] + q[2] * q2[2] + q[3] * q2[3]; local s = if d < 0 then -1 else 1; local l = 0; for i = 0, 3 do q[i] += (q2[i] * s - q[i]) * k; l += q[i] * q[i] end l = math.sqrt(l); for i = 0, 3 do q[i] /= l end end
	for i = 0, COUNT - 1 do go(a.p[i], a.q[i], b.p[i], b.q[i]) end go(a.board.p, a.board.q, b.board.p, b.board.q)
end
return Body
