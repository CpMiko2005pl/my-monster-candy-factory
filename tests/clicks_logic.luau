--!strict
local Config = require("../src/shared/Clicks/Config")
local Logic = require("../src/shared/Clicks/Logic")

-- Taps at a steady speed from `from` until a Frenzy starts. Returns the time it started, or nil.
local function untilFever(s: Logic.State, from: number, gap: number, limit: number): number?
	local t = from
	while t < limit do
		if Logic.tap(s, t, 1) then
			return t
		end
		t += gap
	end
	return nil
end

-- Charging: quick tapping fills the bar in a few seconds.
local s = Logic.new(0)
local started = untilFever(s, 0, 0.25, 30)
assert(started and started < 12, "4 taps/s must start a Frenzy within 12 s")
assert(
	Logic.isFever(s, started + Config.feverSeconds - 0.1) and not Logic.isFever(s, started + Config.feverSeconds + 0.1)
)

-- The bar drains in a straight line during the Frenzy, then empties and waits.
Logic.settle(s, started + Config.feverSeconds / 2)
assert(math.abs(s.combo - 50) < 0.01, `half way through the bar is {s.combo}`)
local over = started + Config.feverSeconds + 0.5
Logic.settle(s, over)
assert(s.combo == 0)
assert(Logic.waiting(s, over) > Config.cooldown - 1 and Logic.waiting(s, over + Config.cooldown) == 0)
Logic.tap(s, over + 3, 3)
assert(s.combo == 0, "taps during the cooldown must not charge")
Logic.tap(s, over + Config.cooldown + 1, 1)
assert(s.combo > 0, "charging works again after the cooldown")

-- Taps during a Frenzy never add to the bar or restart it.
local f = Logic.new(0)
local t0 = untilFever(f, 0, 0.25, 30) :: number
local until0 = f.feverUntil
for i = 1, 20 do
	assert(not Logic.tap(f, t0 + i * 0.1, 5))
end
assert(f.feverUntil == until0 and f.fevers == 1)

-- Idle: nothing drains during the grace time, then the bar falls slowly.
local d = Logic.new(0)
Logic.tap(d, 0, 8)
assert(d.combo == 20)
Logic.settle(d, Config.grace - 0.01)
assert(d.combo == 20)
Logic.settle(d, Config.grace + 1)
assert(math.abs(d.combo - (20 - Config.decay)) < 1e-6, `after one second of decay: {d.combo}`)
Logic.settle(d, 100)
assert(d.combo == 0)
-- Settling in small steps and in one big step gives the same result.
local a, b = Logic.new(0), Logic.new(0)
Logic.tap(a, 0, 10)
Logic.tap(b, 0, 10)
for i = 1, 40 do
	Logic.settle(a, i * 0.1)
end
Logic.settle(b, 4)
assert(math.abs(a.combo - b.combo) < 1e-6)

-- A new player has the first Frenzy by the 2nd minute even with slow clicking (about 1 tap per second).
for _, start in { 0, 20, 45, 59, 80, 100 } do
	local p = Logic.new(0)
	local when = untilFever(p, start, 1.1, 120)
	assert(when and when <= 120, `slow clicking from {start} s: first Frenzy {when}`)
end
-- ...and a few taps now and then do not charge the bar: only the guarantee starts the first Frenzy, never earlier.
local lazy = Logic.new(0)
local lazyAt = untilFever(lazy, 0, 3, 120)
assert(lazyAt and lazyAt >= Config.guaranteeAfter and lazyAt <= 120, `a tap every 3 s: first Frenzy {lazyAt}`)
-- The guarantee is for the first Frenzy only: a later lazy player waits for the bar like everybody else.
local later = Logic.new(0)
Logic.tap(later, 0, 40)
assert(later.fevers == 1)
assert(untilFever(later, Config.feverSeconds + Config.cooldown + 1, 3, 400) == nil, "no second guaranteed Frenzy")
-- A Frenzy is rare: with the fastest clicking the cycle is at least 50 s.
local fast = Logic.new(0)
local first = untilFever(fast, 0, 0.1, 30) :: number
local second = untilFever(fast, first + 1, 0.1, 200) :: number
assert(second - first >= 50, `the second Frenzy came {second - first} s after the first`)

-- Sound pitch climbs with the bar and never falls.
local last = 0
for combo = 0, Config.comboMax, 5 do
	local pitch = Logic.pitch(Logic.step(combo))
	assert(pitch >= last and pitch >= 1 and pitch <= 4.01)
	last = pitch
end
assert(Logic.pitch(Logic.step(0)) == 1 and Logic.pitch(Logic.step(Config.comboMax)) > 3.5)

-- A tap is worth a fixed share of income.
assert(Logic.value(100, false) == 10 and Logic.value(100, true) == 25 and Logic.value(-5, false) == 0)
-- A young factory: a tap is still worth a whole coin (two in a Frenzy).
assert(Logic.value(2, false) == Config.minTapCoins and Logic.value(2, true) == Config.feverMinTapCoins)
assert(Logic.value(0, false) == 0, "no income, no coins")

-- At 2 coins/s, 10 taps two per second pay 10 coins.
local low = Logic.new(0)
local paid = 0
for i = 1, 10 do
	Logic.refill(low, i * 0.5, 0.5, 2)
	paid += Logic.pay(low, i * 0.5, Logic.accept(low, 1), 2)
end
assert(paid == 10 * Config.minTapCoins, `10 taps at income 2/s paid {paid}`)

-- However fast, the floor pays at most minCapCoins per second (plus the bank) outside a Frenzy.
local flood = Logic.new(0)
paid = 0
for i = 1, 100 do
	Logic.refill(flood, i * 0.1, 0.1, 2)
	paid += Logic.pay(flood, i * 0.1, Logic.accept(flood, 5), 2)
end
assert(paid <= Config.minCapCoins * 10 + Config.bank * 2, `the floor paid {paid} in 10 s`)
assert(paid >= Config.minCapCoins * 10 - 2, `the floor paid only {paid} in 10 s`)
print("clicks logic ok")
