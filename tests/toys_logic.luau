--!strict
-- Toys (docs/ZABAWKI.md): pure rules, texts in every language, places on the plot and the money budget.
local Config = require("../src/shared/Toys/Config")
local Logic = require("../src/shared/Toys/Logic")
local Text = require("../src/shared/Toys/Text")
local Layout = require("../src/client/Plot/Layout")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local purchases = serde.decode("json", fs.readFile("src/shared/Purchases.json")).purchases

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

-- Every toy belongs to a purchase that exists, each to a different one.
local unlocks = {}
for _, kind in Config.kinds do
	local id = Config[kind].unlock
	local found = false
	for _, item in purchases do
		found = found or item.id == id
	end
	assert(found, kind .. " unlocks with an unknown purchase " .. id)
	assert(not unlocks[id], "two toys on " .. id)
	unlocks[id] = true
	assert(Logic.kindOf(Config, id) == kind)
end
assert(Logic.kindOf(Config, "strawberry_machine") == nil)

-- The curve passes through its points and stays between the first and the last.
local path = Config.slide.path
local first, last = Logic.curve(path, 0), Logic.curve(path, 1)
assert(near(first.x, path[1].x) and near(first.y, path[1].y) and near(first.z, path[1].z))
assert(near(last.x, path[#path].x) and near(last.y, path[#path].y) and near(last.z, path[#path].z))
local mid = Logic.curve(path, 2 / (#path - 1))
assert(near(mid.y, path[3].y) and near(mid.z, path[3].z))
local samples = Logic.sample(path, Config.slide.segments)
assert(#samples == Config.slide.segments + 1)
-- The chute always goes down, so a child slides and never climbs.
for i = 2, #samples do
	assert(samples[i].y < samples[i - 1].y, "chute climbs at sample " .. i)
end
-- It ends on the coin pile (21, 10) and starts on the upper floor (above the roof at y 11.6).
assert(Logic.flat(last.x, last.z, 21, 10) < 1.5 and last.y < 2)
assert(first.y > 16.5)
-- Glide speeds up and covers 0..1.
assert(Logic.glide(0) == 0 and near(Logic.glide(1), 1) and Logic.glide(0.25) < 0.25 + 1e-9)
assert(Logic.glide(-1) == 0 and near(Logic.glide(2), 1))
-- The jump arc starts and ends at its ends and peaks in the middle.
local a, b = { x = 0, y = 0, z = 0 }, { x = 10, y = 10, z = 0 }
assert(near(Logic.arc(a, b, 8, 0).y, 0) and near(Logic.arc(a, b, 8, 1).y, 10))
assert(near(Logic.arc(a, b, 8, 0.5).y, 13))

-- Ripe and grown.
assert(Logic.left(nil, 90, 5) == 0 and Logic.grown(nil, 90, 5) == 1)
assert(Logic.left(100, 90, 130) == 60 and near(Logic.grown(100, 90, 130), 1 / 3))
assert(Logic.left(100, 90, 190) == 0 and Logic.grown(100, 90, 500) == 1)

-- Coins: whole, at least one with income, nothing without, never above the cap.
assert(Logic.coins(10, 0.5, 2 ^ 53 - 1) == 5)
assert(Logic.coins(1, 0.5, 2 ^ 53 - 1) == 1)
assert(Logic.coins(0, 0.5, 100) == 0 and Logic.coins(0 / 0, 0.5, 100) == 0 and Logic.coins(-5, 0.5, 100) == 0)
assert(Logic.coins(1e300, 1, 1000) == 1000)

-- Nothing a child touches stands in a footprint of the factory (Plot/Layout.keepOut).
for i, bush in Config.garden.bushes do
	assert(Layout.isClear(bush.x, bush.z, 1.2), "garden bush " .. i .. " overlaps the factory")
end
local t = Config.slide.trampoline
assert(Layout.isClear(t.x, t.z, 2.6), "trampoline overlaps the factory")
assert(Layout.isClear(Config.lever.at.x, Config.lever.at.z, 0.8), "lever overlaps the factory")
assert(Layout.isClear(Config.bell.rope.x, Config.bell.rope.z, 0.3), "bell rope overlaps the factory")
-- Every toy stays on the 62 x 44 base.
for _, p in { t, Config.lever.at, Config.bell.rope, table.unpack(Config.garden.bushes) } :: { any } do
	assert(math.abs(p.x) < 29 and math.abs(p.z) < 20, "toy off the plot")
end

-- Money: a child who picks every bush and pulls the lever as soon as it can gets a small share of income.
local g, l = Config.garden, Config.lever
local share = #g.bushes * g.seconds / g.regrow + l.seconds / l.cooldown
assert(share <= 0.05, string.format("toys pay %.1f%% of income, budget 5%%", share * 100))
assert(l.turbo < l.cooldown and Config.request.gap > 0 and Config.request.slack < 10)

-- Every text exists in all nine languages and is not empty.
local languages = { "en", "pl", "de", "es", "fr", "id", "it", "pt", "tr" }
for key in Text.lines.en do
	for _, code in languages do
		local line = Text.lines[code] and Text.lines[code][key]
		assert(type(line) == "string" and #line > 0, code .. " misses " .. key)
	end
end
for _, kind in Config.kinds do
	assert(Text.lines.en[kind] and Text.lines.en[kind .. "Hint"], "no texts for " .. kind)
end
assert(Text.get("xx", "slide") == Text.lines.en.slide and Text.get("pl", "nope") == "nope")
print("toys_logic ok")
