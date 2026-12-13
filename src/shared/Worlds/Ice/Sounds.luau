--!strict
-- Frosty Land sounds. Data only (no Roblox APIs), same shape as SoundCatalog so Fx can merge it later.
-- Every id is a free asset of the Roblox account itself (author "Roblox"), listed with its source in ASSETS.md.
-- Nobody has heard these yet; the mapping to the actions is a guess from the asset names.
local Sounds = {}

export type Sound = {
	id: number,
	name: string,
	author: string,
	bus: "effects",
	volume: number,
	loop: boolean?,
}
export type Layer = { sound: string, volume: number?, speed: number?, delay: number? }

local function sound(id: number, name: string, volume: number, loop: boolean?): Sound
	return { id = id, name = name, author = "Roblox", bus = "effects", volume = volume, loop = loop }
end

Sounds.sounds = {
	-- Loops: the rolling ball (pitch follows its size) and the wind over the snow.
	roll = sound(16480554368, "Audio/Roblox_Pinball_Rolling_Single_Loop_01", 0.5, true),
	wind = sound(15675021174, "Roblox_UI_Loop_Air_Whooshes", 0.3, true),
	-- One-shots.
	snowmanDone = sound(17208335138, "Roblox GUI - Hello", 0.7),
	freezerOpen = sound(365549814, "FridgeOpen", 0.8),
	freezerClose = sound(365572712, "FridgeCloseShort", 0.8),
	squeak = sound(15675062723, "Roblox_UI_Whistle_Low", 0.5),
	-- One main sound per reaction, in the order of World.json flavors.
	react_snowcone = sound(12221976, "clickfast.wav", 0.7),
	react_cocoa = sound(12222152, "splat.wav", 0.7),
	react_pepper = sound(15675012262, "Roblox_UI_Whoosh_04", 0.7),
	react_icicle = sound(16480576087, "Audio/Roblox_Pinball_Ball_Plastic_Slide_04", 0.7),
	react_penguin = sound(12221952, "bfsl-minifigfoots1.mp3", 0.7),
	react_caramel = sound(12222124, "Short spring sound.wav", 0.7),
	react_aurora = sound(16480570986, "Audio/Roblox_Pinball_Bumper_Low_Bells_02", 0.6),
	react_truffle = sound(9120031442, "Thunder With Lion Roar Searing Blast Growl 3 (SFX)", 0.8),
} :: { [string]: Sound }

-- Seconds after the monster starts chewing, matching Reactions.cues (puffs and stars) in client/Worlds/Ice.
Sounds.cues = {
	snowmanDone = { { sound = "snowmanDone" } },
	freezerOpen = { { sound = "freezerOpen" } },
	freezerClose = { { sound = "freezerClose" } },
	react_snowcone = {
		{ sound = "react_snowcone", delay = 0.35 },
		{ sound = "react_snowcone", delay = 0.6, speed = 1.2 },
	},
	react_cocoa = {
		{ sound = "react_cocoa", delay = 0.5 },
		{ sound = "react_caramel", delay = 1.9, volume = 0.5, speed = 1.4 },
	},
	react_pepper = {
		{ sound = "react_pepper", delay = 1, speed = 1.5 },
		{ sound = "react_icicle", delay = 1.1, volume = 0.4 },
	},
	react_icicle = { { sound = "react_icicle", delay = 0.7 }, { sound = "react_icicle", delay = 1.95, speed = 0.8 } },
	react_penguin = {
		{ sound = "react_penguin", delay = 0.3 },
		{ sound = "react_penguin", delay = 0.9, speed = 1.15 },
		{ sound = "react_penguin", delay = 1.6, speed = 0.9 },
	},
	react_caramel = {
		{ sound = "react_caramel", delay = 0.9 },
		{ sound = "react_caramel", delay = 1.65, speed = 1.25 },
	},
	react_aurora = {
		{ sound = "react_aurora", delay = 0.3 },
		{ sound = "react_aurora", delay = 0.9, speed = 1.25 },
		{ sound = "react_aurora", delay = 1.5, speed = 1.5 },
	},
	-- A big roar, then the tiny "pii".
	react_truffle = {
		{ sound = "react_truffle", delay = 0.4 },
		{ sound = "squeak", delay = 2.2, speed = 2, volume = 0.4 },
	},
} :: { [string]: { Layer } }

-- The rolling loop speeds up with the ball: ball 0 (smallest) plays at slow, ball 1 (full size) at fast.
Sounds.roll = { slow = 0.8, fast = 1.35, silentBelow = 0.02 }

return table.freeze(Sounds)
