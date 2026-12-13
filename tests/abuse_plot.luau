--!strict
-- Somebody else's plot: a visitor must not buy, collect, rebirth or serve anything there.
local Harness = require("./abuse_harness")

local world = Harness.new()
local owner, thief = world.join(1), world.join(2)
assert(owner.plot ~= thief.plot, "two players share a plot")
world.buy(owner, 4)

local mine, theirs = world.progress(owner), world.progress(thief)
mine.pile = 1000
theirs.coins = 2 ^ 40
local count = mine.count

-- The thief walks over the owner's pile and pad.
for _, spot in { world.pile(), world.padOf(owner) } do
	world.clock += 5
	world.stand(thief, spot, owner.plot)
	world.tick()
	world.stand(thief, world.away(), owner.plot)
	world.tick()
end
assert(mine.count == count, "a visitor bought on somebody else's pad")
assert(mine.pile >= 1000, "a visitor emptied somebody else's pile")
assert(theirs.coins == 2 ^ 40 and theirs.count == 0, "a visitor's own progress changed on a foreign pad")

-- Rebirth fired while standing on a full neighbour's pad touches nobody.
world.buy(owner, world.config.purchases and #world.config.purchases - mine.count)
world.clock += 5
world.stand(thief, world.padOf(owner), owner.plot)
world.fire(thief, "Rebirth")
assert(mine.rebirths == 0 and mine.count == #world.config.purchases, "a visitor rebirthed somebody else's factory")
assert(theirs.rebirths == 0, "a visitor rebirthed on a foreign pad")

-- Forged ownership: the plot says somebody else owns it, so the old owner loses the right to act.
owner.plot:SetAttribute("Owner", 2)
world.clock += 5
world.stand(owner, world.padOf(owner))
world.fire(owner, "Rebirth")
assert(mine.rebirths == 0, "a request was accepted for a plot the player no longer owns")
owner.plot:SetAttribute("Owner", 1)

-- A player who left cannot act any more, and the freed plot starts clean for the next one.
world.leave(owner)
world.fire(owner, "ClaimGift")
assert(owner.plot:GetAttribute("Owner") == nil, "plot stayed owned after leaving")
local newcomer = world.join(3)
assert(world.progress(newcomer).count == 0 and world.progress(newcomer).coins == 0, "newcomer inherited progress")

-- Seventh player on six plots is turned away instead of sharing one.
for id = 4, 8 do
	world.join(id)
end
local extra = world.join(9)
assert(extra.kicked ~= nil and world.progress(extra) == nil, "a seventh player got a factory")
-- Hearts: only a real neighbour's sign, only from next to it, once a day, never your own.
local hearts = Harness.new()
local a, b = hearts.join(1), hearts.join(2)
local function like(who: any, index: any, at: any?): number
	local before = a.plot:GetAttribute("Likes") or 0
	hearts.clock += 5
	if at then
		who.root.Position = at
	end
	hearts.fire(who, "Like", index)
	return (a.plot:GetAttribute("Likes") or 0) - before
end
local sign = a.plot:GetPivot() * require("@lune/roblox").Vector3.new(-12, 3, 20)
local far = a.plot:GetPivot() * require("@lune/roblox").Vector3.new(60, 3, 60)
assert(like(a, 1, sign) == 0, "a player hearted their own factory")
assert(like(b, 1, far) == 0, "a heart was accepted from far away")
for _, index in { 0, 7, 3, 1.5, -1, 0 / 0, "1" } :: { any } do
	assert(like(b, index, sign) == 0, `a forged plot number {index} added a heart`)
end
assert(like(b, 1, sign) == 1, "an honest heart was refused")
assert(like(b, 1) == 0, "a second heart the same day")
for _ = 1, 1000 do
	hearts.fire(b, "Like", 1)
end
assert(a.plot:GetAttribute("Likes") == 1, "flooding added hearts")
print("abuse_plot: foreign plots are safe")
