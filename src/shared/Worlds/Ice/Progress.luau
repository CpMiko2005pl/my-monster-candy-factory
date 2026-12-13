--!strict
-- Everything the ice world keeps in the save: p.worlds = { at, candyLeft, ice = State }. Pure logic, the config comes in as data.
-- State has the fields of Economy.Progress, so Economy.price / buy / collect / accrue / rebirth work on it unchanged.
local E = if script then require(script.Parent.Parent.Parent.Economy) else require("../../Economy")
export type State = E.Progress & {
	seen: number, -- bit per ice monster
	snowmen: number,
	balls: number, -- towards the next snowman
	left: number, -- os.time() of the last exit, 0 while the player is inside
}
export type Worlds = { at: string, candyLeft: number, ice: State }
export type Bonus = { income: number, tip: number, price: number }
local Progress = {}
Progress.candy, Progress.ice = "candy", "ice"

local function whole(v: any, high: number): boolean
	return type(v) == "number" and v >= 0 and v <= high and v % 1 == 0
end

function Progress.new(): Worlds
	return {
		at = "candy",
		candyLeft = 0,
		ice = { version = 1, coins = 0, count = 0, rebirths = 0, pile = 0, seen = 0, snowmen = 0, balls = 0, left = 0 },
	}
end

-- A save from before this world has no field at all and is valid. A damaged one is refused, so nothing overwrites it.
function Progress.valid(c: any, w: any, worlds: any): boolean
	if worlds == nil then
		return true
	end
	if
		type(worlds) ~= "table"
		or (worlds.at ~= "candy" and worlds.at ~= "ice")
		or not whole(worlds.candyLeft, 2 ^ 40)
	then
		return false
	end
	local s = worlds.ice
	return E.valid(c, s)
		and whole(s.seen, 2 ^ #w.album.species - 1)
		and whole(s.snowmen, #w.snowmen)
		and whole(s.balls, 1000)
		and whole(s.left, 2 ^ 40)
end

function Progress.unlocked(w: any, rebirths: number): boolean
	return rebirths >= w.unlock
end

-- Golden Recipes are paid for the sum of rebirths, Recipes.sync takes this number instead of p.rebirths.
function Progress.recipeRuns(p: any): number
	return p.rebirths + (if p.worlds then p.worlds.ice.rebirths else 0)
end

-- Bonuses brought from the first world stay frozen until the first ice rebirth.
function Progress.thawed(s: State): boolean
	return s.rebirths > 0
end

-- Coins per second in the ice world. `brought`: recipes x old album x old pets. `own`: friends, passes, rain, new pets.
function Progress.rate(c: any, w: any, s: State, brought: number, own: number): number
	local men = 1 + w.snowmanBonus * s.snowmen
	return E.rate(c, s) * men * Progress.pageBonus(w, s) * own * (if Progress.thawed(s) then brought else 1)
end

function Progress.pages(w: any, s: State): number
	local size, full = w.album.pageSize, 0
	for page = 0, #w.album.pages - 1 do
		if bit32.extract(s.seen, page * size, size) == 2 ^ size - 1 then
			full += 1
		end
	end
	return full
end

function Progress.pageBonus(w: any, s: State): number
	return 1 + w.album.pageBonus * Progress.pages(w, s)
end

-- Monsters that may come as a gourmet now: the second page starts with the first ice rebirth.
function Progress.visitors(w: any, s: State): number
	local open = 0
	for _, page in w.album.pages do
		if s.rebirths >= page.rebirths then
			open += w.album.pageSize
		end
	end
	return open
end

-- Returns true when this monster is new in the album.
function Progress.serve(w: any, s: State, index: number): boolean
	if index % 1 ~= 0 or index < 1 or index > Progress.visitors(w, s) or bit32.extract(s.seen, index - 1) == 1 then
		return false
	end
	s.seen += 2 ^ (index - 1)
	return true
end

-- The oven ate a ball. Returns the coins and the number of the snowman it has just finished, if any.
function Progress.feed(w: any, s: State, size: number, rate: number, pay: number?): (number, number?)
	local coins = math.floor(math.max(w.snow.payFloor, rate * w.snow.paySeconds * (pay or 1)) * math.clamp(size, 0, 1))
	s.coins = math.min(2 ^ 53 - 1, s.coins + coins)
	local nextMan = w.snowmen[s.snowmen + 1]
	if not nextMan then
		return coins, nil
	end
	s.balls += 1
	if s.balls < nextMan.balls then
		return coins, nil
	end
	s.balls = 0
	s.snowmen += 1
	return coins, s.snowmen
end

-- Walks through the freezer door. `rate` is what the factory we are going to earns per second.
-- Returns whether it worked and the coins it has made while we were gone (they land in that factory's wallet).
function Progress.travel(w: any, p: any, to: string, now: number, rate: number): (boolean, number)
	local worlds: Worlds = p.worlds
	if to == worlds.at or (to ~= "candy" and to ~= "ice") or (to == "ice" and not Progress.unlocked(w, p.rebirths)) then
		return false, 0
	end
	local left = if to == "ice" then worlds.ice.left else worlds.candyLeft
	local gone = if left > 0 then math.clamp(now - left, 0, w.away.limit) else 0
	local coins = math.floor(math.max(rate, 0) * w.away.fraction * gone)
	local target = if to == "ice" then worlds.ice else p
	target.coins = math.min(2 ^ 53 - 1, target.coins + coins)
	if to == "ice" then
		worlds.ice.left, worlds.candyLeft = 0, now
	else
		worlds.ice.left, worlds.candyLeft = now, 0
	end
	worlds.at = to
	return true, coins
end

-- The same shape as PetConfig.progress.
function Progress.hasPet(pet: any, s: State): boolean
	local have = if pet.goal == "snowmen"
		then s.snowmen
		elseif pet.goal == "rebirths" then s.rebirths
		elseif s.rebirths > 0 then pet.need
		else s.count
	return have >= pet.need
end

return Progress
