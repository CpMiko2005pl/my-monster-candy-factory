--!strict
local nextTime = require("../src/server/Surprises/Calendar")
local C = require("../src/shared/Surprises/Config")
assert(C.first == 60 and C.period == 180 and math.max(C.duration, C.partyDuration) < C.minGap)
for offset = 0, 1600 do
	local t = offset / 10
	repeat
		local n = nextTime(t, 180)
		assert(n - t >= 19.99999 and n - t <= 40.00001)
		t = n
	until t == 180
end
