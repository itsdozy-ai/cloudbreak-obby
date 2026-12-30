--!native
--!optimize 2
-- Made by tools/to-luau.mjs from js/core/rig.js. Change that file, not this one.
local J = require(script.Parent.Parent.js)
local function J_len(t) if type(t) == "string" then return #t end local n = t.n; if type(n) == "number" then return n end return if t[0] ~= nil then #t + 1 else #t end
local function J_T(v) return v ~= nil and v ~= false and v ~= 0 and v ~= "" and v == v end
local function v3_sub(a, b) return {[0] = (a[0] - b[0]), (a[1] - b[1]), (a[2] - b[2])} end
local function J_copy(t) if type(t) == "table" and t[0] ~= nil and t.n == nil and not t.isMap then return table.clone(t) end return J.join(J.list(t)) end
local _t1 = require(script.Parent.Parent.core.math)
local v3 = _t1.v3
local L = {[0] = {[0] = "hips", nil, {[0] = 0, 0.98, 0}, n = 3}, {[0] = "spine", "hips", {[0] = 0, 1.09, -0.005}}, {[0] = "chest", "spine", {[0] = 0, 1.26, -0.015}}, {[0] = "neck", "chest", {[0] = 0, 1.5, -0.025}}, {[0] = "head", "neck", {[0] = 0, 1.59, -0.005}}, {[0] = "clavL", "chest", {[0] = 0.025, 1.45, 0}}, {[0] = "armL", "clavL", {[0] = 0.185, 1.445, -0.02}}, {[0] = "foreL", "armL", {[0] = 0.368, 1.227, -0.025}}, {[0] = "handL", "foreL", {[0] = 0.538, 1.024, -0.005}}, {[0] = "fingersL", "handL", {[0] = 0.594, 0.951, 0.005}}, {[0] = "thumbL", "handL", {[0] = 0.541, 0.997, 0.028}}, {[0] = "clavR", "chest"}, {[0] = "armR", "clavR"}, {[0] = "foreR", "armR"}, {[0] = "handR", "foreR"}, {[0] = "fingersR", "handR"}, {[0] = "thumbR", "handR"}, {[0] = "thighL", "hips", {[0] = 0.095, 0.93, 0}}, {[0] = "shinL", "thighL", {[0] = 0.105, 0.505, 0.01}}, {[0] = "footL", "shinL", {[0] = 0.11, 0.09, -0.02}}, {[0] = "toeL", "footL", {[0] = 0.125, 0.03, 0.11}}, {[0] = "thighR", "hips"}, {[0] = "shinR", "thighR"}, {[0] = "footR", "shinR"}, {[0] = "toeR", "footR"}}
local BONES = J.m_map(L, function(b) return b[0] end)
local B = J.fromEntries(J.m_map(BONES, function(n, i) return {[0] = n, i} end))
local COUNT = J_len(BONES)
local PARENT = J.m_map(L, function(b) return (if (b[1] == nil) then -1 else B[b[1]]) end)
local REST = J.m_map(L, function(b) return (if J_T(b[2]) then b[2] else (function(p) return {[0] = -(p[0]), p[1], p[2]} end)(L[B[(J.str(J.m_slice(b[0], 0, -1)) .. "L")]][2])) end)
local MIRROR = J.m_map(BONES, function(n) return (if J.m_test(J.regex("[LR]$", ""), n) then B[(J.str(J.m_slice(n, 0, -1)) .. (if J.m_endsWith(n, "L") then "R" else "L"))] else B[n]) end)
local OFFSET = J.m_map(REST, function(p, i) return (if (PARENT[i] < 0) then p else v3_sub(p, REST[PARENT[i]])) end)
local LENGTH = J.m_map(OFFSET, v3.len)
local ANKLE = 0.09
local SOLE = {heel = -0.085, toe = 0.195, half = 0.048}
local function newPose() return {p = J.m_map(REST, function(p) return J_copy(p) end), q = J.m_map(REST, function() return {[0] = 0, 0, 0, 1} end), board = {p = {[0] = 0, 0, 0}, q = {[0] = 0, 0, 0, 1}}} end
return {BONES = BONES, B = B, COUNT = COUNT, PARENT = PARENT, REST = REST, MIRROR = MIRROR, OFFSET = OFFSET, LENGTH = LENGTH, ANKLE = ANKLE, SOLE = SOLE, newPose = newPose}
