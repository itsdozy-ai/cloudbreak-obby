--!strict
-- The cartoon look: black outlines round the players, Mr. Grumbley, the people
-- and the stretch of course ahead. Roblox draws at most 255 outlines, so they go
-- on whole models, and the ones for the course move along with the player.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Ink = {}

local BLACK = Color3.fromRGB(8, 8, 14)
local holder: Folder
local ahead: { Highlight } = {}
local outlines: { [Player]: Highlight } = {}
local stages: { [number]: Instance } = {}

local function outline(what: Instance?): Highlight
	local ink = Instance.new("Highlight")
	ink.FillTransparency = 1
	ink.OutlineTransparency = 0
	ink.OutlineColor = BLACK
	ink.DepthMode = Enum.HighlightDepthMode.Occluded -- never through walls
	ink.Adornee = what :: any
	ink.Parent = holder
	return ink
end

local function follow(player: Player)
	local ink = outline(player.Character)
	player.CharacterAdded:Connect(function(character)
		ink.Adornee = character
	end)
	outlines[player] = ink
end

function Ink.start()
	holder = Instance.new("Folder")
	holder.Name = "Ink"
	holder.Parent = workspace -- not PlayerGui, which is emptied on every respawn
	for _, player in Players:GetPlayers() do
		follow(player)
	end
	Players.PlayerAdded:Connect(follow)
	Players.PlayerRemoving:Connect(function(player)
		if outlines[player] then
			outlines[player]:Destroy()
			outlines[player] = nil
		end
	end)
	outline(CollectionService:GetTagged("Villain")[1])
	for _, neighbour in CollectionService:GetTagged("Neighbour") do
		outline(neighbour)
	end
	for _, dancer in CollectionService:GetTagged("Dancer") do
		local style = dancer:GetAttribute("Style")
		if style == "Rapper" or style == "DJ" or style == "Keys" or style == "Break" then
			outline(dancer)
		end
	end
	local map = workspace:WaitForChild("Map")
	for _, model in map.Stages:GetChildren() do
		local index = tonumber(string.match(model.Name, "^(%d+)"))
		if index then
			stages[index] = model
		end
	end
	for i = 1, 2 do
		ahead[i] = outline(nil)
	end
end

function Ink.setStage(stage: number)
	for i, ink in ahead do
		ink.Adornee = stages[stage + i - 1] :: any
	end
end

return Ink
