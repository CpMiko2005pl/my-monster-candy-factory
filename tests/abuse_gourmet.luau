--!strict
-- The gourmet: no tip after the deadline, for a guessed id, twice, or from across the map.
local Harness = require("./abuse_harness")

local world = Harness.new()
local player = world.join(1)
world.buy(player, 4)
local p = world.progress(player)

local function nextOrder(): any
	local had = #world.messages(player, "GourmetOrder")
	for _ = 1, 200 do
		world.stand(player, world.away())
		world.tick(1)
		local orders = world.messages(player, "GourmetOrder")
		if #orders > had then
			return orders[#orders][1]
		end
	end
	error("no gourmet order within 200 s")
end

local function serve(id: any): number
	local coins = p.coins
	world.clock += 1
	world.fire(player, "ServeGourmet", id)
	return p.coins - coins
end

local order = nextOrder()
assert(serve(order.id + 1) == 0 and serve(order.id - 1) == 0, "a guessed order id was paid")
world.stand(player, require("@lune/roblox").Vector3.new(0, 0, world.settings.serveRadius + 20))
assert(serve(order.id) == 0, "served from beyond the serving distance")
world.stand(player, world.away())
world.clock += world.features.orderLifetime + 1
assert(serve(order.id) == 0, "served after the deadline, before the server noticed it")
world.tick()
assert(serve(order.id) == 0, "served after the server closed the order")

order = nextOrder()
local tip = serve(order.id)
assert(tip > 0, "an honest serve paid nothing")
local rate = player:GetAttribute("Income")
assert(tip <= math.floor(rate * world.features.tipSeconds), `tip {tip} is more than {world.features.tipSeconds} s`)
assert(serve(order.id) == 0, "the same order was paid twice")

order = nextOrder()
local coins = p.coins
world.clock += 1
for _ = 1, 1000 do
	world.fire(player, "ServeGourmet", order.id)
end
assert(p.coins - coins <= tip * 2 and p.coins > coins, "flooding one order paid more than once")

-- Somebody else's order id is worthless.
local other = world.join(2)
order = nextOrder()
world.clock += 1
world.stand(other, world.away())
world.fire(other, "ServeGourmet", order.id)
assert(world.progress(other).coins == 0, "a player was paid for somebody else's order")
print("abuse_gourmet: tips only for a live order")
