--!strict
local Harness = require("./abuse_harness")
local C = require("../src/shared/Clicks/Config")
local Vector3 = require("@lune/roblox").Vector3

local w = Harness.new()
local updates = 0
w.onUpdate = function(who)
	assert(who and not w.progress(who))
	updates += 1
	w.fire(who, "Tap", 5)
end
local player = w.join(1)
w.onUpdate = nil
assert(updates == 1 and player:GetAttribute("Combo") == nil)
local other = w.join(2)
w.buy(player, 4)
local p = w.progress(player)
p.coins = 0
local function reject(...: any)
	w.clock += 1
	w.fire(player, "Tap", ...)
	assert(p.coins == 0 and player:GetAttribute("Combo") == nil, "invalid Tap changed progress")
end
reject()
reject(nil)
for _, value in { 0 / 0, math.huge, -math.huge, 2 ^ 53, -1, 0, 1.5, "1", false, {}, C.maxPerPacket + 1 } :: { any } do
	reject(value)
end
reject(1, nil)
reject(5, 1)
player.humanoid.Health = 0
reject(5)
player.humanoid.Health = 100
player.plot:SetAttribute("Owner", other.UserId)
reject(5)
player.plot:SetAttribute("Owner", player.UserId)
for _, x in { 0 / 0, math.huge, 1e6 } do
	player.root.Position = Vector3.new(x, 0, 0)
	reject(5)
end
w.stand(player, w.away(), other.plot)
reject(5)
w.stand(player, w.away())
w.clock += 1
for _ = 1, 1000 do
	w.fire(player, "Tap", 5)
end
assert(player:GetAttribute("Combo") == math.round(5 * C.gain) and p.coins > 0)
assert(w.progress(other).coins == 0)
local before = p.coins
w.clock += 1
w.onUpdate = function(who)
	assert(who == player and not w.progress(who))
	updates += 1
	w.fire(who, "Tap", 5)
end
w.leave(player)
w.clock += 1
w.fire(player, "Tap", 5)
assert(updates == 2 and p.coins == before)

local function measure(bot: boolean)
	local world = Harness.new()
	local who = world.join(1)
	world.buy(who, 4)
	local profile = world.progress(who)
	profile.coins = 0
	local start = world.clock
	local rate = who:GetAttribute("Income")
	local seconds = 180
	local frequency = if bot then 1000 else C.sendPerSecond
	for i = 0, seconds * frequency - 1 do
		world.clock = start + i / frequency
		world.fire(who, "Tap", if bot then C.maxPerPacket else 3)
	end
	assert(profile.coins > 0 and profile.coins <= rate * (C.feverCap * seconds + C.bank))
	return profile.coins / seconds / rate
end
local human, bot = measure(false), measure(true)
assert(bot <= human * 1.05, "bot advantage above 5%")
print("abuse_tap: income multiples, human / bot", human, bot)
