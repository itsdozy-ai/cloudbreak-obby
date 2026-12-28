--!strict
-- The rules of partnership spades, and how the computer plays it. Nothing in
-- here draws anything. Seats go round the table 1 to 4, so 1 and 3 are partners.
--
-- A card is a number from 1 to 52: suits in the order below, 2 up to ace.

export type Hand = { number }
export type Round = {
	hands: { Hand },
	bids: { number },
	books: { number }, -- tricks won by each seat
	trick: { [number]: number }, -- the cards on the table, by seat
	leader: number,
	turn: number,
	broken: boolean, -- whether spades can be led yet
	gone: { [number]: boolean }, -- cards already played
	played: number,
}

local Spades = {}
Spades.Suits = { "Clubs", "Diamonds", "Hearts", "Spades" }
local SPADES = 4

function Spades.suit(card: number): number
	return (card - 1) // 13 + 1
end
-- 2 to 14, where 11 to 14 are jack, queen, king and ace.
function Spades.rank(card: number): number
	return (card - 1) % 13 + 2
end
local FACES = { [11] = "J", [12] = "Q", [13] = "K", [14] = "A" }
function Spades.face(card: number): string
	local rank = Spades.rank(card)
	return FACES[rank] or tostring(rank)
end
local suit, rank = Spades.suit, Spades.rank

function Spades.partner(seat: number): number
	return (seat + 1) % 4 + 1
end
function Spades.after(seat: number): number
	return seat % 4 + 1
end

-- `random(n)` gives a whole number from 1 to n.
function Spades.deal(leader: number, random: (n: number) -> number): Round
	local deck = {}
	for card = 1, 52 do
		deck[card] = card
	end
	for i = 52, 2, -1 do
		local j = random(i)
		deck[i], deck[j] = deck[j], deck[i]
	end
	local hands: { Hand } = { {}, {}, {}, {} }
	for i, card in deck do
		table.insert(hands[(i - 1) % 4 + 1], card)
	end
	for _, hand in hands do
		table.sort(hand)
	end
	return { hands = hands, bids = {}, books = { 0, 0, 0, 0 }, trick = {}, leader = leader, turn = leader, broken = false, gone = {}, played = 0 }
end

-- What this seat may play right now.
function Spades.legal(round: Round, seat: number): Hand
	local hand = round.hands[seat]
	local led = round.trick[round.leader]
	local allowed = {}
	if led then
		for _, card in hand do
			if suit(card) == suit(led) then
				table.insert(allowed, card)
			end
		end
	elseif not round.broken then
		for _, card in hand do
			if suit(card) ~= SPADES then
				table.insert(allowed, card)
			end
		end
	end
	return if #allowed > 0 then allowed else table.clone(hand)
end

local function beats(card: number, other: number): boolean
	if suit(card) == suit(other) then
		return card > other
	end
	return suit(card) == SPADES
end

-- Who is winning the trick so far.
function Spades.winning(round: Round): number
	local best = round.leader
	local seat = round.leader
	for _ = 1, 3 do
		seat = Spades.after(seat)
		if round.trick[seat] and beats(round.trick[seat], round.trick[best]) then
			best = seat
		end
	end
	return best
end

function Spades.play(round: Round, seat: number, card: number)
	assert(round.turn == seat, "not your turn")
	assert(table.find(Spades.legal(round, seat), card), "that card cannot be played")
	table.remove(round.hands[seat], table.find(round.hands[seat], card) :: number)
	round.trick[seat] = card
	round.gone[card] = true
	round.played += 1
	if suit(card) == SPADES then
		round.broken = true
	end
	round.turn = Spades.after(seat)
end

-- Clears a full trick and returns who won it. They lead the next one.
function Spades.collect(round: Round): number
	local winner = Spades.winning(round)
	round.books[winner] += 1
	round.trick = {}
	round.leader, round.turn = winner, winner
	return winner
end

-- Points for one side: ten a book if they made their bid and one for each extra,
-- or ten a book lost if they came up short.
function Spades.score(bid: number, books: number): number
	if books >= bid then
		return bid * 10 + (books - bid)
	end
	return -bid * 10
end

------------------------------------------------------------------ the computer

function Spades.bid(hand: Hand): number
	local sure = 0
	local held = { 0, 0, 0, 0 }
	for _, card in hand do
		held[suit(card)] += 1
	end
	for _, card in hand do
		local s, r = suit(card), rank(card)
		if s == SPADES then
			sure += if r >= 13 then 1 elseif r == 12 and held[4] > 2 then 0.8 elseif held[4] > 4 then 0.45 else 0.2
		elseif r == 14 then
			sure += if held[s] <= 5 then 0.95 else 0.6
		elseif r == 13 and held[s] > 1 then
			sure += if held[s] <= 4 then 0.65 else 0.35
		end
	end
	for s = 1, 3 do
		if held[s] <= 1 and held[4] >= 3 then
			sure += 0.5 -- short here, so there will be cutting
		end
	end
	return math.clamp(math.floor(sure + 0.5), 1, 8)
end

-- Whether every higher card of this suit has already been played.
local function boss(round: Round, card: number, hand: Hand): boolean
	for higher = card + 1, suit(card) * 13 do
		if not round.gone[higher] and not table.find(hand, higher) then
			return false
		end
	end
	return true
end

function Spades.choose(round: Round, seat: number): number
	local hand = round.hands[seat]
	local allowed = Spades.legal(round, seat)
	table.sort(allowed, function(a, b)
		-- Cheapest first: low cards, and spades last.
		local pa = rank(a) + if suit(a) == SPADES then 20 else 0
		local pb = rank(b) + if suit(b) == SPADES then 20 else 0
		return if pa == pb then a < b else pa < pb
	end)
	local cheapest = allowed[1]
	local count = 0
	for _ in round.trick do
		count += 1
	end

	if count == 0 then
		-- Lead something nobody can beat, or else get off lead cheaply.
		for i = #allowed, 1, -1 do
			local card = allowed[i]
			if suit(card) ~= SPADES and boss(round, card, hand) then
				return card
			end
		end
		if suit(allowed[#allowed]) == SPADES and boss(round, allowed[#allowed], hand) and #hand <= 6 then
			return allowed[#allowed]
		end
		return cheapest
	end

	local ahead = Spades.winning(round)
	local target = round.trick[ahead]
	if ahead == Spades.partner(seat) and (count == 3 or boss(round, target, hand) or rank(target) >= 12) then
		return cheapest -- partner has this one
	end
	local winners = {}
	for _, card in allowed do
		if beats(card, target) then
			table.insert(winners, card)
		end
	end
	if #winners == 0 then
		return cheapest
	end
	if count == 3 or suit(winners[1]) == SPADES then
		return winners[1] -- just enough to take it
	end
	local best = winners[#winners]
	return if rank(best) >= 12 or boss(round, best, hand) then best else cheapest
end

return Spades
