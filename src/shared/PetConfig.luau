--!strict
-- Pets: who they are, what unlocks them and how strong the bonus is. Earned by playing only, never sold.

export type Pet = {
	id: string, -- also the MonsterSpecies id it is modelled on
	name: string,
	goal: string, -- "purchases" | "pages" | "rebirths"
	need: number,
	extra: string, -- the one detail a wild monster does not have
	scale: number, -- relative to a full-size monster
}

local function pet(id: string, name: string, goal: string, need: number, extra: string, scale: number): Pet
	return table.freeze({ id = id, name = name, goal = goal, need = need, extra = extra, scale = scale })
end

-- The order is the order of bits in the owned mask and of tiles in the panel: append only.
local list: { Pet } = table.freeze({
	pet("nibbles", "Nibbles", "purchases", 5, "scarf", 0.6),
	pet("sprig", "Sprig", "pages", 1, "lollipop", 0.48),
	pet("mallow", "Mallow", "rebirths", 1, "chef", 0.47),
	pet("croaky", "Croaky", "pages", 2, "balloon", 0.46),
	pet("ember", "Ember", "rebirths", 3, "cape", 0.48),
	pet("batty", "Batty", "pages", 3, "tophat", 0.48),
	pet("cosmo", "Cosmo", "rebirths", 5, "jetpack", 0.48),
	pet("twinkle", "Twinkle", "pages", 4, "crown", 0.62),
})

local byId: { [string]: Pet } = {}
for _, p in list do
	byId[p.id] = p
end

local PetConfig = {
	bonus = 0.02,
	none = "none",
	first = "nibbles",
	list = list,
	byId = table.freeze(byId),
}

-- A new recipe needs the whole factory, so it also proves the purchases that it has just reset.
function PetConfig.progress(p: Pet, purchases: number, rebirths: number, pages: number): number
	local have = if p.goal == "pages"
		then pages
		elseif p.goal == "rebirths" then rebirths
		elseif rebirths > 0 then p.need
		else purchases
	return math.clamp(have, 0, p.need)
end

function PetConfig.mask(purchases: number, rebirths: number, pages: number): number
	local mask = 0
	for i, p in list do
		if PetConfig.progress(p, purchases, rebirths, pages) >= p.need then
			mask += 2 ^ (i - 1)
		end
	end
	return mask
end

function PetConfig.has(mask: number, id: string): boolean
	for i, p in list do
		if p.id == id then
			return bit32.extract(mask, i - 1) == 1
		end
	end
	return false
end

function PetConfig.count(mask: number): number
	local n = 0
	for i = 1, #list do
		n += bit32.extract(mask, i - 1)
	end
	return n
end

return table.freeze(PetConfig)
