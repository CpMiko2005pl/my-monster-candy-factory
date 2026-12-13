--!strict
-- The daily gift is paid once per day: not twice, not after rejoining, not with a clock that went back.
local Harness = require("./abuse_harness")

local world = Harness.new()
local gifts = world.features.gifts
local player = world.join(1)

local function claim(who: any): number
	local coins = world.progress(who).coins
	world.clock += 5
	world.stand(who, world.away())
	world.fire(who, "ClaimGift")
	return world.progress(who).coins - coins
end

assert(claim(player) == gifts[1], "first gift missing")
assert(claim(player) == 0, "second gift on the same day")

world.leave(player)
player = world.join(1)
assert(world.progress(player).coins == gifts[1], "gift coins were not saved")
assert(claim(player) == 0, "rejoining paid the gift again")

-- A day passes between visits (the session lease is only minutes long).
local function sleep(days: number)
	world.leave(player)
	world.unix += days * world.features.daySeconds
	player = world.join(1)
end

sleep(1)
assert(claim(player) == gifts[2], "second day gift missing")
assert(claim(player) == 0, "second day gift paid twice")

sleep(-2)
assert(claim(player) == 0, "a clock that went back paid a gift")
print("abuse_gift: one gift per day")
