--!strict
local LiveConfig = require("../src/server/LiveConfig")
local C = require("../src/shared/FeatureConfig")
local E = require("../src/shared/Economy")
local G = require("../src/shared/Features/Gobbler")
local M = require("../src/shared/Features/Gourmet")
local data = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))

local remote: { [string]: any } = {}
local listener: (() -> ())? = nil
local refreshed = 0
local snapshot = {
	GetValue = function(_, key)
		return remote[key]
	end,
	Refresh = function()
		refreshed += 1
	end,
	UpdateAvailable = {
		Connect = function(_, f)
			listener = f
		end,
	},
}
local function noPause() end

local function isDefault(v: LiveConfig.Values): boolean
	return v.tipSeconds == C.tipSeconds
		and v.orderMin == C.orderMin
		and v.orderMax == C.orderMax
		and v.rainMultiplier == C.rainMultiplier
		and v.rainSeconds == C.rainSeconds
		and v.rebirthBonus == data.rebirth.incomeBonus
end

-- Service missing or failing: file values.
local live = LiveConfig.new(C, data)
assert(isDefault(live.values()))
local calls = 0
assert(not live.connect({
	GetConfigAsync = function()
		calls += 1
		error("down")
	end,
}, noPause))
assert(calls == 3 and isDefault(live.values()))
assert(not live.connect(nil, noPause))

-- Strange values are ignored one by one.
for _, bad in { "30", true, 0 / 0, math.huge, -1, 1000000, {} } :: { any } do
	for _, limit in LiveConfig.limits do
		remote[limit.key] = bad
	end
	live.apply(snapshot)
	assert(isDefault(live.values()), `accepted {tostring(bad)}`)
end
table.clear(remote)
remote.order_min_seconds, remote.order_max_seconds = 90, 60
live.apply(snapshot)
assert(isDefault(live.values()))
remote.order_min_seconds, remote.order_max_seconds = 30.5, 60
live.apply(snapshot)
assert(live.values().orderMin == C.orderMin and live.values().orderMax == 60)
live.apply({})
assert(isDefault(live.values()))

-- Good values arrive, and later updates too.
table.clear(remote)
remote.tip_seconds = 10
assert(live.connect({
	GetConfigAsync = function()
		return snapshot
	end,
}, noPause))
assert(live.values().tipSeconds == 10)
remote.tip_seconds = 30
remote.order_min_seconds, remote.order_max_seconds = 60, 70
remote.rain_multiplier, remote.rain_seconds = 1.5, 60
remote.rebirth_income_bonus = 1
assert(listener)
listener()
assert(refreshed == 1 and live.values().tipSeconds == 30)

-- Rebirth bonus, without touching the shared table.
local progress = E.new()
progress.count, progress.rebirths = 1, 2
assert(
	E.rate(live.economy(), progress) == 2 * (1 + 2 * 1)
		and E.rate(data, progress) == 2 * (1 + 2 * data.rebirth.incomeBonus)
)

-- Tip and order interval through the real Gourmet module.
local order = M.new()
order = live.schedule(order, M.tick(order, 0, 0, 0, 1), 0, 0)
assert(order.nextAt == 60)
local offer = live.schedule(order, M.tick(order, 60, 0.999, 0, 1), 60, 0.999)
assert(offer.flavor == "strawberry" and offer.nextAt == 130 and offer.expires == 80)
assert(live.schedule(offer, M.tick(offer, 61, 0, 0, 1), 61, 0) == offer)
local _, tip = M.serve(offer, 61, offer.id, live.tipRate(10))
assert(tip == 300)

-- Rain strength and length through the real Gobbler module, including stacking.
local g = G.new()
g = live.rain(g, G.rain(g, 100), 100)
assert(g.rainEnd == 160)
g = live.rain(g, G.rain(g, 110), 110)
assert(g.rainEnd == 220)
local full, triggered = G.feed(g, 120, C.fillSeconds, 1)
assert(triggered and live.rain(g, full, 120).rainEnd == 280)
assert(live.income(G.income(g, 150, 10, 1, 1), g, 150) == 15)
assert(live.income(G.income(g, 500, 10, 1, 1), g, 500) == 10)

-- Removing a key brings the file value back.
table.clear(remote)
listener()
assert(isDefault(live.values()))

print("live config ok")
