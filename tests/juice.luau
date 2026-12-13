--!strict
-- Juice: pools never grow past their cap, the rate rules hold and every cheer exists in 9 languages.
local Pace = require("../src/client/Juice/Pace")
local Pool = require("../src/client/Juice/Pool")
local Text = require("../src/client/Juice/Text")

-- A pool that lends and takes back 500 times never makes more than its cap.
local made = 0
local pool = Pool.new(function()
	made += 1
	return { id = made }
end, function() end, 8)
local out = {}
for i = 1, 500 do
	local item = pool.acquire()
	if item then
		table.insert(out, item)
	end
	if i % 3 == 0 and #out > 0 then
		pool.release(table.remove(out, 1))
	end
	assert(pool.total() <= 8, "the pool grew past its cap")
end
assert(made <= 8 and pool.total() == made)
assert(pool.acquire() == nil or #out < 8, "a full pool must say no")
for _, item in out do
	pool.release(item)
end
assert(pool.free() == pool.total(), "everything came back")
pool.setCap(2)
local a, b, c = pool.acquire(), pool.acquire(), pool.acquire()
assert(a and b and c, "idle items are reused")
pool.release(a :: any)
pool.release(b :: any)
pool.release(c :: any)
assert(pool.free() <= 8)
pool.drain()
assert(pool.free() == 0 and pool.total() == 0)

-- Encouragement: at most once per 8 seconds.
local gap = Pace.gap(8)
local shown = 0
for t = 0, 120, 0.5 do
	if gap(t) then
		shown += 1
	end
end
assert(shown == 16, "one banner per 8 s, got " .. shown)

-- Streak counts only the last 20 seconds.
local streak = Pace.streak(20)
assert(streak(0) == 1 and streak(5) == 2 and streak(10) == 3)
assert(streak(40) == 1, "old purchases fall out")

-- Nothing flickers more than 3 times in any second.
local flicker = Pace.flicker(3)
local times = {}
for i = 0, 1000 do
	local t = i * 0.01
	if flicker(t) then
		table.insert(times, t)
	end
end
for i, t in times do
	local inside = 0
	for _, other in times do
		if other >= t and other < t + 1 then
			inside += 1
		end
	end
	assert(inside <= 3, "more than 3 flashes inside one second at index " .. i)
end

-- Texts: nine languages, three cheers and a rebirth line each, short and never empty.
local languages = { "pl", "en", "de", "es", "fr", "id", "it", "pt", "tr" }
for _, code in languages do
	local list = Text.cheers[code]
	assert(list and #list == 3, code .. ": three cheers")
	for i = 1, 3 do
		local line = Text.cheer(code, i)
		assert(#line > 0 and utf8.len(line) :: number <= 24, code .. ": cheer too long")
	end
	assert(#Text.rebirthLine(code) > 0, code .. ": rebirth line")
end
assert(Text.cheer("xx", 1) == Text.cheer("en", 1), "unknown language falls back to English")
assert(Text.cheer("en", 4) == Text.cheer("en", 1), "the index wraps")
print("juice ok")
