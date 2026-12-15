--!strict
local Logic = require("../src/client/Reveal/Logic")
local Text = require("../src/client/Reveal/Text")
local Locales = require("../src/shared/Locales")
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local purchases = serde.decode("json", fs.readFile("src/shared/Purchases.json")).purchases

local function state(change: { [string]: any }?): Logic.State
	local s = Logic.new()
	for key, value in change or {} do
		(s :: any)[key] = value
	end
	return s
end
local function shown(s: Logic.State, legacy: boolean?): { string }
	local list = {}
	for key, on in Logic.unlocked(s, legacy == true) do
		if on then
			table.insert(list, key)
		end
	end
	table.sort(list)
	return list
end

-- A new player sees only Settings (wallet, mission, combo and Upgrade are not part of the menu).
assert(table.concat(shown(state()), ",") == "settings")
assert(not Logic.veteran(state()))
assert(not Logic.veteran(state({ purchases = 3 })))

-- Each button comes with its own reason and not before.
assert(Logic.unlocked(state({ petMask = 1 }), false).pets)
assert(not Logic.unlocked(state({ petMask = 1 }), false).album)
assert(Logic.unlocked(state({ albumFound = 1 }), false).album)
assert(not Logic.unlocked(state({ seconds = 119 }), false).gift)
assert(Logic.unlocked(state({ seconds = 120 }), false).gift)
assert(Logic.unlocked(state({ seconds = 120 }), false).quests)
assert(not Logic.unlocked(state({ purchases = 8 }), false).shop)
assert(Logic.unlocked(state({ purchases = 9 }), false).shop)
assert(Logic.unlocked(state({ canRebirth = true }), false).rebirth)
assert(not Logic.unlocked(state({ purchases = 20 }), false).rebirth)

-- Old progress: everything at once, also in the first frame after loading.
for _, old in { { rebirths = 1 }, { purchases = 4 }, { albumFound = 2 }, { petMask = 3 }, { owned = true } } do
	assert(Logic.veteran(state(old)))
end
assert(#shown(state({ purchases = 12 }), true) == #Logic.keys)
-- A rebirth empties the factory (purchases 0) and still keeps every button.
assert(#shown(state({ rebirths = 1 })) == #Logic.keys)

-- Next machine: the machine itself counts as one purchase.
local first = Logic.nextMachine(purchases, 0)
assert(first and first.flavor == "strawberry" and first.remaining == 1)
local lime = Logic.nextMachine(purchases, 1)
assert(lime and lime.flavor == "lime" and lime.remaining == 2 and lime.index == 3)
local chili = Logic.nextMachine(purchases, 3)
assert(chili and chili.flavor == "chili" and chili.remaining == 2 and chili.index == 5)
local last = Logic.nextMachine(purchases, 20)
assert(last == nil)
local all = 0
for i = 0, #purchases do
	local m = Logic.nextMachine(purchases, i)
	if m then
		all += 1
		assert(m.remaining >= 1 and purchases[i + m.remaining].id == m.id)
	end
end
assert(all > 15)

-- Pads ahead show a price only when it is close.
assert(Logic.padVisible(0, 1e9, 0, 0))
assert(not Logic.padVisible(2, 1900, 87, 2))
assert(Logic.padVisible(1, 140, 87, 2))
assert(Logic.padVisible(2, 1900, 87, 31))

-- Texts: all nine languages, a plural form for every number that shows up.
assert(Text.plural("pl", 1) == "one" and Text.plural("pl", 2) == "few" and Text.plural("pl", 5) == "many")
assert(Text.plural("pl", 12) == "many" and Text.plural("pl", 22) == "few" and Text.plural("fr", 0) == "one")
for _, code in Locales.languages do
	assert(#Text.get(code, "newTag") > 0 and (utf8.len(Text.get(code, "newTag")) or 99) <= 10)
	assert(#Text.get(code, "nextFlavor") > 0)
	assert(code == "en" or Text.get(code, "newTag") ~= Text.get("en", "newTag"))
	for n = 1, 24 do
		local line = Text.more(code, "Chili", n)
		assert(line:find("Chili", 1, true) and line:find(tostring(n), 1, true), `{code} {n}: {line}`)
		assert((utf8.len(line) or 99) <= 26, `{code} too long: {line}`)
	end
end
assert(Text.more("pl", "Limonka", 2) == "Limonka za 2 zakupy")
assert(Text.more("xx", "Chili", 2) == Text.more("en", "Chili", 2))
print("reveal ok")
