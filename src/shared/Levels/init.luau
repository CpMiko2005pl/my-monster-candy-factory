--!strict
-- Machine and gate levels (docs/POZIOMY.md). Pure logic shared by the server, the client and the tests.
-- A missing `levels` block in the config (the ice world) means every item stays at level 1, as before.
local Levels = {}
local MAX_INTEGER = 2 ^ 53 - 1

export type Rules = {
	max: number,
	per: number,
	growth: number,
	step: number,
	gateStep: number,
	marks: { number },
	beltAt: number?,
	ahead: number?,
}

local function rules(c: any): Rules?
	return c.levels
end

-- Stored level of an item, 1 when the profile has none.
function Levels.get(p: any, id: string): number
	local l = p.levels and p.levels[id]
	return if type(l) == "number" then l else 1
end

-- How many milestone doublings a level has reached.
function Levels.marks(c: any, level: number): number
	local r = rules(c)
	local n = 0
	if r then
		for _, m in r.marks do
			if level >= m then
				n += 1
			end
		end
	end
	return n
end

-- Income factor of a machine (1 at level 1).
function Levels.machine(c: any, level: number): number
	local r = rules(c)
	if not r then
		return 1
	end
	return (1 + r.step * (level - 1)) * 2 ^ Levels.marks(c, level)
end

-- Share a gate adds to the common gate bonus (0 at level 1).
function Levels.gate(c: any, level: number): number
	local r = rules(c)
	if not r then
		return 0
	end
	return r.gateStep * (level - 1) * 2 ^ Levels.marks(c, level)
end

-- Bought: part of the bought prefix, or bought early from one of the extra pads (p.ahead).
function Levels.owned(c: any, p: any, index: number): boolean
	local item = c.purchases[index]
	return item ~= nil and (index <= p.count or (p.ahead ~= nil and p.ahead[item.id] == true))
end

-- Indexes on sale now: the next item and up to `ahead` items after it that are not bought yet.
function Levels.offers(c: any, p: any): { number }
	local r = rules(c)
	local list = {}
	for i = p.count + 1, math.min(#c.purchases, p.count + 1 + (if r and r.ahead then r.ahead else 0)) do
		if not Levels.owned(c, p, i) then
			table.insert(list, i)
		end
	end
	return list
end

-- Each factory purchase unlocks `per` more levels for every older item: the newest item stops at `per`.
-- Pass the progress instead of the count to include items bought early (they stop at `per`).
function Levels.cap(c: any, count: number | any, index: number): number
	local r = rules(c)
	local n = if type(count) == "number" then count else count.count
	if not r or index < 1 or (index > n and (type(count) == "number" or not Levels.owned(c, count, index))) then
		return 1
	end
	return math.clamp(r.per * (n - index + 1), math.min(r.per, r.max), r.max)
end

function Levels.index(c: any, id: any): number?
	if type(id) ~= "string" then
		return nil
	end
	for i, item in c.purchases do
		if item.id == id then
			return i
		end
	end
	return nil
end

-- Price of the next level of the item at `index`. Rebirths raise it like purchase prices.
function Levels.cost(c: any, p: any, index: number, discount: number?): number
	local r = rules(c)
	local item = c.purchases[index]
	if not r or not item or not item.level then
		return math.huge
	end
	local level = Levels.get(p, item.id)
	local rebirths = math.min(p.rebirths, c.rebirth.rebirthCap or math.huge)
	local raw = math.ceil(item.level * r.growth ^ (level - 1) * c.rebirth.priceGrowth ^ rebirths)
	return math.ceil(raw * (discount or 1))
end

-- Total price of the next `amount` levels (stops at the cap), and how many that is.
function Levels.quote(c: any, p: any, index: number, amount: number, discount: number?): (number, number)
	local item = c.purchases[index]
	if not item or not Levels.owned(c, p, index) then
		return 0, 0
	end
	local level = Levels.get(p, item.id)
	local cap = Levels.cap(c, p, index)
	local probe = { rebirths = p.rebirths, levels = { [item.id] = level } }
	local total, n = 0, 0
	while n < amount and level + n < cap do
		probe.levels[item.id] = level + n
		total += Levels.cost(c, probe, index, discount)
		n += 1
	end
	return total, n
end

-- Buys up to `amount` levels (-1: as many as the coins and the cap allow). Returns how many were bought.
-- p.levels is replaced, never edited in place: Session.save keeps a shallow copy of the profile.
function Levels.buy(c: any, p: any, id: any, amount: number, discount: number?): number
	local index = Levels.index(c, id)
	if not index or not Levels.owned(c, p, index) or not rules(c) then
		return 0
	end
	local want = if amount == -1 then math.huge else amount
	local level = Levels.get(p, id)
	local cap = Levels.cap(c, p, index)
	local bought = 0
	local levels = table.clone(p.levels or {})
	local probe = { rebirths = p.rebirths, levels = levels }
	while bought < want and level < cap do
		levels[id] = level
		local cost = Levels.cost(c, probe, index, discount)
		if p.coins < cost then
			break
		end
		p.coins -= cost
		level += 1
		bought += 1
	end
	if bought > 0 then
		levels[id] = level
		p.levels = levels
	end
	return bought
end

-- Income of everything bought so far, before rebirth and other bonuses.
function Levels.rate(c: any, p: any): number
	local base, mul, pool = 0, 1, 0
	for i = 1, #c.purchases do
		if not Levels.owned(c, p, i) then
			continue
		end
		local item = c.purchases[i]
		local level = Levels.get(p, item.id)
		if item.kind == "machine" then
			base += item.value * Levels.machine(c, level)
		else
			mul *= item.value
			pool += Levels.gate(c, level)
		end
	end
	return base * mul * (1 + pool)
end

-- From this many purchases (or after the first rebirth) income goes to the wallet without walking to the pile.
function Levels.belt(c: any, p: any): boolean
	local r = rules(c)
	return r ~= nil and r.beltAt ~= nil and (p.count >= r.beltAt or p.rebirths > 0)
end

-- Items bought early: only ids after the bought prefix, each `true`.
function Levels.validAhead(c: any, count: number, ahead: any): boolean
	if ahead == nil then
		return true
	end
	if type(ahead) ~= "table" or getmetatable(ahead) ~= nil then
		return false
	end
	for id, flag in ahead do
		local index = Levels.index(c, id)
		if flag ~= true or not index or index <= count + 1 then
			return false
		end
	end
	return true
end

function Levels.valid(c: any, levels: any): boolean
	if levels == nil then
		return true
	end
	if type(levels) ~= "table" or getmetatable(levels) ~= nil then
		return false
	end
	local r = rules(c)
	local max = if r then r.max else 1
	for id, level in levels do
		if
			not Levels.index(c, id)
			or type(level) ~= "number"
			or level % 1 ~= 0
			or level < 1
			or level > max
			or level > MAX_INTEGER
		then
			return false
		end
	end
	return true
end

return Levels
