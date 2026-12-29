-- The boards. Every point scored in a landed line counts, for good; so many points open so many boards.
local Decks = require(game:GetService("ReplicatedStorage").Shared.Decks)
local Locker = {}
--- kept: the saved table (points and deck live in it). owner: has every board.
function Locker.new(kept, owner)
  local me = { list = Decks, owner = owner }
  kept.points = if type(kept.points) == "number" and kept.points >= 0 and kept.points < 1e12 then math.floor(kept.points) else 0
  function me.points() return kept.points end
  function me.has(d) return owner or d.need ~= nil and kept.points >= d.need end
  --- The next board to come, and how many points are missing.
  function me.next() for _, d in Decks do if d.need and kept.points < d.need then return d, d.need - kept.points end end return nil, 0 end
  --- Adds points. Gives back the boards that opened with them.
  function me.add(n) local before = kept.points; kept.points += math.max(0, math.floor(n)); local new = {}; if not owner then for _, d in Decks do if d.need and before < d.need and kept.points >= d.need then table.insert(new, d) end end end return new end
  function me.deck() for i, d in Decks do if d.id == kept.deck and me.has(d) then return d, i end end return Decks[1], 1 end
  function me.choose(id) kept.deck = id end
  return me
end
return Locker
