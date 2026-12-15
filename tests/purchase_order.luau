--!strict
-- Reordering Purchases.json must not change what an old save owns: every old count (and early items) maps to the
-- same set of ids, valid in the new order, once.
local fs, serde = require("@lune/fs"), require("@lune/serde")
local c = serde.decode("json", fs.readFile("src/shared/Purchases.json"))
local E = require("../src/shared/Economy")
local Order = require("../src/shared/PurchaseOrder")

local version = Order.version(c)
assert(version >= 2 and c.legacyOrders and c.legacyOrders["1"], "orderVersion 2 needs the old order in legacyOrders")
local legacy = c.legacyOrders["1"]
assert(#legacy == #c.purchases, "legacy order has a different length")
local ids: { [string]: boolean } = {}
for _, item in c.purchases do
	ids[item.id] = true
end
for _, id in legacy do
	assert(ids[id], "legacy id not in Purchases.json: " .. id)
end

local function ownedSet(p: any): { [string]: boolean }
	return assert(Order.owned(c, p), "save not readable")
end
local function same(a: { [string]: boolean }, b: { [string]: boolean }): boolean
	for k in a do
		if not b[k] then
			return false
		end
	end
	for k in b do
		if not a[k] then
			return false
		end
	end
	return true
end

local checked = 0
for count = 0, #legacy do
	-- With nothing early, with the next-but-one early, with two early (what levels.ahead = 2 allowed).
	for _, extra in { {}, { count + 2 }, { count + 2, count + 3 } } do
		local ahead: { [string]: boolean }? = nil
		for _, i in extra do
			if legacy[i] then
				ahead = ahead or {}
				(ahead :: any)[legacy[i]] = true
			end
		end
		local p: any = E.new()
		p.count, p.ahead, p.coins, p.rebirths = count, ahead, 123, 2
		p.levels = if count > 0 then { [legacy[1]] = 7 } else nil
		local before = ownedSet(p)
		Order.migrate(c, p)
		assert(p.order == version, "order version not stamped")
		local after = ownedSet(p)
		assert(same(before, after), `count {count}: owned items changed`)
		assert(E.valid(c, p), `count {count}: migrated save is not valid`)
		assert(p.coins == 123 and p.rebirths == 2, "migration touched money")
		assert(count == 0 or p.levels[legacy[1]] == 7, "migration touched levels")
		local snapshot = serde.encode("json", p)
		assert(not Order.migrate(c, p) and serde.encode("json", p) == snapshot, "second migration changed the save")
		checked += 1
	end
end
assert(checked == 3 * (#legacy + 1))

-- A save already in the current order is never touched.
local fresh: any = E.new()
fresh.count, fresh.order = 4, version
assert(not Order.migrate(c, fresh) and fresh.count == 4 and fresh.ahead == nil)
-- An empty save just gets the stamp.
local empty: any = E.new()
assert(Order.migrate(c, empty) and empty.order == version and empty.count == 0)
-- Junk is left for the validation.
local junk: any = E.new()
junk.count, junk.order = 3, "x"
assert(not Order.migrate(c, junk))
junk.order, junk.count = nil, #legacy + 5
assert(not Order.migrate(c, junk) and junk.order == nil)

-- Through the real server: an old save leaves, comes back after the reorder and owns exactly the same machines.
local Harness = require("./abuse_harness")
local world = Harness.new()
local player = world.join(5)
world.buy(player, 6)
local p = world.progress(player)
p.count, p.ahead, p.order = 7, nil, nil -- as the old order saved it: legacy items 1..7
p.coins = 999
local want: { [string]: boolean } = {}
for i = 1, 7 do
	want[legacy[i]] = true
end
world.leave(player)
world.tick(1)
local back = world.join(5)
assert(back:GetAttribute("Ready") == true, "old save did not load after the reorder")
local q = world.progress(back)
assert(q.order == version and same(ownedSet(q), want), "the old save lost or gained items on load")
assert(q.coins >= 999, "coins lost on load")
print("purchase_order: ok")
