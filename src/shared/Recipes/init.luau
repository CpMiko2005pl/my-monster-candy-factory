--!strict
-- Golden Recipes: permanent upgrades bought with recipes earned by rebirths. Pure logic, every call returns a new state.
local Recipes = {}
local MAX_GRANTED = 100000
local MAX_DAY = 1e7
export type Effect = { name: string, base: number, values: { number } }
export type Upgrade = {
	id: string,
	branch: string,
	name: { en: string, pl: string },
	info: { en: string, pl: string },
	unit: string,
	shown: { number },
	costs: { number },
	effects: { Effect },
}
export type Config = {
	grant: { base: number, every: number, cap: number },
	refundDaySeconds: number,
	mastery: { after: number, perRebirth: number, cap: number },
	branches: { { id: string, name: { en: string, pl: string } } },
	upgrades: { Upgrade },
}
export type State = { version: number, granted: number, refundDay: number, levels: { [string]: number } }
export type Effects = { [string]: number }

local function find(c: Config, id: any): Upgrade?
	for _, u in c.upgrades do
		if u.id == id then
			return u
		end
	end
	return nil
end

local function whole(v: any, low: number, high: number): boolean
	return type(v) == "number" and v >= low and v <= high and v % 1 == 0
end

function Recipes.new(): State
	return { version = 1, granted = 0, refundDay = 0, levels = {} }
end

-- Recipes paid for the n-th rebirth (n >= 1): rises by one every `every` rebirths up to `cap`.
function Recipes.grant(c: Config, n: number): number
	local g = c.grant
	return math.min(g.cap, g.base + math.floor((n - 1) / g.every))
end

function Recipes.earned(c: Config, granted: number): number
	local total = 0
	for n = 1, granted do
		total += Recipes.grant(c, n)
	end
	return total
end

function Recipes.spent(c: Config, s: State): number
	local total = 0
	for id, level in s.levels do
		local u = find(c, id)
		if u then
			for i = 1, level do
				total += u.costs[i] or 0
			end
		end
	end
	return total
end

function Recipes.available(c: Config, s: State): number
	return Recipes.earned(c, s.granted) - Recipes.spent(c, s)
end

function Recipes.level(s: State, id: string): number
	return s.levels[id] or 0
end

function Recipes.valid(c: Config, s: any): boolean
	if type(s) ~= "table" or s.version ~= 1 or type(s.levels) ~= "table" then
		return false
	end
	if not whole(s.granted, 0, MAX_GRANTED) or not whole(s.refundDay, 0, MAX_DAY) then
		return false
	end
	for id, level in s.levels do
		local u = find(c, id)
		if not u or not whole(level, 1, #u.costs) then
			return false
		end
	end
	return Recipes.available(c, s :: State) >= 0
end

-- Credits recipes for rebirths not paid yet. Safe to call as often as you like.
function Recipes.sync(c: Config, s: State, rebirths: number): (State, number)
	if not whole(rebirths, 0, MAX_GRANTED) or rebirths <= s.granted then
		return s, 0
	end
	local gained = Recipes.earned(c, rebirths) - Recipes.earned(c, s.granted)
	return { version = 1, granted = rebirths, refundDay = s.refundDay, levels = s.levels }, gained
end

-- Old saves without the field (nil) and damaged ones start empty. Returns the state and recipes just credited.
function Recipes.load(c: Config, raw: any, rebirths: number): (State, number)
	local s = if Recipes.valid(c, raw) then raw :: State else Recipes.new()
	return Recipes.sync(c, s, rebirths)
end

function Recipes.cost(c: Config, s: State, id: string): number?
	local u = find(c, id)
	return if u then u.costs[Recipes.level(s, id) + 1] else nil
end

function Recipes.buy(c: Config, s: State, id: string): (State, boolean)
	local cost = if type(id) == "string" then Recipes.cost(c, s, id) else nil
	if not cost or cost > Recipes.available(c, s) then
		return s, false
	end
	local levels = table.clone(s.levels)
	levels[id] = Recipes.level(s, id) + 1
	return { version = 1, granted = s.granted, refundDay = s.refundDay, levels = levels }, true
end

-- Full refund once per UTC day (now = os.time()). Returns the state and how many recipes were given back.
function Recipes.reset(c: Config, s: State, now: number): (State, number)
	local day = math.floor(now / c.refundDaySeconds)
	if not whole(now, 0, 2 ^ 40) or day <= s.refundDay or next(s.levels) == nil then
		return s, 0
	end
	return { version = 1, granted = s.granted, refundDay = day, levels = {} }, Recipes.spent(c, s)
end

function Recipes.canReset(c: Config, s: State, now: number): boolean
	return whole(now, 0, 2 ^ 40) and math.floor(now / c.refundDaySeconds) > s.refundDay and next(s.levels) ~= nil
end

function Recipes.effects(c: Config, s: State): Effects
	local result: Effects = {}
	for _, u in c.upgrades do
		local level = Recipes.level(s, u.id)
		for _, e in u.effects do
			result[e.name] = if level > 0 then e.values[level] else e.base
		end
	end
	-- Free bonus that grows with every rebirth past `after`, so late runs stay short even without spending.
	local m = c.mastery
	local income = result.incomeMult or 1
	result.incomeMult = income * (1 + math.min(m.cap, m.perRebirth * math.max(0, s.granted - m.after)))
	return result
end
return Recipes
