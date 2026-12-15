--!strict
local Levels = if script then require(script.Parent.Levels) else require("./Levels")
local Economy = {}
local MAX_INTEGER = 2 ^ 53 - 1
export type Progress = {
	version: number,
	coins: number,
	count: number,
	rebirths: number,
	pile: number,
	levels: { [string]: number }?,
	ahead: { [string]: boolean }?,
}
export type Config = {
	rebirth: { incomeBonus: number, priceGrowth: number, rebirthCap: number? },
	purchases: { { id: string, kind: string, value: number, price: number } },
}

function Economy.new(): Progress
	return { version = 1, coins = 0, count = 0, rebirths = 0, pile = 0 }
end

function Economy.valid(c: Config, p: any): boolean
	if type(p) ~= "table" or p.version ~= 1 then
		return false
	end
	for _, key in { "coins", "pile", "count", "rebirths" } do
		local v = p[key]
		if type(v) ~= "number" or not (v >= 0 and v <= MAX_INTEGER) then
			return false
		end
	end
	return p.count % 1 == 0
		and p.count <= #c.purchases
		and p.rebirths % 1 == 0
		and p.coins % 1 == 0
		and Levels.valid(c, p.levels)
		and Levels.validAhead(c, p.count, p.ahead)
end

-- Rebirths past the cap are still counted (Golden Recipes, badges) but stop raising income and prices.
function Economy.effective(c: Config, rebirths: number): number
	return math.min(rebirths, c.rebirth.rebirthCap or math.huge)
end

function Economy.rate(c: Config, p: Progress): number
	return Levels.rate(c, p) * (1 + c.rebirth.incomeBonus * Economy.effective(c, p.rebirths))
end

function Economy.accrue(p: Progress, rate: number, seconds: number)
	p.pile = math.min(MAX_INTEGER, p.pile + rate * math.max(seconds, 0))
end

function Economy.collect(p: Progress): number
	local amount = math.min(math.floor(p.pile), MAX_INTEGER - p.coins)
	p.pile -= amount
	p.coins += amount
	return amount
end

function Economy.price(c: Config, p: Progress, discount: number?): number
	return Economy.priceAt(c, p, p.count + 1, discount)
end

function Economy.priceAt(c: Config, p: Progress, index: number, discount: number?): number
	local item = c.purchases[index]
	if not item or item.price == 0 then
		return 0
	end
	return math.ceil(math.ceil(item.price * c.rebirth.priceGrowth ^ Economy.effective(c, p.rebirths)) * (discount or 1))
end

-- Buys the next item, or (with `levels.ahead`) one of the few after it, which then waits in p.ahead.
function Economy.buy(c: Config, p: Progress, id: string, discount: number?): boolean
	local index = nil
	for _, i in Levels.offers(c, p) do
		if c.purchases[i].id == id then
			index = i
		end
	end
	if not index then
		return false
	end
	local cost = Economy.priceAt(c, p, index, discount)
	if not Economy.valid(c, p) or p.coins < cost then
		return false
	end
	p.coins -= cost
	-- p.ahead is replaced, never edited in place: Session.save keeps a shallow copy of the profile.
	local ahead = table.clone(p.ahead or {})
	if index == p.count + 1 then
		p.count += 1
		while c.purchases[p.count + 1] and ahead[c.purchases[p.count + 1].id] do
			ahead[c.purchases[p.count + 1].id] = nil
			p.count += 1
		end
	else
		ahead[id] = true
	end
	p.ahead = if next(ahead) then ahead else nil
	return true
end

function Economy.rebirth(c: Config, p: Progress): boolean
	if p.count ~= #c.purchases then
		return false
	end
	p.coins, p.pile, p.count = 0, 0, 0
	p.levels, p.ahead = nil, nil
	p.rebirths += 1
	return true
end
return Economy
