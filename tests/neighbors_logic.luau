--!strict
-- Pure neighbor rules (docs/SASIEDZI.md): plate text, reveal, heart and firework gates,
-- the heart bonus, big-moment detection and the nine languages.
local Config = require("../src/shared/Neighbors/Config")
local Logic = require("../src/shared/Neighbors/Logic")
local Text = require("../src/shared/Neighbors/Text")
local SocialLogic = require("../src/server/Social/Logic")

-- Config carries the promised numbers.
assert(Config.heartCooldown == 600, "one heart per pair per 10 minutes")
assert(Config.heartBonusSeconds == 10, "heart bonus is 10 seconds of income")
assert(Config.heartReach == nil, "a heart works from anywhere, there is no reach left")
assert(Config.celebrateCooldown == 10, "one firework per factory per 10 seconds")
assert(Config.fireworkHeight >= 25 and Config.fireworkSize >= 2, "fireworks fly high and big")
assert(Config.revealSeconds == 120, "the button is revealed after two minutes")

-- Plate pills: one fact each, a word a child reads, zeroes left out except factory size.
local function pillTexts(pills: { Logic.Pill }): string
	local out = {}
	for _, pill in pills do
		table.insert(out, pill.kind .. "=" .. pill.text)
	end
	return table.concat(out, " | ")
end
assert(
	pillTexts(Logic.platePills(3, 18, 24, 40, 12, "Receptura"))
		== "recipe=🔄 Receptura 3 | factory=🏭 18/24 | stars=⭐ 40 | hearts=♥ 12"
)
assert(
	pillTexts(Logic.platePills(0, 0, 24, 0, 0, "Receptura")) == "factory=🏭 0/24",
	"a fresh factory shows one pill, not a row of zeroes"
)
assert(
	pillTexts(Logic.platePills(0, 5, 24, nil, 0, "Receptura")) == "factory=🏭 5/24",
	"no Stars attribute, no star pill"
)
assert(
	pillTexts(Logic.platePills(1, 24, 24, 0, 2, "Recipe")) == "recipe=🔄 Recipe 1 | factory=🏭 24/24 | hearts=♥ 2",
	"zero stars get no pill"
)
assert(
	pillTexts(Logic.platePills(-2, 1.9, 0, 0 / 0, math.huge, "Recipe")) == "factory=🏭 1/1",
	"broken numbers read as zero"
)
assert(pillTexts(Logic.platePills("x", {}, nil, true, "y", nil)) == "factory=🏭 0/1")
assert(
	pillTexts(Logic.platePills(2, 3, 24, nil, 0, "")) == "recipe=🔄 2 | factory=🏭 3/24",
	"a missing word still leaves the icon and the number"
)
for _, pill in Logic.platePills(9, 24, 24, 9, 9, "Recipe") do
	assert(not string.find(pill.text, "★", 1, true), "no second look-alike star symbol on the plate")
end

-- Short names: squeezed, trimmed, cut between characters, never mid-UTF-8.
assert(Logic.shortName("  Ania   Kowalska ") == "Ania Kowalska")
assert(Logic.shortName("") == "" and Logic.shortName(nil) == "" and Logic.shortName(7) == "")
assert(Logic.shortName(string.rep("ą", 30)) == string.rep("ą", 20))

-- Reveal: fresh after two minutes, a factory with a past at once.
assert(not Logic.unlocked(0, 0, 0) and not Logic.unlocked(119, 0, 0))
assert(Logic.unlocked(120, 0, 0))
assert(Logic.unlocked(0, 1, 0) and Logic.unlocked(0, 0, Config.veteranPurchases))
assert(not Logic.unlocked(0 / 0, 0, 0) and not Logic.unlocked("120", 0, 0))

-- Plot indexes a client may name.
assert(Logic.plotIndex(1, 6) == 1 and Logic.plotIndex(6, 6) == 6)
for _, bad in { 0, 7, -1, 1.5, 0 / 0, math.huge, -math.huge } do
	assert(Logic.plotIndex(bad, 6) == nil, "bad plot " .. tostring(bad))
end
assert(Logic.plotIndex("2", 6) == nil and Logic.plotIndex(nil, 6) == nil and Logic.plotIndex({}, 6) == nil)

-- Distance: NaN is far away, never close.
assert(Logic.flat(0, 0, 3, 4) == 5)
assert(Logic.flat(0 / 0, 0, 0, 0) == math.huge and Logic.flat(0, 0, math.huge, 0) == math.huge)

-- Heart gate: one per pair per 10 minutes; other pairs do not wait; never to yourself.
local hearts: { [string]: number } = {}
assert(Logic.heart(hearts, 10, 20, 1000))
assert(not Logic.heart(hearts, 10, 20, 1000 + 599))
assert(Logic.heart(hearts, 10, 20, 1000 + 600))
assert(Logic.heart(hearts, 11, 20, 1000) and Logic.heart(hearts, 10, 21, 1000))
assert(not Logic.heart(hearts, 10, 10, 1000))
assert(not Logic.heart(hearts, 0, 20, 1000) and not Logic.heart(hearts, 10, 20, 0 / 0))
assert(not Logic.heart(hearts, 10, 20, 500), "a clock going backwards does not reopen the gate")

-- The bonus is whole coins of the owner's own income, capped, never negative.
assert(Logic.bonus(12.5) == 125)
assert(Logic.bonus(0) == 0 and Logic.bonus(-5) == 0 and Logic.bonus(nil) == 0 and Logic.bonus(0 / 0) == 0)
assert(Logic.bonus(1e18) == Config.maxCoins)

-- Firework gate: one burst per factory per 10 seconds.
local last: { [number]: number } = {}
assert(Logic.celebrate(last, 2, 50))
assert(not Logic.celebrate(last, 2, 59))
assert(Logic.celebrate(last, 3, 51), "another factory does not wait")
assert(Logic.celebrate(last, 2, 60))

-- Big moments: first sight is a baseline, a fever start and a new machine count,
-- other purchases and going back (a rebirth) do not.
local machines = { [2] = true, [5] = true }
local function machineAt(i: number): boolean
	return machines[i] == true
end
assert(not Logic.bigMoment(nil, { count = 5, fever = true }, machineAt))
assert(Logic.bigMoment({ count = 5, fever = false }, { count = 5, fever = true }, machineAt))
assert(not Logic.bigMoment({ count = 5, fever = true }, { count = 5, fever = true }, machineAt))
assert(
	Logic.bigMoment({ count = 1, fever = false }, { count = 3, fever = false }, machineAt),
	"purchase 2 is a machine"
)
assert(not Logic.bigMoment({ count = 2, fever = false }, { count = 4, fever = false }, machineAt))
assert(not Logic.bigMoment({ count = 24, fever = false }, { count = 0, fever = false }, machineAt))

-- Social's visit bump grows only the counter and leaves the daily voters alone.
local saved = SocialLogic.new()
saved.total = 4
saved.voters = { ["10"] = true }
local bumped = SocialLogic.bump(saved)
assert(bumped.total == 5 and bumped.voters["10"] == true and saved.total == 4, "bump must copy, not mutate")
assert(SocialLogic.valid(bumped))

-- Nine languages, every key present, the thank-you carries the name.
local keys = { "neighbors", "visit", "backHome", "likedYou", "heartSent", "freePlot", "alone", "recipe" }
for _, code in { "en", "pl", "es", "pt", "fr", "de", "tr", "id", "it" } do
	for _, key in keys do
		assert(Text(code, key) ~= "", code .. " missing " .. key)
	end
	local said = string.format(Text(code, "likedYou"), "Ania")
	assert(string.find(said, "Ania", 1, true), code .. " likedYou lost the name")
end
assert(Text("xx", "visit") == Text("en", "visit"), "unknown language falls back to English")

print("neighbors_logic ok")
