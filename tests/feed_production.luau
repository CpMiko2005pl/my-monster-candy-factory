--!strict
-- The belly in the real Production: sales stop at 80%, player feeding crosses the line once.
local E = require("../src/shared/Economy")
local C = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local Production = require("../src/server/Production")
local Profile = require("../src/server/Profile")

local announced = 0
local entries: any = {}
local production = Production.new(C, entries, 0, function()
	announced += 1
end)
local data = E.new()
Profile.prepare(data, "en")
assert(E.buy(C, data, C.purchases[1].id))
entries[1] = { model = true, session = { data = data, state = "active" } }

-- One hour of sales alone never fills the belly and never starts a rain.
production.step(3600)
local hunger, rainEnd = production.state()
assert(math.abs(hunger - 0.8) < 1e-9, "sales passed the cap: " .. hunger)
assert(rainEnd == 0 and announced == 0)

-- Junk portions do nothing.
assert(production.feedTap(0 / 0, 3600) == hunger)
local _, negFull = production.feedTap(-5, 3600)
assert(not negFull)

-- 39 taps of 3 s are not enough, the 40th fills the belly exactly once.
for _ = 1, 39 do
	local _, full = production.feedTap(3, 3600)
	assert(not full)
end
local fill, full = production.feedTap(3, 3600)
assert(full and fill == 0)
local hunger2, rainEnd2 = production.state()
assert(hunger2 == 0 and rainEnd2 == 3600 + 120, "rain window wrong")
assert(announced == 0, "feedTap must not announce itself; the caller names the helpers")

-- Income doubles while it rains, as before.
local rates = production.rate(entries[1], 3601)
production.step(3601 + 121)
local dry = production.rate(entries[1], 3601 + 121)
assert(rates == dry * 2, "rain multiplier changed")
print("feed_production ok")
