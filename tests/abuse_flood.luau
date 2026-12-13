--!strict
-- Flooding: thousands of requests in one instant must cost the server one action per cooldown.
local Harness = require("./abuse_harness")

local world = Harness.new()
local player = world.join(1)
world.buy(player, 2)
world.stand(player, world.away())

local function sent(): number
	return #world.messages(player, "Snapshot")
end

local before = sent()
for i = 1, 5000 do
	world.fire(player, "SetSetting", "music", i % 2 == 0)
end
assert(sent() - before == 1, `SetSetting flood: {sent() - before} snapshots`)

world.clock += 5
for _ = 1, 5000 do
	world.fire(player, "Quote")
end
assert(world.quotes == 1, `Quote flood reached the shop {world.quotes} times`)

local coins = world.progress(player).coins
world.clock += 5
for _ = 1, 5000 do
	world.fire(player, "ClaimGift")
end
assert(world.progress(player).coins - coins == world.features.gifts[1], "gift flood paid more than one gift")

-- Alternating request names must not reset each other's cooldown.
world.clock += 5
world.quotes = 0
before = sent()
for _ = 1, 2000 do
	world.fire(player, "Quote")
	world.fire(player, "SetSetting", "effects", false)
end
assert(world.quotes == 1 and sent() - before == 1, "mixed flood bypassed the rate limit")

-- One flooding player must not use up another player's allowance.
local other = world.join(2)
world.clock += 5
for _ = 1, 100 do
	world.fire(player, "SetSetting", "music", true)
end
world.fire(other, "SetSetting", "music", false)
assert(world.progress(other).settings.music == false, "one player's flood blocked another")

-- Standing on the pad or the pile and jittering must not buy or collect faster than the server's own delay.
local p = world.progress(player)
p.coins = 2 ^ 50
world.clock += 5
local count = p.count
for _ = 1, 4 do
	world.stand(player, world.padOf(player))
	world.tick(0.01)
	world.stand(player, world.away())
	world.tick(0.01)
end
assert(p.count == count + 1, `jumping on the pad bought {p.count - count} items within the cooldown`)
print("abuse_flood: cooldowns hold")
