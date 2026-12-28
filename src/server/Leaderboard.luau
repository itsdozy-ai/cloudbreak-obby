--!strict
-- The "fastest runs" boards at the start and the finish.

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local timeText = require(ReplicatedStorage.Shared.TimeText)

local Leaderboard = {}

local store: OrderedDataStore?
do
	local ok, result = pcall(function()
		return DataStoreService:GetOrderedDataStore(Config.BoardKey)
	end)
	if ok then
		store = result
	end
end

type Row = { rank: TextLabel, name: TextLabel, time: TextLabel }
type Board = { rows: { Row }, note: TextLabel }
local boards: { Board } = {}
local names: { [number]: string } = {}

local INK = Color3.fromRGB(28, 32, 54)
local GOLD = Color3.fromRGB(255, 209, 82)
local PALE = Color3.fromRGB(232, 236, 250)

local function text(parent: Instance, value: string, size: number, color: Color3, position: UDim2, extent: UDim2, align: Enum.TextXAlignment): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	label.Text = value
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = align
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Position = position
	label.Size = extent
	label.Parent = parent
	return label
end

local function build(part: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1300, 1000)
	gui.LightInfluence = 0

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = INK
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	text(frame, "FASTEST RUNS", 104, GOLD, UDim2.fromOffset(60, 36), UDim2.fromOffset(1180, 110), left)
	local note = text(frame, "Loading times", 60, PALE, UDim2.fromOffset(60, 190), UDim2.fromOffset(1180, 80), left)

	local rows: { Row } = {}
	for i = 1, Config.BoardSize do
		local y = 176 + (i - 1) * 78
		local color = if i == 1 then GOLD else PALE
		table.insert(rows, {
			rank = text(frame, "", 60, color, UDim2.fromOffset(60, y), UDim2.fromOffset(90, 72), left),
			name = text(frame, "", 60, color, UDim2.fromOffset(160, y), UDim2.fromOffset(740, 72), left),
			time = text(frame, "", 60, color, UDim2.fromOffset(910, y), UDim2.fromOffset(330, 72), right),
		})
	end
	gui.Parent = part
	table.insert(boards, { rows = rows, note = note })
end

local function nameOf(userId: number): string
	if not names[userId] then
		local player = Players:GetPlayerByUserId(userId)
		if player then
			names[userId] = player.Name
		else
			local ok, result = pcall(function()
				return Players:GetNameFromUserIdAsync(userId)
			end)
			if not ok then
				return "Player"
			end
			names[userId] = result
		end
	end
	return names[userId]
end

local function show(entries: { { key: string, value: number } }, message: string)
	for _, board in boards do
		board.note.Text = if #entries == 0 then message else ""
		for i, row in board.rows do
			local entry = entries[i]
			row.rank.Text = if entry then tostring(i) else ""
			row.name.Text = if entry then nameOf(tonumber(entry.key) or 0) else ""
			row.time.Text = if entry then timeText(entry.value / 1000) else ""
		end
	end
end

function Leaderboard.refresh()
	local currentStore = store
	if not currentStore then
		show({}, "Times appear once the game is published")
		return
	end
	local ok, result = pcall(function()
		return currentStore:GetSortedAsync(true, Config.BoardSize):GetCurrentPage()
	end)
	if ok then
		show(result, "No times yet. Be the first!")
	else
		warn("Could not load the leaderboard:", result)
	end
end

function Leaderboard.submit(userId: number, seconds: number)
	local currentStore = store
	if not currentStore then
		return
	end
	local milliseconds = math.floor(seconds * 1000 + 0.5)
	local ok, result = pcall(function()
		return currentStore:UpdateAsync(tostring(userId), function(old: any)
			if type(old) == "number" and old <= milliseconds then
				return nil -- keep the faster time
			end
			return milliseconds
		end)
	end)
	if not ok then
		warn("Could not submit a time:", result)
	end
	Leaderboard.refresh()
end

function Leaderboard.start()
	for _, part in CollectionService:GetTagged("Leaderboard") do
		if part:IsA("BasePart") then
			build(part)
		end
	end
	task.spawn(function()
		while true do
			Leaderboard.refresh()
			task.wait(Config.BoardRefreshSeconds)
		end
	end)
end

return Leaderboard
