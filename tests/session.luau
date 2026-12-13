--!strict
local S = require("../src/server/Session")
local E = require("../src/shared/Economy")
local config = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local settings = require("../src/shared/Settings")
local memory = S.memory()
local failures, calls, now = 0, 0, 100
local function update(key, transform)
	calls += 1
	if failures > 0 then
		failures -= 1
		error("offline")
	end
	return memory(key, transform)
end
local function new(token)
	return S.new(update, 123, token, settings, function()
		return now
	end, function() end)
end
local function load(s, present)
	return S.load(s, E.new, function(p)
		return E.valid(config, p)
	end, present or function()
		return true
	end)
end
local a = new("a")
local delayed = new("delayed")
delayed.update = function(key, transform)
	local result = update(key, transform)
	now += settings.lease + 1
	return result
end
assert(not load(delayed) and delayed.state == "closed" and delayed.data == nil)
assert(load(a) and not load(a))
a.data.coins = 77
assert(not load(new("b")))
failures = 1
assert(S.save(a, false))
a.data.coins = 100
failures = settings.attempts
assert(not S.save(a, false) and a.state == "active")
now += settings.lease + 1
local b = new("c")
assert(load(b) and b.data.coins == 77)
assert(not S.save(a, true))
b.data.count = 3
failures = 2
assert(S.save(b, true))
local bad = new("d")
failures = settings.attempts
assert(not load(bad))
local before = calls
assert(not S.save(bad, true) and calls == before)
local gone = new("e")
local here = true
gone.update = function(key, transform)
	local result = update(key, transform)
	here = false
	return result
end
assert(not load(gone, function()
	return here
end) and gone.state == "closed")
local back = new("f")
assert(load(back) and back.data.count == 3 and back.data.coins == 77)
assert(S.save(back, true))
memory("123", function()
	return { data = { version = 99 } }
end)
assert(not load(new("g")))
memory("123", function(old)
	assert(old.data.version == 99)
	return nil
end)
