--!strict
-- How two savings of one player become one, so that nothing he won is lost: when he is back before the last server has written, or when his progress could not be fetched at first.
local HttpService = game:GetService("HttpService")
local Kept = {}
local MOST = 600 -- more names than that no player has
function Kept.read(text: any): any local ok, t = pcall(function() return HttpService:JSONDecode(text) end); return if ok and type(t) == "table" then t else nil end
function Kept.count(n: any): number local v = tonumber(n) or 0; return if v >= 0 and v < 1e12 then math.floor(v) else 0 end
local function both(a: any, b: any): { string }
	local out: { string }, seen: { [string]: boolean } = {}, {}
	for _, l in { a, b } do if type(l) == "table" then for _, s in l do if type(s) == "string" and not seen[s] and #out < MOST then seen[s] = true; table.insert(out, s) end end end end
	return out
end
--- What the rules keep: landed tricks, letters, goals and the best line. latest: b was written later than a.
local function rules(a: any, b: any, latest: boolean): any
	if not a or not b then return a or b end
	local new = if latest then b else a; local from, to = tonumber(a.again) or 0, tonumber(b.again) or 0
	local o = table.clone(if from > to then a elseif to > from then b else new); o.slots = new.slots; if from ~= to then return o end -- he started over in one of them: only that one counts
	o.landed, o.letters = both(a.landed, b.landed), both(a.letters, b.letters)
	local goals: { [string]: number } = {}; for _, l in { a.goals, b.goals } do if type(l) == "table" then for id, v in l do if type(id) == "string" and type(v) == "number" then local was = goals[id] or 0; goals[id] = if v == -1 or was == -1 then -1 else math.max(was, v) end end end end o.goals = goals
	local x, y = a.best, b.best; if type(x) == "table" and (type(y) ~= "table" or (tonumber(x.points) or 0) > (tonumber(y.points) or 0)) then o.best = x else o.best = y end
	return o
end
--- old: what is kept, or nothing. new: what his game says. gain: the points won since the two parted. latest: what he chose last (board, settings, buttons) is in the new one.
function Kept.join(old: any, new: any, gain: number, latest: boolean): any
	if not old then local o = table.clone(new); o.points = Kept.count(gain); return o end
	local o = table.clone(if latest then new else old); o.points = Kept.count(old.points) + Kept.count(gain)
	local r = rules(Kept.read(old.rules), Kept.read(new.rules), latest); o.rules = if r then HttpService:JSONEncode(r) else nil
	return o
end
return Kept
