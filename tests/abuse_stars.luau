--!strict
local Harness = require("./abuse_harness")
local C = require("../src/shared/Stars/Config")
local V = require("@lune/roblox").Vector3
local w = Harness.new()
local a, b = w.join(91), w.join(92)
local p = w.progress(a)
local function buy(...: any)
	w.tick(1)
	w.fire(a, "StarBuy", ...)
end
buy("mint")
assert(not p.items.mint)
p.stars = 50
for _, id in { "", false, {}, 1, 0 / 0, "fake", string.rep("x", 5000) } do
	buy(id)
end
buy("mint", 0)
local pos = a.root.Position
a.root.Position = V.new(500, 3, 3)
buy("mint")
a.root.Position = pos
local hum = a.Character:FindFirstChildOfClass("Humanoid")
hum.Health = 0
buy("mint")
hum.Health = 100
assert(p.stars == 50)
buy("mint")
for _ = 1, 1000 do
	w.fire(a, "StarBuy", "scoop")
end
assert(p.items.mint == 1 and not p.items.scoop and p.stars == 50 - C.items.mint.price)
buy("mint")
buy("scoop")
buy("scoop")
assert(p.stars == 50 - C.items.mint.price - C.items.scoop.price and p.starsEarned == 0)
assert(w.progress(b).stars == 0 and not w.progress(b).items.mint)
w.buy(a, 1)
a.root.Position = V.new(0, 3, 24)
b.root.Position = a.root.Position
w.tick(500)
w.fire(b, "Feed", 1)
for _ = 1, 6 do
	w.tick(1)
	w.fire(a, "Feed", 5)
end
assert(p.starsEarned == C.rewards.feed and w.progress(b).starsEarned == p.starsEarned)
local x, z = require("../src/shared/Feed/Logic").candyXZ(1)
local far = V.new(x, 3, z)
a.root.Position = far * 0.67
w.fire(a, "FeedCatch", 1)
assert(p.starsEarned == C.rewards.feed)
buy("magnet")
assert(p.items.magnet == 1)
for _ = 1, 3 do
	w.tick(1)
	w.fire(a, "FeedCatch", 1)
end
assert(p.starsEarned == C.rewards.feed + C.rewards.catch)

math.randomseed(1729)
local world = Harness.new()
local player = world.join(1)
world.buy(player, 4)
local found = false
for _ = 1, 600 do
	world.tick(1)
	local list = world.messages(player, "Surprise")
	local event = list[#list]
	if event and event[1] == "Gourmet" and event[3].phase == "start" then
		player.root.Position = world.target(event[1], event[3], world.unix + world.clock)
		world.fire(player, "Catch", event[2])
		world.tick(1)
		world.fire(player, "Catch", event[2])
		assert(player:GetAttribute("StarsEarned") == C.rewards.gourmet)
		found = true
		break
	end
end
assert(found)
