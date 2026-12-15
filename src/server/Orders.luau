--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local Gourmet = require(shared.Features.Gourmet)
local Album = require(shared.Features.Album)
local species = require(shared.MonsterSpecies).list
local config = require(shared.Purchases)
local services = require(script.Parent.Services)
local live, analytics = services.live, services.analytics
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
	local roll = math.random()
	local order = live.schedule(old, Gourmet.tick(old, now, roll, math.random(), machines), now, roll)
	if order.nextAt ~= old.nextAt then
		order.nextAt = now + math.max(order.expires - now, (order.nextAt - now) * e.effects.orderMult)
	end
	e.order = order
	if old.flavor ~= "" then
		analytics.order(player, "missed")
		Net.send(player, "GourmetResult", old.id, false, 0)
	end
	if order.flavor ~= "" then
		analytics.order(player, "offered")
		-- A new face first: the gourmet is a species the album still lacks, page by page.
		local open = Album.missing(e.session.data.album or Album.new())
		e.species = if #open > 0 then open[math.random(#open)] else math.random(#species)
		Net.send(player, "GourmetOrder", {
			id = order.id,
			species = e.species,
			flavor = order.flavor,
			expiresAt = workspace:GetServerTimeNow() + order.expires - now,
		})
	end
end
function Orders.serve(player: Player, e: any, id: number): boolean
	local p = e.session.data
	local nextOrder, coins = Gourmet.serve(e.order, time(), id, live.tipRate(e.rate) * e.effects.tipMult)
	if coins == 0 then
		return false
	end
	e.order = nextOrder
	p.coins += coins
	analytics.order(player, "served")
	analytics.earn(player, "tip", coins, p.coins)
	local album = Album.serve(p.album, species[e.species].id)
	if album ~= p.album then
		p.album = album
		Net.send(player, "Notice", "monster", e.species)
	end
	Net.send(player, "GourmetResult", id, true, coins)
	return true
end
return Orders
