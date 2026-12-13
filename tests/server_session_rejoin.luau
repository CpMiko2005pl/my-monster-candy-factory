--!strict
local S = require("../src/server/Session")
local E = require("../src/shared/Economy")
local settings = require("../src/shared/Settings")
local memory = S.memory()
local calls, pauses, now = 0, 0, 1000
local function update(key, transform)
	calls += 1
	return memory(key, transform)
end
local function new(token)
	return S.new(update, 7, token, settings, function()
		return now
	end, function()
		pauses += 1
	end)
end
local function load(s)
	return S.load(s, E.new, function()
		return true
	end, function()
		return true
	end)
end
local old = new("old")
assert(load(old))
now += 3 -- the old server is still busy with its final save
local fresh = new("fresh")
calls, pauses = 0, 0
fresh.pause = function(delay)
	pauses += 1
	now += delay
	if pauses == 2 then
		old.data.coins = 77
		assert(S.save(old, true))
	end
end
assert(load(fresh) and pauses == 2 and fresh.data.coins == 77)
local blocked = new("blocked")
pauses = 0
assert(not load(blocked) and pauses == settings.rejoinAttempts)
