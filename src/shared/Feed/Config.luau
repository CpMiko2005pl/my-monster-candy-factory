--!strict
-- Feeding the Great Glutton together (docs/GRYWALNOSC.md point 12, docs/GLODOMOR.md).
-- Sales fill the belly up to salesShare of FeatureConfig.fillSeconds (600), players feed the rest.
return table.freeze({
	salesShare = 0.8, -- sales alone stop at 80% (480 of 600)
	perTapSeconds = 3, -- one accepted feed tap adds this many fill seconds: 40 taps fill the last 20%
	maxPerPacket = 5,
	sendPerSecond = 4, -- client packets per second, like Tap
	maxTapsPerSecond = 5, -- server bucket per player, so a bot feeds no faster than a finger
	bucketSize = 5,
	maxDistance = 33, -- studs from the plaza centre: seat radius 21 (WorldConfig) + 12 studs reach
	catchSeconds = 25, -- candy catching on the plaza after the burp
	candies = 12, -- catchable candies per player view, pooled parts stay under the phone budget
	catchRadius = 8, -- server distance to the deterministic candy spot
	rewardSeconds = 30, -- every helper is capped at the same 30 s of own income, paid from partyShare
})
