--!strict
local L = if script then require(game:GetService("ReplicatedStorage").Shared.Levels) else require("../../shared/Levels")
local Offers = {}

function Offers.progress(c: any, level: number)
	local last = 1
	for _, mark in c.levels.marks do
		if level < mark then
			return mark, (level - last) / (mark - last)
		end
		last = mark
	end
	return c.levels.max, 1
end

-- Simulate the same partial batch as the server. An unaffordable offer shows the first price.
function Offers.list(c: any, p: any, amount: number, discount: number, income: number)
	local rows = {}
	local best = nil
	local rate = L.rate(c, p)
	local factor = if rate > 0 and income > 0 then income / rate else 1
	for i, item in c.purchases do
		local id = item.id
		local level = p.levels[id]
		if not level then
			continue
		end
		local probe = table.clone(p)
		local n = L.buy(c, probe, id, amount, discount)
		local price = p.coins - probe.coins
		if n == 0 then
			price, n = L.quote(c, p, i, 1, discount)
			if n > 0 then
				probe.levels = table.clone(p.levels)
				probe.levels[id] = level + 1
			end
		end
		local gain = (L.rate(c, probe) - rate) * factor
		local ready = n > 0 and price <= p.coins
		local target, fraction = Offers.progress(c, level)
		local row = {
			id = id,
			index = i,
			level = level,
			price = price,
			n = n,
			gain = gain,
			ready = ready,
			target = target,
			fraction = fraction,
		}
		if ready and (not best or gain * best.price > best.gain * price) then
			best = row
		end
		table.insert(rows, row)
	end
	return rows, best
end
return Offers
