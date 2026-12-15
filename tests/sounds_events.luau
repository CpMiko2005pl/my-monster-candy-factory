--!strict
-- Every deed from docs/AKCJA.md has its own sound, hooked with one call in the owning module.
-- Fx and Audio cannot run in Lune, so this pins the catalog cues and the exact hook lines as text.
local fs = require("@lune/fs")
local catalog = require("../src/shared/SoundCatalog")

local fx = fs.readFile("src/client/Fx/init.luau")
local audio = fs.readFile("src/client/Fx/Audio.luau")

local events: { { string } } = {
	-- event, cue in SoundCatalog, hook file, hook text (already wired before the Action plan: file is Fx itself)
	{ "machine tap and combo pitch", "pop", "src/client/Clicks/init.luau", "Fx.tap(Logic.pitch(step))" },
	{ "Sugar Frenzy start", "feverStart", "src/client/Clicks/init.luau", "Fx.fever(true)" },
	{ "Sugar Frenzy end", "feverEnd", "src/client/Clicks/init.luau", "Fx.fever(false)" },
	{ "level up +1, +10 and MAX", "levelUp", "src/client/Levels/init.luau", "Fx.levelUp(amount)" },
	{ "level mark 10/25/50/100", "mark", "src/client/Levels/init.luau", "Fx.mark()" },
	{ "mission done", "mission", "src/client/Missions/init.luau", "Fx.mission(big)" },
	{ "every fifth mission", "missionBig", "src/client/Missions/init.luau", "index % Chain.giftEvery == 0" },
	{ "surprise arrives", "surprise", "src/client/Surprises/init.luau", 'Fx.surprise(kind, "start")' },
	{ "surprise hit", "hit", "src/client/Surprises/init.luau", 'Fx.surprise(kind, "hit")' },
	{ "balloon burst", "balloonPop", "src/client/Surprises/init.luau", 'Fx.surprise(kind, "burst")' },
	{ "meteor burst", "meteorBurst", "src/client/Fx/init.luau", '"meteorBurst"' },
	{ "golden gourmet caught", "gourmetGold", "src/client/Fx/init.luau", '"gourmetGold"' },
	{ "pinata burst", "pinataBurst", "src/client/Fx/init.luau", '"pinataBurst"' },
	{ "free belt unlocked", "belt", "src/client/Levels/init.luau", "Fx.belt()" },
	{ "purchase", "pop", "src/client/App/Guidance.luau", "Fx.purchase(item)" },
	{ "rich purchase", "rich", "src/client/Fx/init.luau", 'cue(if rich then "rich" else "pop")' },
	{ "collect the pile", "coin", "src/client/App/Guidance.luau", "Fx.collect(pile.Position" },
	{ "rebirth", "rebirth", "src/client/App/Interface.luau", "Fx.rebirth(plot)" },
	{ "interface click", "click", "src/client/App/Interface.luau", "click = Fx.click" },
	{ "server rain and the giant", "event", "src/client/App/Interface.luau", "Fx.serverEvent()" },
}

local function signature(layers: any): string
	local parts = {}
	for _, layer in layers do
		table.insert(parts, `{layer.sound}@{layer.speed or 1}x{layer.volume or 1}+{layer.delay or 0}`)
	end
	return table.concat(parts, ",")
end

local seen: { [string]: string } = {}
for _, row in events do
	local event, cueName, file, hook = row[1], row[2], row[3], row[4]
	local layers = (catalog.cues :: any)[cueName]
	assert(layers, `{event}: cue {cueName} is missing from SoundCatalog`)
	local code = fs.readFile(file)
	assert(string.find(code, hook, 1, true), `{event}: hook {hook} not found in {file}`)
	-- Two different deeds must not share the exact same pattern, or children cannot tell them apart by ear.
	local sig = cueName .. "=" .. signature(layers)
	local earlier = seen[signature(layers)]
	if earlier and earlier ~= cueName then
		error(`{event}: cue {cueName} sounds exactly like {earlier} ({sig})`)
	end
	seen[signature(layers)] = cueName
end

for _, cueName in { "levelUpMany", "levelMax" } do
	assert(catalog.cues[cueName], `cue {cueName} is missing from SoundCatalog`)
end
for _, fn in
	{
		"function Fx.fever(",
		"function Fx.levelUp(",
		"function Fx.mark(",
		"function Fx.mission(",
		"function Fx.surprise(",
		"function Fx.belt(",
	}
do
	assert(string.find(fx, fn, 1, true), `Fx is missing {fn}`)
end
assert(string.find(fx, "catalog.tapJitter", 1, true), "Fx.tap must detune every tap")
assert(string.find(fx, "catalog.tapMinGap", 1, true), "Fx.tap must collapse taps above a human rate")
assert(string.find(audio, "function Audio.setMusicSpeed(", 1, true), "Audio must retune the one music player")
assert(string.find(audio, "function Audio.report(", 1, true), "Audio must report loading for Studio checks")
assert(not string.find(audio, "musicPlayer2", 1, true), "there is only one music player")
print(`sounds_events: {#events} events ok`)
