--!strict
local Logic = require("../src/shared/Feed/Logic")
local Config = require("../src/shared/Feed/Config")
local F = require("../src/shared/FeatureConfig")
local Text = require("../src/shared/Feed/Text")

-- Sales stop at 80% of the 600 s belly, players feed the last 20% (40 taps for one player alone).
assert(Logic.salesCap() == 480 and F.fillSeconds == 600)
assert(Logic.tapsNeeded(0.8) == 40 and Logic.tapsNeeded(1) == 0 and Logic.tapsNeeded(0.5) == 100)
local s = Logic.new()
assert(Logic.phase(s, 0.79, 0) == "fill" and Logic.phase(s, 0.8, 0) == "feed")

-- The bucket lets a finger through and caps a bot at the same speed.
assert(Logic.accept(s, "a", 5, 0) == 5)
assert(Logic.accept(s, "a", 5, 0) == 0, "instant refill")
assert(Logic.accept(s, "a", 5, 1) == 5, "one second refills five")
for _, bad in { 0 / 0, math.huge, -1, 0, 1.5, "3", false } :: { any } do
	assert(Logic.accept(s, "b", bad, 2) == 0)
end
assert(Logic.accept(s, "b", 99, 2) == Config.maxPerPacket, "packet cap")

-- Two helpers, kept in first-help order, then the catching window.
Logic.record(s, "ala", 30)
Logic.record(s, "ola", 1)
Logic.record(s, "ala", 9)
local helpers = Logic.helpers(s)
assert(#helpers == 2 and helpers[1] == "ala" and helpers[2] == "ola")
Logic.startCatch(s, 10)
assert(Logic.phase(s, 0, 11) == "catch" and Logic.phase(s, 0, 10 + Config.catchSeconds) ~= "catch")
assert(Logic.isHelper(s, "ala") and Logic.isHelper(s, "ola") and not Logic.isHelper(s, "eve"))

-- One paid catch per helper, whatever they fed. Bad ids, strangers and late claims pay nothing.
assert(Logic.claim(s, "eve", 1, 11) == false)
for _, bad in { 0, -1, 1.5, Config.candies + 1, 0 / 0, "1" } :: { any } do
	assert(Logic.claim(s, "ala", bad, 11) == false)
end
assert(Logic.claim(s, "ala", 3, 11) and not Logic.claim(s, "ala", 4, 12))
assert(Logic.claim(s, "ola", 3, 11), "the same candy spot may pay another helper")
assert(not Logic.claim(s, "ola", 1, 10 + Config.catchSeconds))

-- Candy spots are deterministic and stay on the walkable plaza ring.
for id = 1, Config.candies do
	local x, z = Logic.candyXZ(id)
	local x2, z2 = Logic.candyXZ(id)
	assert(x == x2 and z == z2)
	local r = math.sqrt(x * x + z * z)
	assert(r >= 22 and r <= 33, "candy off the plaza ring")
end

-- The reward cap is the same 30 s of income for every helper.
assert(Logic.rewardCap(10) == 300 and Logic.rewardCap(2) == 60)
assert(Logic.rewardCap(0) == 0 and Logic.rewardCap(0 / 0) == 0 and Logic.rewardCap("9") == 0)

-- Every key exists in all nine languages.
local keys = { "feedMe", "goPlaza", "belly", "helpers", "noHelpers", "catchNow", "rainNow", "gotReward", "thanks" }
for _, code in { "en", "pl", "es", "pt", "fr", "de", "tr", "id", "it" } do
	for _, key in keys do
		assert(Text(code, key) ~= "", code .. " missing " .. key)
	end
end
print("feed_logic ok")
