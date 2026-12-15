--!strict
-- The rebirth party: a timetable that never blinks, numbers that match the economy, texts in nine languages,
-- and advice for the Golden Recipes panel.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Plan = require("../src/client/Rebirth/Plan")
local Advice = require("../src/client/Rebirth/Advice")
local Text = require("../src/client/Rebirth/Text")
local Locales = require("../src/shared/Locales")
local Recipes = require("../src/shared/Recipes")
local purchases = serde.decode("json", fs.readFile("src/shared/Purchases.json"))
local config: Recipes.Config = serde.decode("json", fs.readFile("src/shared/Recipes/Config.json"))

-- 1. In any second at most three bright things, with and without a new look; it all ends before the panel opens.
for _, look in { true, false } do
	local steps = Plan.steps(look)
	local last = 0
	local seen = {}
	for _, step in steps do
		assert(step.at >= last, "steps are sorted")
		last = step.at
		assert(step.at < Plan.duration, "every step is inside the party")
		seen[step.kind] = (seen[step.kind] or 0) + 1
	end
	assert(seen.banner == 1 and seen.counter == 1 and seen.cheer >= 3 and seen.fountain >= 3)
	assert((seen.caption or 0) == (if look then 1 else 0))
	for _, anchor in steps do
		local inWindow = 0
		for _, other in steps do
			if Plan.bright[other.kind] and other.at >= anchor.at and other.at < anchor.at + 1 then
				inWindow += 1
			end
		end
		assert(inWindow <= Plan.burstLimit, `{inWindow} bright steps within one second from {anchor.at}`)
	end
	assert(Plan.duration >= 5 and Plan.duration <= 8, "a party of a few seconds")
end

-- 2. The factor matches Economy.rate: 1 + bonus per rebirth, flat after the cap.
local bonus, cap = purchases.rebirth.incomeBonus, purchases.rebirth.rebirthCap
assert(math.abs(Plan.multiplier(0, bonus, cap) - 1) < 1e-9)
assert(math.abs(Plan.multiplier(1, bonus, cap) - (1 + bonus)) < 1e-9)
assert(Plan.multiplier(cap + 5, bonus, cap) == Plan.multiplier(cap, bonus, cap))
assert(Plan.format(1.27, "pl") == "1,27" and Plan.format(1.27, "en") == "1.27")
assert(Plan.counted(1, 2, 0) == 1 and Plan.counted(1, 2, 1) == 2 and Plan.counted(1, 2, 2) == 2)
local previous = 1
for i = 1, 20 do
	local value = Plan.counted(1, 2, i / 20)
	assert(value >= previous, "the counter only goes up")
	previous = value
end

-- 3. The new look comes at the style milestones.
local milestones = require("../src/shared/Settings").styleMilestones
assert(Plan.hasNewLook(1, milestones) and Plan.hasNewLook(3, milestones) and Plan.hasNewLook(5, milestones))
assert(not Plan.hasNewLook(2, milestones) and not Plan.hasNewLook(4, milestones))

-- 4. Nine languages, the number and the factor placeholders are there.
for _, code in Locales.languages do
	local t = (Text :: any)[code]
	assert(t, code)
	assert(t.number:find("%%d"), code .. " number")
	assert(t.income:find("%%s"), code .. " income")
	assert(#t.look > 0 and #t.look <= 40, code .. " look")
	assert(#string.format(t.income, "16.00") <= 40, code .. " income fits the plate")
end
local panelText = require("../src/client/RecipeUi/Text")
for _, code in Locales.languages do
	assert(#((panelText :: any)[code].first or "") > 0, code .. " first")
end

-- 5. Advice: the head start when it is affordable, then the order, never something the player cannot pay for.
local state = Recipes.new()
local function pickWith(free: number, bought: { [string]: number }?): string?
	local s = Recipes.new()
	local levels = bought or {}
	s = { version = 1, granted = 0, refundDay = 0, levels = levels }
	return Advice.pick(function(id)
		return Recipes.cost(config, s, id)
	end, free)
end
assert(pickWith(3) == "start", "first rebirth: head start")
assert(pickWith(1) == nil, "nothing affordable, nothing highlighted")
assert(pickWith(3, { start = 1 }) == "belt", "head start 2 costs 4, so the belt comes next")
assert(pickWith(100, { start = 4, belt = 4, discount = 4, tips = 4 }) == "window")
for _, u in config.upgrades do
	assert(table.find(Advice.order, u.id), u.id .. " is in the advice order")
end
assert(Recipes.available(config, state) == 0)
print("rebirth_party ok")
