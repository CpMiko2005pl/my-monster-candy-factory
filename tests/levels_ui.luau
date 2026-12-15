--!strict
local L = require("../src/shared/Levels")
local Offers = require("../src/client/Levels/Offers")
local c = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local first, early = c.purchases[1].id, c.purchases[3].id
local mixed =
	{ count = 1, levels = { [first] = 1, [early] = 1 }, ahead = { [early] = true }, rebirths = 0, coins = 1e6 }
local offers = Offers.list(c, mixed, -1, 1, 0)
assert(#offers == 2 and offers[2].id == early and offers[2].n == c.levels.per - 1)
for _, row in offers do
	local probe = table.clone(mixed)
	assert(L.buy(c, probe, row.id, -1) == row.n)
	assert(math.abs(row.gain - (L.rate(c, probe) - L.rate(c, mixed))) < 1e-6)
end
for _, count in { 0, 1, 3, 12, #c.purchases } do
	local p: any = { count = count, levels = {}, rebirths = 2, coins = 0 }
	for i = 1, count do
		p.levels[c.purchases[i].id] = math.min(9, L.cap(c, count, i))
	end
	for _, coins in { 0, 50, 1000, 1e12 } do
		p.coins = coins
		for _, amount in { 1, 10, -1 } do
			local rows, best = Offers.list(c, p, amount, 0.83, L.rate(c, p) * 2)
			assert(#rows == count)
			for _, row in rows do
				local q = table.clone(p)
				local n = L.buy(c, q, row.id, amount, 0.83)
				assert(row.ready == (n > 0))
				if n > 0 then
					assert(row.n == n and row.price == coins - q.coins)
					assert(math.abs(row.gain - 2 * (L.rate(c, q) - L.rate(c, p))) < 0.0001)
					assert(best and best.gain * row.price >= row.gain * best.price)
				else
					assert(row.price == L.quote(c, p, row.index, 1, 0.83))
				end
				assert(p.levels[row.id] == row.level and p.coins == coins)
			end
			if coins == 0 then
				assert(not best)
			end
		end
	end
end
for _, mark in c.levels.marks do
	local target, progress = Offers.progress(c, mark - 1)
	assert(target == mark and progress < 1)
	local after, fraction = Offers.progress(c, mark)
	assert(if mark == c.levels.max then fraction == 1 else after > mark and fraction == 0)
end
