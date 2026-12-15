--!strict
-- Machine levels: prices, caps, milestones, income, save validation and the reset on rebirth.
local L = require("../src/shared/Levels")
local E = require("../src/shared/Economy")
local c = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local r = c.levels
assert(r and r.max == 100 and r.per == 6 and #r.marks == 4, "levels block missing in Purchases.json")
for i, item in c.purchases do
	assert(type(item.level) == "number" and item.level > 0, "no level price for " .. item.id)
	if i > 1 then
		assert(item.level >= c.purchases[i - 1].level * 0.5, "level price falls too steeply at " .. item.id)
	end
end

local function near(a: number, b: number): boolean
	return math.abs(a - b) <= 1e-9 * math.max(1, math.abs(b))
end

-- Without a levels block every item is level 1 and income is the old formula (the ice world).
local plain = table.clone(c)
plain.levels = nil
local p = E.new()
p.count = 5
assert(near(E.rate(plain, p), (2 + 6 + 20) * 1.5 * 1.5))
assert(near(E.rate(c, p), E.rate(plain, p)), "level 1 changes income")
assert(L.buy(plain, p, "strawberry_machine", 1) == 0)

-- Caps: the newest purchase stops at `per`, each later purchase unlocks `per` more, never above max.
assert(L.cap(c, 5, 5) == 6 and L.cap(c, 5, 4) == 12 and L.cap(c, 5, 1) == 30)
assert(L.cap(c, 24, 1) == 100 and L.cap(c, 24, 24) == 6 and L.cap(c, 5, 6) == 1 and L.cap(c, 5, 0) == 1)

-- Prices grow by `growth` per level and by the rebirth price growth.
p.coins = 0
assert(L.cost(c, p, 1) == math.ceil(c.purchases[1].level))
p.levels = { strawberry_machine = 3 }
assert(L.cost(c, p, 1) == math.ceil(c.purchases[1].level * r.growth ^ 2))
assert(L.cost(c, p, 1, 0.5) == math.ceil(math.ceil(c.purchases[1].level * r.growth ^ 2) * 0.5))
p.rebirths = 2
assert(L.cost(c, p, 1) == math.ceil(c.purchases[1].level * r.growth ^ 2), "rebirth changed a level price")
p.rebirths = 0
p.levels = nil

-- Buying: 1, 10 and -1 (as many as possible), never past the cap, never more than the wallet.
local saved = p.levels
p.coins = L.cost(c, p, 1) - 1
assert(L.buy(c, p, "strawberry_machine", 1) == 0 and p.levels == saved, "bought a level without the coins")
p.coins = 1e12
local before = p.coins
local total, n = L.quote(c, p, 1, 10)
assert(n == 10)
assert(L.buy(c, p, "strawberry_machine", 10) == 10 and L.get(p, "strawberry_machine") == 11)
assert(before - p.coins == total, "LevelUp(10) did not cost the quoted sum")
assert(L.buy(c, p, "strawberry_machine", -1) == 19 and L.get(p, "strawberry_machine") == 30)
assert(L.buy(c, p, "strawberry_machine", 1) == 0, "went past the cap")
assert(L.buy(c, p, "lime_machine", -1) == 17 and L.get(p, "lime_machine") == 18)
assert(L.buy(c, p, "sprinkle_shaker", 1) == 0, "levelled an item that was not bought")
assert(L.buy(c, p, "nothing", 1) == 0 and L.buy(c, p, 1, 1) == 0)
assert(L.quote(c, p, 1, 5) == 0, "quote past the cap is not empty")

-- The table is replaced, not edited: a save in flight keeps the old levels.
local snapshot = table.clone(p)
assert(L.buy(c, p, "sugar_glazer", 1) == 1)
assert(snapshot.levels ~= p.levels and snapshot.levels.sugar_glazer == nil)

-- Income: +step per machine level, gates add to one shared pool, milestones double.
assert(near(L.machine(c, 1), 1) and near(L.machine(c, 9), 1.8) and near(L.machine(c, 10), 1.9 * 2))
assert(near(L.machine(c, 25), 3.4 * 4) and near(L.machine(c, 100), 10.9 * 16))
assert(near(L.gate(c, 1), 0) and near(L.gate(c, 10), 0.18 * 2))
local q = {
	version = 1,
	coins = 0,
	pile = 0,
	count = 5,
	rebirths = 0,
	levels = {
		strawberry_machine = 25,
		lime_machine = 10,
		sugar_glazer = 2,
	},
}
local expected = (2 * L.machine(c, 25) + 6 * L.machine(c, 10) + 20) * 1.5 * 1.5 * (1 + L.gate(c, 2))
assert(near(E.rate(c, q), expected), "rate with levels")
q.rebirths = 1
assert(near(E.rate(c, q), expected * (1 + c.rebirth.incomeBonus)))

-- Save validation: old profiles without levels stay valid, forged levels are refused.
assert(E.valid(c, E.new()), "old profile without levels refused")
assert(E.valid(c, q))
local nan = 0 / 0
for _, bad in
	{
		{ strawberry_machine = 0 },
		{ strawberry_machine = 101 },
		{ strawberry_machine = 1.5 },
		{ strawberry_machine = nan },
		{ strawberry_machine = math.huge },
		{ strawberry_machine = "5" },
		{ unknown_machine = 2 },
		{ [1] = 2 },
		"levels",
		5,
	} :: { any }
do
	q.levels = bad
	assert(not E.valid(c, q), "forged levels accepted")
end
q.levels = setmetatable({}, {
	__index = function()
		return 100
	end,
})
assert(not E.valid(c, q), "levels with a metatable accepted")

-- Rebirth starts every machine from level 1 again.
local full = E.new()
full.count = #c.purchases
full.levels = { strawberry_machine = 40 }
assert(E.rebirth(c, full) and full.levels == nil and full.rebirths == 1)

-- The free belt to the wallet: from `beltAt` purchases or after the first rebirth.
if r.beltAt then
	assert(not L.belt(c, { count = r.beltAt - 1, rebirths = 0 }))
	assert(L.belt(c, { count = r.beltAt, rebirths = 0 }) and L.belt(c, { count = 0, rebirths = 1 }))
end
assert(not L.belt(plain, { count = 24, rebirths = 3 }))

-- Extra pads: the next item and `ahead` more are on sale; an early item waits in p.ahead.
local a = E.new()
a.coins = 1e12
assert(E.buy(c, a, "strawberry_machine") and E.buy(c, a, "serving_window"))
local offers = L.offers(c, a)
assert(#offers == 1 + r.ahead and offers[1] == 3, "offers " .. #offers)
assert(not E.buy(c, a, c.purchases[3 + r.ahead + 1].id), "bought past the window")
local early = c.purchases[4]
local cost = E.priceAt(c, a, 4)
local coins = a.coins
assert(E.buy(c, a, early.id) and a.count == 2 and a.ahead[early.id] == true and coins - a.coins == cost)
assert(not E.buy(c, a, early.id), "bought the same item twice")
assert(L.owned(c, a, 4) and L.cap(c, a, 4) == r.per and L.cap(c, 2, 4) == 1)
assert(near(E.rate(c, a), 2 * 1.5 * c.purchases[4].value), "early item not in income")
assert(L.buy(c, a, early.id, -1) == r.per - 1, "early item levels")
assert(E.valid(c, a))
local held = a.ahead
assert(
	E.buy(c, a, c.purchases[3].id) and a.count == 4 and a.ahead == nil and held[early.id],
	"next item did not join the early one"
)
for _, bad in { { [c.purchases[3].id] = true }, { [early.id] = 1 }, { nope = true } } :: { any } do
	local b = table.clone(a)
	b.count = 2
	b.ahead = bad
	assert(not E.valid(c, b), "forged ahead accepted")
end
local done = E.new()
done.count = #c.purchases
done.ahead = nil
assert(E.rebirth(c, done) and done.ahead == nil)
print("levels: ok")
