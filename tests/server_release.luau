--!strict
local S = require("../src/server/Session")
local E = require("../src/shared/Economy")
local Profile = require("../src/server/Profile")
local settings = require("../src/shared/Settings")
local store = S.memory()
local clock, failures, attempts = 2000, 0, 0
local function update(key, transform)
	attempts += 1
	if failures > 0 then
		failures -= 1
		error("outage")
	end
	return store(key, transform)
end
local function join(token)
	local s = S.new(update, 11, token, settings, function()
		return clock
	end, function(delay)
		clock += delay
	end)
	assert(S.load(s, E.new, function()
		return true
	end, function()
		return true
	end))
	Profile.prepare(s.data, "en")
	return s
end
local s = join("first")
local gift = Profile.claim(s.data, clock)
assert(gift > 0)
failures = settings.attempts + 2
assert(S.save(s, true))
clock += settings.lease + 1
local back = join("second")
assert(back.data.coins == gift and Profile.claim(back.data, clock) == 0)
local before = attempts
failures = math.huge
assert(not S.save(back, true) and back.state == "closed")
assert(clock <= back.expires and attempts - before <= settings.lease + 1)
failures = 0
clock = back.expires + 1
local nextSession = join("third")
assert(nextSession.data.coins == gift and not S.save(back, true))
local R = require("../src/server/Store/Receipts")
local shop = R.new(
	{ { id = "rain", pass = false, robloxId = 71 }, { id = "small", robloxId = 72, minutes = 15, pass = false } },
	settings.receiptLimit,
	function()
		return nextSession
	end,
	S.save,
	S.memory(),
	function()
		return 2
	end
)
local rain = { PlayerId = 11, PurchaseId = "storm", ProductId = 71 }
local pack = { PlayerId = 11, PurchaseId = "pack", ProductId = 72 }
local gift2 = Profile.claim(nextSession.data, clock + 86400)
failures = settings.attempts
assert(shop.process(rain) and shop.process(rain) and nextSession.data.rainCredits == 1)
local activated = 0
failures = settings.attempts
assert(Profile.redeem(nextSession, S.save, function()
	activated += 1
end))
local lost = settings.attempts
nextSession.update = function(key, transform)
	local result = store(key, transform)
	if lost > 0 then
		lost -= 1
		error("response lost after commit")
	end
	return result
end
assert(shop.process(pack) and shop.process(pack))
assert(S.save(nextSession, true))
nextSession = join("fourth")
assert(shop.process(pack) and shop.process(rain))
assert(nextSession.data.coins == gift + gift2 + 1800 and nextSession.data.rainCredits == 0 and activated == 1)
local waits = 0
local delayed = R.new(
	{ { id = "rain", pass = false, robloxId = 71 } },
	settings.receiptLimit,
	function()
		return if waits >= 3 then nextSession else nil
	end,
	S.save,
	S.memory(),
	function()
		return 0
	end,
	function()
		waits += 1
	end
)
assert(delayed.process({ PlayerId = 11, PurchaseId = "duringLoad", ProductId = 71 }))
assert(waits == 3 and nextSession.data.rainCredits == 1)
