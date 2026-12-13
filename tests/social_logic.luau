--!strict
local L = require("../src/server/Social/Logic")
local C = require("../src/shared/SocialConfig")
local friends = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true }
assert(L.multiplier(1, { 1, 6 }, friends) == 1)
assert(L.multiplier(1, { 2, 2, 6 }, friends) == 1.1)
assert(L.multiplier(1, { 2, 3, 4, 5 }, friends) == 1.3)
local s = L.new()
assert(L.valid(s) and L.valid(nil) and not L.valid({}))
assert(not L.heart(s, 1, 1, 1, 0, 0))
assert(not L.heart(s, 2, 1, 3, 0, 0))
assert(not L.heart(s, 2, 1, 1, C.heartDistance + 1, 0))
assert(not L.heart(s, 2, 1, 1, 0 / 0, 0))
local a = assert(L.heart(s, 2, 1, 1, C.heartDistance, 0))
assert(s.total == 0 and a.total == 1 and L.valid(a))
assert(not L.heart(a, 2, 1, 1, 0, C.day - 1))
local b = assert(L.heart(a, 3, 1, 1, 0, 0))
assert(L.heart(b, 2, 1, 1, 0, C.day).total == 3)
assert(not L.earned(1, 24, 0, false, false, false).factory)
assert(L.earned(24, 24, 0, false, false, false).factory)
local mid = L.earned(0, 24, 5, false, true, false)
assert(mid.purchase and mid.factory and mid.first and mid.fifth and not mid.tenth and mid.page and not mid.album)
local all = L.earned(0, 24, 10, true, true, true)
local ids, done = {}, {}
local n = 0
for k in C.badges do
	assert(all[k])
	ids[k] = { robloxId = 1 }
end
local function grant()
	n += 1
	return true
end
L.award(all, C.badges, done, grant)
assert(n == 0)
L.award(all, ids, done, function()
	error("offline")
end)
L.award(all, ids, done, grant)
L.award(all, ids, done, grant)
assert(n == 8)
local q = L.queue()
local calls, saves, delays = 0, 0, 0
local function pause(t)
	delays += t
end
local function saved()
	saves += 1
end
q.offer("Income", "1", 20)
q.offer("Income", "1", 10)
q.flush(function()
	calls += 1
	error("offline")
end, pause, saved)
assert(calls == C.attempts and saves == 0 and delays == 3)
q.flush(function(stat, key, f)
	assert(stat == "Income" and key == "1" and f(nil) == 20 and f(21) == nil)
end, pause, saved)
assert(saves == 1)
for i = 1, 30 do
	q.offer("Rebirths", tostring(i), 1)
end
q.flush(function() end, pause, saved)
assert(saves == 1 + C.writes)
print("Social logic OK")
