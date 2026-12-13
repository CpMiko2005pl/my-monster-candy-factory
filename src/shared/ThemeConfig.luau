--!strict
export type Theme = { en: string, pl: string, motif: string, effect: string, colors: { [string]: string } }
local themes: { [string]: Theme } = {
	default = {
		en = "Classic",
		pl = "Zwykły",
		motif = "Bonbon",
		effect = "Bubble",
		colors = {
			ink = "2A2350",
			shell = "965AEB",
			stripe = "FF6FB5",
			light = "FFF1DC",
			glow = "5FE3B4",
			trim = "FFCA44",
		},
	},
	haunted = {
		en = "Haunted",
		pl = "Nawiedzony",
		motif = "Ghost",
		effect = "Wisp",
		colors = {
			ink = "20152F",
			shell = "54338C",
			stripe = "FF813B",
			light = "E4FFC8",
			glow = "92FF57",
			trim = "C775FF",
		},
	},
	ice = {
		en = "Frozen",
		pl = "Lodowy",
		motif = "Crystal",
		effect = "Snow",
		colors = {
			ink = "243978",
			shell = "368DE4",
			stripe = "73DCF9",
			light = "F3FFFF",
			glow = "89FFF0",
			trim = "BBB4FF",
		},
	},
	galaxy = {
		en = "Galactic",
		pl = "Galaktyczny",
		motif = "Planet",
		effect = "Orbit",
		colors = {
			ink = "17153F",
			shell = "492799",
			stripe = "AF57FA",
			light = "FFCDF2",
			glow = "43EFFF",
			trim = "FF63B8",
		},
	},
}
return table.freeze(themes)
