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
local text = require("../src/client/Pets/Text")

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

-- Every text exists in both languages and names the number from the config.
for key in text.en do
	assert(text.pl[key], "Polish " .. key)
end
for key in text.pl do
	assert(text.en[key], "English " .. key)
end
for _, lang in { "en", "pl" } do
	local bonus = string.format(text[lang].bonus, 16)
	assert(bonus:find("+2%", 1, true) and bonus:find("+16%", 1, true), "bonus " .. lang)
	assert(string.format(text[lang].unlocked, "Nibbles"):find("Nibbles"), "unlocked " .. lang)
end
for _, p in C.list do
	for _, lang in { "en", "pl" } do
		local goal = text[lang][p.id .. "Goal"]
		assert(goal and text[lang][p.id .. "Tag"], lang .. " " .. p.id)
		assert(goal:find(tostring(p.need)) or p.need == 4, lang .. " goal number " .. p.id)
	end
end

-- Old saves have neither pets nor an album.
local p: any = Economy.new()
assert(L.valid(p.pets) and L.owned(p) == 0 and L.multiplier(p) == 1 and L.active(p) == "none")
p.count = 4
assert(L.owned(p) == 0 and not L.choose(p, "nibbles"))
p.count = 5
assert(C.count(L.owned(p)) == 1 and L.active(p) == "nibbles" and L.multiplier(p) == 1.02)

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
assert(L.choose(p, "none") and L.active(p) == "none" and L.multiplier(p) == 1 + 0.02 * 4)

-- The bonus follows ownership, not the choice, and stops at +16%.
p.rebirths = 900
for _, s in species.list do
	p.album = Album.serve(p.album, s.id)
end
assert(C.count(L.owned(p)) == 8 and math.abs(L.multiplier(p) - 1.16) < 1e-9)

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
print("pets ok")
