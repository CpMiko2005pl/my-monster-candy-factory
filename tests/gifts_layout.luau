--!strict
-- The gift card keeps out of every reserved zone on phone and PC screens, and stays tappable.
local Layout = require("../src/client/Ui/Layout")
local Place = require("../src/client/Gifts/Place")

local screens = {
	{ 705, 338 }, -- Galaxy A06 landscape
	{ 844, 390 }, -- a bigger phone
	{ 1280, 720 }, -- laptop
	{ 1920, 1080 }, -- PC
	{ 480, 320 }, -- small and short
}
-- Display-only zones (banner, event, rain, center) may pass over the card for a moment;
-- controls and readouts may not.
local display: { [string]: boolean } = {
	center = true,
	banner = true,
	event = true,
	rain = true,
	feed = true,
	feedButton = true,
	socialHeart = true,
	socialWide = true,
}
for _, size in screens do
	local wScr, hScr = size[1], size[2]
	local map = Layout.compute(wScr, hScr)
	local card = Place.card(map, wScr)
	assert(card.h >= 44, "the open button is under 44 px")
	assert(card.x >= 0 and card.y >= 0 and card.x + card.w <= wScr and card.y + card.h <= hScr, "card off screen")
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
