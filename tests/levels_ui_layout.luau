--!strict
local layout = require("../src/client/Levels/Layout")
for _, height in { 320, 338, 720, 1080 } do
	for _, y in { 125, height / 2, height - 30 } do
		local used = {}
		for i = 1, 3 do
			local r = { x = 320 + i, y = y, w = 116, h = 42 }
			assert(layout.place(used, r, height))
			assert(r.y >= 21 and r.y <= height - 21)
			for j = 1, i - 1 do
				assert(math.abs(used[j].y - r.y) >= 49)
			end
		end
	end
end
