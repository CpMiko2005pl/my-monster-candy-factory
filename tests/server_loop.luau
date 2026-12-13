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
