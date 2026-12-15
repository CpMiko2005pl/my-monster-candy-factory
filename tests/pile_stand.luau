--!strict
-- Standing on the pile keeps collecting every cooldown, not only when stepping onto it.
local Harness = require("./abuse_harness")

local world = Harness.new()
local c = world.config
local player = world.join(1)
assert(player:GetAttribute("Ready") == true, "player did not finish loading")
world.buy(player, 1)
local p = world.progress(player)
assert(p.count < c.levels.beltAt and not world.runtime.progress(player).auto, "belt must be off for this test")
p.coins = 0
world.stand(player, world.away())
world.tick(2)
world.stand(player, world.pile())
world.tick(0.5)
local last = p.coins
assert(last > 0, "stepping onto the pile did not collect")
local rises = 0
for _ = 1, 20 do
	world.tick(0.5)
	assert(p.coins >= last, "coins went down on the pile")
	if p.coins > last then
		rises += 1
	end
	assert(player:GetAttribute("Coins") == p.coins, "Coins attribute not updated while standing")
	last = p.coins
end
assert(rises >= 18, "standing on the pile for 10 s collected only " .. rises .. " times of 20")

-- Cooldown still holds: many ticks within one cooldown collect at most once.
local before, collects = p.coins, 0
for _ = 1, 4 do
	world.tick(0.1)
	if p.coins > before then
		collects += 1
		before = p.coins
	end
end
assert(collects <= 1, "pile collected more often than the cooldown allows")
print("pile_stand: ok")
