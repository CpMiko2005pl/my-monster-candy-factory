--!strict
-- LevelUp under attack: it may only spend the player's own coins, at the server price, up to the cap.
local Harness = require("./abuse_harness")
local Levels = require("../src/shared/Levels")
local Vector3 = require("@lune/roblox").Vector3

local w = Harness.new()
local c = w.config
local id = c.purchases[1].id
local updates = 0
w.onUpdate = function(who)
	assert(who and not w.progress(who))
	updates += 1
	w.fire(who, "LevelUp", id, -1)
end
local player = w.join(1)
w.onUpdate = nil
local other = w.join(2)
w.buy(player, 4)
local p = w.progress(player)

local function level(name: string): number
	return if p.levels and p.levels[name] then p.levels[name] else 1
end
local function fire(...: any)
	w.clock += 1
	w.fire(player, "LevelUp", ...)
end

-- The request sent during loading bought nothing, even with a full wallet afterwards.
p.coins = 1e12
assert(updates == 1 and level(id) == 1, "LevelUp during loading was accepted")

-- Forged ids and amounts: no level, no coin movement, wallet stays a whole non-negative number.
local rich = p.coins
for _, args in
	{
		{ "a\1b", 1 },
		{ string.char(255), 1 },
		{ string.rep("x", 41), 1 },
		{ id, true },
		{ id, -0 },
		{ id, 11 },
		{ id, 100 },
		{ id, -10 },
		{ id, 2 ^ 53 },
		{ c.purchases[#c.purchases].id, -1 },
	} :: { { any } }
do
	fire(table.unpack(args))
end
w.clock += 1
w.fire(player, "LevelUp", id, 1, nil)
assert(p.coins == rich and level(id) == 1, "forged LevelUp changed the profile")

-- Dead, on a plot that is not theirs, or nowhere near their own plot: refused.
player.humanoid.Health = 0
fire(id, 1)
player.humanoid.Health = 100
player.plot:SetAttribute("Owner", other.UserId)
fire(id, 1)
player.plot:SetAttribute("Owner", player.UserId)
for _, x in { 0 / 0, math.huge, 1e6 } do
	player.root.Position = Vector3.new(x, 0, 0)
	fire(id, 1)
end
assert(p.coins == rich and level(id) == 1, "LevelUp without a live owner on the plot was accepted")
w.stand(player, w.away())

-- MAX with exactly the price of two levels buys two and stops at 0 coins, never below.
local priceOfTwo = Levels.quote(c, { count = p.count, rebirths = p.rebirths }, 1, 2)
p.coins = priceOfTwo
fire(id, -1)
assert(level(id) == 3 and p.coins == 0, "MAX bought more than the wallet held")
fire(id, -1)
fire(id, 10)
assert(level(id) == 3 and p.coins == 0 and p.coins % 1 == 0, "empty wallet went negative")

-- While the final save runs and after leaving, the same request changes nothing.
p.coins = 1e12
w.onUpdate = function(who)
	assert(who == player and not w.progress(who))
	updates += 1
	w.fire(who, "LevelUp", id, -1)
end
w.leave(player)
w.clock += 1
w.fire(player, "LevelUp", id, -1)
assert(updates == 2 and level(id) == 3 and p.coins == 1e12, "LevelUp while leaving was accepted")

-- A bot ends with exactly the human's levels for exactly the human's coins: it is only faster.
local function measure(bot: boolean)
	local world = Harness.new()
	local who = world.join(1)
	world.buy(who, 5)
	local profile = world.progress(who)
	profile.coins = 1e12
	for i = 1, 5 do
		local item = world.config.purchases[i].id
		for _ = 1, if bot then 1000 else 1 do
			world.fire(who, "LevelUp", item, -1)
		end
		world.clock += 1
		world.fire(who, "LevelUp", item, -1)
		assert(Levels.get(profile, item) == Levels.cap(world.config, profile.count, i), "cap not reached")
	end
	return profile.coins
end
local human, bot = measure(false), measure(true)
assert(bot == human, "bot paid a different price than the human")
print("abuse_levelup: coins left after capping 5 items, human / bot", human, bot)
