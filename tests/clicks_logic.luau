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
assert(started and started < 8, "4 taps/s must start a Frenzy within 8 s")
assert(Logic.isFever(s, started + 11.9) and not Logic.isFever(s, started + 12.1))

-- The bar drains in a straight line during the Frenzy, then empties and waits.
Logic.settle(s, started + 6)
assert(math.abs(s.combo - 50) < 0.01, `half way through the bar is {s.combo}`)
Logic.settle(s, started + 12.5)
assert(s.combo == 0)
assert(Logic.waiting(s, started + 12.5) > 4 and Logic.waiting(s, started + 17.1) == 0)
Logic.tap(s, started + 13, 3)
assert(s.combo == 0, "taps during the cooldown must not charge")
Logic.tap(s, started + 18, 1)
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
Logic.tap(d, 0, 4)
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
-- ...and a few taps now and then do not charge forever either: nothing happens without enough clicking.
local lazy = Logic.new(0)
assert(untilFever(lazy, 0, 3, 120) == nil, "a tap every 3 s must not reach a Frenzy")

-- Sound pitch climbs with the bar and never falls.
local last = 0
for combo = 0, Config.comboMax, 5 do
	local pitch = Logic.pitch(Logic.step(combo))
	assert(pitch >= last and pitch >= 1 and pitch <= 4.01)
	last = pitch
end
assert(Logic.pitch(Logic.step(0)) == 1 and Logic.pitch(Logic.step(Config.comboMax)) > 3.5)

-- A tap is worth a fixed share of income.
assert(Logic.value(100, false) == 12.5 and Logic.value(100, true) == 30 and Logic.value(-5, false) == 0)
print("clicks logic ok")
