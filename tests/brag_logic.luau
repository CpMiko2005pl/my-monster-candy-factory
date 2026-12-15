--!strict
-- Bragging without shaming: the tag shows your own road, announcements are rare and kind.
local Config = require("../src/shared/Brag/Config")
local Logic = require("../src/shared/Brag/Logic")
local Text = require("../src/shared/Brag/Text")
local Locales = require("../src/shared/Locales")

-- The tag: rebirths and factory progress, a diamond for the full album. No coins, no rank.
assert(Logic.tag(3, 18, 24, false) == "★ 3 · 18/24")
assert(Logic.tag(0, 0, 24, false) == "★ 0 · 0/24")
assert(Logic.tag(1, 24, 24, true) == "★ 1 · 24/24 ◆")
assert(Logic.tag(-2, -1, 24, false) == "★ 0 · 0/24", "broken numbers are clamped")

-- The first sight of a player is a baseline: joining with a Galaxy machine says nothing.
local seen = Logic.seen(2, 20, false, true)
assert(#Logic.crossed(seen, 2, false, true) == 0)
-- Crossing each rare moment announces exactly that moment, once.
assert(Logic.crossed(seen, 3, false, true)[1] == "rebirth")
assert(#Logic.crossed(seen, 3, false, true) == 1)
local before = Logic.seen(0, 19, false, false)
local kinds = Logic.crossed(before, 0, true, true)
assert(kinds[1] == "galaxy" and kinds[2] == "album" and #kinds == 2)
-- Going back (a new run after rebirth drops the count and the Galaxy flag) is silent.
assert(#Logic.crossed(Logic.seen(1, 24, true, true), 1, true, false) == 0)

-- The gate: at most one announcement per cooldown, a short queue, no duplicates, no flood.
local gate = Logic.gate()
assert(gate.offer("galaxy", "Ola"))
assert(not gate.offer("galaxy", "Ola"), "the same moment twice")
assert(gate.offer("rebirth", "Max"))
local first = gate.take(100)
assert(first and first.kind == "galaxy" and first.name == "Ola")
assert(gate.take(100 + Config.announceCooldown - 1) == nil, "second announcement too soon")
local second = gate.take(100 + Config.announceCooldown)
assert(second and second.name == "Max")
assert(gate.take(1000) == nil)
for i = 1, 10 do
	gate.offer("album", "P" .. i)
end
assert(gate.pending() == Config.queueLimit, "the queue is capped")
assert(not gate.offer("", ""))
assert(not gate.offer("album", ""))

-- Announcements exist in all nine languages and take exactly one name; nothing mentions money.
for _, kind in { "galaxy", "rebirth", "album", "albumFull" } do
	for _, code in Locales.languages do
		local text = Text(code, kind)
		assert(text ~= "", `{code}.{kind} missing`)
		assert(
			select(2, text:gsub("%%s", "")) == select(2, Text("en", kind):gsub("%%s", "")),
			`{code}.{kind} slots differ`
		)
		local lower = string.lower(text)
		assert(not string.find(lower, "robux", 1, true) and not string.find(lower, "coin", 1, true))
	end
end
print("brag logic ok")
