--!strict
-- Toy requests (docs/ZABAWKI.md) attacked like a hacked client would: bad packets, other plots, distance,
-- items not bought, spamming. The real Service and Guard run with a fake player and clock.
local Config = require("../src/shared/Toys/Config")
local Guard = require("../src/server/Guard")
local Service = require("../src/server/Toys/Service")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local purchases = serde.decode("json", fs.readFile("src/shared/Purchases.json"))

local function index(id: string): number
	for i, item in purchases.purchases do
		if item.id == id then
			return i
		end
	end
	error("no " .. id)
end
local GARDEN, LEVER = index(Config.garden.unlock), index(Config.lever.unlock)

type Player = { id: number, p: any, at: any, income: number, paid: number }
local function world()
	local w = { clock = 100 }
	local guard = Guard.new({ Toy = Config.request.gap }, function()
		return w.clock
	end)
	w.service = Service.new({
		now = function()
			return w.clock
		end,
		where = function(player: Player)
			return player.at
		end,
		progress = function(player: Player)
			return player.p
		end,
		purchases = purchases,
		income = function(player: Player)
			return player.income
		end,
		pay = function(player: Player, coins: number)
			player.paid += coins
			player.p.coins += coins
		end,
		allow = function(player: Player)
			return guard.allow(player.id, "Toy")
		end,
	})
	function w.player(id: number, count: number): Player
		return { id = id, p = { coins = 0, count = count }, at = nil, income = 1000, paid = 0 }
	end
	return w
end

local function stand(player: Player, x: number, z: number, y: number?)
	player.at = { X = x, Y = y or 3, Z = z }
end
local bush = Config.garden.bushes

-- Malformed packets never pay and never touch progress.
local w = world()
local a = w.player(1, #purchases.purchases)
stand(a, bush[1].x, bush[1].z)
local bad: { { any } } = {
	{},
	{ nil },
	{ "garden" },
	{ "garden", 0 / 0 },
	{ "garden", math.huge },
	{ "garden", -math.huge },
	{ "garden", 1.5 },
	{ "garden", 0 },
	{ "garden", -1 },
	{ "garden", #bush + 1 },
	{ "garden", 2 ^ 53 },
	{ "garden", "1" },
	{ "garden", true },
	{ {}, 1 },
	{ 1, 1 },
	{ "garden", 1, 1 },
	{ string.rep("g", 100), 1 },
	{ "shop", 1 },
	{ "slide", 1 },
	{ "bell", 1 },
	{ "lever", 2 },
	{ "__index", 1 },
}
for _, args in bad do
	w.clock += 1
	assert(w.service.packet(a, table.unpack(args, 1, math.max(#args, select("#", table.unpack(args))))) == 0)
end
-- nil index in the middle of the packet
w.clock += 1
assert(w.service.packet(a, "garden", nil) == 0 and w.service.packet(a, nil, 1) == 0)
assert(a.paid == 0 and a.p.coins == 0, "a bad packet paid")

-- A good pick pays seconds of income, once per bush until it grows back.
w.clock += 1
local coins = w.service.packet(a, "garden", 1)
assert(coins == math.floor(a.income * Config.garden.seconds) and a.paid == coins)
for _ = 1, 20 do
	w.clock += 1
	assert(w.service.packet(a, "garden", 1) == 0, "an unripe bush paid")
end
w.clock += Config.garden.regrow
assert(w.service.packet(a, "garden", 1) == coins, "a ripe bush did not pay again")

-- Distance: from the bush up to reach + slack, never farther, never with a broken position.
local b = w.player(2, #purchases.purchases)
local edge = Config.garden.reach + Config.request.slack
stand(b, bush[2].x + edge - 0.1, bush[2].z)
w.clock += 1
assert(w.service.packet(b, "garden", 2) > 0)
stand(b, bush[3].x + edge + 0.5, bush[3].z)
w.clock += 1
assert(w.service.packet(b, "garden", 3) == 0, "a far bush paid")
for _, v in { 0 / 0, math.huge, -math.huge } do
	b.at = { X = v, Y = 3, Z = bush[3].z }
	w.clock += 1
	assert(w.service.packet(b, "garden", 3) == 0, "a broken position paid")
	b.at = { X = bush[3].x, Y = v, Z = bush[3].z }
	w.clock += 1
	assert(w.service.packet(b, "garden", 3) == 0, "a broken height paid")
end
stand(b, bush[3].x, bush[3].z, 120)
w.clock += 1
assert(w.service.packet(b, "garden", 3) == 0, "flying high above the garden paid")
b.at = nil -- dead, no plot or the session is closing
w.clock += 1
assert(w.service.packet(b, "garden", 3) == 0)
b.p = nil
stand(b, bush[3].x, bush[3].z)
w.clock += 1
assert(w.service.packet(b, "garden", 3) == 0)

-- Items not bought: nothing; bought early from an extra pad: yes.
local c = w.player(3, GARDEN - 1)
stand(c, bush[1].x, bush[1].z)
w.clock += 1
assert(w.service.packet(c, "garden", 1) == 0, "a garden not bought paid")
c.p.ahead = { [Config.garden.unlock] = true }
w.clock += 1
assert(w.service.packet(c, "garden", 1) > 0)
c.p = { coins = 0, count = LEVER - 1 }
stand(c, Config.lever.at.x, Config.lever.at.z)
w.clock += 1
assert(w.service.packet(c, "lever", 1) == 0, "a lever not bought paid")
c.p.count = LEVER
w.clock += 1
assert(w.service.packet(c, "lever", 1) == math.floor(c.income * Config.lever.seconds))
w.clock += Config.lever.cooldown - 1
assert(w.service.packet(c, "lever", 1) == 0, "the lever paid before it was charged")
-- No income, no coins.
local d = w.player(4, #purchases.purchases)
d.income = 0 / 0
stand(d, bush[4].x, bush[4].z)
w.clock += 1
assert(w.service.packet(d, "garden", 4) == 0 and d.paid == 0)
-- Leaving clears the state of that player only.
w.service.remove(a)
w.clock += 1
stand(a, bush[1].x, bush[1].z)
assert(w.service.packet(a, "garden", 1) > 0)

-- A bot firing 1000 packets a second at every toy for 10 minutes earns exactly what a perfect child earns,
-- and that is a small share of income.
local function earn(bot: boolean): number
	local v = world()
	local who = v.player(9, #purchases.purchases)
	local start = v.clock
	local seconds = 600
	local frequency = if bot then 1000 else 2
	local step = 0
	for i = 0, seconds * frequency - 1 do
		v.clock = start + i / frequency
		step += 1
		if bot then
			for k = 1, #bush do
				stand(who, bush[k].x, bush[k].z)
				v.service.packet(who, "garden", k)
			end
			stand(who, Config.lever.at.x, Config.lever.at.z)
			v.service.packet(who, "lever", 1)
		else
			-- the child walks the garden one bush per tick and pulls the lever when passing it
			local k = step % (#bush + 1) + 1
			if k <= #bush then
				stand(who, bush[k].x, bush[k].z)
				v.service.packet(who, "garden", k)
			else
				stand(who, Config.lever.at.x, Config.lever.at.z)
				v.service.packet(who, "lever", 1)
			end
		end
	end
	return who.paid / seconds / who.income
end
local human, bot = earn(false), earn(true)
local g, l = Config.garden, Config.lever
local ceiling = #bush * g.seconds / g.regrow + l.seconds / l.cooldown + (#bush * g.seconds + l.seconds) / 600
assert(bot <= ceiling + 1e-9, string.format("bot earns %.4f of income, ceiling %.4f", bot, ceiling))
assert(bot <= human * 1.05 + 1e-9, string.format("bot %.4f beats a perfect child %.4f", bot, human))
assert(bot < 0.06, "toys pay too much")
print(string.format("abuse_toys ok: child %.2f%%, bot %.2f%% of income", human * 100, bot * 100))
