--!strict
-- Ownership is always worked out from saved progress, so it cannot drift, be forged or be lost.
-- Only the choice is stored, in p.pets = { chosen = id | "none" }.
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local C = if shared then require(shared.PetConfig) else require("../../shared/PetConfig")
local F = if shared then require(shared.FeatureConfig) else require("../../shared/FeatureConfig")

local Logic = {}
local MAX_ID = 24

function Logic.new(): any
	return { chosen = C.first }
end

-- A missing field is an old save. An unknown pet is kept but not shown, so a config change never locks a player out.
function Logic.valid(state: any): boolean
	return state == nil or (type(state) == "table" and type(state.chosen) == "string" and #state.chosen <= MAX_ID)
end

function Logic.request(...: any): boolean
	local id = ...
	return select("#", ...) == 1 and type(id) == "string" and (id == C.none or C.byId[id] ~= nil)
end

function Logic.pages(p: any): number
	local mask = if type(p.album) == "table" then p.album.mask else 0
	local full = 0
	for first = 0, F.speciesCount - 1, F.pageSize do
		if bit32.extract(mask, first, F.pageSize) == 2 ^ F.pageSize - 1 then
			full += 1
		end
	end
	return full
end

function Logic.owned(p: any): number
	return C.mask(p.count, p.rebirths, Logic.pages(p))
end

function Logic.multiplier(p: any): number
	return 1 + C.bonus * C.count(Logic.owned(p))
end

function Logic.active(p: any): string
	local chosen = if p.pets then p.pets.chosen else C.first
	return if C.has(Logic.owned(p), chosen) then chosen else C.none
end

function Logic.choose(p: any, id: any): boolean
	if not Logic.request(id) or (id ~= C.none and not C.has(Logic.owned(p), id)) then
		return false
	end
	p.pets = { chosen = id }
	return true
end

return Logic
