--!strict
local C = if script then require(script.Parent.Parent.FeatureConfig) else require("../FeatureConfig")
local species = if script then require(script.Parent.Parent.MonsterSpecies) else require("../MonsterSpecies")
local bits: { [string]: number } = {}
for _, monster in species.list do
	bits[monster.id] = bit32.lshift(1, (monster.page - 1) * C.pageSize + monster.slot - 1)
end
local Album = {}
export type State = { mask: number }

function Album.new(): State
	return { mask = 0 }
end

function Album.valid(s: any): boolean
	return type(s) == "table"
		and type(s.mask) == "number"
		and s.mask % 1 == 0
		and s.mask >= 0
		and s.mask < 2 ^ C.speciesCount
end

function Album.serve(s: State, id: any): State
	if type(id) ~= "string" or not bits[id] then
		return s
	end
	local mask = bit32.bor(s.mask, bits[id])
	return if mask == s.mask then s else { mask = mask }
end

-- Indices into the species list still missing on the lowest unfinished page; empty when the album is full.
function Album.missing(s: State): { number }
	local open, page = {}, math.huge
	for i, monster in species.list do
		if bit32.band(s.mask, bits[monster.id]) == 0 and monster.page <= page then
			if monster.page < page then
				open, page = {}, monster.page
			end
			table.insert(open, i)
		end
	end
	return open
end

function Album.multiplier(s: State): number
	local pages = 0
	for start = 0, C.speciesCount - 1, C.pageSize do
		if bit32.extract(s.mask, start, C.pageSize) == 2 ^ C.pageSize - 1 then
			pages += 1
		end
	end
	return 1 + pages * C.pageBonus
end
return Album
