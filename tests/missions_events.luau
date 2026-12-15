--!strict
local w = require("./abuse_harness").new()
local config = require("../src/shared/Surprises/Config")
local chain = require("../src/shared/Missions")
local clock = w.clock
local player = w.join(77)
w.buy(player, 3)
local p = w.progress(player)
p.coins = 0
local rate = player:GetAttribute("Income")
p.mission = {
	index = 5,
	kind = "catch",
	done = 0,
	goal = 1,
	elapsed = 0,
	rate = rate,
	reward = math.floor(chain.giftSeconds * rate),
}
w.tick(clock + config.first - w.clock)
local event = w.messages(player, "Surprise")[1]
assert(event[3].phase == "start")
w.clock += config.fall
for i = 1, event[3].hits do
	w.clock += 0.6
	player.root.Position = w.target(event[1], event[3], w.unix + w.clock)
	w.fire(player, "Catch", event[2])
end
w.tick(0.1)
assert(p.mission.index == 6 and p.coins >= math.floor(chain.giftSeconds * rate))
local balance = p.coins
w.clock += 1
w.fire(player, "Catch", event[2])
assert(p.coins == balance)
w.stand(player, w.away())
for i = 1, 9 do
	w.clock += 0.55
	w.fire(player, "Tap", 5)
end
assert(p.mission.index == 7)
for i = 1, 65 do
	w.tick(1)
	local orders = w.messages(player, "GourmetOrder")
	if #orders > 0 then
		w.fire(player, "ServeGourmet", orders[#orders][1].id)
	end
	if p.mission.index == 8 then
		break
	end
end
assert(p.mission.index == 8)
for i = 1, 2 do
	w.tick(1)
	w.fire(player, "LevelUp", w.config.purchases[1].id, 1)
end
assert(p.mission.index == 9 and p.mission.kind == "fever")
for i = 1, 120 do
	w.tick(0.55)
	w.fire(player, "Tap", 5)
	if p.mission.index == 10 then
		break
	end
end
assert(player:GetAttribute("FeverUntil") > 0 and p.mission.index == 10)
