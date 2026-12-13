--!strict
-- The purchase pace of tools/balance.py (no tips, no Glutton): seconds to afford each purchase of a run.
local Pace = {}
export type Config = {
	rebirth: { incomeBonus: number, priceGrowth: number, rebirthCap: number? },
	purchases: { { kind: string, value: number, price: number } },
}
local WALK = 5

function Pace.gaps(c: Config, rebirths: number): { number }
	local gaps = {}
	rebirths = math.min(rebirths, c.rebirth.rebirthCap or math.huge)
	local add, mult, cash = 0, 1, 0
	for _, item in c.purchases do
		local rate = add * mult * (1 + c.rebirth.incomeBonus * rebirths)
		local price = item.price * c.rebirth.priceGrowth ^ rebirths
		local gap = math.max(WALK, if rate > 0 then (price - cash) / rate else 0)
		cash += rate * gap - price
		table.insert(gaps, gap)
		if item.kind == "machine" then
			add += item.value
		else
			mult *= item.value
		end
	end
	return gaps
end

-- Seconds to make `n` more purchases after `count` of them.
function Pace.span(gaps: { number }, count: number, n: number): number
	local sum = 0
	for i = count + 1, math.min(#gaps, count + n) do
		sum += gaps[i]
	end
	return sum
end

-- The most purchases after `count` that still fit into `limit` seconds (0 when even one does not).
function Pace.most(gaps: { number }, count: number, limit: number): number
	local sum, n = 0, 0
	for i = count + 1, #gaps do
		sum += gaps[i]
		if sum > limit then
			break
		end
		n += 1
	end
	return n
end
return Pace
