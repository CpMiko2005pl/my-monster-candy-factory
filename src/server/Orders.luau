--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local Gourmet = require(shared.Features.Gourmet)
local Album = require(shared.Features.Album)
local species = require(shared.MonsterSpecies).list
local config = require(shared.Purchases)
local Net = require(script.Parent.Net)
local Orders = { new = Gourmet.new }
function Orders.tick(player: Player, e: any, now: number)
	local old = e.order
	if now < old.nextAt and (old.flavor == "" or now < old.expires) then
		return
	end
	local machines = 0
	for i = 1, e.session.data.count do
		if config.purchases[i].kind == "machine" then
			machines += 1
		end
	end
	if machines == 0 then
		return
	end
	local order = Gourmet.tick(old, now, math.random(), math.random(), machines)
	e.order = order
	if old.flavor ~= "" then
		Net.send(player, "GourmetResult", old.id, false, 0)
	end
	if order.flavor ~= "" then
		e.species = math.random(#species)
		Net.send(
			player,
			"GourmetOrder",
			{
				id = order.id,
				species = e.species,
				flavor = order.flavor,
				expiresAt = workspace:GetServerTimeNow() + order.expires - now,
			}
		)
	end
end
function Orders.serve(player: Player, e: any, id: number): boolean
	local p = e.session.data
	local nextOrder, coins = Gourmet.serve(e.order, time(), id, e.rate)
	if coins == 0 then
		return false
	end
	e.order = nextOrder
	p.coins += coins
	local album = Album.serve(p.album, species[e.species].id)
	if album ~= p.album then
		p.album = album
		Net.send(player, "Notice", "monster", e.species)
	end
	Net.send(player, "GourmetResult", id, true, coins)
	return true
end
return Orders
