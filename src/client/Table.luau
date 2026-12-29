--!strict
-- The spades game at the gazebo: the seats, the cards on the table and in your
-- hand, the bidding, and the friends playing along. The rules are in Spades.luau.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Lines = require(ReplicatedStorage.Shared.Lines)
local Spades = require(ReplicatedStorage.Shared.Spades)
local Cards = require(script.Parent.Cards)
local Feedback = require(script.Parent.Feedback)
local Hud = require(script.Parent.Hud)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)

local Table = {}

type Moving = { part: BasePart, to: CFrame, seconds: number, from: CFrame, since: number, gone: boolean? }

local TOP = 2.34 -- height of the felt above the deck
local LEAVE = "LeaveTable"

local frame: CFrame -- the middle of the gazebo floor, looking out over the lake
local holder: Folder
local figures: { [number]: any } = {} -- by seat; you are seat 1
local fans: { [number]: { BasePart } } = {}
local moving: { Moving } = {}
local down: { BasePart } = {}
local root: any, handRow: any, bidRow: any, score: any, ask: any, leaveButton: any
local answer: BindableEvent = Instance.new("BindableEvent")
local mine = 0 -- goes up whenever a game starts or ends
local total = { 0, 0 }
local leaving = false

-- Where each seat is. Seat 1 is you, with the lake ahead. Play goes to the left.
function Table.seat(seat: number): CFrame
	local quarter = ({ 0, 3, 2, 1 })[seat]
	return frame * CFrame.Angles(0, quarter * math.pi / 2, 0) * CFrame.new(0, 0, 4.1)
end

function Table.setup(gazebo: CFrame, playerRoot: Frame, parent: Instance)
	frame = gazebo
	holder = Instance.new("Folder")
	holder.Name = "CardTable"
	holder.Parent = parent
	root = Ui.create("Frame", { Name = "Spades", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = playerRoot })
	handRow = Ui.create("Frame", { Name = "Hand", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(1190, 180), BackgroundTransparency = 1, SelectionGroup = true, Parent = root })
	score = Ui.create("Frame", { Name = "Score", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(330, 124), BackgroundColor3 = Ui.Ink, BackgroundTransparency = 0.15, Parent = root }, { Ui.corner(7) })
	for i, side in { "Us", "Them" } do
		local y = (i - 1) * 56 + 10
		Ui.text({ Name = side, Position = UDim2.fromOffset(18, y), Size = UDim2.fromOffset(170, 48), TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if i == 1 then Ui.Gold else Ui.Muted, Parent = score })
		Ui.text({ Name = side .. "Books", Position = UDim2.new(1, -150, 0, y), Size = UDim2.fromOffset(134, 48), TextSize = 26, TextXAlignment = Enum.TextXAlignment.Right, Parent = score })
	end
	ask = Ui.text({ Name = "Ask", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -300), Size = UDim2.fromOffset(900, 46), TextSize = 34, FontFace = Ui.Heading, TextColor3 = Ui.Gold, Visible = false, Parent = root })
	Ui.create("UIStroke", { Color = Ui.Ink, Thickness = 3, Parent = ask })
	bidRow = Ui.create("Frame", { Name = "Bids", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -212), Size = UDim2.fromOffset(700, 76), BackgroundTransparency = 1, Visible = false, SelectionGroup = true, Parent = root })
	leaveButton = Ui.create("TextButton", { Name = "Leave", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 142), Size = UDim2.fromOffset(330, 46), BackgroundColor3 = Ui.Raised, BackgroundTransparency = 0.15, Text = "", TextSize = 22, TextColor3 = Ui.Pale, FontFace = Ui.Body, Selectable = false, Visible = false, Parent = root }, { Ui.corner(6) })
	leaveButton.Activated:Connect(function()
		answer:Fire("leave")
	end)
end

-- Puts the three friends on their stools.
function Table.sit(friends: { any })
	for i, figure in friends do
		figures[i + 1] = figure
		figure.at = Table.seat(i + 1)
		figure.move = "sit"
	end
end

-- Puts you on yours, or takes you away again.
function Table.you(figure: any?)
	figures[1] = figure
	if figure then
		figure.at = Table.seat(1)
		figure.move = "sit"
	end
end

local function clearFan(seat: number)
	for _, card in fans[seat] or {} do
		if figures[seat] then
			figures[seat]:remove(card)
		end
	end
	fans[seat] = {}
end

-- The cards fanned out in a friend's left hand.
local function fan(seat: number, count: number)
	clearFan(seat)
	local figure = figures[seat]
	if not figure then
		return
	end
	for i = 1, count do
		local card = Cards.part(nil, figure.model, 0.36)
		local spread = (i - (count + 1) / 2) * 0.1
		figure:add(card, "ForeL", CFrame.new((figure.pivot.HandL :: Vector3) + Vector3.new(0.06, -0.34, -0.2)) * Cards.Flat * CFrame.Angles(-0.25, 0, spread) * CFrame.new(0, 0.3, i * 0.008))
		fans[seat][i] = card
	end
end

-- Gives everybody at the table so many cards to hold, for a scene.
function Table.hold(count: number)
	for seat = 1, 4 do
		if figures[seat] and count > 0 then
			fan(seat, count)
			figures[seat].move = "cards"
		else
			clearFan(seat)
		end
	end
end

local function slide(part: BasePart, to: CFrame, seconds: number, gone: boolean?)
	table.insert(moving, { part = part, to = to, seconds = seconds, from = part.CFrame, since = os.clock(), gone = gone })
end

function Table.step()
	for i = #moving, 1, -1 do
		local m = moving[i]
		local t = math.clamp((os.clock() - m.since) / m.seconds, 0, 1)
		local smooth = t * t * (3 - 2 * t)
		m.part.CFrame = m.from:Lerp(m.to, smooth) + Vector3.new(0, math.sin(t * math.pi) * 0.5, 0)
		if t >= 1 then
			table.remove(moving, i)
			if m.gone then
				m.part:Destroy()
			end
		end
	end
end

-- Where a played card lands: in front of whoever played it.
local function spot(seat: number): CFrame
	local lean = ({ 0.06, -0.12, 0.1, -0.05 })[seat]
	local place = (Table.seat(seat) * CFrame.new(0, TOP + seat * 0.032, -3.1)).Position
	return CFrame.new(place) * frame.Rotation * CFrame.Angles(0, lean + math.pi / 4, 0) * Cards.Flat -- readable from where the camera is
end

local function names(): (string, string)
	return "You + " .. Talk.others[2], Talk.others[1] .. " + " .. Talk.others[3]
end

local function drawScore(round: Spades.Round)
	local us, them = names()
	score.Us.Text, score.Them.Text = us, them
	local bids = round.bids
	local function books(a: number, b: number): string
		if not bids[a] or not bids[b] then
			return "..."
		end
		return string.format("%d of %d", round.books[a] + round.books[b], bids[a] + bids[b])
	end
	score.UsBooks.Text = books(1, 3)
	score.ThemBooks.Text = books(2, 4)
end

-- `face` is the part of the button that shows. It rises while the button is
-- selected; the button itself stays put, so the mouse never falls off it.
local function button(parent: Instance, props: { [string]: any }, value: any, face: Frame?): TextButton
	local stroke = Ui.create("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(120, 124, 144), Thickness = 2 })
	local made = Ui.create("TextButton", { AutoButtonColor = false, Text = "", SelectionImageObject = Ui.create("Frame", { BackgroundTransparency = 1 }), Parent = parent })
	for name, setting in props do
		made[name] = setting
	end
	stroke.Parent = face or made
	if face then
		face.Parent = made
	end
	local function on()
		if made.Selectable then
			stroke.Color, stroke.Thickness = Ui.Gold, 5
			if face then
				face.Position = UDim2.fromOffset(0, -22)
			end
			made.ZIndex = 5
			Feedback.play("Select")
		end
	end
	local function off()
		stroke.Color, stroke.Thickness = Color3.fromRGB(120, 124, 144), 2
		if face then
			face.Position = UDim2.new()
		end
		made.ZIndex = 1
	end
	made.SelectionGained:Connect(on)
	made.SelectionLost:Connect(off)
	made.MouseEnter:Connect(on)
	made.MouseLeave:Connect(off)
	made.Activated:Connect(function()
		if made.Selectable then
			answer:Fire(value)
		end
	end)
	return made
end

local function clear(row: any)
	for _, child in row:GetChildren() do
		child:Destroy()
	end
end

-- The first thing worth selecting, for anybody on a controller.
local focus: any = nil
local function highlight(object: any)
	focus = object
	GuiService.SelectedObject = if object and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then object else nil
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	if focus and root.Visible then
		highlight(focus)
	end
end)

local CARD = 92 -- how wide each of them is, in pixels
-- Your cards along the bottom. Ones you cannot play now are dimmed.
local function drawHand(round: Spades.Round, playable: boolean)
	clear(handRow)
	local hand = round.hands[1]
	local allowed = if playable then Spades.legal(round, 1) else {}
	local step = math.min(76, 1070 / math.max(1, #hand - 1))
	local left = 595 - (step * (#hand - 1) + CARD) / 2
	local suggested: TextButton? = nil
	for i, card in hand do
		local can = table.find(allowed, card) ~= nil
		local face = Ui.create("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = if can or not playable then Cards.Paper else Color3.fromRGB(128, 128, 134) }, { Ui.corner(5) })
		local made = button(handRow, {
			Name = "Card" .. card,
			Position = UDim2.fromOffset(left + (i - 1) * step, 182 - CARD * Cards.Tall),
			Size = UDim2.fromOffset(CARD, CARD * Cards.Tall),
			BackgroundTransparency = 1,
			Selectable = can,
		}, card, face)
		Cards.face(face, card, CARD)
		if can and not suggested then
			suggested = made
		end
	end
	if playable then
		highlight(suggested)
	end
end

local function react(kind: string, seat: number, chance: number)
	if seat ~= 1 and math.random() < chance then
		local who = figures[seat].name
		Talk.chat(who, Talk.pick(Lines.Table[kind][who]), 5)
	end
end

local function throw(round: Spades.Round, seat: number, card: number)
	local before = round.broken
	local led = round.trick[round.leader]
	Spades.play(round, seat, card)
	Feedback.play("Card")
	local part = Cards.part(card, holder, 0.52)
	part.CFrame = Table.seat(seat) * CFrame.new(0, TOP + 1.4, -1.2) * CFrame.Angles(0.5, 0, 0) * Cards.Flat
	slide(part, spot(seat), 0.28)
	table.insert(down, part)
	if figures[seat] then
		figures[seat].move = "play"
		fan(seat, #round.hands[seat])
		task.delay(0.45, function()
			if figures[seat] and figures[seat].move == "play" then
				figures[seat].move = "cards"
			end
		end)
	end
	if seat ~= 1 then
		if led and Spades.suit(led) ~= 4 and Spades.suit(card) == 4 then
			react("Cut", seat, if before then 0.5 else 1)
		end
	end
end

local function wait(game_: number): any
	local value = answer.Event:Wait()
	if value == "leave" then
		leaving = true
	end
	return if mine == game_ then value else "stop"
end

-- Plays hands of spades. `stopAfter` cuts the second hand short after that many
-- books, which is when the light comes on. Returns why it ended.
function Table.play(stopAfter: number?, canLeave: string?): string
	mine += 1
	local this = mine
	root.Visible = true
	Hud.lift(true)
	total = { 0, 0 }
	leaveButton.Visible = canLeave ~= nil
	if canLeave then
		local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		leaveButton.Text = (if pad then "Y: " else "") .. canLeave
		ContextActionService:BindActionAtPriority(LEAVE, function(_, state)
			if state == Enum.UserInputState.Begin then
				answer:Fire("leave")
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.ButtonY)
	end
	-- "Leave" can come at any moment, not only when it is your turn.
	leaving = false
	local controller = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if canLeave then
			leaveButton.Text = (if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Y: " else "") .. canLeave
		end
	end)
	local listening = answer.Event:Connect(function(value)
		if value == "leave" then
			leaving = true
			Talk.stop()
		end
	end)
	local function over(): boolean
		return leaving or mine ~= this
	end

	local reason = "stop"
	local hands = 0
	local leader = math.random(4)
	while not over() do
		hands += 1
		local round = Spades.deal(leader, function(n)
			return math.random(n)
		end)
		leader = Spades.after(leader)
		Feedback.play("Shuffle")
		drawScore(round)
		for seat = 1, 4 do
			if figures[seat] then
				figures[seat].move = "cards"
				fan(seat, 13)
			end
		end
		drawHand(round, false)
		if hands == 1 then
			Talk.scene(Lines.Deal)
		elseif hands == 2 then
			Talk.scene(Lines.Deal2)
		end
		if over() then
			break
		end

		-- Bidding
		for seat = 2, 4 do
			round.bids[seat] = Spades.bid(round.hands[seat])
		end
		local advice = Spades.bid(round.hands[1])
		clear(bidRow)
		ask.Text = string.format("How many books can you win? %s says %d.", Talk.others[2], advice)
		ask.Position = UDim2.new(0.5, 0, 1, -300)
		ask.Visible, bidRow.Visible = true, true
		local first: any = nil
		for bid = 1, 8 do
			local made = button(bidRow, { Name = "Bid" .. bid, Position = UDim2.fromOffset((bid - 1) * 88, 0), Size = UDim2.fromOffset(76, 76), BackgroundColor3 = Ui.Raised, Text = tostring(bid), TextSize = 40, TextColor3 = Ui.Pale, FontFace = Ui.Heading }, bid)
			Ui.corner(7).Parent = made
			if bid == advice then
				first = made
			end
		end
		highlight(first)
		local bid = wait(this)
		while type(bid) ~= "number" and not over() do
			bid = wait(this)
		end
		ask.Visible, bidRow.Visible = false, false
		highlight(nil)
		if over() then
			break
		end
		round.bids[1] = bid
		drawScore(round)

		-- Thirteen books
		for book = 1, 13 do
			for _ = 1, 4 do
				local seat = round.turn
				if seat == 1 then
					drawHand(round, true)
					ask.Text = if round.trick[round.leader] then "Your turn" else "You lead"
					ask.Position = UDim2.new(0.5, 0, 1, -200)
					ask.Visible = true
					local card = wait(this)
					while not over() and (type(card) ~= "number" or not table.find(Spades.legal(round, 1), card)) do
						card = wait(this)
					end
					ask.Visible = false
					highlight(nil)
					if over() then
						break
					end
					throw(round, 1, card)
					drawHand(round, false)
					task.wait(0.3)
				else
					task.wait(0.35 + math.random() * 0.4)
					if over() then
						break
					end
					throw(round, seat, Spades.choose(round, seat))
				end
			end
			if over() then
				break
			end
			task.wait(0.75)
			local winner = Spades.collect(round)
			for _, part in down do
				slide(part, Table.seat(winner) * CFrame.new(1.6, TOP, -2.4), 0.3, true)
			end
			table.clear(down)
			drawScore(round)
			if winner == 1 then
				Feedback.play("Pop")
				react("Praise", 3, 0.35)
			else
				react("Win", winner, 0.22)
			end
			task.wait(0.4)
			if stopAfter and hands == 2 and book >= stopAfter then
				reason = "interrupted"
				break
			end
			if over() then
				break
			end
		end
		if over() or reason == "interrupted" then
			break
		end

		-- How it went
		local us, them = round.books[1] + round.books[3], round.books[2] + round.books[4]
		local ourBid, theirBid = round.bids[1] + round.bids[3], round.bids[2] + round.bids[4]
		total[1] += Spades.score(ourBid, us)
		total[2] += Spades.score(theirBid, them)
		local made = us >= ourBid
		Feedback.play(if made then "Win" else "Oof")
		Hud.big(if made then "MADE IT" else "SET", string.format("%d books, bid %d.   You %d   Them %d", us, ourBid, total[1], total[2]), if made then Ui.Gold else Color3.fromRGB(255, 110, 96))
		Talk.scene(if made then Lines.Made else Lines.Missed)
		Hud.big(nil)
	end
	if leaving then
		reason = "leave"
	end
	listening:Disconnect()
	controller:Disconnect()
	ContextActionService:UnbindAction(LEAVE)
	Table.close()
	return reason
end

function Table.close()
	mine += 1
	answer:Fire("stop")
	root.Visible = false
	ask.Visible, bidRow.Visible = false, false
	highlight(nil)
	Hud.lift(false)
	Hud.big(nil)
	for _, part in down do
		part:Destroy()
	end
	table.clear(down)
	for seat = 1, 4 do
		clearFan(seat)
		if figures[seat] then
			figures[seat].move = "sit"
		end
	end
end

return Table
