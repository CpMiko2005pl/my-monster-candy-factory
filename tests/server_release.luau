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
