--!strict
-- The gourmet brings species the album still lacks, lowest page first, so 24 serves fill the album.
local Harness = require("./abuse_harness")
local Album = require("../src/shared/Features/Album")
local list = require("../src/shared/MonsterSpecies").list
local F = require("../src/shared/FeatureConfig")

-- Pure rule.
local s = Album.new()
local first = Album.missing(s)
assert(#first == F.pageSize, "an empty album must offer the whole first page")
for _, i in first do
	assert(list[i].page == 1, "an empty album offered a later page")
end
for _, i in first do
	s = Album.serve(s, list[i].id)
end
assert(Album.multiplier(s) == 1 + F.pageBonus, "first page not full")
for _, i in Album.missing(s) do
	assert(list[i].page == 2, "after page 1 the next page must be 2")
end

-- Through the real server: 24 served gourmets are 24 different species and 4 full pages.
local world = Harness.new()
local player = world.join(1)
world.buy(player, 4)
local p = world.progress(player)
local function nextOrder(): any
	local had = #world.messages(player, "GourmetOrder")
	for _ = 1, 400 do
		world.stand(player, world.away())
		world.tick(1)
		local orders = world.messages(player, "GourmetOrder")
		if #orders > had then
			return orders[#orders][1]
		end
	end
	error("no gourmet order within 400 s")
end
local seen: { [number]: boolean } = {}
for n = 1, #list do
	local order = nextOrder()
	assert(not seen[order.species], `gourmet {n} repeated species {order.species}`)
	seen[order.species] = true
	world.clock += 1
	local coins = p.coins
	world.fire(player, "ServeGourmet", order.id)
	assert(p.coins > coins, `gourmet {n} was not served`)
	p = world.progress(player)
end
assert(p.album.mask == 2 ^ #list - 1, "album not full after 24 serves")
assert(Album.multiplier(p.album) == 1 + 4 * F.pageBonus, "album does not count 4 full pages")
assert(#Album.missing(p.album) == 0, "a full album still reports missing species")
local again = nextOrder()
assert(again.species >= 1 and again.species <= #list, "full album: gourmet species out of range")
print("album_order: ok")
