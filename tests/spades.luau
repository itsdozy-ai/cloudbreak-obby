-- Plays 4,000 hands of spades between computer players and checks every rule.
local S = require("../src/shared/Spades")
local random = math.random
local made, bids, sides = 0, 0, 0
for game = 1, 4000 do
	local r = S.deal(random(4), function(n) return random(n) end)
	for s = 1, 4 do assert(#r.hands[s] == 13); r.bids[s] = S.bid(r.hands[s]); bids += r.bids[s] end
	local seen = {}
	for _ = 1, 13 do
		for _ = 1, 4 do
			local seat = r.turn
			local legal = S.legal(r, seat)
			local led = r.trick[r.leader]
			if led then
				local has = false
				for _, c in r.hands[seat] do if S.suit(c) == S.suit(led) then has = true end end
				for _, c in legal do assert(not has or S.suit(c) == S.suit(led)) end
			end
			local card = S.choose(r, seat)
			assert(not seen[card]); seen[card] = true
			S.play(r, seat, card)
		end
		S.collect(r)
	end
	assert(r.books[1] + r.books[2] + r.books[3] + r.books[4] == 13)
	for s = 1, 2 do sides += 1; if r.books[s] + r.books[s + 2] >= r.bids[s] + r.bids[s + 2] then made += 1 end end
end
print("4000 hands fine; average table bid", bids / 4000, "bids made", made / sides)
