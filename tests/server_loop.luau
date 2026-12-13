--!strict
local E = require("../src/shared/Economy")
local C = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local S = require("../src/shared/Settings")
local Session = require("../src/server/Session")
local Profile = require("../src/server/Profile")
local Production = require("../src/server/Production")
local store = Session.memory()
local clock = 1000
local entries: any = {}
local production = Production.new(C, entries, 0, function() end)
local function join(token: string)
	local s = Session.new(store, 12, token, S, function()
		return clock
	end, function() end)
	assert(Session.load(s, E.new, function(p)
		return Profile.valid(C, p)
	end, function()
		return true
	end))
	Profile.prepare(s.data, "en")
	local e = { model = true, session = s }
	entries[12] = e
	local coins = Profile.enter(s, production.rate(e, clock, true))
	assert(Profile.enter(s, production.rate(e, clock, true)) == 0)
	return s, coins
end
local s, offline = join("first")
local p = s.data
assert(offline == 0 and E.buy(C, p, C.purchases[1].id))
production.step(5)
production.rain(10, "test")
production.step(140)
assert(p.pile == 2 * (10 + 120 * 2 + 10))
assert(E.collect(p) == 520)
local gift = Profile.claim(p, clock)
assert(gift > 0 and Profile.claim(p, clock) == 0)
assert(Session.save(s, true))
clock += 60
s, offline = join("second")
p = s.data
assert(offline == 30 and p.coins == 520 + gift + offline and Profile.claim(p, clock) == 0)
for i = 2, #C.purchases do
	local cost = E.price(C, p)
	local before = p.coins
	p.pile = cost
	assert(E.collect(p) == cost and E.buy(C, p, C.purchases[i].id) and p.coins == before)
end
assert(E.rebirth(C, p) and not E.rebirth(C, p))
assert(Session.save(s, true))
s, offline = join("third")
assert(offline == 0 and s.data.coins == 0 and s.data.rebirths == 1 and s.data.pile == 0)
for _, key in { "gift", "album", "offline", "settings" } do
	local bad: any = E.new()
	bad[key] = {}
	assert(not Profile.valid(C, bad))
end

local Receipts = require("../src/server/Store/Receipts")
local archive = Session.memory()
local shop = Receipts.new(
	{ { id = "small", robloxId = 10, pass = false, minutes = 15 }, { id = "rain", robloxId = 11, pass = false } },
	1,
	function()
		return s
	end,
	Session.save,
	archive,
	function(data)
		return E.rate(C, data)
	end
)
assert(E.buy(C, s.data, C.purchases[1].id))
local receipt = { ProductId = 10, PurchaseId = "pack", PlayerId = 12 }
local rain = { ProductId = 11, PurchaseId = "storm", PlayerId = 12 }
local pack = math.floor(E.rate(C, s.data) * 60 * 15)
assert(shop.quote(12, 10) == pack and shop.process(receipt) and shop.process(receipt))
assert(shop.process(rain) and s.data.coins == pack and s.data.rainCredits == 1)
assert(Session.save(s, true))
s, offline = join("fourth")
local storms = 0
local function activate()
	storms += 1
end
assert(Profile.redeem(s, Session.save, activate))
assert(shop.process(rain) and shop.process(receipt))
assert(not Profile.redeem(s, Session.save, activate))
assert(Session.save(s, true))
s, offline = join("fifth")
assert(s.data.coins == pack and storms == 1 and s.data.rainCredits == 0)
assert(not shop.process({ ProductId = 10, PurchaseId = "fake", PlayerId = 14 }))
local holiday = require("../src/shared/HolidayConfig")
if holiday.enabled then
	assert(Profile.holiday(s.data, holiday.firstGift) == holiday.gifts[1])
	assert(Profile.holiday(s.data, holiday.firstGift) == 0)
end
local U = require("../src/server/Upgrades")
local entry = entries[12]
U.load(entry)
assert(U.change(entry, "BuyRecipe", "start", clock) and not U.change(entry, "BuyRecipe", "start", clock))
assert(not U.change(entry, "BuyRecipe", "forged", clock) and s.data.count == 1)
assert(not U.change(entry, "RefundRecipes", nil, clock))
s.data.rebirths += 1
U.rebirth(entry)
clock += 86400
assert(s.data.count == 3)
s.data.count += 1
assert(not U.change(entry, "RefundRecipes", nil, clock) and s.data.count == 4)
s.data.count = 3
assert(U.change(entry, "RefundRecipes", nil, clock))
assert(not U.change(entry, "RefundRecipes", nil, clock))
s.data.count = 3
assert(E.price(C, s.data, 0.5) == math.ceil(E.price(C, s.data) / 2))
assert(U.change(entry, "BuyRecipe", "rain", clock))
local storm = Production.new(C, entries, 0, function() end)
local start = s.data.pile
storm.rain(10, "test")
local _, ends = storm.state()
assert(ends == 10 + require("../src/shared/FeatureConfig").rainSeconds + entry.effects.rainSecondsAdd)
local normal = storm.rate(entry, 0, true)
storm.step(ends + 5)
assert(math.abs(s.data.pile - start - normal * (10 + (ends - 10) * 2 + 5)) < 1e-5)
