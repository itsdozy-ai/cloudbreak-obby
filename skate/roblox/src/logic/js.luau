--!native
--!optimize 2
-- What the converted code needs from JavaScript. Lists count from 0: {[0] = a, b, c}. A list with holes also keeps its length in `n`.
local J = {}
local floor, huge = math.floor, math.huge

function J.T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
function J.either(a, b) if a and a ~= 0 and a ~= "" and a == a then return a end return b end
function J.nn(a, b) if a ~= nil then return a end return b end
function J.finite(v) return type(v) == "number" and v == v and v < huge and v > -huge end
function J.nan(v) return type(v) ~= "number" or v ~= v end
function J.under(v) return if floor(v) == v then v - 1 else floor(v) end
function J.over(v) return if floor(v) == v then v + 1 else math.ceil(v) end
function J.hypot(a, b, c, d) return math.sqrt(a * a + (if b then b * b else 0) + (if c then c * c else 0) + (if d then d * d else 0)) end
function J.trunc(v) return if v < 0 then math.ceil(v) else floor(v) end
function J.cbrt(v) return if v < 0 then -((-v) ^ (1 / 3)) else v ^ (1 / 3) end
function J.fround(v) return v end
local function signed(v) return if v >= 2147483648 then v - 4294967296 else v end
function J.int(v) if v ~= v or v == huge or v == -huge then return 0 end if v > -2147483648 and v < 2147483648 then return if v < 0 then math.ceil(v) else floor(v) end return signed(bit32.band(if v < 0 then math.ceil(v) else floor(v), 0xffffffff)) end
local function u32(v) return (if v < 0 then math.ceil(v) else floor(v)) % 4294967296 end
function J.bor(a, b) return signed(bit32.bor(u32(a), u32(b))) end
function J.band(a, b) return signed(bit32.band(u32(a), u32(b))) end
function J.bxor(a, b) return signed(bit32.bxor(u32(a), u32(b))) end
function J.shl(a, b) return signed(bit32.lshift(u32(a), b)) end
function J.sar(a, b) return signed(bit32.arshift(u32(a), b)) end
function J.shr(a, b) return bit32.rshift(u32(a), b) end
function J.imul(a, b) a, b = u32(a), u32(b); local ah, al = floor(a / 65536), a % 65536; return signed(((ah * b) % 65536 * 65536 + al * (b % 65536) + (al * floor(b / 65536)) % 65536 * 65536) % 4294967296) end

function J.typeof(v) local t = type(v); return if t == "nil" then "undefined" elseif t == "table" then "object" else t end
function J.str(v) if type(v) == "number" then return if floor(v) == v and math.abs(v) < 1e15 then string.format("%d", v) else tostring(v) end if v == nil then return "undefined" end return tostring(v) end
function J.num(v) if v == nil then return 0 / 0 end if type(v) == "boolean" then return if v then 1 else 0 end if v == "" then return 0 end return tonumber(v) or 0 / 0 end
function J.log(...) local t = { ... }; for i = 1, select("#", ...) do t[i] = J.str(t[i]) end warn(table.concat(t, " ")) end

-- ---------------------------------------------------------------- lists
local function len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return #t + (if t[0] ~= nil then 1 else 0) end
J.len = len
function J.size(t) return t.count end
function J.zeros(n, holes) if type(n) == "table" then return J.from(n) end n = n or 0; if holes then return { n = n } end if n == 0 then return {} end local t = table.create(n, 0); t[n] = nil; t[0] = 0; return t end
function J.isArray(t) return type(t) == "table" and not t.isMap and (t[0] ~= nil or next(t) == nil or type(t.n) == "number") end
function J.unpack(t) local n = len(t); if n == 0 then return end return t[0], table.unpack(t, 1, n - 1) end
function J.pack(...) local n, t = select("#", ...), {}; local v = { ... }; for i = 1, n do t[i - 1] = v[i] end return t end
function J.of(...) return J.pack(...) end
local function push(t, v) local n = len(t); t[n] = v; if type(t.n) == "number" then t.n = n + 1 elseif v == nil then t.n = n + 1 end end
function J.m_push(t, ...) if t.push then return t.push(...) end for i = 1, select("#", ...) do push(t, (select(i, ...))) end return len(t) end
function J.cut(t, n) for i = n, len(t) - 1 do t[i] = nil end if type(t.n) == "number" then t.n = n end end
--- One value after another out of a list, a string, a Map or a Set.
function J.each(t)
  if type(t) == "string" then local i = 0; return function() i += 1; if i <= #t then return i, string.sub(t, i, i) end return nil end end
  if t.isMap then local i, list, map = 0, t.order, t.isMap == "map"; return function() i += 1; while list[i] ~= nil and t.at[list[i]] ~= i do i += 1 end local k = list[i]; if k == nil then return nil end return i, if map then { [0] = k, t.vals[k] } else k end end
  local i = -1; return function() i += 1; if i < len(t) then return i, t[i] end return nil end
end
function J.list(t) if type(t) == "table" and not t.isMap then return t end local o, n = {}, 0; for _, v in J.each(t) do o[n] = v; n += 1 end return o end
function J.from(t, f)
  if type(t) == "table" and not t.isMap and type(t.length) == "number" then local o = {}; for i = 0, t.length - 1 do o[i] = if f then f(nil, i) else nil end return o end
  local o, n = {}, 0; for _, v in J.each(t) do o[n] = if f then f(v, n) else v; n += 1 end return o
end
function J.join(...) local o, n, holes = {}, 0, false; for k = 1, select("#", ...) do local l = select(k, ...); for i = 0, len(l) - 1 do o[n] = l[i]; if l[i] == nil then holes = true end n += 1 end end if holes then o.n = n end return o end
function J.all(t, keys) return setmetatable(t, { keys = keys }) end
function J.assign(t, ...) for k = 1, select("#", ...) do local o = select(k, ...); if type(o) == "table" then local m = getmetatable(o); if m and m.keys then for _, a in m.keys do t[a] = nil end end for a, b in next, o do t[a] = b end end end return t end
function J.without(t, skip) local o = {}; for k, v in t do if not skip[k] then o[k] = v end end return o end
function J.same(t) return t end
function J.keys(t) local o = {}; if J.isArray(t) then for i = 0, len(t) - 1 do push(o, J.str(i)) end return o end local l = {}; for k in t do table.insert(l, k) end table.sort(l, function(a, b) if type(a) == type(b) then return a < b end return type(a) == "number" end); for i, k in l do o[i - 1] = k end return o end
function J.vals(t) if J.isArray(t) then return t end return J.m_map(J.keys(t), function(k) return t[k] end) end
function J.entries(t) return J.m_map(J.keys(t), function(k) return { [0] = k, t[if type(k) == "string" and J.isArray(t) then tonumber(k) else k] } end) end
function J.fromEntries(l) local o = {}; for _, e in J.each(l) do o[e[0]] = e[1] end return o end
function J.getters(t, get) return setmetatable(t, { __index = function(s, k) local g = get[k]; if g then return g() end return nil end }) end
function J.define(t, k, d) local m = getmetatable(t); local old = m and m.__index; return setmetatable(t, { __index = function(s, q) if q == k then return d.get() end if old then return old(s, q) end return nil end }) end

local function own(o, k) return type(o) == "table" and type(rawget(o, k)) == "function" end
function J.m_map(t, f, ...) if own(t, "map") then return t.map(f, ...) end local o, n = {}, len(t); local holes = false; for i = 0, n - 1 do local v = f(t[i], i, t); o[i] = v; if v == nil then holes = true end end if holes then o.n = n end return o end
function J.m_filter(t, f) local o, n = {}, 0; for i = 0, len(t) - 1 do if J.T(f(t[i], i)) then o[n] = t[i]; n += 1 end end return o end
function J.m_forEach(t, f) if t.isMap then for _, v in J.each(t) do if t.isMap == "map" then f(v[1], v[0]) else f(v) end end return end for i = 0, len(t) - 1 do f(t[i], i) end end
function J.m_some(t, f) for i = 0, len(t) - 1 do if J.T(f(t[i], i)) then return true end end return false end
function J.m_every(t, f) for i = 0, len(t) - 1 do if not J.T(f(t[i], i)) then return false end end return true end
function J.m_find(t, f) for i = 0, len(t) - 1 do if J.T(f(t[i], i)) then return t[i] end end return nil end
function J.m_findIndex(t, f) for i = 0, len(t) - 1 do if J.T(f(t[i], i)) then return i end end return -1 end
function J.m_reduce(t, f, a) local i = 0; if a == nil then a = t[0]; i = 1 end for k = i, len(t) - 1 do a = f(a, t[k], k) end return a end
function J.m_indexOf(t, v) if type(t) == "string" then return (string.find(t, v, 1, true) or 0) - 1 end for i = 0, len(t) - 1 do if t[i] == v then return i end end return -1 end
function J.m_includes(t, v) return J.m_indexOf(t, v) >= 0 end
function J.m_slice(t, a, b, ...)
  if own(t, "slice") then return t.slice(a, b, ...) end
  local n = len(t); a = a or 0; b = b or n; if a < 0 then a = math.max(0, n + a) end if b < 0 then b = n + b end b = math.min(b, n)
  if type(t) == "string" then return string.sub(t, a + 1, b) end local o = {}; for i = a, b - 1 do o[i - a] = t[i] end if type(t.n) == "number" then o.n = math.max(0, b - a) end return o
end
J.m_subarray = J.m_slice
function J.m_splice(t, at, count, ...) local n, add = len(t), select("#", ...); if at < 0 then at = math.max(0, n + at) end count = math.min(count or n - at, n - at); local out, tail = {}, {}; for i = 0, count - 1 do out[i] = t[at + i] end for i = at + count, n - 1 do tail[#tail + 1] = t[i] end for i = at, n - 1 do t[i] = nil end for i = 1, add do t[at + i - 1] = (select(i, ...)) end for i, v in tail do t[at + add + i - 1] = v end if type(t.n) == "number" then t.n = n - count + add end return out end
function J.m_pop(t) local n = len(t); if n == 0 then return nil end local v = t[n - 1]; t[n - 1] = nil; if type(t.n) == "number" then t.n = n - 1 end return v end
function J.m_shift(t) if own(t, "shift") then return t.shift() end return J.m_splice(t, 0, 1)[0] end
function J.m_unshift(t, ...) J.m_splice(t, 0, 0, ...); return len(t) end
function J.m_concat(t, ...) return J.join(t, ...) end
function J.m_reverse(t) local n = len(t); for i = 0, floor(n / 2) - 1 do t[i], t[n - 1 - i] = t[n - 1 - i], t[i] end return t end
function J.m_flat(t, ...) if own(t, "flat") then return t.flat(...) end local o, n = {}, 0; for i = 0, len(t) - 1 do local v = t[i]; if J.isArray(v) then for k = 0, len(v) - 1 do o[n] = v[k]; n += 1 end else o[n] = v; n += 1 end end return o end
function J.m_flatMap(t, f) return J.m_flat(J.m_map(t, f)) end
function J.m_join(t, s) if own(t, "join") then return t.join(s) end local l = {}; for i = 0, len(t) - 1 do l[i + 1] = if t[i] == nil then "" else J.str(t[i]) end return table.concat(l, s or ",") end
--- Keeps the order of equals, as JavaScript does.
function J.m_sort(t, f)
  local n, l = len(t), {}; for i = 0, n - 1 do l[i + 1] = { t[i], i } end
  table.sort(l, function(a, b) local c; if f then c = f(a[1], b[1]); if type(c) == "boolean" then c = if c then 1 else 0 end else local x, y = J.str(a[1]), J.str(b[1]); c = if x < y then -1 elseif x > y then 1 else 0 end if c == 0 or c ~= c then return a[2] < b[2] end return c < 0 end)
  for i, v in l do t[i - 1] = v[1] end return t
end
function J.m_at(t, i, ...) if own(t, "at") then return t.at(i, ...) end return t[if i < 0 then len(t) + i else i] end
function J.m_fill(t, v, a, b) if own(t, "fill") then return t.fill(v, a, b) end for i = a or 0, (b or len(t)) - 1 do t[i] = v end return t end

-- ---------------------------------------------------------------- Map and Set, in the order things went in
local function put(m, k, v) if m.at[k] == nil then table.insert(m.order, k); m.at[k] = #m.order; m.count += 1 end if m.isMap == "map" then m.vals[k] = v end return m end
function J.Map(l) local m = { isMap = "map", order = {}, at = {}, vals = {}, count = 0 }; if l then for _, e in J.each(l) do put(m, e[0], e[1]) end end return m end
function J.Set(l) local m = { isMap = "set", order = {}, at = {}, count = 0 }; if l then for _, e in J.each(l) do put(m, e) end end return m end
function J.m_get(m, k, ...) if m.isMap then return m.vals[k] end return m.get(k, ...) end
function J.m_has(m, k, ...) if m.isMap then return k ~= nil and m.at[k] ~= nil end return m.has(k, ...) end
function J.m_add(m, v, ...) if m.isMap then return put(m, v) end return m.add(v, ...) end
function J.m_delete(m, k) if m.at[k] == nil then return false end m.order[m.at[k]] = false; m.at[k] = nil; m.count -= 1; if m.vals then m.vals[k] = nil end return true end
function J.m_clear(m, ...) if not m.isMap then return m.clear(...) end m.order, m.at, m.count = {}, {}, 0; if m.vals then m.vals = {} end end
function J.m_values(m) local o = {}; for _, e in J.each(m) do push(o, if m.isMap == "map" then e[1] else e) end return o end
function J.m_keys(m) local o = {}; for _, e in J.each(m) do push(o, if m.isMap == "map" then e[0] else e) end return o end
function J.m_entries(m) if m.isMap then return J.list(m) end return J.m_map(m, function(v, i) return { [0] = i, v } end) end
function J.m_set(m, a, b, ...) if m.isMap then return put(m, a, b) end if own(m, "set") then return m.set(a, b, ...) end b = b or 0; for i = 0, len(a) - 1 do m[b + i] = a[i] end return nil end

-- ---------------------------------------------------------------- text
function J.m_startsWith(s, p) return string.sub(s, 1, #p) == p end
function J.m_endsWith(s, p) return p == "" or string.sub(s, -#p) == p end
function J.m_toLowerCase(s) return string.lower(s) end
function J.m_toUpperCase(s) return string.upper(s) end
function J.m_charAt(s, i) return string.sub(s, i + 1, i + 1) end
function J.m_trim(s) return (string.match(s, "^%s*(.-)%s*$")) end
function J.m_padStart(s, n, c) return string.rep(c or " ", n - #s) .. s end
function J.m_toFixed(v, n) return string.format("%." .. (n or 0) .. "f", v) end
function J.m_split(s, by) local o = {}; if by == "" then for i = 1, #s do o[i - 1] = string.sub(s, i, i) end return o end for i, p in string.split(s, by) do o[i - 1] = p end return o end

-- ---------------------------------------------------------------- patterns: a small matcher that tries one way after another
local kept = {}
local function parse(src)
  local i, groups, alt = 1, 0, nil
  local function class()
    i += 1; local neg, set = false, {}; if string.sub(src, i, i) == "^" then neg = true; i += 1 end
    while string.sub(src, i, i) ~= "]" do
      local c = string.sub(src, i, i); if c == "\\" then i += 1; c = "\\" .. string.sub(src, i, i) end
      if string.sub(src, i + 1, i + 1) == "-" and string.sub(src, i + 2, i + 2) ~= "]" then table.insert(set, { c, string.sub(src, i + 2, i + 2) }); i += 3 else table.insert(set, c); i += 1 end
    end
    i += 1; return { "class", set, neg }
  end
  local function atom()
    local c = string.sub(src, i, i); if c == "[" then return class() end i += 1
    if c == "." then return { "any" } elseif c == "^" then return { "start" } elseif c == "$" then return { "stop" } end
    if c == "\\" then local d = string.sub(src, i, i); i += 1; if d == "b" then return { "edge" } end return { "class", { if string.find(d, "[wdsWDS]") then "\\" .. d else d }, false } end
    if c == "(" then
      local kind = "group"; if string.sub(src, i, i + 1) == "?:" then i += 2; kind = "plain" elseif string.sub(src, i, i + 1) == "?=" then i += 2; kind = "ahead" elseif string.sub(src, i, i + 1) == "?!" then i += 2; kind = "notahead" end
      local g = nil; if kind == "group" then groups += 1; g = groups end local a = alt(); i += 1; return { kind, a, g }
    end
    return { "class", { c }, false }
  end
  alt = function()
    local ways, seq = {}, {}
    while i <= #src do
      local c = string.sub(src, i, i); if c == ")" then break end
      if c == "|" then i += 1; table.insert(ways, seq); seq = {}; continue end
      local a, lo, hi, q = atom(), 1, 1, string.sub(src, i, i)
      if q == "*" then lo, hi = 0, 999; i += 1 elseif q == "+" then lo, hi = 1, 999; i += 1 elseif q == "?" then lo, hi = 0, 1; i += 1
      elseif q == "{" then local e = string.find(src, "}", i, true); local x, y = string.match(string.sub(src, i + 1, e - 1), "^(%d+)(.*)$"); lo = tonumber(x); hi = if y == "" then lo elseif y == "," then 999 else tonumber(string.sub(y, 2)); i = e + 1 end
      local lazy = false; if (lo ~= 1 or hi ~= 1) and string.sub(src, i, i) == "?" then lazy = true; i += 1 end
      table.insert(seq, { a = a, lo = lo, hi = hi, lazy = lazy })
    end
    table.insert(ways, seq); return ways
  end
  return alt()
end
local function one(m, c, fold)
  if fold then c = string.lower(c) end
  if type(m) == "table" then local a, b = m[1], m[2]; return c >= a and c <= b or fold and string.upper(c) >= a and string.upper(c) <= b end
  if #m == 2 then local d = string.sub(m, 2); if d == "w" then return string.find(c, "[%w_]") ~= nil elseif d == "d" then return string.find(c, "%d") ~= nil elseif d == "s" then return string.find(c, "%s") ~= nil elseif d == "S" then return string.find(c, "%S") ~= nil elseif d == "W" then return string.find(c, "[^%w_]") ~= nil elseif d == "D" then return string.find(c, "%D") ~= nil end m = d end
  return c == (if fold then string.lower(m) else m)
end
local run
local function atomAt(a, s, i, cap, fold, k)
  local t = a[1]
  if t == "class" or t == "any" then if i > #s then return nil end if t == "class" then local c, yes = string.sub(s, i, i), false; for _, m in a[2] do if one(m, c, fold) then yes = true; break end end if yes == a[3] then return nil end end return k(i + 1) end
  if t == "start" then return if i == 1 then k(i) else nil elseif t == "stop" then return if i == #s + 1 then k(i) else nil end
  if t == "edge" then local function w(p) return p >= 1 and p <= #s and string.find(string.sub(s, p, p), "[%w_]") ~= nil end return if w(i - 1) ~= w(i) then k(i) else nil end
  if t == "ahead" then return if run(a[2], s, i, cap, fold, function(e) return e end) then k(i) else nil elseif t == "notahead" then return if run(a[2], s, i, cap, fold, function(e) return e end) then nil else k(i) end
  return run(a[2], s, i, cap, fold, function(e) local old; if a[3] then old = cap[a[3]]; cap[a[3]] = string.sub(s, i, e - 1) end local r = k(e); if not r and a[3] then cap[a[3]] = old end return r end)
end
local function seqAt(seq, p, s, i, cap, fold, k)
  local q = seq[p]; if not q then return k(i) end
  local function more(n, at)
    local function on() if n < q.hi then return atomAt(q.a, s, at, cap, fold, function(e) if e == at and n >= q.lo then return nil end return more(n + 1, e) end) end return nil end
    if n < q.lo then return on() end
    if q.lazy then return seqAt(seq, p + 1, s, at, cap, fold, k) or on() end
    return on() or seqAt(seq, p + 1, s, at, cap, fold, k)
  end
  return more(0, i)
end
run = function(ways, s, i, cap, fold, k) for _, seq in ways do local r = seqAt(seq, 1, s, i, cap, fold, k); if r then return r end end return nil end
local function find(re, s, from) for i = from, #s + 1 do local cap = {}; local e = run(re.ways, s, i, cap, re.fold, function(x) return x end); if e then return i, e, cap end end return nil end
function J.regex(src, flags) local key = src .. "/" .. (flags or ""); local r = kept[key]; if not r then r = { ways = parse(src), fold = string.find(flags or "", "i", 1, true) ~= nil, all = string.find(flags or "", "g", 1, true) ~= nil, isRegex = true }; kept[key] = r end return r end
function J.m_test(re, s, ...) if own(re, "test") then return re.test(s, ...) end return find(re, J.str(s), 1) ~= nil end
function J.m_exec(re, s) local a, b, cap = find(re, s, 1); if not a then return nil end local o = { [0] = string.sub(s, a, b - 1), index = a - 1 }; for i, v in cap do o[i] = v end return o end
function J.m_match(s, re) return J.m_exec(re, s) end
function J.m_replace(s, re, by)
  if type(re) == "string" then local a, b = string.find(s, re, 1, true); return if a then string.sub(s, 1, a - 1) .. (if type(by) == "function" then J.str(by(re)) else by) .. string.sub(s, b + 1) else s end
  local out, at = {}, 1
  while at <= #s + 1 do
    local a, b, cap = find(re, s, at); if not a then break end table.insert(out, string.sub(s, at, a - 1)); local whole = string.sub(s, a, b - 1)
    table.insert(out, if type(by) == "function" then J.str(by(whole, table.unpack(cap))) else (string.gsub(by, "%$(%d)", function(d) return cap[tonumber(d)] or "" end)))
    if b == a then table.insert(out, string.sub(s, a, a)); b += 1 end at = b; if not re.all then break end
  end
  table.insert(out, string.sub(s, at)); return table.concat(out)
end
function J.stringify(t) return t end
function J.parse(t) return t end
return J
