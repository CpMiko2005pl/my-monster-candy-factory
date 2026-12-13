--!strict
local C = require("../src/shared/FeatureConfig")
local D = require("../src/shared/Features/DailyGift")
local O = require("../src/shared/Features/Offline")
local A = require("../src/shared/Features/Album")
local day = C.daySeconds
assert(day == 86400 and #C.gifts == 7)
local gift = D.new()
assert(D.valid(gift))
for index, expected in C.gifts do
	local now = (index - 1) * day * 3
	local before = gift
	local nextGift, coins = D.claim(gift, now)
	assert(coins == expected and coins > 0 and before.nextDay == index)
	gift = nextGift
	assert(D.valid(gift))
	for _, t in { now, now - day, now + day - 1 } do
		local same, denied = D.claim(gift, t)
		assert(same == gift and denied == 0)
	end
end
local _, wrap = D.claim(gift, 19 * day)
assert(wrap == C.gifts[1])
assert(not D.valid({ nextDay = 8, lastDay = 1 }) and not D.valid({ nextDay = 2, lastDay = -1 }))
assert(not D.valid({ nextDay = 1, lastDay = math.huge }))
local offline = O.new()
assert(O.valid(offline))
local first, zero = O.enter(offline, 100, "a", 10)
assert(zero == 0 and O.valid(first))
local saved = O.checkpoint(first, 200)
assert(first.lastSeen == 100)
for _, seconds in { 0, 1, 7199, 7200, 7201, 999999 } do
	local joined, amount = O.enter(saved, 200 + seconds, "b", 10)
	assert(amount == math.floor(math.min(seconds, 7200) * 2.5))
	local same, denied = O.enter(joined, 300 + seconds, "b", 10)
	assert(same == joined and denied == 0)
end
local back, denied = O.enter(saved, 50, "c", 50)
assert(denied == 0 and O.checkpoint(back, 60).lastSeen == 200)
assert(not O.valid({ lastSeen = -1, token = "a" }) and not O.valid({ lastSeen = 1, token = false }))
local species = require("../src/shared/MonsterSpecies").list
assert(#species == 24)
local album = A.new()
assert(A.valid(album) and A.multiplier(album) == 1)
for _, bad in { 0, 1, 25, "unknown", false, 1.5, math.huge, 0 / 0 } do
	assert(A.serve(album, bad) == album)
end
for id = 24, 1, -1 do
	local nextAlbum = A.serve(album, species[id].id)
	assert(nextAlbum ~= album and A.valid(nextAlbum))
	assert(A.serve(nextAlbum, species[id].id) == nextAlbum)
	assert(A.multiplier(nextAlbum) == 1 + math.floor((25 - id) / 6) * require("../src/shared/FeatureConfig").pageBonus)
	album = nextAlbum
end
assert(not A.valid({ mask = 2 ^ 24 }) and not A.valid({ mask = -1 }))
for _, module in { A, D, O } do
	for _, bad in { false, "", {}, { mask = 0 / 0, nextDay = 0 / 0, lastSeen = 0 / 0 } } do
		assert(not module.valid(bad))
	end
end
