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
	tick = { id = 15675032796, name = "Roblox_UI_Small_Click", author = "Roblox", bus = "effects", volume = 0.5 },
	pop = { id = 15675055424, name = "Roblox_UI_Cute_Pop", author = "Roblox", bus = "effects", volume = 0.8 },
	purchase = { id = 17208380755, name = "Roblox GUI - Purchase", author = "Roblox", bus = "effects", volume = 0.7 },
	stinger = { id = 15675043410, name = "Roblox_UI_Tonal_Stinger", author = "Roblox", bus = "effects", volume = 0.7 },
	coin = { id = 127645268874265, name = "CoinTransfer_01", author = "Roblox", bus = "effects", volume = 0.7 },
	denied = { id = 17208353912, name = "Roblox GUI - Negative", author = "Roblox", bus = "effects", volume = 0.6 },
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
		volume = 0.35,
		loop = true,
	},
	work = {
		id = 16480555593,
		name = "Audio/Roblox_Pinball_Modern_Machine_Mechanics_01",
		author = "Roblox",
		bus = "effects",
		volume = 0.5,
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
})
