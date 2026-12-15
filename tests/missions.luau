--!strict
local M = require("../src/shared/Missions")
local E = require("../src/shared/Economy")
local c = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local p: any = E.new()
local function record(kind: string, n: number?)
	return M.record(c, p, E.rate(c, p), kind, n or 1)
end
record("enter")
assert(p.mission.kind == "tap" and p.mission.index == 1)
record("tap", 100)
assert(p.mission.done == 0)
p.count = 1
record("buy")
local expected = { "tap", "level", "collect", "buy", "catch", "tap", "gourmet", "level", "fever", "collect" }
for i, kind in expected do
	local m = p.mission
	assert(m.index == i and m.kind == kind, kind .. " got " .. m.kind)
	local balance = p.coins
	record("ignore", 999)
	assert(p.mission == m and p.coins == balance)
	if m.goal > 1 then
		record(kind, m.goal - 1)
		assert(m.done == 0 and p.mission.done == m.goal - 1)
		record("enter")
		assert(p.mission.done == m.goal - 1 and p.coins == balance)
	end
	if kind == "buy" then
		p.count += 1
	end
	local paid = record(kind, 50000)
	assert(paid == m.reward and p.coins == balance + paid and p.mission.index == i + 1 and p.mission.done == 0)
	assert(paid == math.floor(m.rate * M.seconds(i)))
	assert(M.seconds(i) == (M.introSeconds[i] or (if i % 5 == 0 then M.giftSeconds else M.rewardSeconds)))
end
p.count = #c.purchases
p.levels = {}
for _, item in c.purchases do
	p.levels[item.id] = c.levels.max
end
for i = 1, 40 do
	local m = p.mission
	if i > 1 then
		assert(m.kind ~= "level" and m.kind ~= "buy")
	end
	record(m.kind, m.goal)
	assert(p.mission.kind ~= m.kind)
end
local m = p.mission
assert(E.rebirth(c, p))
record("rebirth")
assert(p.mission.index == m.index and p.mission.done == m.done and p.coins == 0)
p.count = 1
record("buy")
assert(p.mission.index == m.index)
p.mission = { index = 4, kind = "buy", goal = 1, done = 1, reward = math.huge }
record("enter")
assert(p.mission.index == 4 and p.coins == 0)
record("online", 80)
assert(p.mission.kind == "tap" and p.mission.index == 4)
p.coins = 2 ^ 53 - 2
assert(record("tap", 1000) == 1 and E.valid(c, p))
