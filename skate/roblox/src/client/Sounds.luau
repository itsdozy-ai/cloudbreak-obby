-- Every sound comes from two files made by this game's own code (tools/sounds.mjs); SoundTable says where each one sits in them.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local T = require(script.Parent.SoundTable)
local Ids = require(script.Parent.SoundIds)
local Sounds = {}
local function smooth(a, b, x) x = math.clamp((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x) end

function Sounds.new(G)
  local me, S, group = { on = true }, G.S, Instance.new("SoundGroup"); group.Name, group.Volume, group.Parent = "Skating", 0.9, SoundService
  -- Music: the game's own quiet tracks (tools/music.py), one after another, in a new order each time.
  local band = Instance.new("SoundGroup"); band.Name, band.Volume, band.Parent = "Music", 1, SoundService
  local tracks, playing, wants, started = {}, 0, true, false
  for _, id in Ids.music or {} do local s = Instance.new("Sound"); s.SoundId, s.SoundGroup, s.Volume, s.Looped = "rbxassetid://" .. id, band, 0.32, #Ids.music == 1; s.Parent = band; table.insert(tracks, s) end
  for i = #tracks, 2, -1 do local k = math.random(i); tracks[i], tracks[k] = tracks[k], tracks[i] end
  local function nextTrack() if #tracks == 0 or not (wants and started) then return end playing = playing % #tracks + 1; tracks[playing].TimePosition = 0; tracks[playing]:Play() end
  for _, s in tracks do s.Ended:Connect(nextTrack) end
  function me.start() started = true; nextTrack() end
  function me.setMusic(on) wants = on; if on then if started and (playing == 0 or not tracks[playing].IsPlaying) then if playing > 0 and tracks[playing].TimePosition > 0 then tracks[playing]:Resume() else nextTrack() end end elseif playing > 0 then tracks[playing]:Pause() end end
  function me.win() end function me.slam() end
  if (Ids.shots or 0) == 0 then function me.update() end function me.ui() end function me.quiet() end return me end
  local pool, turn = {}, 0
  for i = 1, 14 do local s = Instance.new("Sound"); s.SoundId, s.SoundGroup, s.PlaybackRegionsEnabled = "rbxassetid://" .. Ids.shots, group, true; s.Parent = group; pool[i] = s end
  local last = {}
  local function shot(name, volume, rate)
    local list = T.shots[name]; if not list or volume < 0.01 then return end
    local v = math.random(#list); if #list > 1 and v == last[name] then v = v % #list + 1 end last[name] = v; turn = turn % #pool + 1
    local s, r = pool[turn], list[v]; s.PlaybackRegion = NumberRange.new(r[1], r[2]); s.Volume, s.PlaybackSpeed = math.min(volume * 1.3, 2), (rate or 1) * (0.95 + math.random() * 0.1); s:Play()
  end
  local loops = {}
  for name, r in T.loops do local s = Instance.new("Sound"); s.SoundId, s.SoundGroup, s.PlaybackRegionsEnabled, s.Looped, s.Volume = "rbxassetid://" .. Ids.loops, group, true, true, 0; s.PlaybackRegion, s.LoopRegion = NumberRange.new(r[1], r[2]), NumberRange.new(r[1], r[2]); s.Parent = group; loops[name] = { sound = s, v = 0 } end
  local function loop(name, volume, rate, dt) local l = loops[name]; if not l then return end l.v += (volume - l.v) * (1 - math.exp(-14 * dt)); local s = l.sound; if l.v > 0.004 then if not s.IsPlaying then s:Play() end s.Volume, s.PlaybackSpeed = l.v, math.clamp(rate, 0.2, 3) elseif s.IsPlaying then s:Stop() end end

  local function feel(mat) mat = tostring(mat or "concrete"); if string.find(mat, "grass") or string.find(mat, "lawn") then return "grass" elseif string.find(mat, "skatelite") then return "skatelite" elseif string.find(mat, "wood") then return "wood" elseif string.find(mat, "steel") or string.find(mat, "rail") or string.find(mat, "metal") or string.find(mat, "post") then return "steel" elseif string.find(mat, "tile") or string.find(mat, "brick") then return "brick" end return "concrete" end
  local function edge(e, mat) local t = e and e.type or ""; if t == "coping" then return "coping" elseif t == "rail" then return "rail" end return if feel(e and e.mat or mat) == "steel" then "rail" else "stone" end
  local function slides(def) if not def then return false end local c = def.move and def.move.contact or ""; return def.family == "slide" or type(c) == "string" and (string.find(c, "middle") or string.find(c, "nose") or string.find(c, "tail") or string.find(c, "edge")) ~= nil and not string.find(c, "truck") end
  local sliding, bodyT, boardT, carveT = false, 0, 0, 0
  local on = {
    push = function() shot("scuff", 0.34) end, pop = function(d) local p = d.power or 0.6; shot("pop", 0.5 + 0.45 * p, 1.03 - 0.06 * p); if S.ground and feel(S.ground.mat) ~= "concrete" then shot("hollow", 0.3 * p) end end,
    trick = function(d) if d.kind == "flip" or d.kind == "late" then shot("whoosh", 0.11) elseif d.kind == "grab" then shot("hand", 0.22, 1.25); shot("cloth", 0.12) end end, catch = function() shot("catch", 0.42) end,
    land = function(d) local k, f = smooth(1, 9, d.v or 3), feel(d.mat); shot(if k > 0.45 then "landHard" else "landSoft", 0.42 + 0.55 * k, 1.06 - 0.12 * k); if f == "wood" or f == "skatelite" then shot("hollow", 0.4 + 0.4 * k) end end,
    grindStart = function(d) local e, s = edge(d.edge, d.mat), slides(d.def); shot(if e == "stone" then (if s then "woodHit" else "stoneHit") else "steelHit", if s then 0.4 else 0.55) end,
    grindEnd = function() shot("tick", 0.16, 0.6) end, manualStart = function() shot("catch", 0.12, 1.2) end, manualEnd = function() shot("joint", 0.4) end, lipStart = function() shot("steelHit", 0.32, 0.85); shot("woodHit", 0.3) end, lipEnd = function() shot("joint", 0.4) end,
    footplant = function() shot("step", 0.6) end, stance = function() shot("step", 0.3) end, carve = function(d) local h = tonumber(d.hard) or 0.6; if os.clock() - carveT > 0.45 and h > 0.35 then carveT = os.clock(); shot("squeak", 0.05 + 0.1 * h) end end,
    slide = function(d) sliding = d.on ~= false; if sliding then shot("squeak", 0.16, 0.85) end end, joint = function(d) shot("joint", math.clamp((d.v or 4) / 9, 0.1, 1) * 0.34) end,
    bail = function() shot("breath", 0.28); shot("scuff", 0.4); shot("cloth", 0.2) end,
    bodyHit = function(d) if os.clock() - bodyT > 0.05 then bodyT = os.clock(); local k = smooth(0.4, 7, d.v or 2); shot("thud", (0.15 + 0.7 * k) * math.min(1, k * 20), 1.12 - 0.2 * k); if k > 0.5 then shot("breath", 0.16 * k) end end end,
    boardHit = function(d) if os.clock() - boardT > 0.045 then boardT = os.clock(); local k = smooth(0.3, 6, d.v or 2); if k > 0.03 then shot(if feel(d.mat) == "grass" then "thud" else "clatter", 0.12 + 0.6 * k) end end end,
    boardHand = function() shot("hand", 0.55); shot("cloth", 0.12) end, boardDown = function() shot("clatter", 0.4, 1.05); shot("step", 0.3) end,
    footstep = function(d) shot("step", if d.run then 0.3 else 0.17); if d.mat and (feel(d.mat) == "wood" or feel(d.mat) == "skatelite") then shot("hollow", 0.1, 1.2) end end,
    dropIn = function() shot("clatter", 0.5); shot("hollow", 0.4) end, wall = function() shot("landSoft", 0.5) end, getup = function() shot("cloth", 0.2) end, respawn = function() sliding = false; shot("slap", 0.3) end, letter = function() shot("slap", 0.7); shot("shake", 0.4) end,
    combo = function(d) shot("slap", math.clamp(0.2 + (d.mult or 1) * 0.03, 0, 0.45)) end, comboLost = function() shot("stop", 0.2) end, special = function(d) if d.on then shot("swell", 0.42) end end, challenge = function() shot("bell", 0.4) end, newTrick = function() shot("spray", 0.3) end,
  }
  for n, f in on do G.bus.on(n, function(d) if me.on then f(d or {}) end end) end
  function me.win() if me.on then shot("bell", 0.55); shot("shake", 0.4) end end
  --- The cut to the title.
  function me.slam() if me.on then shot("landHard", 1, 0.72); shot("clatter", 0.6, 0.8); shot("swell", 0.35) end end
  function me.ui(what) shot(if what == "back" then "slap" else "tick", 0.3) end
  function me.update(dt)
    if not me.on then for n in loops do loop(n, 0, 1, dt) end return end
    local m, v, rides = S.mode, math.abs(S.speed or 0), false; rides = S.board == "feet" and S.ground ~= nil and (m == "ride" or m == "manual" or m == "wall" or m == "stance"); local f = if rides then feel(S.ground.mat) else ""
    local load = math.clamp(S.load or 1, 0, 2.4); local press = 0.35 + 0.65 * math.min(1.5, load); local go = smooth(0.12, 6.5, v); local roll = if rides and v > 0.12 then (0.05 + 0.42 * go) * press * (if m == "manual" then 0.62 else 1) else 0
    for _, n in { "concrete", "skatelite", "wood", "steel", "brick" } do loop(n, if f == n or n == "concrete" and f == "grass" then roll * (if f == "grass" then 0.4 else 1) else 0, if n == "brick" then math.clamp(v / 5, 0.2, 2.6) else 0.66 + 0.62 * smooth(0, 11, v), dt) end
    loop("hiss", if rides then smooth(3, 12, v) * 0.10 * press else 0, 0.8 + v * 0.035, dt); loop("powerslide", if rides and (sliding or (S.brake or 0) > 0.5) then smooth(0.4, 5, v) * 0.42 else 0, 0.72 + v * 0.045, dt)
    local g, k, s = 0, "", false; if m == "grind" and S.grind then s = slides(S.grind.def); k = edge(S.grind.edge, S.grind.edge and S.grind.edge.mat); g = smooth(0.1, 5, v) * 0.6 end local rate = 0.74 + v * 0.055
    loop("railGrind", if k == "rail" then g * (if s then 0.22 else 0.9) else 0, rate, dt); loop("stoneGrind", if k == "stone" and not s then g else 0, rate, dt); loop("copingGrind", if k == "coping" then g * (if s then 0.3 else 1) else 0, rate, dt); loop("woodSlide", if s then g * 1.05 else 0, rate, dt)
    local all = math.sqrt(S.vel[0] ^ 2 + S.vel[1] ^ 2 + S.vel[2] ^ 2); loop("wind", smooth(2, 14, all) * 0.24 + (if S.air then smooth(0.7, 3.2, S.air.height or 0) * 0.16 else 0), 0.8 + all * 0.03, dt); loop("trees", 0.05, 1, dt); loop("city", 0.055, 1, dt)
  end
  --- The board falls silent while a menu is open.
  function me.quiet(dt) for n in loops do loop(n, if not me.on then 0 elseif n == "trees" then 0.05 elseif n == "city" then 0.055 else 0, 1, dt) end end
  return me
end
return Sounds
