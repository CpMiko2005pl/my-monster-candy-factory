--!strict
-- Frosty Land: every text in every language, the sounds and their sources. Nothing here touches the first world.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Texts = require("../src/shared/Worlds/Ice/Texts")
local Sounds = require("../src/shared/Worlds/Ice/Sounds")
local Base = require("../src/shared/SoundCatalog")

local function read(path: string): any
	return serde.decode("json", fs.readFile(path))
end
local world = read("src/shared/Worlds/Ice/World.json")
local purchases = read("src/shared/Worlds/Ice/Purchases.json").purchases

-- Monster names live in Monsters.json (en + pl). Until that file is committed, the older list in World.json is read.
local species: { { id: string, en: string, pl: string? } } = {}
if fs.isFile("src/shared/Worlds/Ice/Monsters.json") then
	for _, s in read("src/shared/Worlds/Ice/Monsters.json").species do
		table.insert(species, { id = s.id, en = s.name.en, pl = s.name.pl })
	end
else
	for _, s in world.album.species do
		table.insert(species, { id = s.id, en = s.name, pl = nil })
	end
end

-- What must exist, with the English (and Polish) text that the data files already carry.
local expected: { [string]: { en: string, pl: string?, group: string } } = {}
local function want(key: string, group: string, en: string?, pl: string?)
	assert(expected[key] == nil, `key {key} expected twice`)
	expected[key] = { en = en or "", pl = pl, group = group }
end
for _, key in
	{
		"world",
		"freezer",
		"coins",
		"lockedTitle",
		"lockedInfo",
		"openTitle",
		"enter",
		"leave",
		"rollHint",
		"rollBig",
		"ovenName",
		"ovenHint",
		"ovenPays",
		"snowRegrow",
		"snowmenTitle",
		"snowmanProgress",
		"snowmanReady",
		"snowmenBonus",
		"bigSnowman",
		"away",
		"frozenBonus",
		"recipeTitle",
	}
do
	want(key, "ui")
end
for _, item in purchases do
	want("p_" .. item.id, "name", item.name)
end
for _, flavor in world.flavors do
	want("f_" .. flavor.id, "name", flavor.name.en, flavor.name.pl)
end
for _, snowman in world.snowmen do
	want("s_" .. snowman.id, "name", snowman.name.en, snowman.name.pl)
end
for index, page in world.album.pages do
	want("pg" .. index, "name", page.name.en, page.name.pl)
end
for _, s in species do
	want("m_" .. s.id, "name", s.en, s.pl)
end
for _, recipe in world.recipes do
	want("r_" .. recipe.id, "name", recipe.name.en, recipe.name.pl)
	want("ri_" .. recipe.id, "info", recipe.info.en, recipe.info.pl)
end

local function count(text: string): number
	return select(2, text:gsub("%%s", ""))
end
local function length(text: string): number
	return utf8.len(text) or #text
end
-- A translation may be 50% longer than English (11 characters more for short labels). Names fit 28, sentences 90.
local function limit(english: string): number
	local n = length(english)
	return math.max(math.ceil(n * 1.5), n + 11)
end
-- Same as English on purpose: a name or a word that is the same in that language.
local sameAsEnglish: { [string]: boolean } = {
	["pt.freezer"] = true,
	["id.freezer"] = true,
}

assert(#Texts.languages == 9, "expected 9 languages")
local problems: { string } = {}
local en = Texts.texts("en")
for _, code in Texts.languages do
	local texts = Texts.texts(code)
	for key, info in expected do
		local text = texts[key]
		if text == nil or text == "" then
			table.insert(problems, `{code}.{key}: missing`)
			continue
		end
		local english = en[key] or ""
		if code == "en" and info.en ~= "" and text ~= info.en then
			table.insert(problems, `en.{key}: "{text}" differs from the data file "{info.en}"`)
		end
		if code == "pl" and info.pl ~= nil and text ~= info.pl then
			table.insert(problems, `pl.{key}: "{text}" differs from the data file "{info.pl}"`)
		end
		if count(text) ~= count(english) then
			table.insert(problems, `{code}.{key}: placeholder count differs from English`)
		end
		if select(2, text:gsub("%%[^s]", "")) > 0 or text:sub(-1) == "%" then
			table.insert(problems, `{code}.{key}: stray % sequence (numbers come formatted from the config)`)
		end
		if text:find("%d") then
			table.insert(problems, `{code}.{key}: digit in text, numbers must come from the config`)
		end
		if text:find("^%s") or text:find("%s$") or text:find("  ") then
			table.insert(problems, `{code}.{key}: stray spaces`)
		end
		if code ~= "en" then
			local longest = if info.group == "name" then 28 else 90
			if length(text) > math.min(limit(english), longest) then
				table.insert(
					problems,
					`{code}.{key}: {length(text)} chars, limit {math.min(limit(english), longest)} ("{text}")`
				)
			end
			if info.group ~= "name" and text == english and not sameAsEnglish[`{code}.{key}`] then
				table.insert(problems, `{code}.{key}: not translated ("{text}")`)
			end
		end
	end
	for key in texts do
		if expected[key] == nil then
			table.insert(problems, `{code}.{key}: key is not expected (data file changed?)`)
		end
	end
end
if #problems > 0 then
	error(`{#problems} text problems:\n` .. table.concat(problems, "\n"))
end

-- Lookup: unknown language and unknown key fall back.
assert(Texts.get("xx", "world") == "Frosty Land" and Texts.get("de", "nope") == "nope")
assert(Texts.translator("pl")("world") == "Lodowa Kraina")

-- Sounds: only the Roblox account, every one listed in ASSETS.md with its name, all eight reactions covered.
local assets = fs.readFile("ASSETS.md")
local baseIds: { [number]: boolean } = {}
for _, s in Base.sounds do
	baseIds[s.id] = true
end
local seen: { [number]: string } = {}
local reactions = 0
for key, sound in Sounds.sounds do
	assert(sound.id > 0 and sound.id % 1 == 0, `{key}: id must be a positive integer`)
	assert(seen[sound.id] == nil, `{key}: same id as {seen[sound.id]}`)
	assert(not baseIds[sound.id], `{key}: already in SoundCatalog, reuse it instead`)
	seen[sound.id] = key
	assert(sound.author == "Roblox", `{key}: only the official Roblox account is allowed`)
	assert(sound.bus == "effects" and sound.volume > 0 and sound.volume <= 1, `{key}: bus or volume`)
	assert(#sound.name > 0, `{key}: name missing`)
	local row: string? = nil
	for line in string.gmatch(assets, "[^\n]+") do
		if string.find(line, `| {sound.id} |`, 1, true) then
			row = line
		end
	end
	assert(row ~= nil, `{key}: id {sound.id} is not listed in ASSETS.md`)
	assert(string.find(row :: string, sound.name, 1, true), `{key}: ASSETS.md row has another name`)
	assert((sound.loop == true) == (key == "roll" or key == "wind"), `{key}: only roll and wind loop`)
	if string.sub(key, 1, 6) == "react_" then
		reactions += 1
	end
end
assert(reactions == #world.flavors and reactions == 8, "one main sound per reaction")
for _, flavor in world.flavors do
	local cue = Sounds.cues["react_" .. flavor.id]
	assert(cue ~= nil, `{flavor.id}: no cue`)
	assert(Sounds.sounds["react_" .. flavor.id] ~= nil, `{flavor.id}: no main sound`)
	assert(#cue >= 1 and #cue <= Base.limits.mobile.voices, `{flavor.id}: too many layers for a phone`)
end
for name, layers in Sounds.cues do
	local flavor
	for _, f in world.flavors do
		if name == "react_" .. f.id then
			flavor = f
		end
	end
	for _, layer in layers do
		local sound = Sounds.sounds[layer.sound]
		assert(sound ~= nil and not sound.loop, `{name}: unknown or looping sound {layer.sound}`)
		local delay, speed, volume = layer.delay or 0, layer.speed or 1, layer.volume or 1
		assert(delay >= 0 and speed >= 0.25 and speed <= 4 and volume > 0 and volume <= 1, `{name}: layer range`)
		assert(flavor == nil or delay < flavor.duration, `{name}: starts after the reaction ended`)
	end
end
for _, key in { "snowmanDone", "freezerOpen", "freezerClose" } do
	assert(Sounds.cues[key] ~= nil, `{key}: cue missing`)
end
assert(Sounds.sounds.roll.loop and Sounds.sounds.wind.loop)
assert(Sounds.roll.slow < Sounds.roll.fast and Sounds.roll.slow >= 0.25 and Sounds.roll.fast <= 4)
print(`worlds_text ok: {#Texts.languages} languages, {reactions} reactions`)
