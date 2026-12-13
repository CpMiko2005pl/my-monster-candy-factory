--!strict
local w = require("./abuse_harness").new()
local player = w.join(9)
local p = w.progress(player)
local function sent()
	return #w.messages(player, "Quests")
end
local goal = p.quests.quests[1]
goal.id = "buy_s"
goal.goal = 4
local function buy()
	p.coins = 100000
	w.stand(player, w.away())
	w.tick(0.3)
	w.stand(player, w.padOf(player))
	w.tick(0.3)
end
assert(sent() == 1)
buy()
buy()
assert(p.count == 2 and sent() == 1)
w.tick(2)
assert(sent() == 2)
buy()
assert(sent() == 2)
buy()
assert(sent() == 3 and p.quests.quests[1].done)
local coins = p.coins
w.fire(player, "ClaimQuest", 1)
local reward = p.quests.quests[1].reward
assert(reward > 0 and p.coins == coins + reward)
w.clock += 1
w.fire(player, "ClaimQuest", 1)
assert(p.coins == coins + reward)
