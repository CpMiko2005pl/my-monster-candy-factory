--!strict
-- ClientReady: one resend of Snapshot, Quests and the offline Notice, limited by Guard, paid only once.
local Harness = require("./abuse_harness")
local world = Harness.new()
local player = world.join(5)
local function count(name: string): number
	return #world.messages(player, name)
end
assert(player:GetAttribute("Ready") == true)
local p = world.progress(player)
p.coins = 123
world.buy(player, 2)
local coins = p.coins
local snapshots, quests = count("Snapshot"), count("Quests")
world.fire(player, "ClientReady")
assert(count("Snapshot") == snapshots + 1 and count("Quests") == quests + 1)
assert(p.coins == coins)
-- the Guard cooldown stops a second request at once, and a forged argument changes nothing
world.fire(player, "ClientReady")
assert(count("Snapshot") == snapshots + 1)
world.tick(world.settings.cooldowns.ClientReady + 1)
local before = count("Snapshot")
world.fire(player, "ClientReady", 1)
assert(count("Snapshot") == before and p.coins == coins)
world.tick(world.settings.cooldowns.ClientReady + 1)
before = count("Snapshot")
world.fire(player, "ClientReady")
assert(count("Snapshot") == before + 1 and p.coins == coins)
-- income earned while away: sent again once, never credited again
world.leave(player)
world.unix += 3600
world.tick(1)
local back = world.join(5)
local joined = #world.messages(back, "Notice")
local paid = world.progress(back).coins
local offline = 0
for _, args in world.messages(back, "Notice") do
	if args[1] == "offline" then
		offline += 1
	end
end
world.fire(back, "ClientReady")
assert(world.progress(back).coins == paid, "resend must not pay again")
world.tick(10)
world.fire(back, "ClientReady")
local again = 0
for _, args in world.messages(back, "Notice") do
	if args[1] == "offline" then
		again += 1
	end
end
assert(offline == 1 and again == 2, "offline notice must be sent at join and exactly once more")
assert(joined >= 1)
