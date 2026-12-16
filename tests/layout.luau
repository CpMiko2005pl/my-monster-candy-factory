--!strict
local Layout = require("../src/client/Ui/Layout")
local keys = {
	"wallet",
	"goal",
	"menu",
	"mission",
	"banner",
	"event",
	"rain",
	"pets",
	"stars",
	"social",
	"quests",
	"joystick",
	"jump",
	"combo",
	"upgrade",
	"center",
}
for _, size in
	{
		{ 530, 280 },
		{ 568, 280 },
		{ 640, 280 },
		{ 705, 280 },
		{ 812, 315 },
		{ 768, 510 },
		{ 1024, 680 },
		{ 1280, 662 },
		{
			1450,
			706,
		},
		{
			1920,
			1022,
		},
	}
do
	local w, h = size[1], size[2]
	local m = Layout.compute(w, h)
	assert(m.button >= 44 and m.menu.h >= 44 and m.menu.w == 5 * m.button + 4 * m.gap)
	for i, key in keys do
		local a = m[key]
		assert(a.x >= 0 and a.y >= 0 and a.w > 0 and a.h > 0 and a.x + a.w <= w and a.y + a.h <= h, key)
		for j = i + 1, #keys do
			assert(not Layout.overlaps(a, m[keys[j]]), w .. " " .. key .. " / " .. keys[j])
		end
	end
	for x = 0, w, 25 do
		for y = 0, h, 25 do
			local offer = Layout.offer(m, x, y)
			if offer then
				for _, key in keys do
					assert(not Layout.overlaps(m[key], offer), w .. " offer / " .. key)
				end
			end
		end
	end
	assert(Layout.offer(m, w / 2, h * 0.25))
end
