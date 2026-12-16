--!strict
local layout = require("../src/client/Levels/Layout")
local hud = require("../src/client/Ui/Layout")
local phone = {}
for _, zone in layout.reserve(hud.compute(705, 280), 47, 58) do
	if not layout.soft[zone] then -- tabs may brush the small left row on a phone (see Levels/Layout)
		table.insert(phone, zone)
	end
end
table.insert(phone, { x = 330, y = 65, w = 150, h = 122 })
for _, x in { 330, 400 } do
	local sign = { x = x, y = 157, w = 154, h = 68 }
	assert(layout.place(phone, sign, 338, 705, 175))
	for i = 1, #phone - 1 do
		assert(layout.free({ phone[i] }, sign))
	end
end
for _, size in { { 705, 338 }, { 667, 320 }, { 1450, 764 } } do
	local w, h = size[1], size[2]
	local map = hud.compute(w, h - 58)
	local used = layout.reserve(map, 0, 58)
	for _, x in { 0.76, 0.5, 0.24 } do
		local r = { x = x * w, y = h * 0.57, w = if map.phone then 100 else 158, h = if map.phone then 36 else 54 }
		assert(layout.place(used, r, h, w, 245), "all three pad prices must fit")
		for i = 1, #used - 1 do
			assert(layout.free({ used[i] }, r))
		end
	end
	local signs = layout.reserve(map, 0, 58)
	assert(layout.place(signs, { x = w / 2, y = 160, w = 154, h = 68 }, h, w, 175))
end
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
