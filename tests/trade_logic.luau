--!strict
local Logic = require("../src/shared/Trade/Logic")
local Config = require("../src/shared/Trade/Config")
local Text = require("../src/shared/Trade/Text")

local function known(id: string): boolean
	return id == "hat" or id == "belt" or id == "perm_upgrade"
end
local function tradeable(id: string): boolean
	return id == "hat" or id == "belt"
end
local owned = { hat = 3, belt = 1, perm_upgrade = 1 }

-- Legal offers: stars only, items only, both, and a fully empty offer (a one-way gift is fine).
local offer = Logic.normalize(25, { hat = 2 }, 50, owned, known, tradeable)
assert(offer and offer.stars == 25 and offer.items.hat == 2)
offer = Logic.normalize(0, nil, 50, owned, known, tradeable)
assert(offer and Logic.isEmpty(offer))
offer = Logic.normalize(50, { hat = 3, belt = 1 }, 50, owned, known, tradeable)
assert(offer and not Logic.isEmpty(offer))

-- Every malformed amount is refused: fractions, negatives, NaN, infinities, strings, tables.
local nan = 0 / 0
for _, bad in { -1, 1.5, nan, math.huge, -math.huge, "5", true, {}, 2 ^ 53 } do
	assert(Logic.normalize(bad, nil, 50, owned, known, tradeable) == nil, `stars {bad} must be refused`)
	assert(Logic.normalize(0, { hat = bad }, 50, owned, known, tradeable) == nil, `count {bad} must be refused`)
end
assert(Logic.normalize(0, "hat", 50, owned, known, tradeable) == nil)
assert(Logic.normalize(0, 3, 50, owned, known, tradeable) == nil)

-- More than owned, unknown items and account-bound items never enter an offer.
assert(Logic.normalize(51, nil, 50, owned, known, tradeable) == nil)
assert(Logic.normalize(Config.maxStars + 1, nil, 2 ^ 40, owned, known, tradeable) == nil)
assert(Logic.normalize(0, { hat = 4 }, 50, owned, known, tradeable) == nil)
assert(Logic.normalize(0, { unknown_item = 1 }, 50, owned, known, tradeable) == nil)
assert(Logic.normalize(0, { perm_upgrade = 1 }, 50, owned, known, tradeable) == nil)
assert(Logic.normalize(0, { [""] = 1 }, 50, owned, known, tradeable) == nil)
assert(Logic.normalize(0, { [string.rep("x", Config.maxIdBytes + 1)] = 1 }, 50, owned, known, tradeable) == nil)
assert(Logic.normalize(0, { hat = 0 }, 50, owned, known, tradeable) == nil)
assert(Logic.normalize(0, { hat = Config.maxPerItem + 1 }, 50, { hat = 5000 }, known, tradeable) == nil)

-- Too many different items are refused even when every single one is legal.
local manyOwned: { [string]: number } = {}
local manyItems: { [string]: number } = {}
for i = 1, Config.maxItemKinds + 1 do
	manyOwned["kind" .. i] = 1
	manyItems["kind" .. i] = 1
end
local function knownAll(id: string): boolean
	return manyOwned[id] ~= nil
end
assert(Logic.normalize(0, manyItems, 0, manyOwned, knownAll, knownAll) == nil)

-- Offer equality is exact, so the server only clears "ready" on a real change.
local a = { stars = 5, items = { hat = 1 } }
assert(Logic.equal(a, Logic.copy(a)))
assert(not Logic.equal(a, { stars = 6, items = { hat = 1 } }))
assert(not Logic.equal(a, { stars = 5, items = { hat = 2 } }))
assert(not Logic.equal(a, { stars = 5, items = { hat = 1, belt = 1 } }))
assert(not Logic.equal(a, { stars = 5, items = {} }))

-- Request limits: one ask per cooldown per sender, at most pairLimit to the same player a minute.
local limiter = Logic.limiter()
assert(Logic.canRequest(limiter, 1, 2, 0))
Logic.recordRequest(limiter, 1, 2, 0)
assert(not Logic.canRequest(limiter, 1, 2, Config.requestCooldown - 0.1))
assert(not Logic.canRequest(limiter, 1, 3, Config.requestCooldown - 0.1), "cooldown is per sender")
assert(Logic.canRequest(limiter, 2, 1, 0), "another sender is free")
assert(Logic.canRequest(limiter, 1, 2, Config.requestCooldown))
Logic.recordRequest(limiter, 1, 2, 10)
Logic.recordRequest(limiter, 1, 2, 20)
assert(not Logic.canRequest(limiter, 1, 2, 30), "fourth ask inside a minute is refused")
assert(Logic.canRequest(limiter, 1, 3, 30), "a different player is still fine")
assert(Logic.canRequest(limiter, 1, 2, Config.pairWindow + 1), "the window slides")
Logic.forget(limiter, 1)
assert(Logic.canRequest(limiter, 1, 2, 30), "leaving clears the limiter")

-- Every text exists in all nine languages, and format placeholders match English.
local function placeholders(s: string): string
	local out = ""
	for spec in string.gmatch(s, "%%[%a]") do
		out ..= spec
	end
	return out
end
for _, key in Text.keys do
	local en = Text.get("en", key)
	assert(en ~= key and #en > 0, `missing English text {key}`)
	for _, language in Text.languages do
		local own = Text.get(language, key)
		assert(#own > 0, `missing {language} text {key}`)
		assert(placeholders(own) == placeholders(en), `placeholder mismatch {language}/{key}`)
	end
end
assert(Text.get("xx", "trade") == Text.get("en", "trade"), "unknown language falls back to English")

print("trade_logic OK")
