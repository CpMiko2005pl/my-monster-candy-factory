--!strict
local R = require("../src/shared/Recipes")
local c: R.Config =
	require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Recipes/Config.json"))
local day = c.refundDaySeconds
local Locales = require("../src/shared/Locales")
local Text = require("../src/client/RecipeUi/Text")
local function percentSigns(text: string): number
	return select(2, text:gsub("%%s", ""))
end
for _, code in Locales.languages do
	for _, u in c.upgrades do
		local name, info = (u.name :: any)[code], (u.info :: any)[code]
		assert(type(name) == "string" and #name > 0 and #name <= 22, u.id .. code)
		assert(type(info) == "string" and percentSigns(info) == 1 and #info <= 56, u.id .. code)
	end
	for _, b in c.branches do
		assert(#(b.name :: any)[code] > 0)
	end
	for key in Text.en do
		assert(#((Text :: any)[code][key] or "") > 0, code .. key)
	end
end

-- Config sanity: every level costs something, effects get stronger, shown numbers match the levels.
assert(#c.upgrades >= 8 and #c.upgrades <= 10 and day == 86400)
local seen = {}
for _, u in c.upgrades do
	assert(not seen[u.id] and u.name.en ~= "" and u.name.pl ~= "" and u.info.en:find("%%s") and u.info.pl:find("%%s"))
	seen[u.id] = true
	assert(#u.costs >= 3 and #u.costs <= 6 and #u.shown == #u.costs)
	for i, cost in u.costs do
		assert(
			cost >= 1
				and cost % 1 == 0
				and (i == 1 or cost >= u.costs[i - 1])
				and (i == 1 or u.shown[i] > u.shown[i - 1])
		)
	end
	for _, e in u.effects do
		assert(#e.values == #u.costs)
		local up = e.values[1] > e.base
		for i, v in e.values do
			assert((v > (if i == 1 then e.base else e.values[i - 1])) == up)
		end
	end
end

-- Grants rise gently and stop at the cap.
local previous = 0
for n = 1, 40 do
	local g = R.grant(c, n)
	assert(g >= previous and g <= c.grant.cap and g >= 1 and (n == 1 or g - previous <= 1))
	previous = g
end
assert(R.grant(c, 1) == 3 and R.grant(c, 4) == 4 and R.grant(c, 40) == 6)
assert(R.earned(c, 0) == 0 and R.earned(c, 3) == 9 and R.earned(c, 15) == 72)

-- A fresh state is valid and changes nothing.
local s = R.new()
assert(R.valid(c, s) and R.available(c, s) == 0)
local base = R.effects(c, s)
assert(base.startCount == 0 and base.incomeMult == 1 and base.priceMult == 1 and base.walkSpeed == 1)
local denied, ok = R.buy(c, s, "belt")
assert(denied == s and not ok)

-- Old saves: nil and damaged fields start empty, then the owed recipes arrive exactly once.
local loaded, gained = R.load(c, nil, 5)
assert(R.valid(c, loaded) and gained == R.earned(c, 5) and loaded.granted == 5)
local again, none = R.load(c, loaded, 5)
assert(none == 0 and again == loaded and R.sync(c, again, 5) == again)
local _, more = R.sync(c, again, 6)
assert(more == R.grant(c, 6))
local back, owed = R.sync(c, again, 2)
assert(back == again and owed == 0)
for _, bad in { "x", 7, {}, { version = 2 }, { version = 1, granted = -1, refundDay = 0, levels = {} } } do
	local fixed, paid = R.load(c, bad, 2)
	assert(R.valid(c, fixed) and paid == R.earned(c, 2))
end

-- Mastery: free income that starts after rebirth `after`, grows each rebirth and stops at the cap.
local m = c.mastery
for n = 0, 60 do
	local state = R.load(c, nil, n)
	local expected = 1 + math.min(m.cap, m.perRebirth * math.max(0, n - m.after))
	assert(math.abs(R.effects(c, state).incomeMult - expected) < 1e-9)
end
assert(
	R.effects(c, R.load(c, nil, m.after)).incomeMult == 1 and R.effects(c, R.load(c, nil, 60)).incomeMult == 1 + m.cap
)

-- Buying: price per level, no overspending, no unknown ids, no levels above the maximum.
local p = R.load(c, nil, 3)
assert(R.available(c, p) == 9)
local bought, yes = R.buy(c, p, "belt")
assert(yes and bought ~= p and R.level(p, "belt") == 0 and R.level(bought, "belt") == 1)
assert(R.available(c, bought) == 7 and R.effects(c, bought).incomeMult == 1.07)
for _, bad in { "nope", "", 5, false } do
	local same, no = R.buy(c, bought, bad :: any)
	assert(same == bought and not no)
end
local rich = R.load(c, nil, 60)
local belt = c.upgrades[4]
for level = 1, #belt.costs do
	local next, bought2 = R.buy(c, rich, "belt")
	assert(bought2 and R.valid(c, next))
	assert(math.abs(R.effects(c, next).incomeMult - belt.effects[1].values[level] * (1 + m.cap)) < 1e-9)
	rich = next
end
local capped, no = R.buy(c, rich, "belt")
assert(not no and capped == rich and R.cost(c, rich, "belt") == nil)
local cheap = R.new()
cheap = R.load(c, cheap, 1)
for _ = 1, 3 do
	cheap = R.buy(c, cheap, "runner")
end
assert(R.level(cheap, "runner") == 1 and R.available(c, cheap) == 1)

-- Every upgrade is purchasable and maxes out, and one effect never leaks into another.
local all = R.load(c, nil, 100)
for _, u in c.upgrades do
	for _ = 1, #u.costs do
		local next, ok2 = R.buy(c, all, u.id)
		assert(ok2)
		all = next
	end
end
local top = R.effects(c, all)
assert(
	R.valid(c, all)
		and top.startCount == 9
		and top.priceMult == 0.88
		and top.offlineLimitAdd == 7200
		and top.orderMult == 0.7
)
assert(top.offlineFractionAdd == 0.2 and top.tipMult == 1.8 and top.walkSpeed == 1.5 and top.fillMult == 0.72)
assert(top.rainSecondsAdd == 60 and math.abs(top.incomeMult - 1.28 * (1 + c.mastery.cap)) < 1e-9)

-- Validation rejects hand-made states.
local good = R.buy(c, R.load(c, nil, 3), "belt")
assert(R.valid(c, good))
local function with(change: (any) -> ()): any
	local copy = { version = 1, granted = good.granted, refundDay = good.refundDay, levels = table.clone(good.levels) }
	change(copy)
	return copy
end
for _, broken in
	{
		with(function(t)
			t.levels.belt = 9
		end),
		with(function(t)
			t.levels.belt = 0
		end),
		with(function(t)
			t.levels.belt = 1.5
		end),
		with(function(t)
			t.levels.ghost = 1
		end),
		with(function(t)
			t.levels.start = 4
		end),
		with(function(t)
			t.granted = 0
		end),
		with(function(t)
			t.granted = math.huge
		end),
		with(function(t)
			t.refundDay = -1
		end),
		with(function(t)
			t.refundDay = 0 / 0
		end),
		with(function(t)
			t.version = 2
		end),
	}
do
	assert(not R.valid(c, broken))
end

-- Daily full refund: once per UTC day, and only when something was bought.
local spender = R.load(c, nil, 6)
for _, id in { "belt", "belt", "start", "discount" } do
	spender = R.buy(c, spender, id)
end
local spent = R.spent(c, spender)
assert(spent == 2 + 3 + 3 + 3 and R.canReset(c, spender, 10 * day))
local refunded, got = R.reset(c, spender, 10 * day + 5)
assert(
	got == spent
		and next(refunded.levels) == nil
		and R.available(c, refunded) == R.earned(c, 6)
		and R.valid(c, refunded)
)
assert(spender.levels.belt == 2)
for _, t in { 10 * day, 10 * day + day - 1, 9 * day } do
	local same, zero = R.reset(c, R.buy(c, refunded, "belt"), t)
	assert(zero == 0 and R.level(same, "belt") == 1)
end
assert(not R.canReset(c, R.buy(c, refunded, "belt"), 10 * day + 99))
local next2, got2 = R.reset(c, R.buy(c, refunded, "belt"), 11 * day)
assert(got2 == 2 and R.valid(c, next2))
local empty, zero = R.reset(c, refunded, 99 * day)
assert(zero == 0 and empty == refunded)
for _, t in { -1, 0 / 0, 1.5, math.huge } do
	assert(select(2, R.reset(c, spender, t)) == 0)
end

-- Rebirth credit after a spend keeps the purchases and adds only the new grant.
local later, add = R.sync(c, spender, 7)
assert(add == R.grant(c, 7) and R.level(later, "belt") == 2 and R.available(c, later) == R.available(c, spender) + add)
print("recipes ok")

-- Past the economy's rebirthCap every rebirth still pays Golden Recipes (the counter is not capped).
do
	local cap =
		require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json")).rebirth.rebirthCap
	local atCap = R.sync(c, R.new(), cap)
	local beyond, gained = R.sync(c, atCap, cap + 1)
	assert(gained == R.grant(c, cap + 1) and gained > 0 and beyond.granted == cap + 1, "recipes after the cap")
end
