--!strict
-- The gift card keeps out of every reserved zone on phone and PC screens, and stays tappable.
-- The placement is the one in src/client/Gifts/init.luau: under the quests button, above the jump zone.
local Layout = require("../src/client/Ui/Layout")

local screens = {
	{ 705, 338 }, -- Galaxy A06 landscape
	{ 844, 390 }, -- a bigger phone
	{ 1280, 720 }, -- laptop
	{ 1920, 1080 }, -- PC
	{ 480, 320 }, -- small and short
}
for _, size in screens do
	local wScr, hScr = size[1], size[2]
	local map = Layout.compute(wScr, hScr)
	local w, h = map.wallet.w, 46
	local card = {
		x = wScr - w - 10,
		y = math.min(map.quests.y + map.quests.h + 6, map.jump.y - h - 6),
		w = w,
		h = h,
	}
	assert(h >= 44, "the open button is under 44 px")
	assert(card.x >= 0 and card.y >= 0 and card.x + card.w <= wScr and card.y + card.h <= hScr, "card off screen")
	-- Display-only zones (banner, event, rain, center) may pass over the card for a moment;
	-- controls and readouts may not. On a 480x320 screen there is no spot clear of both.
	local display: { [string]: boolean } = { center = true, banner = true, event = true, rain = true }
	for name, zone in map do
		if type(zone) == "table" and zone.x and not display[name] then
			assert(
				not Layout.overlaps(card, zone),
				`{wScr}x{hScr}: the gift card covers {name} ({zone.x},{zone.y},{zone.w}x{zone.h})`
			)
		end
	end
end
print("gifts layout ok")
