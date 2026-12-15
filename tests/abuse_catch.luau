--!strict
local Harness = require("./abuse_harness")
local C = require("../src/shared/Surprises/Config")
local Vector3 = require("@lune/roblox").Vector3

local function latest(w: any, player: any)
	local list = w.messages(player, "Surprise")
	return list[#list]
end

local function aim(w: any, player: any, event: any)
	player.root.Position = w.target(event[1], event[3], w.unix + w.clock)
end

local w = Harness.new()
local start = w.clock
local updates = 0
w.onUpdate = function(who)
	assert(who and not w.progress(who))
	updates += 1
	w.fire(who, "Catch", 1)
end
local a = w.join(1)
w.onUpdate = nil
local b = w.join(2)
w.buy(a, 4)
w.buy(b, 4)
w.tick(start + C.first - w.clock)
local m, foreign = latest(w, a), latest(w, b)
local p = w.progress(a)
p.coins = 0
-- A meteor cannot be hit while it is still falling, even standing exactly on it.
if m[1] == "Meteor" then
	aim(w, a, m)
	w.fire(a, "Catch", m[2])
	assert(latest(w, a) == m and p.coins == 0, "meteor hit before it landed")
end
w.clock += C.fall
local delay = w.settings.cooldowns.Catch
local function reject(...: any)
	w.clock += delay + 0.01
	aim(w, a, m)
	w.fire(a, "Catch", ...)
	assert(latest(w, a) == m and p.coins == 0)
end
reject()
reject(nil)
reject(m[2], nil)
reject(m[2], 1)
for _, value in { 0 / 0, math.huge, -math.huge, 2 ^ 53, -1, 0, 1.5, "1", false, {}, foreign[2] } :: { any } do
	reject(value)
end
a.plot:SetAttribute("Owner", b.UserId)
reject(m[2])
a.plot:SetAttribute("Owner", a.UserId)
a.humanoid.Health = 0
reject(m[2])
a.humanoid.Health = 100
-- Just outside the catch radius is still outside.
w.clock += delay + 0.01
aim(w, a, m)
a.root.Position += Vector3.new(C.radius + 2, 0, 0)
w.fire(a, "Catch", m[2])
assert(latest(w, a) == m and p.coins == 0, "catch from outside the radius was accepted")
for _, x in { 0 / 0, math.huge, 1e6 } do
	w.clock += 0.5
	a.root.Position = Vector3.new(x, 0, 0)
	w.fire(a, "Catch", m[2])
end
w.clock += 0.5
aim(w, a, foreign)
w.fire(a, "Catch", foreign[2])
assert(latest(w, b) == foreign and latest(w, a) == m and p.coins == 0)
w.clock = m[3].finish - w.unix
aim(w, a, m)
w.fire(a, "Catch", m[2])
assert(latest(w, a) == m and p.coins == 0)
w.tick(1)
for _ = 1, C.maxGap + 1 do
	w.tick(1)
	if latest(w, a)[3].phase == "start" then
		break
	end
end
m = latest(w, a)
assert(m[3].phase == "start")
w.clock += C.fall + 0.1
aim(w, a, m)
w.onUpdate = function(who)
	assert(who == a and not w.progress(who))
	updates += 1
	w.fire(who, "Catch", m[2])
end
w.leave(a)
w.clock += 1
w.fire(a, "Catch", m[2])
assert(updates == 2 and latest(w, a) == m and p.coins == 0)

local function measure(bot: boolean)
	math.randomseed(1729)
	local world = Harness.new()
	local epoch = world.clock
	local player = world.join(1)
	world.buy(player, 4)
	local profile = world.progress(player)
	profile.coins = 0
	local paid, parties = 0, 0
	local seconds = C.period * 3 + 10
	for i = C.first, seconds do
		if epoch + i <= world.clock then
			continue
		end
		world.tick(epoch + i - world.clock)
		local event = latest(world, player)
		local d = event[3]
		if d.phase ~= "start" or world.unix + world.clock < d.start then
			continue
		end
		if event[1] == "Pinata" then
			parties += 1
		end
		if event[1] == "Meteor" then
			world.clock += C.fall + 0.01
		end
		for hit = 1, d.hits do
			aim(world, player, event)
			for _ = 1, if bot then 1000 else 1 do
				world.fire(player, "Catch", event[2])
			end
			local result = latest(world, player)[3]
			assert(result.hits == d.hits - hit)
			if hit < d.hits then
				world.clock += if bot then delay + 0.001 else C.repeatHit
			end
		end
		local burst = latest(world, player)[3]
		assert(burst.phase == "burst" and burst.coins > 0)
		paid += burst.coins
		world.clock += delay + 0.01
		world.fire(player, "Catch", event[2])
		assert(profile.coins == paid and paid <= C.share * profile.pile + 0.001)
	end
	assert(parties == 3 and paid > 0)
	return paid / seconds
end
local human, bot = measure(false), measure(true)
assert(bot == human)
print("abuse_catch: coins/s, human / bot", human, bot)
