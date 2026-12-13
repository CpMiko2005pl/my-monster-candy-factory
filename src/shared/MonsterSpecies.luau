--!strict
-- Album species. body: round | tall | wide | small | stack. eyes: 1-3. detail: the silhouette feature.

export type Species = {
	id: string,
	name: string,
	page: number,
	slot: number,
	body: string,
	eyes: number,
	detail: string,
	bodyColor: string,
	bellyColor: string,
	accentColor: string,
}

local function species(
	id: string,
	name: string,
	page: number,
	slot: number,
	body: string,
	eyes: number,
	detail: string,
	bodyColor: string,
	bellyColor: string,
	accentColor: string
): Species
	return table.freeze({
		id = id,
		name = name,
		page = page,
		slot = slot,
		body = body,
		eyes = eyes,
		detail = detail,
		bodyColor = bodyColor,
		bellyColor = bellyColor,
		accentColor = accentColor,
	})
end

return table.freeze({
	pages = table.freeze({ "Candy Meadow", "Sour Swamp", "Spicy Peaks", "Starry Sky" }),
	list = table.freeze({
		species("gumball", "Gumball", 1, 1, "round", 2, "tuft", "#FF6FB5", "#FFF1DC", "#965AEB"),
		species("nibbles", "Nibbles", 1, 2, "small", 2, "ears_round", "#5FE3B4", "#FFF1DC", "#FF9BC8"),
		species("hopsy", "Hopsy", 1, 3, "tall", 2, "ears_bunny", "#C7A2FF", "#FFF1DC", "#FF9BC8"),
		species("sprig", "Sprig", 1, 4, "round", 1, "sprout", "#8FD95B", "#FFF1DC", "#3FAF5F"),
		species("mallow", "Mallow", 1, 5, "round", 2, "fluffy", "#FFF1DC", "#FFD3E6", "#FFFFFF"),
		species("bonbon", "Bonbon", 1, 6, "wide", 2, "bow", "#FF8FA3", "#FFF1DC", "#965AEB"),

		species("croaky", "Croaky", 2, 1, "wide", 2, "eyestalks", "#B7EA50", "#F2FFC8", "#8CC63F"),
		species("zest", "Zest", 2, 2, "round", 3, "crest", "#FFD34D", "#FFF1DC", "#FF8F46"),
		species("bogsy", "Bogsy", 2, 3, "stack", 2, "mushroom", "#F4E2C6", "#FFF8EC", "#FF504B"),
		species("slurp", "Slurp", 2, 4, "small", 1, "tentacles", "#965AEB", "#C7A2FF", "#7A45D6"),
		species("tangle", "Tangle", 2, 5, "tall", 2, "antennae", "#3CCFC0", "#DDFBF4", "#FFD34D"),
		species("gulp", "Gulp", 2, 6, "wide", 2, "fins", "#55CDFF", "#E3F6FF", "#FF8F46"),

		species("ember", "Ember", 3, 1, "round", 2, "flame", "#FF6A3D", "#FFD9A8", "#FFD34D"),
		species("grumble", "Grumble", 3, 2, "wide", 3, "tusks", "#7A5AC8", "#D9C8FF", "#FFF1DC"),
		species("prickle", "Prickle", 3, 3, "round", 2, "spikes", "#FF504B", "#FFD3C9", "#FFD34D"),
		species("rocky", "Rocky", 3, 4, "stack", 2, "horns", "#5B4B9A", "#C7A2FF", "#FFF1DC"),
		species("stilts", "Stilts", 3, 5, "small", 2, "legs", "#FF8F46", "#FFF1DC", "#2A2350"),
		species("batty", "Batty", 3, 6, "round", 1, "wings", "#6B3FA0", "#C7A2FF", "#2A2350"),

		species("cosmo", "Cosmo", 4, 1, "round", 1, "dome", "#5FE3B4", "#E0FFF4", "#BDEBFF"),
		species("orbit", "Orbit", 4, 2, "tall", 3, "orbit", "#4B3A9E", "#A99BFF", "#FFD34D"),
		species("twinkle", "Twinkle", 4, 3, "small", 2, "unihorn", "#FF9BD2", "#FFF1DC", "#FFD34D"),
		species("comet", "Comet", 4, 4, "wide", 2, "tail", "#55CDFF", "#E3F6FF", "#FFD34D"),
		species("nova", "Nova", 4, 5, "stack", 2, "ears_cat", "#965AEB", "#E3D4FF", "#FF6FB5"),
		species("lunar", "Lunar", 4, 6, "tall", 2, "antlers", "#3D3580", "#A99BFF", "#FFF1DC"),
	}),
})
