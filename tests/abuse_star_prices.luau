--!strict
local Harness = require("./abuse_harness")
local C = require("../src/shared/Stars/Config")
local world = Harness.new()
local player = world.join(101)
local p = world.progress(player)
for id, item in C.items do
	p.stars = item.price - 1
	world.tick(1)
	world.fire(player, "StarBuy", id)
	assert(not p.items[id] and p.stars == item.price - 1, id)
	p.stars = item.price
	world.tick(1)
	world.fire(player, "StarBuy", id)
	assert(p.items[id] == 1 and p.stars == 0, id)
	p.stars = item.price
	world.tick(1)
	world.fire(player, "StarBuy", id)
	assert(p.items[id] == 1 and p.stars == item.price and p.starsEarned == 0, id)
end
