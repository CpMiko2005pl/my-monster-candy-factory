--!strict
-- Reaction timing per flavor, in seconds. peak: the most exaggerated moment, for previews.

export type Flavor = { id: string, candy: string, duration: number, peak: number }

local function flavor(id: string, candy: string, duration: number, peak: number): Flavor
	return table.freeze({ id = id, candy = candy, duration = duration, peak = peak })
end

local list = table.freeze({
	flavor("strawberry", "#FF6FB5", 2.2, 1.1),
	flavor("lime", "#B7EA50", 2.4, 1.35),
	flavor("chili", "#FF504B", 2.6, 1.55),
	flavor("fizzy", "#55CDFF", 3.0, 1.85),
	flavor("mint", "#5FE3B4", 2.8, 1.6),
	flavor("jelly", "#FF8F46", 2.3, 1.31),
	flavor("thunder", "#FFD34D", 2.5, 1.2),
	flavor("galaxy", "#965AEB", 2.9, 1.95),
})

local byId: { [string]: Flavor } = {}
for _, f in list do
	byId[f.id] = f
end

return table.freeze({ list = list, byId = table.freeze(byId) })
