--!strict
-- Every number of clicking, combo and Sugar Frenzy. Money limits are fractions of the player's normal income.
return table.freeze({
	-- How many Tap packets a client may send per second, and how many taps one packet may carry.
	sendPerSecond = 4,
	maxPerPacket = 5,
	-- The server counts at most this many taps per second per player (a short burst of `burst` is allowed).
	tapsPerSecond = 10,
	burst = 10,
	-- Holding a finger or button taps again after `holdDelay`, slower than quick tapping on purpose.
	holdDelay = 0.4,
	holdPerSecond = 3,
	-- Combo bar 0..comboMax: each tap adds `gain`, nothing drains for `grace` s, then `decay` per second.
	comboMax = 100,
	gain = 2.5,
	grace = 1.2,
	decay = 6,
	-- A new player who has not seen a Frenzy after `pityAfter` s of clicking charges the bar faster, and after
	-- `guaranteeAfter` s the next tap starts the first Frenzy (the first one must come by the 2nd minute).
	pityAfter = 30,
	pityGain = 3,
	guaranteeAfter = 75,
	-- Sugar Frenzy: the bar drains over `feverSeconds`, then `cooldown` s pass before charging starts again.
	feverSeconds = 10,
	cooldown = 40,
	feverBelt = 3, -- belt speed (and so candies per second) during a Frenzy
	-- Money. A tap is worth `tapSeconds` of income (`feverTapSeconds` in a Frenzy). Over any time span the clicks
	-- pay at most `cap` x income per second (`feverCap` in a Frenzy) plus a bank of `bank` seconds of income.
	tapSeconds = 0.1,
	feverTapSeconds = 0.25,
	cap = 0.4,
	feverCap = 2,
	bank = 1,
	-- Floors in whole coins, so a tap on a young factory is worth something: a tap pays at least `minTapCoins`
	-- (`feverMinTapCoins` in a Frenzy) and the clicks may pay at least `minCapCoins` per second (`feverMinCapCoins`).
	-- They stop mattering once `cap` x income is above `minCapCoins` (income about 7.5/s).
	minTapCoins = 1,
	feverMinTapCoins = 2,
	minCapCoins = 3,
	feverMinCapCoins = 8,
	-- Pitch of the tap sound climbs a pentatonic scale as the bar fills (semitones above the base note).
	scale = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24 },
	-- The hand over the first machine goes away after this many taps.
	hintTaps = 6,
})
