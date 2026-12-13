--!strict
local R = require("../src/server/Codes/Redeem")
local Config = require("../src/server/Codes/Config")
local List = require("../src/server/Codes/List")
local END = 1800000000
local live = {
	CANDY = { minutes = 0.5, endsAt = END, enabled = true },
	["BIG-1_X"] = { minutes = 1, endsAt = END, enabled = true },
	OFF = { minutes = 1, endsAt = END, enabled = false },
}
local now = END - 100000

-- the real list: every example is off, keys are canonical, budget is kept
local enabled = 0
for key, code in List do
	assert(R.normalize(key) == key and #key <= Config.maxLength, key)
	assert(code.minutes > 0 and code.minutes <= Config.maxMinutes and code.endsAt > 1700000000)
	assert(code.enabled == false, "examples stay off: " .. key)
	if code.enabled then
		enabled += code.minutes
	end
end
assert(enabled <= Config.budgetMinutes)
local s = R.new()
for key in List do
	local after, result = R.redeem(s, key, 1700000000, 10)
	assert(after ~= nil and not result.ok and result.reason == "unknown", "disabled looks unknown")
end

-- text rules
assert(R.normalize("  candy ") == "CANDY" and R.normalize("Big-1_x") == "BIG-1_X")
for _, bad in
	{
		"",
		"   ",
		"a b",
		"ąę",
		"x!",
		string.rep("A", Config.maxLength + 1),
		string.rep(" ", 500) .. "A",
		5,
		false,
		{},
		"A\n\0B",
	}
do
	assert(R.normalize(bad) == nil, tostring(bad))
end
assert(R.normalize(string.rep("A", Config.maxLength)) ~= nil)

-- redeeming: case does not matter, once per player, coins from the minutes
local after, result = R.redeem(s, "cAnDy", now, 50, live)
assert(result.ok and result.coins == 50 * 60 * 0.5 and result.minutes == 0.5 and after.used.CANDY and R.valid(after))
assert(s.used.CANDY == nil, "old state untouched")
local again, repeated = R.redeem(after, " CANDY ", now, 50, live)
assert(not repeated.ok and repeated.reason == "used" and repeated.coins == 0)
local other = R.redeem(R.new(), "candy", now, 50, live)
assert(other.used.CANDY, "another player may use it")
local _, small = R.redeem(R.new(), "big-1_x", now, 0, live)
assert(small.ok and small.coins == 2 * 60)

-- the end date: the last second works, the next does not
assert(select(2, R.redeem(R.new(), "CANDY", END - 1, 1, live)).ok)
local _, late = R.redeem(R.new(), "CANDY", END, 1, live)
assert(not late.ok and late.reason == "expired")
assert(select(2, R.redeem(R.new(), "OFF", now, 1, live)).reason == "unknown")
assert(select(2, R.redeem(R.new(), "NOPE", now, 1, live)).reason == "unknown")
assert(select(2, R.redeem(R.new(), "no pe", now, 1, live)).reason == "invalid_format")
for _, badTime in { 0 / 0, -5, math.huge } do
	local same, bad = R.redeem(R.new(), "CANDY", badTime, 1, live)
	assert(not bad.ok and R.valid(same))
end

-- tries: five misses, then a lock that also stops a correct code; it opens after the lock
local state = R.new()
for i = 1, Config.maxFails - 1 do
	local r
	state, r = R.redeem(state, "WRONG" .. i, now + i, 1, live)
	assert(r.reason == "unknown" and state.fails == i)
end
local locked, lr = R.redeem(state, "WRONG9", now + 10, 1, live)
assert(lr.reason == "unknown" and locked.lockedUntil == now + 10 + Config.lock and locked.fails == 0)
local still, sr = R.redeem(locked, "CANDY", now + 11, 1, live)
assert(still == locked and sr.reason == "locked" and not sr.ok)
assert(select(2, R.redeem(locked, "CANDY", now + 10 + Config.lock - 1, 1, live)).reason == "locked")
assert(select(2, R.redeem(locked, "CANDY", now + 10 + Config.lock, 1, live)).ok)
-- misses spread over more than the window never lock
local slow = R.new()
for i = 1, 20 do
	slow = R.redeem(slow, "WRONG", now + i * Config.window, 1, live)
	assert(slow.fails == 1 and slow.lockedUntil == -1)
end
-- a save with a lock far in the future is treated as broken
assert(select(2, R.redeem({ used = {}, fails = 0, since = -1, lockedUntil = now + 1e9 }, "CANDY", now, 1, live)).ok)
-- spamming wrong, empty and huge strings only ever fails
local spam = R.new()
for i = 1, 200 do
	spam = R.redeem(spam, if i % 3 == 0 then string.rep("Z", 5000) else "", now + i, 1, live)
	assert(R.valid(spam))
end

-- old and damaged saves
for _, raw in
	{
		false,
		"x",
		5,
		{},
		{ used = 1 },
		{ used = {}, fails = -1, since = -1, lockedUntil = -1 },
		{ used = { A = false }, fails = 0, since = -1, lockedUntil = -1 },
		{ used = {}, fails = 0 / 0, since = -1, lockedUntil = -1 },
		{ used = { [1] = true }, fails = 0, since = -1, lockedUntil = -1 },
		{ used = {}, fails = 99, since = -1, lockedUntil = -1 },
	}
do
	assert(not R.valid(raw) and R.valid(R.load(raw)))
end
assert(R.valid(R.load(nil)) and R.load(after) == after)
local many = {}
for i = 1, 5000 do
	many["C" .. i] = true
end
assert(R.valid({ used = many, fails = 0, since = -1, lockedUntil = -1 }), "a long history still loads")
print("codes ok")
