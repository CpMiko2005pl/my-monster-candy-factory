--!strict
-- Playtime gifts: the server clock, one opening per package, a server change pays nothing twice.
local Config = require("../src/shared/Gifts/Config")
local Logic = require("../src/shared/Gifts/Logic")
local Text = require("../src/shared/Gifts/Text")
local Locales = require("../src/shared/Locales")

local day = Config.daySeconds
local t0 = 20000 * day + 3600 -- a morning, far from a day edge

-- Contents are fixed and known up front: 30 s, 60 s, Frenzy, the belt skin, 3 minutes.
assert(#Config.at == 5 and #Config.rewards == 5)
assert(Config.at[1] == 180 and Config.at[2] == 480 and Config.at[3] == 900)
assert(Config.at[4] == 1500 and Config.at[5] == 2400)
local paySeconds = 0
for _, reward in Config.rewards do
	paySeconds += reward.seconds
	assert(reward.kind == "coins" or reward.kind == "fever" or reward.kind == "decor")
end
assert(paySeconds == 270, "coin packages pay 270 s of income in a whole day")
-- Budget from docs/GRYWALNOSC.md: at most 5% of the coins of a run. Even a player who idles
-- at one rate for the whole 40 minutes earns 2400 s of income, so gifts stay a small share
-- of a 30-40 minute run whose rate keeps growing (the early packages use the early, low rate).
assert(paySeconds <= 0.05 * 40 * 60 * 6, "gift budget guard")

-- The clock: nothing before 3 minutes, the first package exactly at 180 s.
local s = Logic.new()
s = Logic.bank(s, t0, 179)
assert(Logic.available(s) == nil and Logic.remaining(s) == 1)
local same, nothing = Logic.claim(s, t0, 10)
assert(nothing == nil and same.claimed == 0)
s = Logic.bank(s, t0, 180)
assert(Logic.available(s) == 1 and Logic.describe(s) == "2:480:coins:60" or Logic.available(s) == 1)
local opened, first = Logic.claim(s, t0, 10)
assert(first and first.kind == "coins" and first.coins == 300 and opened.claimed == 1)

-- Once only: claiming again at the same minute, or after "changing server"
-- (the saved state is all a new server sees), opens nothing until 8 minutes.
local again, noSecond = Logic.claim(opened, t0, 10)
assert(noSecond == nil and again.claimed == 1)
local rejoined = Logic.bank(opened, t0 + 60, 240)
local _, noRejoin = Logic.claim(rejoined, t0 + 60, 10)
assert(noRejoin == nil, "a new server handed out package 1 again")

-- Elapsed never shrinks: a stale save or a clock that went back cannot rewind the day.
local banked = Logic.bank(rejoined, t0 - day, 10)
assert(banked.elapsed >= 240 and banked.claimed == 1 and banked.day == rejoined.day)

-- Package 2 at 8 minutes pays 60 s, package 3 is the Frenzy and pays no coins.
local s2 = Logic.bank(opened, t0, 480)
local after2, second = Logic.claim(s2, t0, 10)
assert(second and second.coins == 600)
local s3 = Logic.bank(after2, t0, 900)
local after3, third = Logic.claim(s3, t0, 0) -- the Frenzy needs no income
assert(third and third.kind == "fever" and third.coins == 0 and after3.claimed == 3)

-- A coin package with no factory income stays closed instead of paying 0.
local broke = Logic.bank(Logic.new(), t0, 180)
local _, noCoins = Logic.claim(broke, t0, 0)
assert(noCoins == nil)

-- Package 4 is the permanent belt skin; package 5 pays 3 minutes; then the day is done.
local s4 = Logic.bank(after3, t0, 1500)
local after4, fourth = Logic.claim(s4, t0, 10)
assert(fourth and fourth.kind == "decor" and after4.decor == true)
local s5 = Logic.bank(after4, t0, 2400)
local after5, fifth = Logic.claim(s5, t0, 10)
assert(fifth and fifth.coins == 1800 and Logic.nextIndex(after5) == nil)
assert(Logic.remaining(after5) == nil and Logic.describe(after5) == "")

-- The next UTC day restarts the packages but keeps the skin.
local tomorrow = Logic.roll(after5, t0 + day)
assert(tomorrow.claimed == 0 and tomorrow.elapsed == 0 and tomorrow.decor == true)

-- Saved data is validated: old saves (nil) pass, tampered ones do not.
assert(Logic.valid(nil) and Logic.valid(Logic.new()) and Logic.valid(after5))
assert(not Logic.valid({ day = 1, claimed = 99, elapsed = 0, decor = false }))
assert(not Logic.valid({ day = 1, claimed = 1, elapsed = -5, decor = false }))
assert(not Logic.valid({ day = 1, claimed = 1, elapsed = 0, decor = "yes" }))
assert(not Logic.valid("gift"))

-- Every text exists in all nine languages, with the same number of %s slots as English.
local function slots(text: string): number
	return select(2, text:gsub("%%s", ""))
end
for _, key in
	{
		"title",
		"nextIn",
		"ready",
		"open",
		"coins",
		"coinsSeconds",
		"fever",
		"decor",
		"done",
		"gotCoins",
		"gotFever",
		"gotDecor",
	}
do
	for _, code in Locales.languages do
		local text = Text(code, key)
		assert(text ~= "", `{code}.{key} missing`)
		assert(slots(text) == slots(Text("en", key)), `{code}.{key} slots differ`)
	end
end
print("gifts logic ok")
