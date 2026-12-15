--!strict
local e = require("../src/shared/Economy")
local c = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local p = e.new()
assert(e.valid(c, p) and e.rate(c, p) == 0)
assert(not e.rebirth(c, p))
assert(e.buy(c, p, "strawberry_machine"))
assert(not e.buy(c, p, "strawberry_machine"))
e.accrue(p, e.rate(c, p), 9.75)
assert(e.collect(p) == 19 and p.pile == 0.5)
assert(not e.buy(c, p, "serving_window") and p.coins == 19)
e.accrue(p, e.rate(c, p), 2)
assert(e.collect(p) == 4)
p.coins = c.purchases[2].price + 3
assert(e.buy(c, p, "serving_window") and p.coins == 3 and e.rate(c, p) == 3)
p.coins = 1e13
assert(not e.buy(c, p, c.purchases[6].id) and not e.buy(c, p, "serving_window")) -- past the extra pads
for i = 3, #c.purchases do
	assert(not e.rebirth(c, p))
	assert(e.buy(c, p, c.purchases[i].id))
	if i == 4 then
		assert(e.rate(c, p) == 18)
	end
end
assert(e.rebirth(c, p) and p.coins == 0 and p.count == 0 and p.pile == 0 and p.rebirths == 1)
assert(not e.rebirth(c, p) and e.buy(c, p, "strawberry_machine"))
assert(
	math.abs(e.rate(c, p) - 2 * (1 + c.rebirth.incomeBonus)) < 1e-9
		and e.price(c, p) == math.ceil(c.purchases[2].price * c.rebirth.priceGrowth)
)
p.count = 25
assert(not e.valid(c, p))
p.count = 1
p.version = 2
assert(not e.valid(c, p))
p.version = 1
p.coins = 2 ^ 60
assert(not e.valid(c, p) and not e.buy(c, p, "serving_window"))
p.coins = 2 ^ 53 - 2
p.pile = 4
assert(e.collect(p) == 1 and p.pile == 3 and e.valid(c, p))

-- Past rebirthCap income and prices stop growing, the counter keeps going (Golden Recipes use it).
local cap = c.rebirth.rebirthCap
assert(cap == 16)
local q = e.new()
q.count = 1
q.rebirths = cap
local atCap, priceAtCap = e.rate(c, q), e.price(c, q)
q.rebirths = cap + 30
assert(e.rate(c, q) == atCap and e.price(c, q) == priceAtCap and e.valid(c, q), "rebirth cap")
q.rebirths = cap - 1
assert(e.rate(c, q) < atCap and e.price(c, q) < priceAtCap)
q.rebirths, q.count = cap + 4, #c.purchases
assert(e.rebirth(c, q) and q.rebirths == cap + 5, "rebirth past the cap still counts")
print("economy: rebirth cap ok")
