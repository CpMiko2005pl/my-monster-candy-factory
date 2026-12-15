--!strict
-- Rebirth only with all 24 items, only from the pad, only once.
local Harness = require("./abuse_harness")

local world = Harness.new()
local player = world.join(1)
local total = #world.config.purchases
local p = world.progress(player)

local function rebirth(at: any?)
	world.clock += 5
	world.stand(player, at or world.padOf(player))
	world.fire(player, "Rebirth")
end

rebirth()
assert(p.rebirths == 0, "rebirth with nothing bought")
world.buy(player, total - 1)
p.coins = 123
rebirth()
assert(p.rebirths == 0 and p.count == total - 1 and p.coins == 123, "rebirth with 23 of 24 items")

world.buy(player, 1)
p.coins, p.pile = 555, 77
for _, spot in { world.away(), world.pile() } do
	rebirth(spot)
	assert(p.rebirths == 0, "rebirth away from the pad")
end
-- Standing far above the pad is not standing on it.
rebirth(world.padOf(player) + require("@lune/roblox").Vector3.new(0, 30, 0))
assert(p.rebirths == 0, "rebirth from the air above the pad")

-- Walking onto the last pad alone resets nothing.
world.clock += 5
world.stand(player, world.padOf(player))
world.tick()
assert(p.rebirths == 0 and p.count == total, "stepping on the pad rebirthed without confirmation")

p.quotes = { small = 5 }
rebirth()
assert(p.quotes == nil, "a pack quote survived the rebirth")
assert(p.rebirths == 1 and p.count == 0 and p.coins == 0 and p.pile == 0, "rebirth did not reset the factory")
assert(player:GetAttribute("CanRebirth") == false, "CanRebirth stayed true")
rebirth()
for _ = 1, 100 do
	world.fire(player, "Rebirth")
end
assert(p.rebirths == 1, "one full factory gave two rebirths")

-- Prices rise by the configured factor, and the reset survives rejoining.
world.buy(player, 1)
assert(player.plot ~= nil)
local second = world.config.purchases[2]
local model = math.ceil(second.price * world.config.rebirth.priceGrowth)
-- No clock jump here: after a rebirth the free belt pays the pile into the wallet by itself,
-- so a long tick would earn the missing coin honestly.
p.coins = model - 1
p.pile = 0
world.stand(player, world.padOf(player))
world.tick(0.1)
assert(p.count == 1 and p.coins == model - 1, "bought for less than the rebirth price")
world.leave(player)
player = world.join(1)
assert(world.progress(player).rebirths == 1 and world.progress(player).count == 1, "rebirth state was lost")
print("abuse_rebirth: only a full factory, once")
