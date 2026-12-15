--!strict
local S = require("../src/server/Session")
local E = require("../src/shared/Economy")
local settings = require("../src/shared/Settings")
local catalog = require("../src/shared/ShopCatalog")
local R = require("../src/server/Store/Receipts")
local db = S.memory()
local archive = S.memory()
local mode = "ok"
local now = 100
local rate = 10
local function update(key, f)
	if mode == "fail" then
		error("offline")
	end
	if mode == "slow" then
		coroutine.yield()
	end
	local result = db(key, f)
	if mode == "lost" then
		error("lost response")
	end
	return result
end
local s
local function join(token)
	mode = "ok"
	s = S.new(update, 42, token, settings, function()
		return now
	end, function()
		if mode == "slow" then
			coroutine.yield()
		end
	end)
	assert(S.load(s, E.new, function()
		return true
	end, function()
		return true
	end))
end
local items = {}
for i, v in catalog do
	items[i] = table.clone(v)
	items[i].robloxId = i
	items[i].enabled = nil -- these tests exercise the pack code even while the catalog has it off
end
local function store(list)
	return R.new(
		list,
		2,
		function()
			return s
		end,
		S.save,
		function(key, f)
			if mode == "archive" then
				error("offline")
			end
			return archive(key, f)
		end,
		function()
			return rate
		end
	)
end
local shop = store(items)
local function receipt(id, product)
	return { PlayerId = 42, ProductId = product or 8, PurchaseId = id }
end
local buy = shop.process
assert(not buy(receipt("gone")))
join("a")
s.state = "loading"
assert(not buy(receipt("loading")))
s.state = "active"
local disabled = store(catalog)
assert(not disabled.process(receipt("zero", 0)) and not disabled.quote(42, 0))
for _, id in { 0, 1, 77, 0 / 0, "8" } do
	assert(not buy(receipt("bad", id)))
end
assert(not buy({ PlayerId = 43, ProductId = 8, PurchaseId = "wrong" }))
assert(not buy(receipt("")) and not buy(receipt({})) and not buy(nil))
rate = 0
assert(not shop.quote(42, 8) and not buy(receipt("empty")))
rate = 10
assert(shop.quote(42, 8) == 9000 and shop.quote(42, 9) == 36000)
assert(S.save(s, true))
join("b")
rate = 1
assert(buy(receipt("first")) and s.data.coins == 9000)
assert(buy(receipt("first")) and s.data.coins == 9000)
assert(buy(receipt("second", 9)) and s.data.coins == 45000)
mode = "archive"
assert(not buy(receipt("rain", 10)) and not s.data.rainCredits)
mode = "ok"
assert(buy(receipt("rain", 10)) and buy(receipt("rain", 10)) and s.data.rainCredits == 1)
assert(S.save(s, true))
join("c")
assert(#s.data.receipts == 2 and buy(receipt("first")) and s.data.coins == 45000)
mode = "fail"
assert(not buy(receipt("failed")) and s.data.coins == 45000)
now += settings.lease + 1
join("d")
assert(buy(receipt("failed")) and s.data.coins == 54000)
mode = "lost"
assert(not buy(receipt("lost")) and s.state == "closed")
now += settings.lease + 1
join("e")
assert(s.data.coins == 63000 and buy(receipt("lost")) and s.data.coins == 63000)
mode = "slow"
local function concurrent(id)
	return coroutine.create(function()
		assert(buy(receipt(id)))
	end)
end
local a, b, c = concurrent("one"), concurrent("two"), concurrent("one")
for _, co in { a, b, c } do
	assert(coroutine.resume(co) and coroutine.status(co) == "suspended")
end
assert(s.data.coins == 63000 and not S.save(s, true))
mode = "ok"
for _, co in { a, b, c } do
	assert(coroutine.resume(co) and coroutine.status(co) == "dead")
end
assert(s.data.coins == 81000 and #s.data.receipts == 2)
assert(S.save(s, true))
join("f")
assert(buy(receipt("first")) and buy(receipt("one")) and s.data.coins == 81000)
now += settings.lease + 1
assert(not buy(receipt("stale")))

-- Leave while a write is in flight. The next session must see exactly one grant.
join("g")
local leaving = s
mode = "slow"
local pending = concurrent("departure")
assert(coroutine.resume(pending) and coroutine.status(pending) == "suspended")
s = nil
assert(not buy(receipt("departure")))
mode = "ok"
assert(coroutine.resume(pending) and coroutine.status(pending) == "dead")
assert(S.save(leaving, true))
join("h")
assert(buy(receipt("departure")) and s.data.coins == 90000)

-- The old owner returns after a new session has already granted the same receipt.
mode = "slow"
local old = s
local stale = coroutine.create(function()
	assert(not buy(receipt("race")))
end)
assert(coroutine.resume(stale) and coroutine.status(stale) == "suspended")
now += settings.lease + 1
join("i")
assert(buy(receipt("race")) and s.data.coins == 99000)
assert(coroutine.resume(stale) and coroutine.status(stale) == "dead" and old.state == "closed")
assert(S.save(s, true))
join("j")
assert(buy(receipt("departure")) and buy(receipt("race")) and s.data.coins == 99000)

-- Never display an uncommitted quote, even if the player changes servers.
rate = 100
mode = "fail"
assert(not shop.quote(42, 8))
now += settings.lease + 1
join("k")
rate = 0
assert(shop.quote(42, 8) == 9000)

-- A pack that is off sale: no quote and no receipt. The receipt is not recorded, nothing is granted
-- or lost; BindReceiptHandler answers NotProcessedYet and Roblox delivers the same receipt again.
local off = {}
for i, v in items do
	off[i] = table.clone(v)
	off[i].enabled = if v.id == "small" or v.id == "large" then false else nil
end
local closed = store(off)
local coins, receipts = s.data.coins, #(s.data.receipts or {})
rate = 100
assert(not closed.quote(42, 8) and not closed.quote(42, 9))
assert(not closed.process(receipt("off-small", 8)) and not closed.process(receipt("off-large", 9)))
assert(
	s.data.coins == coins and #(s.data.receipts or {}) == receipts and s.state == "active",
	"a pack off sale changed the save"
)
-- Rain stays on sale, and the same receipt is granted once the pack is switched back on.
assert(closed.process(receipt("on-rain", 10)) and s.data.rainCredits >= 1)
assert(
	shop.process(receipt("off-small", 8)) and s.data.coins > coins,
	"the pending receipt was lost after the pack came back"
)
-- The real catalog keeps both packs and the auto pass (free for everyone now) off for the launch.
for _, item in catalog do
	assert((item.enabled == false) == (item.id == "small" or item.id == "large" or item.id == "auto"), item.id)
end
print("store_receipts: packs off sale ok")
