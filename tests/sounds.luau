--!strict
local fs = require("@lune/fs")
local catalog = require("../src/shared/SoundCatalog")

local assets = fs.readFile("ASSETS.md")
local fxCode = fs.readFile("src/client/Fx/init.luau")
local seen: { [number]: string } = {}
local used: { [string]: boolean } = {}

for key, sound in catalog.sounds do
	assert(sound.id > 0 and sound.id % 1 == 0, `{key}: id must be a positive integer`)
	assert(not seen[sound.id], `{key}: same id as {seen[sound.id]}`)
	seen[sound.id] = key
	assert(sound.bus == "effects" or sound.bus == "music", `{key}: unknown bus`)
	assert(sound.volume > 0 and sound.volume <= 1, `{key}: volume must be in (0, 1]`)
	assert(sound.author == "Roblox", `{key}: only sounds from the official Roblox account are allowed`)
	assert(#sound.name > 0, `{key}: name missing`)
	assert(string.find(assets, tostring(sound.id), 1, true), `{key}: id {sound.id} is not listed in ASSETS.md`)
	assert((sound.loop == true) == (key == "music" or key == "work"), `{key}: only music and work loop`)
end
assert(catalog.sounds.music.bus == "music", "music must use the music bus")

local cues = table.clone(catalog.cues)
cues.burp = require("../src/client/Fx/Burp")
assert(cues.burp[1].delay == 1 and #cues.burp <= catalog.limits.mobile.voices)
for name, layers in cues do
	assert(#layers > 0, `{name}: empty cue`)
	for _, layer in layers do
		local sound = catalog.sounds[layer.sound]
		assert(sound, `{name}: unknown sound {layer.sound}`)
		assert(sound.bus == "effects" and not sound.loop, `{name}: cues play one-shot effects only`)
		used[layer.sound] = true
		assert((layer.delay or 0) >= 0 and (layer.delay or 0) < 3, `{name}: delay out of range`)
		local speed = layer.speed or 1
		assert(speed >= 0.25 and speed <= 4, `{name}: speed out of range`)
		local volume = layer.volume or 1
		assert(volume > 0 and volume <= 1, `{name}: volume out of range`)
	end
end
for key, sound in catalog.sounds do
	assert(used[key] or sound.loop, `{key}: not used by any cue`)
end
for name in string.gmatch(fxCode, 'cue%("([%w_]+)"') do
	assert(cues[name], `Fx asks for a cue that does not exist: {name}`)
end
for name in string.gmatch(fxCode, 'cue%(if %w+ then "([%w_]+)" else "([%w_]+)"') do
	assert(cues[name], `Fx asks for a cue that does not exist: {name}`)
end

local d, m = catalog.limits.desktop, catalog.limits.mobile
for key, value in d do
	assert(m[key] > 0 and m[key] <= value, `mobile limit {key} must be positive and not above desktop`)
end
assert(#catalog.coinsPerTier == 5, "five coin tiers")
for i = 2, 5 do
	assert(catalog.coinsPerTier[i] > catalog.coinsPerTier[i - 1], "coin tiers must grow")
end
assert(catalog.coinsPerTier[5] <= d.coins, "the biggest tier must fit the desktop coin budget")
assert(catalog.richShare > 0 and catalog.richShare < 1, "richShare is a fraction")
assert(catalog.comboMax > 1 and catalog.comboStep > 0 and catalog.comboWindow > 0, "combo settings")
assert(catalog.workRange > 0, "workRange")
print(`sounds: cues ok`)
