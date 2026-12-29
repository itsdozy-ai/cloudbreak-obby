-- One table for each file of a group whose files use each other.
local kept = {}
return function(name) local t = kept[name]; if not t then t = {}; kept[name] = t end return t end
