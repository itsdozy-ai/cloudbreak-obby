--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/rules/naming.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function J_next(t, i) i += 1; local v = t[i]; if v ~= nil or i < J.len(t) then return i, v end return nil end
local function J_each(t) if type(t) == "table" and not t.isMap then return J_next, t, -1 end return J.each(t) end
local function J_either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local function stanceOf(travel, pop) return (if (travel >= 0) then (if (pop > 0) then "nollie" else "normal") else (if (pop > 0) then "switch" else "fakie")) end
local function cap(s) return (J.m_toUpperCase(J.m_charAt(s, 0)) .. J.str(J.m_slice(s, 1))) end
local PRE = {normal = "", nollie = "nollie ", fakie = "fakie ", switch = "switch "}
local function dirName(b) return (if (b > 0) then "backside" else "frontside") end
local function turns(b) return (math.floor((b / 180) + 0.5) * 180) end
local function isGrab(t) return ((t.def.family == "grab") or (t.kind == "grab")) end
local function hasMove(d) return (if ((d and d ~= 0 and d ~= "") and J_T(d.move)) then (d.move.roll ~= nil) else false) end
local function createNaming(tricks) local byId = J.fromEntries(J.m_map(tricks, function(t) return {[0] = t.id, t} end))
local function say(id) return byId[id].say end
local table_ = J.Map()
for _, t in J_each(tricks) do local m = t.move
if ((((((((((not J.m_includes(t.ctx, "flip") or J_T(t.signature)) or J_T(t.stance)) or not J_T(hasMove((if J_T(t.def) then t.def else t)))) or J_T(m.late)) or J_T(m.phases)) or J_T(m.hand)) or J_T(m.pose)) or J_T(m.low)) or (m.foot == "none")) or J.m_includes(t.id, "pressure")) then continue
end
local k = J.m_join({[0] = m.roll, m.shuv, m.body, m.pitch, n = 4}, "|")
if not J.m_has(table_, k) then J.m_set(table_, k, t)
end
end
local function find(roll, shuv, body, pitch) return J_either(J.m_get(table_, J.m_join({[0] = roll, shuv, body, pitch, n = 4}, "|")), nil) end
local function flipSide(w) return J.m_replace(w, J.regex("frontside|backside", "g"), function(x) return (if (x == "frontside") then "backside" else "frontside") end) end
local function sideName(side, goofy) return (if (side and side ~= 0 and side ~= "") then (if ((side > 0) == (not (goofy and goofy ~= 0 and goofy ~= ""))) then "backside" else "frontside") else "") end
local function lower(s) return (if J.m_test(J.regex("^(Half|Full|Caballerial|McTwist)", ""), s) then s else (J.m_toLowerCase(J.m_charAt(s, 0)) .. J.str(J.m_slice(s, 1)))) end
local words = J.Map()
local function key(s) return J.m_trim(J.m_replace(J.m_toLowerCase(s), J.regex("[^a-z0-9]+", "g"), " ")) end
for _, t in J_each(tricks) do for _, n in J_next, J.join({[0] = t.name}, {[0] = t.say}, J.list(t.aka)), -1 do if not J.m_has(words, key(n)) then J.m_set(words, key(n), t.id)
end
end
end
local function boardWords(list, body, stance) list = J.m_filter(list, function(t) return (not (((((J_T(hasMove(t.def)) and not J_T(t.def.signature)) and J_T(t.def.move.body)) and not J_T(t.def.move.roll)) and not J_T(t.def.move.pitch)) and (t.def.move.shuv == t.def.move.body))) end)
local mir = (if (stance == "nollie") then -1 else 1)
local first = J.m_filter(list, function(t) return (t.kind ~= "late") end)
local late = J.m_filter(list, function(t) return (t.kind == "late") end)
local words = ""
local told = 0
if J_T(J_len(first)) then local d = first[0].def
local m = d.move
local simple = ((((not J_T(m.late)) and (not J_T(m.phases))) and (not J_T(d.signature))) and (find(m.roll, m.shuv, m.body, m.pitch) == d))
if simple then local spin = ((m.shuv - m.body) * mir)
local whole = (if (body and body ~= 0 and body ~= "") then find(m.roll, ((spin + body) * mir), (body * mir), m.pitch) else nil)
local twin = (if (((not (whole and whole ~= 0 and whole ~= "") and (body and body ~= 0 and body ~= "")) and not J_T(m.roll)) and not J_T(m.pitch)) then find(0, (-((spin + body)) * mir), (-body * mir), 0) else nil)
if (twin and twin ~= 0 and twin ~= "") then words = ((J.str(dirName(body)) .. " ") .. J.m_replace(twin.say, J.regex("^(frontside|backside) ", ""), ""))
told = body
elseif ((whole and whole ~= 0 and whole ~= "") and (body and body ~= 0 and body ~= "")) then words = whole.say
told = body
if (mir < 0) then words = flipSide(words)
end
else local base = J_either(find(m.roll, (m.shuv - m.body), 0, m.pitch), d)
words = base.say
if (base == d) then told = (m.body * mir)
end
end
else words = d.say
told = (m.body * mir)
end
for _, t in J_each(J.m_slice(first, 1)) do words = (J.str(words) .. ((" " .. (if (J_T(t.def.move) and J_T(t.def.move.late)) then "" else "late ")) .. J.str(t.def.say)))
end
end
for _, t in J_each(late) do local w = (if J.m_startsWith(t.def.say, "late ") then t.def.say else ("late " .. J.str(t.def.say)))
words = (J.str(words) .. ((if (words and words ~= 0 and words ~= "") then " " else "") .. J.str(w)))
if J_T(hasMove(t.def)) then told = (told + (t.def.move.body * mir))
end
end
return {words = words, told = told} end
local function spinWords(b, stance, vert, bare) local a = math.abs(b)
if not (a ~= 0) then return ""
end
if (((stance == "fakie") and not (vert and vert ~= 0 and vert ~= "")) or ((stance == "fakie") and (a == 360))) then if (a == 180) then return (if (b > 0) then "Half Cab" else (if (bare and bare ~= 0 and bare ~= "") then "frontside Half Cab" else "fakie frontside"))
end
if (a == 360) then return (if (b > 0) then (if ((bare and bare ~= 0 and bare ~= "") and not (vert and vert ~= 0 and vert ~= "")) then "Full Cab" else "Caballerial") else (if ((bare and bare ~= 0 and bare ~= "") and not (vert and vert ~= 0 and vert ~= "")) then "frontside Full Cab" else "frontside Caballerial"))
end
end
return (J.str(PRE[stance]) .. J.str(dirName(b)) .. " " .. J.str(a)) end
local function air(a, opts) if opts == nil then opts = {} end
local stance = (if J_T(a.stance) then a.stance else "normal")
local pre = PRE[stance]
local b = turns((if J_T(a.body) then a.body else 0))
local n = math.abs(b)
local sig = J.m_find(a.tricks, function(t) return (if J_T(t.def.signature) then t.def.signature else (J.m_includes(t.def.ctx, "special") and (not J.m_includes(t.def.ctx, "flip")))) end)
local grabs = J_copy(J.Set(J.m_map(J.m_filter(a.tricks, isGrab), function(t) return t.def end)))
local flips = J.m_filter(a.tricks, function(t) return ((not J_T(isGrab(t))) and (t ~= sig)) end)
if (sig and sig ~= 0 and sig ~= "") then local w = J_copy(J.m_map(grabs, function(g) return g.say end))
local own = math.abs(J_either(((if J_T(sig.def.move) then sig.def.move else {})).body, 0))
local said = (if (not (own ~= 0) or (n == own)) then sig.def.say else (if J_T(sig.def.move.boardOff) then J.m_replace(sig.def.say, J.regex("\\d{3,4}(?!.*\\d)", ""), n) else (if (J_T(sig.def.signature) and (n > own)) then ((J.str(n) .. " ") .. J.str(sig.def.say)) else sig.def.say)))
return cap(J.m_join(J.join({[0] = (J.str(PRE[stance]) .. J.str(said))}, J.list(w)), " "))
end
local _t1 = boardWords(flips, (if ((J_T(a.vert) and (n == 180)) and J_T(J_len(grabs))) then 0 else b), stance)
local words = _t1.words
local told = _t1.told
local rest = (b - told)
local alley = (if J_T(a.alley) then "alley-oop " else "")
local oneFoot = ((J_len(grabs) == 1) and (grabs[0].id == "one-foot-ollie"))
local grab = J.m_join(J.m_map(grabs, function(g) return J.m_replace(g.say, J.regex(" air$", ""), "") end), " to ")
local fakieOut = (if (((J_T(a.vert) and not J_T(opts.short)) and ((stance == "normal") or (stance == "nollie"))) and ((n == 0) or (n == 360))) then " to fakie" else "")
if J_T(a.foot) then local m = a.foot.move
local left = (b - ((if J_T(m.body) then m.body else 0) * (if (stance == "nollie") then -1 else 1)))
local extra = J.m_join(J.m_filter({[0] = (if (left ~= 0) then (J.str(dirName(left)) .. " " .. J.str(math.abs(left))) else ""), words, grab, n = 3}, J.T), " ")
return cap(((J.str(pre) .. J.str(a.foot.say)) .. (if (extra and extra ~= 0 and extra ~= "") then (" " .. extra) else "")))
end
if ((n == 900) and not (words and words ~= 0 and words ~= "")) then return ((J.str(cap(pre)) .. (if (b > 0) then "The 900" else "Frontside 900")) .. (if ((grab and grab ~= 0 and grab ~= "") and not J.m_includes({[0] = "mute", "indy"}, grab)) then (" " .. J.str(grab)) else ""))
end
if (J_T(a.vert) and (n >= 540)) then if ((b == 540) and (grab == "mute")) then return cap((J.str(pre) .. J.str((if (words and words ~= 0 and words ~= "") then (J.str(words) .. " ") else "")) .. "McTwist"))
end
if (((b == 540) and not (grab and grab ~= 0 and grab ~= "")) and not (words and words ~= 0 and words ~= "")) then return cap((J.str(pre) .. "ollie 540"))
end
local s = (J.str((if (b < 0) then "frontside " else "")) .. J.str((if ((words and words ~= 0 and words ~= "") and (told ~= b)) then (J.str(words) .. " ") else "")) .. J.str(n) .. J.str((if ((told == b) and (words and words ~= 0 and words ~= "")) then (" " .. J.str(words)) else "")) .. J.str((if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")))
return cap((J.str(pre) .. s))
end
if ((J_T(a.vert) and (n == 180)) and not (words and words ~= 0 and words ~= "")) then if not (grab and grab ~= 0 and grab ~= "") then return cap((J.str(alley) .. J.str(pre) .. J.str(dirName(b)) .. " ollie"))
end
local known = ({frontside = {mute = "slob air", melon = "lien air", indy = "frontside air", lien = "lien air", Madonna = "Madonna"}, backside = {melon = "backside air", ["body jar"] = "body jar"}})[dirName(b)][grab]
return cap((J.str(alley) .. J.str(pre) .. J.str((if (known and known ~= 0 and known ~= "") then known else ((J.str(dirName(b)) .. " ") .. J.str(grab))))))
end
if (((J_T(a.vert) and (n == 180)) and (told ~= b)) and (words and words ~= 0 and words ~= "")) then return cap((J.str(alley) .. J.str((if (b < 0) then "frontside " else "")) .. J.str(pre) .. J.str(words) .. J.str((if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else ""))))
end
if (((stance == "fakie") and (words and words ~= 0 and words ~= "")) and (b and b ~= 0 and b ~= "")) then local flipName = J.m_replace(words, J.regex("^(frontside|backside) (?=\\S)", ""), "")
if ((told == b) and J.m_test(J.regex("^(frontside|backside) ", ""), words)) then local s = (if (n == 180) then ((if (b > 0) then "Half Cab " else "fakie frontside ") .. flipName) else ((if (b > 0) then "Caballerial " else "frontside Caballerial ") .. J.m_replace(flipName, J.regex("^360 ", ""), "")))
return cap((s .. (if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")))
end
end
if (words and words ~= 0 and words ~= "") then local spin = (if (rest ~= 0) then (J.str(dirName(rest)) .. " " .. J.str(math.abs(rest)) .. " ") else "")
return cap((J.str(pre) .. J.str(alley) .. J.str(spin) .. J.str(words) .. J.str((if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")) .. J.str(fakieOut)))
end
if (b and b ~= 0 and b ~= "") then local s = spinWords(b, stance, a.vert, (not (grab and grab ~= 0 and grab ~= "")))
return (J.str(cap(((alley .. J.str(s)) .. (if (grab and grab ~= 0 and grab ~= "") then (" " .. J.str(grab)) else "")))) .. (if ((J_T(a.vert) and (n == 360)) and (stance ~= "fakie")) then " to fakie" else ""))
end
if oneFoot then return cap((J.str(pre) .. J.str(grab)))
end
if (grab and grab ~= 0 and grab ~= "") then return (J.str(cap((J.str(pre) .. J.str(grab)))) .. fakieOut)
end
if J_T(opts.short) then return (if (stance == "normal") then "" else cap(J.m_trim(pre)))
end
if (a.popped == false) then return (if J_T(a.vert) then "Air to fakie" else "Acid drop")
end
return (J.str(cap((if (stance == "normal") then "ollie" else (if (stance == "nollie") then "nollie" else (J.str(pre) .. "ollie"))))) .. fakieOut) end
local function outWords(o, slide) if not (o and o ~= 0 and o ~= "") then return ""
end
local b = turns((if J_T(o.body) then o.body else 0))
local n = math.abs(b)
local flips = J.m_filter(o.tricks, function(t) return (not J_T(isGrab(t))) end)
local w = {}
local _t2 = boardWords(flips, b, o.stance)
local words = _t2.words
local told = _t2.told
local rest = (b - told)
if (words and words ~= 0 and words ~= "") then J.m_push(w, words)
end
if (rest ~= 0) then J.m_unshift(w, (if (slide and slide ~= 0 and slide ~= "") then (if (n == 180) then (if (words and words ~= 0 and words ~= "") then "" else "to fakie") else (J.str((n - 90)))) else (J.str((if (words and words ~= 0 and words ~= "") then "" else (J.str(dirName(rest)) .. " "))) .. J.str(math.abs(rest)))))
end
local s = J.m_join(J.m_filter(w, J.T), " ")
local g = J.m_join(J.m_map(J.m_filter(o.tricks, isGrab), function(t) return t.def.say end), " ")
if (not (s and s ~= 0 and s ~= "") and not (g and g ~= 0 and g ~= "")) then return ""
end
return ((" " .. J.m_join(J.m_filter({[0] = s, g}, J.T), " ")) .. (if (s == "to fakie") then "" else " out")) end
local function grind(it) local side = sideName(it.side, it.goofy)
local a = it["in"]
local slide = (math.abs((if J_T(it.def.move.yaw) then it.def.move.yaw else 0)) >= 60)
local stance = J_either((if J_T(it.stance) then it.stance else (if (a and a ~= 0 and a ~= "") then a.stance else a)), "normal")
local def = it.def
local body = (if (a and a ~= 0 and a ~= "") then turns((if J_T(a.body) then a.body else 0)) else 0)
local name = def.say
local head = ""
if J_T(def.signature) then return (cap((PRE[stance] + name)) + outWords(it.out, slide))
end
if (a and a ~= 0 and a ~= "") then local turn = body
if (slide and (math.abs(a.body) > 200)) then turn = 0
head = (J.str(dirName(a.body)) .. " 270 ")
elseif slide then turn = 0
end
if ((math.abs(turn) == 180) and (stance == "normal")) then local own = ({["feeble-grind"] = "hurricane-grind", ["smith-grind"] = "sugarcane-grind"})[def.id]
if ((own and own ~= 0 and own ~= "") and not J_T(J_len(a.tricks))) then return (J.str(cap((J.str((if (side and side ~= 0 and side ~= "") then (J.str(side) .. " ") else "")) .. J.str(say(own))))) .. J.str(outWords(it.out, slide)))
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
local function hold(it) local a = it["in"]
local stance = J_either((if J_T(it.stance) then it.stance else (if (a and a ~= 0 and a ~= "") then a.stance else a)), "normal")
local name = it.def.say
if (it.kind == "stance") then return cap(name)
end
if (it.kind == "lip") then return cap((((if ((stance == "fakie") and not J.m_test(J.regex("fakie", ""), name)) then "fakie " else "") .. (if ((a and a ~= 0 and a ~= "") and J_T(J_len(a.tricks))) then (J.str(lower(air(J.assign({}, a, {vert = false, body = 0}), {short = true}))) .. " to ") else "")) .. J.str(name)))
end
local w = (if ((a and a ~= 0 and a ~= "") and ((J_T(J_len(a.tricks)) or J_T(turns((if J_T(a.body) then a.body else 0)))) or J_T(a.foot))) then (J.m_replace(lower(air(J.assign({}, a, {vert = false}), {short = true})), J.regex(" 180$", ""), " 180") .. " ") else (if (stance == "nollie") then "" else PRE[stance]))
return (J.str(cap((J.str(w) .. J.str(name)))) .. J.str(outWords(it.out, false))) end
local function name(it) if (it.kind == "plain") then return it.name
end
if (it.kind == "air") then return air(it.air)
end
if (it.kind == "grind") then return grind(it)
end
return hold(it) end
local function settle(a) local byId = byId
local b = turns((if J_T(a.body) then a.body else 0))
local mir = (if (a.stance == "nollie") then -1 else 1)
local out = {}
for _, t in J_each(a.tricks) do local d = t.def
local m = (if J_T(d.move) then d.move else {})
if ((((((d.family ~= "air") or J_T(d.signature)) or not J.m_includes(d.ctx, "special")) or J_T(m.boardOff)) or J_T(m.flipAxis)) or (math.abs((b - ((if J_T(m.body) then m.body else 0) * mir))) < 180)) then J.m_push(out, t)
continue
end
if J_T(m.roll) then J.m_push(out, J.assign({}, t, J.all({def = byId[(if (m.roll > 0) then "kickflip" else "heelflip")], kind = "flip", hold = 0}, {"def"})))
end
if J_T(m.hand) then J.m_push(out, J.assign({}, t, J.all({kind = "grab", def = byId[(if (m.edge == "tail") then "benihana" else (if (m.edge == "heel") then "stalefish" else (if (m.hand == "front") then "mute-grab" else "indy-grab")))]}, {"def"})))
end
end
a.tricks = out
return a end
local function counts(it) local byId = byId
local out = J.Set()
local stance = J_either((function() local _t3 = (if J_T(it.stance) then it.stance else (if J_T(it.air) then it.air.stance else it.air)); return if J_T(_t3) then _t3 else (if J_T(it["in"]) then it["in"].stance else it["in"]) end)(), "normal")
local function add(n) local id = J.m_get(words, key(n))
if (id and id ~= 0 and id ~= "") then J.m_add(out, id)
end end
local function both(d) local out = out
local tricks = tricks
local stance = stance
J.m_add(out, d.id)
for _, t in J_each(tricks) do if (((J_T(t.variant) and (t.variant.of == d.id)) and (t.variant.stance == stance)) and not J_T(t.variant.vert)) then J.m_add(out, t.id)
end
end end
add(name(it))
for _, a in J_next, {[0] = it.air, it["in"], it.out, n = 3}, -1 do if (a and a ~= 0 and a ~= "") then local n = turns((if J_T(a.body) then a.body else 0))
add(air(a))
if J_T(a.foot) then both(a.foot)
end
for _, t in J_each(a.tricks) do both(t.def)
end
if ((not J_T(J_len(a.tricks)) and not J_T(a.foot)) and (a.popped ~= false)) then J.m_add(out, "ollie")
if ((((a == it.air) and not J_T(a.vert)) and not (n and n ~= 0 and n ~= "")) and J_T(byId[({nollie = "nollie", fakie = "fakie-ollie", switch = "switch-ollie"})[a.stance]])) then J.m_add(out, ({nollie = "nollie", fakie = "fakie-ollie", switch = "switch-ollie"})[a.stance])
end
end
if J_T(a.vert) then local big = ({[540] = "ollie-540", [720] = "720", [900] = "900", [1080] = "1080", [1260] = "1260"})[math.abs(n)]
local g = J.m_find(a.tricks, isGrab)
local gid = (if (g and g ~= 0 and g ~= "") then g.def.id else g)
if ((math.abs(n) >= 720) and (big and big ~= 0 and big ~= "")) then J.m_add(out, big)
end
if ((n == 540) and not J_T(J_len(a.tricks))) then J.m_add(out, "ollie-540")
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
for _, f in J_next, {[0] = "kickflip", "heelflip"}, -1 do if ((gid == "indy-grab") and J.m_some(a.tricks, function(t) return (t.def.id == f) end)) then J.m_add(out, (J.str(f) .. "-indy"))
end
end
if J_T(a.alley) then J.m_add(out, "alley-oop")
end
end
if (((a.popped == false) and not J_T(a.vert)) and not J_T(J_len(a.tricks))) then J.m_add(out, "acid-drop")
end
end
end
if J_T(it.def) then both(it.def)
end
return J.m_filter(J_copy(out), function(id) return byId[id] end) end
return {name = name, air = air, settle = settle, counts = counts, find = find, byId = byId, sideName = sideName} end
return {stanceOf = stanceOf, turns = turns, createNaming = createNaming}
