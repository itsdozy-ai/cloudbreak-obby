--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/rules/naming.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local createNaming, cap, PRE, dirName, turns, isGrab, hasMove
createNaming = function(tricks) local boardWords, spinWords, settle, air, outWords, grind, hold, name, counts, byId, say, find, flipSide, sideName, lower, words, key
boardWords = function(list, body, stance) local told, late
list = J.m_filter(list, function(t) return (not (((((J.T(hasMove(t.def)) and not J.T(t.def.signature)) and J.T(t.def.move.body)) and not J.T(t.def.move.roll)) and not J.T(t.def.move.pitch)) and (t.def.move.shuv == t.def.move.body))) end)
local mir = (if (stance == "nollie") then -1 else 1)
local first = J.m_filter(list, function(t) return (t.kind ~= "late") end)
late = J.m_filter(list, function(t) return (t.kind == "late") end)
local words = ""
told = 0
if J.T(J.len(first)) then local d = first[0].def
local m = d.move
local simple = ((((not J.T(m.late)) and (not J.T(m.phases))) and (not J.T(d.signature))) and (find(m.roll, m.shuv, m.body, m.pitch) == d))
if (simple and simple ~= 0 and simple ~= "") then local spin = ((m.shuv - m.body) * mir)
local whole = (if (body and body ~= 0 and body ~= "") then find(m.roll, ((spin + body) * mir), (body * mir), m.pitch) else nil)
local twin = (if (((not (whole and whole ~= 0 and whole ~= "") and (body and body ~= 0 and body ~= "")) and not J.T(m.roll)) and not J.T(m.pitch)) then find(0, (-((spin + body)) * mir), (-body * mir), 0) else nil)
if (twin and twin ~= 0 and twin ~= "") then words = ((J.str(dirName(body)) .. " ") .. J.m_replace(twin.say, J.regex("^(frontside|backside) ", ""), ""))
told = body
elseif ((whole and whole ~= 0 and whole ~= "") and (body and body ~= 0 and body ~= "")) then words = whole.say
told = body
if (mir < 0) then words = flipSide(words)
end
else local base = J.either(find(m.roll, (m.shuv - m.body), 0, m.pitch), d)
words = base.say
if (base == d) then told = (m.body * mir)
end
end
else words = d.say
told = (m.body * mir)
end
for _, t in J.each(J.m_slice(first, 1)) do words = (J.str(words) .. ((" " .. (if (J.T(t.def.move) and J.T(t.def.move.late)) then "" else "late ")) .. J.str(t.def.say)))
end
end
for _, t in J.each(late) do local w = (if J.m_startsWith(t.def.say, "late ") then t.def.say else ("late " .. J.str(t.def.say)))
words = (J.str(words) .. ((if (words and words ~= 0 and words ~= "") then " " else "") .. J.str(w)))
if J.T(hasMove(t.def)) then told = (told + (t.def.move.body * mir))
end
end
return {words = words, told = told} end
spinWords = function(b, stance, vert, bare) local a = math.abs(b)
if not (a and a ~= 0 and a ~= "") then return ""
end
if (((stance == "fakie") and not (vert and vert ~= 0 and vert ~= "")) or ((stance == "fakie") and (a == 360))) then if (a == 180) then return (if (b > 0) then "Half Cab" else (if (bare and bare ~= 0 and bare ~= "") then "frontside Half Cab" else "fakie frontside"))
end
if (a == 360) then return (if (b > 0) then (if ((bare and bare ~= 0 and bare ~= "") and not (vert and vert ~= 0 and vert ~= "")) then "Full Cab" else "Caballerial") else (if ((bare and bare ~= 0 and bare ~= "") and not (vert and vert ~= 0 and vert ~= "")) then "frontside Full Cab" else "frontside Caballerial"))
end
end
return (J.str(PRE[stance]) .. J.str(dirName(b)) .. " " .. J.str(a)) end
settle = function(a) local b = turns((if J.T(a.body) then a.body else 0))
local mir = (if (a.stance == "nollie") then -1 else 1)
local out = {}
for _, t in J.each(a.tricks) do local d = t.def
local m = (if J.T(d.move) then d.move else {})
if ((((((d.family ~= "air") or J.T(d.signature)) or not J.m_includes(d.ctx, "special")) or J.T(m.boardOff)) or J.T(m.flipAxis)) or (math.abs((b - ((if J.T(m.body) then m.body else 0) * mir))) < 180)) then J.m_push(out, t)
continue
end
if J.T(m.roll) then J.m_push(out, J.assign({}, t, J.all({def = byId[(if (m.roll > 0) then "kickflip" else "heelflip")], kind = "flip", hold = 0}, {"def"})))
end
if J.T(m.hand) then J.m_push(out, J.assign({}, t, J.all({kind = "grab", def = byId[(if (m.edge == "tail") then "benihana" else (if (m.edge == "heel") then "stalefish" else (if (m.hand == "front") then "mute-grab" else "indy-grab")))]}, {"def"})))
end
end
a.tricks = out
return a end
air = function(a, opts) if opts == nil then opts = {} end
local alley
local stance = (if J.T(a.stance) then a.stance else "normal")
local pre = PRE[stance]
local b = turns((if J.T(a.body) then a.body else 0))
local n = math.abs(b)
local sig = J.m_find(a.tricks, function(t) return (if J.T(t.def.signature) then t.def.signature else (J.m_includes(t.def.ctx, "special") and (not J.m_includes(t.def.ctx, "flip")))) end)
local grabs = J.join(J.list(J.Set(J.m_map(J.m_filter(a.tricks, isGrab), function(t) return t.def end))))
local flips = J.m_filter(a.tricks, function(t) return ((not J.T(isGrab(t))) and (t ~= sig)) end)
if (sig and sig ~= 0 and sig ~= "") then local w = J.join(J.list(J.m_map(grabs, function(g) return g.say end)))
local own = math.abs(J.either(((if J.T(sig.def.move) then sig.def.move else {})).body, 0))
local said = (if (not (own and own ~= 0 and own ~= "") or (n == own)) then sig.def.say else (if J.T(sig.def.move.boardOff) then J.m_replace(sig.def.say, J.regex("\\d{3,4}(?!.*\\d)", ""), n) else (if (J.T(sig.def.signature) and (n > own)) then ((J.str(n) .. " ") .. J.str(sig.def.say)) else sig.def.say)))
return cap(J.m_join(J.join({[0] = (J.str(PRE[stance]) .. J.str(said))}, J.list(w)), " "))
end
local _t1 = boardWords(flips, (if ((J.T(a.vert) and (n == 180)) and J.T(J.len(grabs))) then 0 else b), stance)
local words = _t1.words
local told = _t1.told
local rest = (b - told)
alley = (if J.T(a.alley) then "alley-oop " else "")
local oneFoot = ((J.len(grabs) == 1) and (grabs[0].id == "one-foot-ollie"))
local grab = J.m_join(J.m_map(grabs, function(g) return J.m_replace(g.say, J.regex(" air$", ""), "") end), " to ")
local fakieOut = (if (((J.T(a.vert) and not J.T(opts.short)) and ((stance == "normal") or (stance == "nollie"))) and ((n == 0) or (n == 360))) then " to fakie" else "")
if J.T(a.foot) then local m = a.foot.move
local left = (b - ((if J.T(m.body) then m.body else 0) * (if (stance == "nollie") then -1 else 1)))
local extra = J.m_join(J.m_filter({[0] = (if (left and left ~= 0 and left ~= "") then (J.str(dirName(left)) .. " " .. J.str(math.abs(left))) else ""), words, grab, n = 3}, J.T), " ")
return cap(((J.str(pre) .. J.str(a.foot.say)) .. (if (extra and extra ~= 0 and extra ~= "") then (" " .. J.str(extra)) else "")))
end
if ((n == 900) and not (words and words ~= 0 and words ~= "")) then return ((J.str(cap(pre)) .. (if (b > 0) then "The 900" else "Frontside 900")) .. (if ((grab and grab ~= 0 and grab ~= "") and not J.m_includes({[0] = "mute", "indy"}, grab)) then (" " .. J.str(grab)) else ""))
end
if (J.T(a.vert) and (n >= 540)) then if ((b == 540) and (grab == "mute")) then return cap((J.str(pre) .. J.str((if (words and words ~= 0 and words ~= "") then (J.str(words) .. " ") else "")) .. "McTwist"))
end
if (((b == 540) and not (grab and grab ~= 0 and grab ~= "")) and not (words and words ~= 0 and words ~= "")) then return cap((J.str(pre) .. "ollie 540"))
end
local s = (J.str((if (b < 0) then "frontside " else "")) .. J.str((if ((words and words ~= 0 and words ~= "") and (told ~= b)) then (J.str(words) .. " ") else "")) .. J.str(n) .. J.str((if ((told == b) and (words and words ~= 0 and words ~= "")) then (" " .. J.str(words)) else "")) .. J.str((if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")))
return cap((J.str(pre) .. J.str(s)))
end
if ((J.T(a.vert) and (n == 180)) and not (words and words ~= 0 and words ~= "")) then if not (grab and grab ~= 0 and grab ~= "") then return cap((J.str(alley) .. J.str(pre) .. J.str(dirName(b)) .. " ollie"))
end
local known = ({frontside = {mute = "slob air", melon = "lien air", indy = "frontside air", lien = "lien air", Madonna = "Madonna"}, backside = {melon = "backside air", ["body jar"] = "body jar"}})[dirName(b)][grab]
return cap((J.str(alley) .. J.str(pre) .. J.str((if (known and known ~= 0 and known ~= "") then known else ((J.str(dirName(b)) .. " ") .. J.str(grab))))))
end
if (((J.T(a.vert) and (n == 180)) and (told ~= b)) and (words and words ~= 0 and words ~= "")) then return cap((J.str(alley) .. J.str((if (b < 0) then "frontside " else "")) .. J.str(pre) .. J.str(words) .. J.str((if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else ""))))
end
if (((stance == "fakie") and (words and words ~= 0 and words ~= "")) and (b and b ~= 0 and b ~= "")) then local flipName = J.m_replace(words, J.regex("^(frontside|backside) (?=\\S)", ""), "")
if ((told == b) and J.m_test(J.regex("^(frontside|backside) ", ""), words)) then local s = (if (n == 180) then ((if (b > 0) then "Half Cab " else "fakie frontside ") .. J.str(flipName)) else ((if (b > 0) then "Caballerial " else "frontside Caballerial ") .. J.m_replace(flipName, J.regex("^360 ", ""), "")))
return cap((J.str(s) .. (if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")))
end
end
if (words and words ~= 0 and words ~= "") then local spin = (if (rest and rest ~= 0 and rest ~= "") then (J.str(dirName(rest)) .. " " .. J.str(math.abs(rest)) .. " ") else "")
return cap((J.str(pre) .. J.str(alley) .. J.str(spin) .. J.str(words) .. J.str((if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")) .. J.str(fakieOut)))
end
if (b and b ~= 0 and b ~= "") then local s = spinWords(b, stance, a.vert, (not (grab and grab ~= 0 and grab ~= "")))
return (J.str(cap(((J.str(alley) .. J.str(s)) .. (if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")))) .. (if ((J.T(a.vert) and (n == 360)) and (stance ~= "fakie")) then " to fakie" else ""))
end
if (oneFoot and oneFoot ~= 0 and oneFoot ~= "") then return cap((J.str(pre) .. J.str(grab)))
end
if (grab and grab ~= 0 and grab ~= "") then return (J.str(cap((J.str(pre) .. J.str(grab)))) .. J.str(fakieOut))
end
if J.T(opts.short) then return (if (stance == "normal") then "" else cap(J.m_trim(pre)))
end
if (a.popped == false) then return (if J.T(a.vert) then "Air to fakie" else "Acid drop")
end
return (J.str(cap((if (stance == "normal") then "ollie" else (if (stance == "nollie") then "nollie" else (J.str(pre) .. "ollie"))))) .. J.str(fakieOut)) end
outWords = function(o, slide) if not (o and o ~= 0 and o ~= "") then return ""
end
local b = turns((if J.T(o.body) then o.body else 0))
local n = math.abs(b)
local flips = J.m_filter(o.tricks, function(t) return (not J.T(isGrab(t))) end)
local w = {}
local _t2 = boardWords(flips, b, o.stance)
local words = _t2.words
local told = _t2.told
local rest = (b - told)
if (words and words ~= 0 and words ~= "") then J.m_push(w, words)
end
if (rest and rest ~= 0 and rest ~= "") then J.m_unshift(w, (if (slide and slide ~= 0 and slide ~= "") then (if (n == 180) then (if (words and words ~= 0 and words ~= "") then "" else "to fakie") else (J.str((n - 90)))) else (J.str((if (words and words ~= 0 and words ~= "") then "" else (J.str(dirName(rest)) .. " "))) .. J.str(math.abs(rest)))))
end
local s = J.m_join(J.m_filter(w, J.T), " ")
local g = J.m_join(J.m_map(J.m_filter(o.tricks, isGrab), function(t) return t.def.say end), " ")
if (not (s and s ~= 0 and s ~= "") and not (g and g ~= 0 and g ~= "")) then return ""
end
return ((" " .. J.m_join(J.m_filter({[0] = s, g, n = 2}, J.T), " ")) .. (if (s == "to fakie") then "" else " out")) end
grind = function(it) local side = sideName(it.side, it.goofy)
local a = it["in"]
local slide = (math.abs((if J.T(it.def.move.yaw) then it.def.move.yaw else 0)) >= 60)
local stance = J.either((if J.T(it.stance) then it.stance else (if (a and a ~= 0 and a ~= "") then a.stance else a)), "normal")
local def = it.def
local body = (if (a and a ~= 0 and a ~= "") then turns((if J.T(a.body) then a.body else 0)) else 0)
local name = def.say
local head = ""
if J.T(def.signature) then return (cap((PRE[stance] + name)) + outWords(it.out, slide))
end
if (a and a ~= 0 and a ~= "") then local turn = body
if ((slide and slide ~= 0 and slide ~= "") and (math.abs(a.body) > 200)) then turn = 0
head = (J.str(dirName(a.body)) .. " 270 ")
elseif (slide and slide ~= 0 and slide ~= "") then turn = 0
end
if ((math.abs(turn) == 180) and (stance == "normal")) then local own = ({["feeble-grind"] = "hurricane-grind", ["smith-grind"] = "sugarcane-grind"})[def.id]
if ((own and own ~= 0 and own ~= "") and not J.T(J.len(a.tricks))) then return (J.str(cap((J.str((if (side and side ~= 0 and side ~= "") then (J.str(side) .. " ") else "")) .. J.str(say(own))))) .. J.str(outWords(it.out, slide)))
end
end
local w = air(J.assign({}, a, J.all({body = turn, vert = false}, {"body"})), {short = true})
if (w and w ~= 0 and w ~= "") then head = ((J.m_replace(J.m_replace(J.m_replace(J.m_replace(w, J.regex("^.", ""), function(c) return J.m_toLowerCase(c) end), J.regex("^half Cab", ""), "Half Cab"), J.regex("^full Cab", ""), "Full Cab"), J.regex("^caballerial", ""), "Caballerial") .. " ") .. J.str(head))
end
if (math.abs(turn) >= 180) then return (J.str(cap((J.str(head) .. J.str(name)))) .. J.str(outWords(it.out, slide)))
end
else head = PRE[stance]
end
return (J.str(cap((J.str(head) .. J.str((if ((side and side ~= 0 and side ~= "") and not J.m_includes(head, "270")) then (J.str(side) .. " ") else "")) .. J.str(name)))) .. J.str(outWords(it.out, slide))) end
hold = function(it) local a = it["in"]
local stance = J.either((if J.T(it.stance) then it.stance else (if (a and a ~= 0 and a ~= "") then a.stance else a)), "normal")
local name = it.def.say
if (it.kind == "stance") then return cap(name)
end
if (it.kind == "lip") then return cap((((if ((stance == "fakie") and not J.m_test(J.regex("fakie", ""), name)) then "fakie " else "") .. (if ((a and a ~= 0 and a ~= "") and J.T(J.len(a.tricks))) then (J.str(lower(air(J.assign({}, a, {vert = false, body = 0}), {short = true}))) .. " to ") else "")) .. J.str(name)))
end
local w = (if ((a and a ~= 0 and a ~= "") and ((J.T(J.len(a.tricks)) or J.T(turns((if J.T(a.body) then a.body else 0)))) or J.T(a.foot))) then (J.m_replace(lower(air(J.assign({}, a, {vert = false}), {short = true})), J.regex(" 180$", ""), " 180") .. " ") else (if (stance == "nollie") then "" else PRE[stance]))
return (J.str(cap((J.str(w) .. J.str(name)))) .. J.str(outWords(it.out, false))) end
name = function(it) if (it.kind == "plain") then return it.name
end
if (it.kind == "air") then return air(it.air)
end
if (it.kind == "grind") then return grind(it)
end
return hold(it) end
counts = function(it) local out = J.Set()
local stance = J.either((function() local _t3 = (if J.T(it.stance) then it.stance else (if J.T(it.air) then it.air.stance else it.air)); return if J.T(_t3) then _t3 else (if J.T(it["in"]) then it["in"].stance else it["in"]) end)(), "normal")
local add = function(n) local id = J.m_get(words, key(n))
if (id and id ~= 0 and id ~= "") then J.m_add(out, id)
end end
local both = function(d) J.m_add(out, d.id)
for _, t in J.each(tricks) do if (((J.T(t.variant) and (t.variant.of == d.id)) and (t.variant.stance == stance)) and not J.T(t.variant.vert)) then J.m_add(out, t.id)
end
end end
add(name(it))
for _, a in J.each({[0] = it.air, it["in"], it.out, n = 3}) do if (a and a ~= 0 and a ~= "") then local n = turns((if J.T(a.body) then a.body else 0))
add(air(a))
if J.T(a.foot) then both(a.foot)
end
for _, t in J.each(a.tricks) do both(t.def)
end
if ((not J.T(J.len(a.tricks)) and not J.T(a.foot)) and (a.popped ~= false)) then J.m_add(out, "ollie")
if ((((a == it.air) and not J.T(a.vert)) and not (n and n ~= 0 and n ~= "")) and J.T(byId[({nollie = "nollie", fakie = "fakie-ollie", switch = "switch-ollie"})[a.stance]])) then J.m_add(out, ({nollie = "nollie", fakie = "fakie-ollie", switch = "switch-ollie"})[a.stance])
end
end
if J.T(a.vert) then local big = ({[540] = "ollie-540", [720] = "720", [900] = "900", [1080] = "1080", [1260] = "1260"})[math.abs(n)]
local g = J.m_find(a.tricks, isGrab)
local gid = (if (g and g ~= 0 and g ~= "") then g.def.id else g)
if ((math.abs(n) >= 720) and (big and big ~= 0 and big ~= "")) then J.m_add(out, big)
end
if ((n == 540) and not J.T(J.len(a.tricks))) then J.m_add(out, "ollie-540")
end
if (n == -540) then J.m_add(out, "frontside-540")
end
if ((math.abs(n) == 540) and (gid == "indy-grab")) then J.m_add(out, "indy-540")
end
if ((math.abs(n) == 540) and (gid == "stalefish")) then J.m_add(out, "stalefish-540")
end
if ((n == 540) and (gid == "mute-grab")) then J.m_add(out, (if J.m_some(a.tricks, function(t) return (t.def.move.roll == 1) end) then "kickflip-mctwist" else "mctwist"))
end
if ((math.abs(n) == 540) and (gid == "benihana")) then J.m_add(out, "tailgrab-one-foot-540")
end
if (((a.stance == "fakie") and (n == 360)) and not (g and g ~= 0 and g ~= "")) then J.m_add(out, "caballerial")
end
for _, f in J.each({[0] = "kickflip", "heelflip"}) do if ((gid == "indy-grab") and J.m_some(a.tricks, function(t) return (t.def.id == f) end)) then J.m_add(out, (J.str(f) .. "-indy"))
end
end
if J.T(a.alley) then J.m_add(out, "alley-oop")
end
end
if (((a.popped == false) and not J.T(a.vert)) and not J.T(J.len(a.tricks))) then J.m_add(out, "acid-drop")
end
end
end
if J.T(it.def) then both(it.def)
end
return J.m_filter(J.join(J.list(out)), function(id) return byId[id] end) end
byId = J.fromEntries(J.m_map(tricks, function(t) return {[0] = t.id, t} end))
say = function(id) return byId[id].say end
local table_ = J.Map()
for _, t in J.each(tricks) do local m = t.move
if ((((((((((not J.m_includes(t.ctx, "flip") or J.T(t.signature)) or J.T(t.stance)) or not J.T(hasMove((if J.T(t.def) then t.def else t)))) or J.T(m.late)) or J.T(m.phases)) or J.T(m.hand)) or J.T(m.pose)) or J.T(m.low)) or (m.foot == "none")) or J.m_includes(t.id, "pressure")) then continue
end
local k = J.m_join({[0] = m.roll, m.shuv, m.body, m.pitch, n = 4}, "|")
if not J.m_has(table_, k) then J.m_set(table_, k, t)
end
end
find = function(roll, shuv, body, pitch) return J.either(J.m_get(table_, J.m_join({[0] = roll, shuv, body, pitch, n = 4}, "|")), nil) end
flipSide = function(w) return J.m_replace(w, J.regex("frontside|backside", "g"), function(x) return (if (x == "frontside") then "backside" else "frontside") end) end
sideName = function(side, goofy) return (if (side and side ~= 0 and side ~= "") then (if ((side > 0) == (not (goofy and goofy ~= 0 and goofy ~= ""))) then "backside" else "frontside") else "") end
lower = function(s) return (if J.m_test(J.regex("^(Half|Full|Caballerial|McTwist)", ""), s) then s else (J.m_toLowerCase(J.m_charAt(s, 0)) .. J.str(J.m_slice(s, 1)))) end
words = J.Map()
key = function(s) return J.m_trim(J.m_replace(J.m_toLowerCase(s), J.regex("[^a-z0-9]+", "g"), " ")) end
for _, t in J.each(tricks) do for _, n in J.each(J.join({[0] = t.name}, {[0] = t.say}, J.list(t.aka))) do if not J.m_has(words, key(n)) then J.m_set(words, key(n), t.id)
end
end
end
return {name = name, air = air, settle = settle, counts = counts, find = find, byId = byId, sideName = sideName} end
local stanceOf = function(travel, pop) return (if (travel >= 0) then (if (pop > 0) then "nollie" else "normal") else (if (pop > 0) then "switch" else "fakie")) end
cap = function(s) return (J.m_toUpperCase(J.m_charAt(s, 0)) .. J.str(J.m_slice(s, 1))) end
PRE = {normal = "", nollie = "nollie ", fakie = "fakie ", switch = "switch "}
dirName = function(b) return (if (b > 0) then "backside" else "frontside") end
turns = function(b) return (math.floor((b / 180) + 0.5) * 180) end
isGrab = function(t) return ((t.def.family == "grab") or (t.kind == "grab")) end
hasMove = function(d) return (if ((d and d ~= 0 and d ~= "") and J.T(d.move)) then (d.move.roll ~= nil) else false) end
return {stanceOf = stanceOf, turns = turns, createNaming = createNaming}
