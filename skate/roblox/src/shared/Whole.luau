-- Is a set of models here with all its pieces? Roblox sends them one by one, and does not promise in which order: the word that they are there may come before they do.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local seen = {}
return function(note, folder)
  if seen[note] then return true end
  local many = folder and ReplicatedStorage:GetAttribute(note) == "here" and folder:GetAttribute("Pieces")
  if many and #folder:GetChildren() >= many then seen[note] = true end return seen[note] == true
end
