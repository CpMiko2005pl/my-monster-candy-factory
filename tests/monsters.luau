--!strict
local species = require("../src/shared/MonsterSpecies")
local flavors = require("../src/client/Monsters/Flavors")

local bodies = { round = true, tall = true, wide = true, small = true, stack = true }
local hex = "^#%x%x%x%x%x%x$"

assert(table.isfrozen(species) and table.isfrozen(species.list) and table.isfrozen(species.pages))
assert(#species.list == 24, "24 species")
assert(#species.pages == 4, "4 album pages")
for _, name in species.pages do
	assert(name:match("^[%a ]+$"), "page name in English letters")
end

local ids, details, slots, perPage = {}, {}, {}, { 0, 0, 0, 0 }
for i, s in species.list do
	assert(table.isfrozen(s), s.id .. " frozen")
	assert(s.id:match("^[a-z_]+$"), "id format " .. s.id)
	assert(not ids[s.id], "duplicate id " .. s.id)
	ids[s.id] = true
	assert(s.name:match("^%u[%a ]+$"), "English name " .. s.id)
	assert(s.page >= 1 and s.page <= 4 and s.page % 1 == 0, "page " .. s.id)
	perPage[s.page] += 1
	local key = s.page * 10 + s.slot
	assert(s.slot >= 1 and s.slot <= 6 and not slots[key], "slot " .. s.id)
	slots[key] = true
	assert(i == (s.page - 1) * 6 + s.slot, "list follows album order " .. s.id)
	assert(bodies[s.body], "body " .. s.id)
	assert(s.eyes >= 1 and s.eyes <= 3 and s.eyes % 1 == 0, "eyes " .. s.id)
	assert(s.detail:match("^[a-z_]+$") and not details[s.detail], "unique silhouette detail " .. s.id)
	details[s.detail] = true
	for _, c in { s.bodyColor, s.bellyColor, s.accentColor } do
		assert(c:match(hex), "color " .. s.id)
	end
end
for page = 1, 4 do
	assert(perPage[page] == 6, "6 species on page " .. page)
end

local wanted = { "strawberry", "lime", "chili", "fizzy", "mint", "jelly", "thunder", "galaxy" }
assert(#flavors.list == #wanted, "8 flavors")
for i, id in wanted do
	local f = flavors.list[i]
	assert(f.id == id and flavors.byId[id] == f, "flavor " .. id)
	assert(f.duration >= 1.5 and f.duration <= 3, "duration 1.5-3 s " .. id)
	assert(f.peak > 0 and f.peak < f.duration, "peak inside reaction " .. id)
	assert(f.candy:match(hex), "candy color " .. id)
end
print("monsters ok")
