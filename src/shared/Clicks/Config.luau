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
	gain = 5,
	grace = 1.2,
	decay = 6,
	-- A new player who has not seen a Frenzy after `pityAfter` s of play charges the bar faster.
	pityAfter = 60,
	pityGain = 2,
	-- Sugar Frenzy: the bar drains over `feverSeconds`, then `cooldown` s pass before charging starts again.
	feverSeconds = 12,
	cooldown = 5,
	feverBelt = 3, -- belt speed (and so candies per second) during a Frenzy
	-- Money. A tap is worth `tapSeconds` of income (`feverTapSeconds` in a Frenzy). Over any time span the clicks
	-- pay at most `cap` x income per second (`feverCap` in a Frenzy) plus a bank of `bank` seconds of income.
	tapSeconds = 0.125,
	feverTapSeconds = 0.3,
	cap = 0.5,
	feverCap = 3,
	bank = 1,
	-- Pitch of the tap sound climbs a pentatonic scale as the bar fills (semitones above the base note).
	scale = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24 },
	-- The hand over the first machine goes away after this many taps.
	hintTaps = 6,
})
