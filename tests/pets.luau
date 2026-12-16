--!strict
local C = require("../src/shared/PetConfig")
local F = require("../src/shared/FeatureConfig")
local species = require("../src/shared/MonsterSpecies")
local purchases =
	require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json")).purchases
local Album = require("../src/shared/Features/Album")
local Economy = require("../src/shared/Economy")
local L = require("../src/server/Pets/Logic")
local M = require("../src/client/Pets/Motion")
local Locales = require("../src/shared/Locales")

-- Config: eight pets, each with a reachable goal and a monster to be modelled on.
assert(table.isfrozen(C) and table.isfrozen(C.list) and #C.list == 8)
local known, extras = {}, {}
for _, s in species.list do
	known[s.id] = s.name
end
local goals = { purchases = {}, pages = {}, rebirths = {} }
for _, p in C.list do
	assert(table.isfrozen(p) and known[p.id] == p.name, "species of " .. p.id)
	assert(not extras[p.extra], "own detail " .. p.id)
	extras[p.extra] = true
	table.insert(goals[p.goal], p.need)
end
assert(table.concat(goals.purchases, " ") == "5" and #purchases >= 5)
assert(table.concat(goals.pages, " ") == "1 2 3 4" and F.speciesCount / F.pageSize == 4)
assert(table.concat(goals.rebirths, " ") == "1 3 5")

-- Texts: all nine languages, the goal and the tag name the number from the config.
for _, lang in Locales.languages do
	local text = Locales.texts(lang)
	local each, total = math.floor(C.bonus * 100 + 0.5), math.floor(C.bonus * 8 * 100 + 0.5)
	local bonus = string.format(text.petBonus, each, total)
	assert(bonus:find("+" .. each .. "%", 1, true) and bonus:find("+" .. total .. "%", 1, true), "bonus " .. lang)
	-- The other bonus texts take their numbers from the config as well, none keeps an old figure.
	local rule =
		require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json")).rebirth
	local gain = string.format(
		text.gain,
		math.floor(rule.incomeBonus * 100 + 0.5),
		math.floor((rule.priceGrowth - 1) * 100 + 0.5)
	)
	assert(gain:find("+27%", 1, true) and not gain:find("50", 1, true), "rebirth text " .. lang)
	assert(text.gainMax and not text.gainMax:find("%%", 1, true), "text after the rebirth cap " .. lang)
	assert(string.format(text.bonus, math.floor(F.pageBonus * 100 + 0.5)):find("+3%", 1, true), "album text " .. lang)
	assert(string.format(text.petUnlocked, text.m_nibbles):find(text.m_nibbles, 1, true), "unlocked " .. lang)
	assert(text.petTab and text.petTitle and text.petChoose and text.petWith, "panel " .. lang)
	for _, p in C.list do
		for _, key in { "petGoal_", "petTag_" } do
			local line = text[key .. p.id]
			assert(line and (line:find(tostring(p.need)) or p.need == 4), lang .. " " .. key .. p.id)
		end
	end
end

-- Old saves have neither pets nor an album.
local p: any = Economy.new()
assert(L.valid(p.pets) and L.owned(p) == 0 and L.multiplier(p) == 1 and L.active(p) == "none")
p.count = 4
assert(L.owned(p) == 0 and not L.choose(p, "nibbles"))
p.count = 5
assert(C.count(L.owned(p)) == 1 and L.active(p) == "nibbles" and L.multiplier(p) == 1 + C.bonus)

-- A new recipe resets the factory but never takes a pet away.
p.count, p.rebirths = 0, 1
assert(C.has(L.owned(p), "nibbles") and C.has(L.owned(p), "mallow") and C.count(L.owned(p)) == 2)

-- Album pages count no matter which page is full; a half page gives nothing.
p.album = Album.new()
for i, s in species.list do
	if i >= 8 then
		p.album = Album.serve(p.album, s.id)
	end
end
assert(L.pages(p) == 2 and C.has(L.owned(p), "croaky") and not C.has(L.owned(p), "batty"))

-- Choice: only owned pets, only known ids, refused requests change nothing.
p.pets = L.new()
assert(L.valid(p.pets) and L.choose(p, "croaky") and L.active(p) == "croaky")
local before = p.pets
for _, bad in { "batty", "twinkle", "", "NIBBLES", 1, 0 / 0, true, {}, string.rep("x", 1000) } :: { any } do
	assert(not L.choose(p, bad))
end
assert(not L.choose(p, nil) and p.pets == before)
assert(L.request("batty") and L.request("none") and not L.request() and not L.request("batty", 1))
assert(L.choose(p, "none") and L.active(p) == "none" and L.multiplier(p) == 1 + C.bonus * 4)

-- The bonus follows ownership, not the choice, and stops at +16%.
p.rebirths = 900
for _, s in species.list do
	p.album = Album.serve(p.album, s.id)
end
assert(C.count(L.owned(p)) == 8 and math.abs(L.multiplier(p) - (1 + C.bonus * 8)) < 1e-9)

-- Damaged saves are refused, a pet removed from the config is only hidden.
for _, bad in { 1, "x", {}, { chosen = 1 }, { chosen = string.rep("x", 1000) } } :: { any } do
	assert(not L.valid(bad))
end
p.pets = { chosen = "retired" }
assert(L.valid(p.pets) and L.active(p) == "none")

-- Motion. The player runs, stops, buys something and is teleported.
local function distance(s, x, z)
	return math.sqrt((s.x - x) ^ 2 + (s.z - z) ^ 2)
end
for _, fps in { 20, 60, 144 } do
	local dt = 1 / fps
	local s = M.new(0, 0, 1)
	local z = 0
	local target = { x = 0, z = 0, lookX = 0, lookZ = -1, speed = 0 }
	assert(M.step(s, dt, target), "appears next to its player")
	local top, jump = 0, 0
	local function run(seconds: number, speed: number)
		target.speed = speed
		for _ = 1, math.floor(seconds * fps) do
			z -= speed * dt
			target.z = z
			local oldX, oldZ, oldLift = s.x, s.z, M.pose(s).lift
			assert(not M.step(s, dt, target), "no teleport while following")
			top = math.max(top, math.sqrt((s.x - oldX) ^ 2 + (s.z - oldZ) ^ 2) / dt)
			jump = math.max(jump, math.abs(M.pose(s).lift - oldLift) / dt)
		end
	end
	run(8, 16)
	assert(distance(s, 0, z) < 9, "keeps up at normal speed")
	assert(M.pose(s).sit < 0.05, "never sits while running")
	run(8, 26)
	assert(distance(s, 0, z) < 13, "keeps up with speed boots")
	run(4, 0)
	assert(distance(s, 0, z) > 2 and distance(s, 0, z) < 6, "waits beside the player, not under the feet")
	local rest = M.pose(s)
	assert(rest.sit > 0.95 and rest.lift < 0.05, "sits when the player stands")
	local x0, z0 = s.x, s.z
	target.lookX, target.lookZ = 1, 0
	run(2, 0)
	assert(distance(s, x0, z0) < 0.1, "turning on the spot does not drag it around")
	M.cheer(s)
	local high, joy = 0, 0
	for _ = 1, math.floor(0.9 * fps) do
		M.step(s, dt, target)
		high, joy = math.max(high, M.pose(s).lift), math.max(joy, M.pose(s).joy)
	end
	assert(high > 1 and joy > 0.9, "cheers")
	run(4, 0)
	assert(M.pose(s).joy == 0 and M.pose(s).sit > 0.95, "calms down")
	target.x, target.z, z = 300, 300, 300
	assert(M.step(s, dt, target) and distance(s, 300, 300) < 6, "jumps to a teleported player")
	assert(top < 60 and jump < 40, "smooth")
end
-- Life of a pet: plays while the player stands, naps after 30 s, wakes up, reacts.
for _, fps in { 20, 60 } do
	local dt = 1 / fps
	local s = M.new(0, 0, 1)
	local target = { x = 0, z = 0, lookX = 0, lookZ = -1, speed = 0 }
	M.step(s, dt, target)
	local plays, hopped, spun, wiggled, slept, sleepAt = 0, false, false, false, false, 0
	local waiting = 0
	for i = 1, math.floor(45 * fps) do
		local was = s.playT
		M.step(s, dt, target)
		local pose = M.pose(s)
		if was == 0 and s.playT > 0 then
			plays += 1
			hopped = hopped or s.playKind == 1
			spun = spun or s.playKind == 2
			wiggled = wiggled or s.playKind == 3
		end
		if s.event == "sleep" then
			slept, sleepAt, s.event = true, i / fps, nil
		end
		assert(s.event == nil or s.event == "sleep")
		assert(pose.blink <= 1 and pose.lift < 3 and pose.sy > 0.6 and pose.sy < 1.5, "pose stays sane")
		waiting += dt
	end
	assert(plays >= 2, "plays while the player stands")
	assert(slept and sleepAt > 29 and sleepAt < 36 and s.asleep, "naps after about 30 s")
	assert(M.pose(s).blink == 1 and M.pose(s).sit > 0.95, "asleep: eyes shut, curled up")
	-- Any reaction wakes it, and a run too.
	M.pat(s)
	assert(not s.asleep and s.event == "wake", "a stroke wakes it")
	s.event = nil
	local peak, shut = 0, 0
	for _ = 1, math.floor(0.4 * fps) do
		M.step(s, dt, target)
		peak = math.max(peak, M.pose(s).lift)
		shut = math.max(shut, M.pose(s).blink)
	end
	assert(shut == 1, "happy with closed eyes while stroked")
	assert(s.event == nil)
	for _ = 1, 4 * fps do
		M.step(s, dt, target)
	end
	assert(M.pose(s).sit > 0.9 and not s.asleep, "settles again")

	M.wonder(s)
	assert(s.event == "wonder")
	local tall, mouth = 0, 0
	for _ = 1, math.floor(0.3 * fps) do
		M.step(s, dt, target)
		tall, mouth = math.max(tall, M.pose(s).sy), math.max(mouth, M.pose(s).joy)
	end
	assert(tall > 1.15 and mouth > 0.7, "surprise stretches it and opens the mouth")
	for _ = 1, 2 * fps do
		M.step(s, dt, target)
	end
	M.catch(s)
	local jump = 0
	for _ = 1, math.floor(0.6 * fps) do
		M.step(s, dt, target)
		jump = math.max(jump, M.pose(s).lift)
	end
	assert(jump > 0.8, "jumps for a coin")

	-- A dance: at most 3 body bounces a second, and the arms stay up until it ends.
	for _ = 1, 3 * fps do
		M.step(s, dt, target)
	end
	M.dance(s, true)
	local bounces, last, up, armsUp = 0, 0, false, true
	for i = 1, 6 * fps do
		M.step(s, dt, target)
		local lift = M.pose(s).lift
		if i > 2 * fps then
			if lift > 0.5 and not up then
				bounces += 1
			end
			up = lift > 0.5
			armsUp = armsUp and M.pose(s).joy > 0.5
		end
		assert(M.pose(s).sit < 0.2 or i < fps / 2, "does not sit while dancing")
	end
	assert(bounces / 4 <= 3 and bounces / 4 >= 1.5 and armsUp, "dances to a calm beat")
	M.dance(s, false)
	for _ = 1, 5 * fps do
		M.step(s, dt, target)
	end
	assert(s.danceAmt == 0 and M.pose(s).sit > 0.9, "stops dancing and sits")
end
-- Cues: what other modules tell the pet, and a listener can be removed.
local Cues = require("../src/client/Pets/Cues")
local heard = {}
local off = Cues.on(function(kind)
	table.insert(heard, kind)
end)
Cues.fire("catch")
Cues.fire("wonder")
off()
Cues.fire("catch")
assert(table.concat(heard, " ") == "catch wonder", "cues reach a listener until it leaves")
print("pets ok")
