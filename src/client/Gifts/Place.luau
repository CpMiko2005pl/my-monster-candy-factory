--!strict
-- Where the gift card sits: the first spot that covers no control and no readout.
-- Pure (Ui.Layout only), so Lune can check phone and PC screens without Studio.
local Layout = if script then require(script.Parent.Parent.Ui.Layout) else require("../Ui/Layout")

local Place = {}
local controls =
	{ "wallet", "goal", "menu", "mission", "pets", "stars", "social", "quests", "joystick", "jump", "combo", "upgrade" }

function Place.card(map: any, screenWidth: number): Layout.Rect
	local w, h = map.wallet.w, 46
	local candidates: { Layout.Rect } = {
		-- under the quests button, on the right
		{ x = screenWidth - w - 10, y = math.min(map.quests.y + map.quests.h + 6, map.jump.y - h - 6), w = w, h = h },
		-- under the pets button, on the left
		{ x = 10, y = math.min(map.pets.y + map.pets.h + 6, map.joystick.y - h - 6), w = w, h = h },
		-- over the combo bar, in the middle
		{
			x = if map.phone then map.joystick.x + map.joystick.w + 6 else math.floor((screenWidth - w) / 2),
			y = map.combo.y - h - 6,
			w = w,
			h = h,
		},
	}
	for _, rect in candidates do
		local clear = rect.y >= 0
		for _, name in controls do
			if Layout.overlaps(rect, map[name]) then
				clear = false
				break
			end
		end
		if clear then
			return rect
		end
	end
	-- nothing fixed fits (a very small screen): scan for any free spot
	for y = 6, math.max(6, map.combo.y - h), 8 do
		for x = 10, math.max(10, screenWidth - w - 10), 16 do
			local rect = { x = x, y = y, w = w, h = h }
			local clear = true
			for _, name in controls do
				if Layout.overlaps(rect, map[name]) then
					clear = false
					break
				end
			end
			if clear then
				return rect
			end
		end
	end
	return candidates[1]
end

return Place
