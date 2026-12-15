--!strict
local Motion = require("../src/client/Juice/Motion")
for level = 1, 3 do
	local gap = Motion.gap(level)
	assert(gap > 0 and gap < Motion.duration("steam") and gap < Motion.duration("syrup"))
	assert(math.ceil(Motion.duration("steam") / gap) + 1 <= 5)
end
for _, kind in { "steam", "syrup", "gum" } do
	local previous = 0
	for i = 0, 100 do
		local diameter, up, drift, alpha = Motion.pose(kind, i / 100)
		assert(diameter > 0 and diameter < 4 and up >= previous and math.abs(drift) < 1.5)
		assert(alpha >= 0 and alpha <= 1)
		if i == 100 then
			assert(alpha == 1)
		end
		previous = up
	end
end
