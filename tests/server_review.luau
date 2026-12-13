--!strict
-- Round 2: confirm P1 and P2 fixes (4d5db00) with the real Settings.
local S = require("../src/server/Session")
local E = require("../src/shared/Economy")
local settings = require("../src/shared/Settings")
local catalog = require("../src/shared/ShopCatalog")
local R = require("../src/server/Store/Receipts")
local mem = S.memory()
local down, now, pauses = false, 100, 0
local old: any
local releaseAt = 3
local function update(key, f)
	if down then
		error("throttled")
	end
	return mem(key, f)
end
local function ok()
	return true
end
-- P1: old session releases during the retry wait
old = S.new(update, 9, "old", settings, function()
	return now
end, function() end)
assert(S.load(old, E.new, ok, ok))
local fresh = S.new(update, 9, "new", settings, function()
	return now
end, function(d)
	pauses += 1
	now += d
	if pauses == releaseAt then
		assert(S.save(old, true))
	end
end)
assert(S.load(fresh, E.new, ok, ok), "P1: rejoin should succeed after release")
print("P1 ok: rejoined after", pauses, "pauses")
-- P1b: lock never released -> gives up after rejoinAttempts, no endless loop
local held = S.new(update, 10, "h", settings, function()
	return now
end, function() end)
assert(S.load(held, E.new, ok, ok))
local n = 0
local late = S.new(update, 10, "l", settings, function()
	return now
end, function(d)
	n += 1
	now += d
end)
assert(not S.load(late, E.new, ok, ok) and n == settings.rejoinAttempts, tostring(n))
print("P1b ok: gave up after", n, "pauses (", n * settings.rejoinDelay, "s )")
-- P2: failed quote keeps session
local s = S.new(update, 42, "a", settings, function()
	return now
end, function() end)
assert(S.load(s, E.new, ok, ok))
s.data.coins = 500
local items = {}
for i, v in catalog do
	items[i] = table.clone(v)
	items[i].robloxId = i
	items[i].enabled = nil -- exercise the pack code even while the catalog has it off
end
local shop = R.new(
	items,
	100,
	function()
		return s
	end,
	S.save,
	S.memory(),
	function()
		return 10
	end
)
down = true
assert(shop.quote(42, 8) == nil)
print("P2 state after failed quote:", s.state)
down = false
assert(s.state == "active" and S.save(s, true), "P2: final save must work")
-- P2b: lease really lost -> closed
local s2 = S.new(update, 43, "a", settings, function()
	return now
end, function() end)
assert(S.load(s2, E.new, ok, ok))
local shop2 = R.new(
	items,
	100,
	function()
		return s2
	end,
	S.save,
	S.memory(),
	function()
		return 10
	end
)
down = true
now += settings.lease + 1
assert(shop2.quote(43, 8) == nil and s2.state == "closed")
print("P2b ok: expired lease still closes")
