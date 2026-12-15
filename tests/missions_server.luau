--!strict
local w = require("./abuse_harness").new()
local player = w.join(101)
local other = w.join(102)
local p = w.progress(player)
assert(string.find(player:GetAttribute("Mission"), "1:start:"))
w.buy(player, 1)
p.coins = 0
local old = p.mission
assert(string.find(player:GetAttribute("Mission"), "1:tap:"))
for _, n in { 0, -1, 6, math.huge, 0 / 0, "5" } :: { any } do
	w.clock += 1
	w.fire(player, "Tap", n)
end
w.fire(player, "ClaimMission", 1)
assert(p.mission == old and p.coins == 0)
w.clock += 1
for i = 1, 1000 do
	w.fire(player, "Tap", 5)
end
assert(p.mission.done == 5 and w.progress(other).mission.done == 0)
w.leave(player)
player = w.join(101)
w.stand(player, w.away())
p = w.progress(player)
assert(p.mission.done == 5)
for i = 1, 5 do
	w.clock += 1
	w.fire(player, "Tap", 5)
end
assert(p.mission.index == 2 and p.coins >= old.reward and player:GetAttribute("Coins") == p.coins)
local balance = p.coins
w.fire(player, "LevelUp", "invalid", 1)
assert(p.coins == balance and p.mission.done == 0)
w.clock += 1
w.fire(player, "LevelUp", w.config.purchases[1].id, 1)
assert(p.mission.index == 3)
w.stand(player, w.pile())
p.pile = p.mission.goal
w.tick(1)
assert(p.mission.index == 4)
w.buy(player, 1)
assert(p.mission.index == 5 and p.mission.kind == "catch")
w.fire(player, "Catch", 999)
assert(p.mission.index == 5)
w.leave(player)
player = w.join(101)
assert(w.progress(player).mission.index == 5)
