-- Lets the converted scripts find each other outside Roblox. Used by the tests, which run with Lune.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local kept = {}
local function node(path) return setmetatable({ path = path }, { __index = function(_, k) if k == "Parent" then return node((string.match(path, "^(.*)/[^/]+$"))) end return node(path .. "/" .. k) end }) end
local function need(n)
  local p = n.path; if kept[p] == nil then
    local f = luau.load(luau.compile(fs.readFile(p .. ".luau"), { optimizationLevel = 2, debugLevel = 1 }), { debugName = p, codegenEnabled = not _G.PLAIN, injectGlobals = true, environment = { script = node(p), require = need } }); kept[p] = f()
  end return kept[p]
end
return { need = need, src = node("src"), text = function(p) return fs.readFile(p) end }
