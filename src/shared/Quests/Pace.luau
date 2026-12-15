--!strict
-- The purchase pace of tools/balance.py (no tips, no Glutton, no clicking): seconds to afford each purchase.
local Pace = {}
export type Config = {
	rebirth: { incomeBonus: number, priceGrowth: number, rebirthCap: number? },
	purchases: { { kind: string, value: number, price: number } },
}
local WALK = 5

local cache: { [any]: { [number]: { number } } } = setmetatable({}, { __mode = "k" }) :: any

-- With machine levels (Purchases.levels) the player buys, while waiting, the level that pays back soonest
-- (within 1.5x the wait for the pad plus 20 s), up to 5 levels of it every 4 s, like tools/balance.py.
local function levelled(c: any, rebirths: number): { number }
	local r = c.levels
	local items = c.purchases
	local gain = 1 + c.rebirth.incomeBonus * rebirths
	local grow = c.rebirth.priceGrowth ^ rebirths
	local lv = table.create(#items, 1)
	local function factor(i: number, level: number): number
		local m = 1
		for _, mark in r.marks do
			if level >= mark then
				m *= 2
			end
		end
		return if items[i].kind == "machine" then (1 + r.step * (level - 1)) * m else r.gateStep * (level - 1) * m
	end
	local base, mult, pool = 0, 1, 0
	local function rate(): number
		return base * mult * (1 + pool) * gain
	end
	local gaps = {}
	local cash, clock, last, n = 0, 0, 0, 0
	while n < #items do
		local item = items[n + 1]
		local price = item.price * grow
		local now = rate()
		if cash >= price and clock - last >= WALK then
			cash -= price
			n += 1
			table.insert(gaps, clock - last)
			last = clock
			if item.kind == "machine" then
				base += item.value
			else
				mult *= item.value
			end
			continue
		end
		if now <= 0 and price > cash then
			table.insert(gaps, math.huge) -- soft lock: no income at all
			n += 1
			continue
		end
		local step = 1
		if n > 0 then
			local wait = math.max(0, (price - cash) / now)
			local best, bestPay = 0, math.huge
			for i = 1, n do
				local cap = math.max(r.per, math.min(r.max, r.per * (n - i + 1)))
				local cost = items[i].level * r.growth ^ (lv[i] - 1)
				if lv[i] < cap and cost <= cash then
					local d = factor(i, lv[i] + 1) - factor(i, lv[i])
					local more = if items[i].kind == "machine"
						then items[i].value * d * mult * (1 + pool) * gain
						else base * mult * d * gain
					local pay = if more > 0 then cost / more else math.huge
					if pay <= 1.5 * wait + 20 and pay < bestPay then
						best, bestPay = i, pay
					end
				end
			end
			if best > 0 then
				local cap = math.max(r.per, math.min(r.max, r.per * (n - best + 1)))
				for _ = 1, 5 do
					local cost = items[best].level * r.growth ^ (lv[best] - 1)
					if lv[best] >= cap or cost > cash then
						break
					end
					cash -= cost
					local d = factor(best, lv[best] + 1) - factor(best, lv[best])
					if items[best].kind == "machine" then
						base += items[best].value * d
					else
						pool += d
					end
					lv[best] += 1
				end
				step = 4
			end
		end
		cash += rate() * step
		clock += step
	end
	return gaps
end

function Pace.gaps(c: Config, rebirths: number): { number }
	rebirths = math.min(rebirths, c.rebirth.rebirthCap or math.huge)
	if (c :: any).levels then
		local row = cache[c] or {}
		cache[c] = row
		if not row[rebirths] then
			row[rebirths] = table.freeze(levelled(c, rebirths))
		end
		return table.clone(row[rebirths])
	end
	local gaps = {}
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
