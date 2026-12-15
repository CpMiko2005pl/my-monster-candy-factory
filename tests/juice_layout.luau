--!strict
local Layout = require("../src/client/Juice/Layout")
for _, size in { { 705, 338 }, { 568, 320 }, { 320, 568 }, { 1024, 768 }, { 1920, 1080 } } do
	local w, h = size[1], size[2]
	local width, height, bottom = Layout.banner(w, h, 100, true)
	assert(width * 1.14 <= w * 0.56)
	assert(bottom - height * 0.57 >= 12 and bottom + height * 0.57 <= h * 0.22)
	for _, y in { 0, 20, h / 2, h } do
		assert(Layout.arc(y, 36, 170) >= 12)
		local arc = Layout.arc(y, 94, 110, h)
		assert(arc >= h * 0.55 and arc < h)
		local x1, y1 = Layout.label(w, h, w, y, true)
		assert(x1 <= w - 80 and y1 <= h * 0.78 and y1 >= math.min(206, h * 0.61))
	end
end
assert(Layout.arc(440, 80, 100) == 160)
