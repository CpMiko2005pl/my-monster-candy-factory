--!strict
local Stars = require("../src/server/Stars")
local Profile = require("../src/server/Profile")
local C = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local p: any = require("../src/shared/Economy").new()
assert(Profile.valid(C, p))
Profile.prepare(p, "en")
local player: any = {
	SetAttribute = function(self, k, v)
		self[k] = v
	end,
}
Stars.start(function(who)
	return if who == player then p else nil
end)
Stars.sync(player, p)
assert(player.Stars == 0 and not Stars.add({} :: any, 1, "feed"))
for _, n in { -1, 1.5, 0 / 0, math.huge, 2 ^ 53, "1", false } do
	assert(not Stars.add(player, n, "feed") and not Stars.take(player, n) and not Stars.give(player, "mint", n))
	local bad = table.clone(p)
	bad.stars = n
	assert(not Profile.valid(C, bad))
end
for _, items in { false, { mint = 0 }, { scoop = 2 }, { fake = 1 }, { [1] = 1 } } do
	local bad = table.clone(p)
	bad.items = items
	assert(not Profile.valid(C, bad))
end
assert(Stars.add(player, 5, "feed") and Stars.take(player, 4) and not Stars.take(player, 2))
assert(Stars.add(player, 3, "trade") and player.StarsEarned == 5 and Stars.get(player) == 4)
assert(Stars.give(player, "mint", 2) and Stars.remove(player, "mint", 1))
Stars.items(player).mint = 99
assert(player.Star_mint == 1 and Stars.remove(player, "mint", 1) and not p.items.mint)
assert(Stars.give(player, "scoop", 1) and not Stars.give(player, "scoop", 1) and not Stars.remove(player, "scoop", 1))
assert(Profile.valid(C, p))

p.count = #C.purchases
assert(require("../src/shared/Economy").rebirth(C, p))
assert(p.items.scoop == 1 and p.stars == 4 and p.starsEarned == 5 and Profile.valid(C, p))
