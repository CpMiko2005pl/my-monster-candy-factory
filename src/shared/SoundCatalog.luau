--!strict
-- Data only (no Roblox APIs), so tests/sounds.luau can read it. Sources and licences: ASSETS.md.
export type Sound = {
	id: number,
	name: string,
	author: string,
	bus: "effects" | "music",
	volume: number,
	loop: boolean?,
}
export type Layer = { sound: string, volume: number?, speed: number?, delay: number? }

local sounds: { [string]: Sound } = {
	click = { id = 15675059323, name = "Roblox_UI_Bright_Click", author = "Roblox", bus = "effects", volume = 0.6 },
	tick = { id = 15675032796, name = "Roblox_UI_Small_Click", author = "Roblox", bus = "effects", volume = 0.8 },
	pop = { id = 15675055424, name = "Roblox_UI_Cute_Pop", author = "Roblox", bus = "effects", volume = 0.7 },
	purchase = { id = 17208380755, name = "Roblox GUI - Purchase", author = "Roblox", bus = "effects", volume = 0.7 },
	stinger = { id = 15675043410, name = "Roblox_UI_Tonal_Stinger", author = "Roblox", bus = "effects", volume = 0.7 },
	coin = { id = 127645268874265, name = "CoinTransfer_01", author = "Roblox", bus = "effects", volume = 0.4 },
	denied = { id = 17208353912, name = "Roblox GUI - Negative", author = "Roblox", bus = "effects", volume = 0.8 },
	notify = {
		id = 17208361335,
		name = "Roblox GUI - Notification High",
		author = "Roblox",
		bus = "effects",
		volume = 0.6,
	},
	sweep = { id = 15675046931, name = "Roblox_UI_Sweep", author = "Roblox", bus = "effects", volume = 0.6 },
	aura = { id = 17208327798, name = "Roblox GUI - Aura", author = "Roblox", bus = "effects", volume = 0.7 },
	whoosh = { id = 15674975792, name = "Roblox_UI_Whoosh_03", author = "Roblox", bus = "effects", volume = 0.7 },
	hello = { id = 15675016548, name = "Roblox_UI_Piano_Hello", author = "Roblox", bus = "effects", volume = 0.7 },
	music = {
		id = 15675069601,
		name = "Roblox_UI_Loop_Calm_Music",
		author = "Roblox",
		bus = "music",
		volume = 0.25,
		loop = true,
	},
	work = {
		id = 9118934517,
		name = "Servo Motor 11 (SFX)",
		author = "Roblox",
		bus = "effects",
		volume = 0.9,
		loop = true,
	},
}

-- A cue is what a player action sounds like: layers played together or with a delay.
local cues: { [string]: { Layer } } = {
	click = { { sound = "click" } },
	pop = { { sound = "pop" }, { sound = "purchase", volume = 0.8, delay = 0.05 } },
	rich = {
		{ sound = "pop" },
		{ sound = "purchase", delay = 0.05 },
		{ sound = "stinger", delay = 0.18 },
		{ sound = "whoosh", volume = 0.5, speed = 1.3 },
	},
	coin = { { sound = "coin" } },
	tick = { { sound = "tick" } },
	denied = { { sound = "denied" } },
	notify = { { sound = "notify" } },
	event = { { sound = "sweep" }, { sound = "aura", volume = 0.6, delay = 0.12 } },
	rebirth = {
		{ sound = "whoosh", speed = 0.8 },
		{ sound = "aura", delay = 0.15 },
		{ sound = "stinger", speed = 0.9, delay = 0.45 },
		{ sound = "hello", delay = 0.8 },
	},
	-- Action plan (docs/AKCJA.md): every new deed has its own short pattern, built only from the sounds above.
	feverStart = {
		{ sound = "sweep", speed = 1.4 },
		{ sound = "stinger", delay = 0.08 },
		{ sound = "pop", speed = 1.5, volume = 0.9, delay = 0.16 },
	},
	feverEnd = {
		{ sound = "sweep", speed = 0.65, volume = 0.6 },
		{ sound = "tick", volume = 0.7, delay = 0.12 },
	},
	levelUp = {
		{ sound = "tick", speed = 1.1 },
		{ sound = "pop", speed = 1.25, volume = 0.85, delay = 0.05 },
	},
	levelUpMany = {
		{ sound = "tick", speed = 1.1 },
		{ sound = "pop", speed = 1.25, volume = 0.85, delay = 0.05 },
		{ sound = "pop", speed = 1.5, volume = 0.9, delay = 0.11 },
	},
	levelMax = {
		{ sound = "tick", speed = 1.1 },
		{ sound = "pop", speed = 1.25, volume = 0.85, delay = 0.05 },
		{ sound = "pop", speed = 1.5, volume = 0.9, delay = 0.11 },
		{ sound = "stinger", volume = 0.8, delay = 0.18 },
	},
	mark = {
		{ sound = "stinger" },
		{ sound = "aura", delay = 0.1 },
		{ sound = "hello", volume = 0.9, delay = 0.3 },
	},
	mission = {
		{ sound = "notify" },
		{ sound = "coin", volume = 0.8, delay = 0.1 },
	},
	missionBig = {
		{ sound = "notify" },
		{ sound = "stinger", delay = 0.08 },
		{ sound = "hello", delay = 0.25 },
		{ sound = "coin", volume = 0.9, delay = 0.4 },
	},
	surprise = {
		{ sound = "notify", volume = 0.9 },
		{ sound = "sweep", speed = 1.2, delay = 0.06 },
	},
	hit = { { sound = "tick", speed = 1.4, volume = 0.8 } },
	balloonPop = {
		{ sound = "pop", speed = 1.7 },
		{ sound = "whoosh", speed = 1.4, volume = 0.6, delay = 0.03 },
	},
	meteorBurst = {
		{ sound = "whoosh", speed = 0.6 },
		{ sound = "pop", speed = 0.55, delay = 0.08 },
	},
	gourmetGold = {
		{ sound = "hello", speed = 1.2 },
		{ sound = "aura", speed = 1.3, volume = 0.7, delay = 0.1 },
	},
	pinataBurst = {
		{ sound = "pop", speed = 0.9 },
		{ sound = "stinger", volume = 0.8, delay = 0.07 },
		{ sound = "tick", speed = 1.3, volume = 0.7, delay = 0.2 },
		{ sound = "tick", speed = 1.55, volume = 0.7, delay = 0.3 },
	},
	-- Stars, trading and neighbors (same sounds as above, new patterns); all rate limited in minGap.
	starLand = {
		{ sound = "tick", speed = 1.5, volume = 0.7 },
		{ sound = "coin", speed = 1.6, volume = 0.5, delay = 0.03 },
	},
	starBuy = {
		{ sound = "purchase", volume = 0.9 },
		{ sound = "coin", speed = 1.3, volume = 0.8, delay = 0.08 },
		{ sound = "stinger", speed = 1.3, volume = 0.5, delay = 0.2 },
	},
	invite = { { sound = "notify", speed = 1.15 }, { sound = "notify", speed = 1.45, volume = 0.8, delay = 0.18 } },
	tradeDone = {
		{ sound = "stinger", speed = 1.1 },
		{ sound = "coin", delay = 0.1 },
		{ sound = "hello", volume = 0.8, delay = 0.25 },
	},
	heartSent = {
		{ sound = "pop", speed = 1.4, volume = 0.7 },
		{ sound = "tick", speed = 1.8, volume = 0.6, delay = 0.09 },
	},
	heartGot = {
		{ sound = "hello", speed = 1.5, volume = 0.6 },
		{ sound = "pop", speed = 1.6, volume = 0.6, delay = 0.12 },
	},
	firework = {
		{ sound = "whoosh", speed = 1.5, volume = 0.4 },
		{ sound = "pop", speed = 0.8, volume = 0.5, delay = 0.35 },
	},
	belt = {
		{ sound = "sweep", speed = 1.1 },
		{ sound = "coin", delay = 0.12 },
		{ sound = "stinger", volume = 0.7, delay = 0.3 },
	},
}

-- Budgets per device class: voices = sounds playing at once, parts = confetti and coins alive at once.
local limits = {
	desktop = { voices = 12, confetti = 90, coins = 24, rings = 4, work = 6 },
	mobile = { voices = 6, confetti = 36, coins = 10, rings = 2, work = 3 },
}

return table.freeze({
	sounds = sounds,
	cues = cues,
	limits = limits,
	-- Share of the most expensive purchases that get the richer effect (price rank, so no prices live in code).
	richShare = 0.34,
	-- How many coins fly for amount tiers 1 to 5 (bigger pile, more coins).
	coinsPerTier = { 3, 5, 8, 12, 16 },
	-- Coin pitch: each pickup within comboWindow seconds raises the tone by comboStep, up to comboMax.
	comboWindow = 1.6,
	comboStep = 0.07,
	comboMax = 1.9,
	-- Factory hum is audible inside workRange studs and fades out with distance.
	workRange = 90,
	-- Machine taps at up to 10/s: quiet, each a little off pitch, collapsed when they come even faster.
	tapVolume = 0.45,
	tapJitter = 0.05,
	tapMinGap = 0.05,
	-- Sugar Frenzy: the same single music player runs faster and a little louder, back to normal at the end.
	feverMusicSpeed = 1.2,
	feverMusicVolume = 1.15,
	-- Shortest pause between two plays of one rapid cue, so a held button never becomes a siren.
	minGap = {
		levelUp = 0.22,
		hit = 0.07,
		surprise = 0.2,
		starLand = 0.1,
		starBuy = 0.2,
		invite = 0.25,
		heartSent = 0.25,
		heartGot = 0.25,
		firework = 0.25,
	},
})
