--!strict
-- LevelUp through the real server: Guard, request checks, wallet, attributes, rebirth and refund resets.
local Harness = require("./abuse_harness")

local world = Harness.new()
local c = world.config
local player = world.join(1)
assert(player:GetAttribute("Ready") == true, "player did not finish loading")
world.buy(player, 5)
local p = world.progress(player)
local Vector3 = require("@lune/roblox").Vector3

local function level(id: string): number
	local levels = world.progress(player).levels
	return if levels and levels[id] then levels[id] else 1
end
local function fire(...: any)
	world.clock += 1
	world.stand(player, world.away())
	world.fire(player, "LevelUp", ...)
end

-- Coins: none means nothing changes.
p.coins = 0
fire("strawberry_machine", 1)
assert(level("strawberry_machine") == 1 and p.coins == 0, "level bought with an empty wallet")

-- Honest requests: 1, 10 and MAX, each one paid, each one capped.
p.coins = 1e12
local income = player:GetAttribute("Income")
fire("strawberry_machine", 1)
assert(level("strawberry_machine") == 2, "LevelUp(1) refused")
assert(player:GetAttribute("Coins") == p.coins, "Coins attribute not updated")
fire("strawberry_machine", 10)
assert(level("strawberry_machine") == 12)
fire("strawberry_machine", -1)
local top = c.levels.per * 5 -- five purchases: the first item may go 5 x per levels
assert(level("strawberry_machine") == top, `MAX did not stop at the cap of {top}`)
fire("strawberry_machine", -1)
assert(level("strawberry_machine") == top)
world.tick(1)
assert(player:GetAttribute("Income") > income, "income did not rise after levels")

-- Forged arguments: nothing changes.
local before = p.coins
for _, args in
	{
		{},
		{ "strawberry_machine" },
		{ "strawberry_machine", 2 },
		{ "strawberry_machine", 0 },
		{ "strawberry_machine", -2 },
		{ "strawberry_machine", 1.5 },
		{ "strawberry_machine", 0 / 0 },
		{ "strawberry_machine", math.huge },
		{ "strawberry_machine", "1" },
		{ "lime_machine", 1, 1 },
		{ "golden_chimney", 1 },
		{ "", 1 },
		{ string.rep("x", 5000), 1 },
		{ 1, 1 },
		{ {}, 1 },
		{ "lime_machine", {} },
	} :: { { any } }
do
	fire(table.unpack(args))
end
assert(
	p.coins == before and level("lime_machine") == 1 and level("golden_chimney") == 1,
	"forged LevelUp changed the profile"
)

-- Rate limit: a flood in one instant buys at most one level.
p = world.progress(player)
local start = level("lime_machine")
world.clock += 1
for _ = 1, 50 do
	world.fire(player, "LevelUp", "lime_machine", 1)
end
assert(level("lime_machine") == start + 1, "flood of LevelUp was not limited")

-- Too far from the own plot: refused.
world.clock += 1
player.root.Position = player.plot:GetPivot() * Vector3.new(0, 3, 500)
world.fire(player, "LevelUp", "lime_machine", 1)
assert(level("lime_machine") == start + 1, "LevelUp from far away accepted")

-- Rebirth starts from level 1.
world.buy(player, #c.purchases - world.progress(player).count)
p = world.progress(player)
p.coins = 1e12
fire("serving_window", -1)
assert(level("serving_window") > 1)
world.clock += 2
world.stand(player, world.padOf(player))
world.fire(player, "Rebirth")
world.tick(1)
p = world.progress(player)
assert(p.rebirths == 1 and p.levels == nil, "rebirth kept the levels")

-- Extra pad: standing on it buys the item after the next one, which waits in p.ahead.
local two = world.join(2)
world.buy(two, 3)
local t = world.progress(two)
t.coins = 2 ^ 40
local alt = t.count % 2 == 1
world.stand(two, Vector3.new((if alt then 13 else 4) - 9, 0, if alt then 18 else 14)) -- ServerLevels.spot(count, 1)
world.tick(1)
local early = c.purchases[t.count + 2].id
assert(t.ahead and t.ahead[early] and t.count == 3, "extra pad did not buy the early item")
world.stand(two, world.away())
world.tick(1)
world.stand(two, world.padOf(two))
world.tick(1)
assert(t.count == 5 and t.ahead == nil, "main pad did not join the early item")

-- RefundRecipes takes back the free start purchases, and with them their levels.
local fs, serde = require("@lune/fs"), require("@lune/serde")
local Upgrades = require("../src/server/Upgrades")
local recipes = serde.decode("json", fs.readFile("src/shared/Recipes/Config.json"))
local q: any = { count = 2, startCount = 2, rebirths = 1, levels = { strawberry_machine = 5 } }
q.recipes = { version = 1, granted = 1, refundDay = 0, levels = { [recipes.upgrades[1].id] = 1 } }
local e: any = { session = { data = q } }
Upgrades.load(e)
assert(Upgrades.change(e, "RefundRecipes", nil, 10 * 86400), "refund refused")
assert(q.count == 0 and q.levels == nil, "refund kept the levels")

-- Lv_<id> and PriceMult on the factory model: only bought items carry a level.
local ServerLevels = require("../src/server/Levels")
local attrs: { [string]: any } = {}
local fake = {
	SetAttribute = function(_: any, key: string, value: any)
		attrs[key] = value
	end,
	GetAttribute = function(_: any, key: string)
		return attrs[key]
	end,
}
ServerLevels.sync(fake, { count = 2, rebirths = 0, levels = { serving_window = 7 } }, 0.9, c)
assert(attrs.Lv_strawberry_machine == 1 and attrs.Lv_serving_window == 7 and attrs.Lv_sugar_glazer == nil)
assert(attrs.PriceMult == 0.9)
print("levels_server: ok")
