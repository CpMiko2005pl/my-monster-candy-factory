--!strict
-- The level follows the device and does not swing; nothing on screen is ever skipped.
local Judge = require("../src/client/Quality/Judge")
local Pace = require("../src/client/Quality/Pace")

local function play(judge: any, fps: number, seconds: number): number
	local changes = 0
	for _ = 1, fps * seconds do
		if judge.feed(1 / fps) then
			changes += 1
		end
	end
	return changes
end

local good = Judge.new(2)
assert(play(good, 60, 20) == 0 and good.level == 2)
assert(play(good, 60, 60) == 1 and good.level == 3, "a fast phone may climb")
assert(play(good, 60, 300) == 0)

local weak = Judge.new(2)
assert(play(weak, 25, 12) == 1 and weak.level == 1)
assert(play(weak, 60, 600) == 0 and weak.level == 1, "a level that failed is not tried again")
assert(play(weak, 20, 60) == 0 and weak.level == 1, "never below 1")

local middling = Judge.new(3)
assert(play(middling, 48, 300) == 0 and middling.level == 3, "between the limits nothing changes")
for _ = 1, 100 do
	middling.feed(1)
end
assert(middling.level == 3, "hitches do not count")

for level = 1, 3 do
	local last = -1
	for distance = 5, 400, 5 do
		local every = Pace.interval(level, distance, distance, 0, 1.2, 4)
		assert(every and every >= last, "farther is never more often")
		last = every :: number
	end
	assert(Pace.interval(level, 60, -60, 0, 1.2, 4) == nil, "behind the camera")
	assert(Pace.interval(level, 70, 10, 69, 1.2, 4) == nil, "beside the picture")
	assert(Pace.interval(level, 60, 40, 48, 1.2, 4), "at the edge of the picture")
	assert(Pace.interval(level, 3, -3, 0, 1.2, 4), "around the camera")
	assert(Pace.guests(level, 1) == 1 and Pace.guests(level, 0) == 0)
	if level > 1 then
		for distance = 5, 400, 5 do
			assert(
				(Pace.interval(level, distance, distance, 0, 1.2, 4) :: number)
					<= Pace.interval(level - 1, distance, distance, 0, 1.2, 4) :: number,
				"a better device never moves things less often"
			)
		end
	end
end
assert(Pace.guests(3, 15) == 15 and Pace.guests(2, 15) == 9 and Pace.guests(1, 15) == 6)
assert(Pace.scale(3, 84) == 84 and Pace.scale(2, 84) == 51 and Pace.scale(1, 84) == 30, "decorations scale down")
assert(Pace.scale(1, 1) == 1 and Pace.scale(2, 0) == 0, "scale keeps one, never invents")
assert(Pace.particles(3) == 1 and Pace.particles(2) == 0.5 and Pace.particles(1) == 0, "particle factors")
local on3, rate3 = Pace.emitter(3, 20)
local on2, rate2 = Pace.emitter(2, 20)
local on1, rate1 = Pace.emitter(1, 20)
assert(on3 and rate3 == 20 and on2 and rate2 == 10 and not on1 and rate1 == 0, "a new emitter is dressed at once")
print("quality ok")
