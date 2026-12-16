--!strict
-- Pure neighbor rules: the plate text, when the HUD button shows, the heart and firework
-- gates and the heart bonus. No Roblox services, so Lune tests run the real rules.
local Config = if script then require(script.Parent.Config) else require("./Config")

local Logic = {}

local function whole(value: any): number
	if type(value) ~= "number" or not (value >= 0 and value < math.huge) then
		return 0
	end
	return math.floor(value)
end
Logic.whole = whole

-- The owner's display name as one short line; "" for a name that is only whitespace.
function Logic.shortName(name: any): string
	if type(name) ~= "string" then
		return ""
	end
	local text = string.gsub(name, "%s+", " ")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	local count = utf8.len(text)
	if count and count > 20 then
		text = string.sub(text, 1, utf8.offset(text, 21) - 1)
	end
	return text
end

export type Pill = { kind: string, text: string }

-- The pills under the big name on the plate, one fact each, in words a child reads:
-- "🔄 Recipe 2" (rebirths, the game's own word for them), "🏭 12/24" (factory size,
-- always there), "⭐ 5", "♥ 3". A zero gets no pill, except the factory size, so a
-- fresh factory shows a name and one pill instead of a row of bare zeroes. One star
-- symbol only: ⭐ for the star currency, never a second look-alike for rebirths.
function Logic.platePills(rebirths: any, count: any, total: any, stars: any, hearts: any, recipe: any): { Pill }
	local pills: { Pill } = {}
	local born = whole(rebirths)
	if born > 0 then
		local word = if type(recipe) == "string" then recipe else ""
		table.insert(pills, {
			kind = "recipe",
			text = if word ~= "" then string.format("🔄 %s %d", word, born) else string.format("🔄 %d", born),
		})
	end
	table.insert(pills, {
		kind = "factory",
		text = string.format("🏭 %d/%d", whole(count), math.max(whole(total), 1)),
	})
	local starCount = whole(stars)
	if type(stars) == "number" and stars == stars and starCount > 0 then
		table.insert(pills, { kind = "stars", text = string.format("⭐ %d", starCount) })
	end
	local heartCount = whole(hearts)
	if heartCount > 0 then
		table.insert(pills, { kind = "hearts", text = string.format("♥ %d", heartCount) })
	end
	return pills
end

-- The neighbors button joins the HUD after two minutes; a factory with a past sees it at once.
function Logic.unlocked(seconds: any, rebirths: any, count: any): boolean
	if whole(rebirths) > 0 or whole(count) >= Config.veteranPurchases then
		return true
	end
	return type(seconds) == "number" and seconds == seconds and seconds >= Config.revealSeconds
end

-- A plot index a client may point at: a whole number inside the ring of plots.
function Logic.plotIndex(value: any, plots: number): number?
	if type(value) ~= "number" or value ~= value or value % 1 ~= 0 or value < 1 or value > plots then
		return nil
	end
	return value
end

-- Flat world distance; a broken (NaN) position reads as far away, never as close.
function Logic.flat(ax: number, az: number, bx: number, bz: number): number
	local dx, dz = ax - bx, az - bz
	local d = math.sqrt(dx * dx + dz * dz)
	return if d == d then d else math.huge
end

-- Heart gate: one heart per (giver, owner) pair per cooldown. Returns true and remembers
-- the moment, or false and changes nothing. `last` maps "giverId:ownerId" to seconds.
function Logic.heart(last: { [string]: number }, giver: number, owner: number, now: number): boolean
	if giver <= 0 or owner <= 0 or giver == owner or now ~= now then
		return false
	end
	local key = giver .. ":" .. owner
	local was = last[key]
	if was and now - was < Config.heartCooldown then
		return false
	end
	last[key] = now
	return true
end

-- Drops the pairs whose cooldown is over (and any broken timestamp). Unexpired pairs
-- always stay, whoever just left: a rejoin inside the cooldown must not pay again.
function Logic.pruneHearts(last: { [string]: number }, now: number): number
	local removed = 0
	for key, was in last do
		if was ~= was or now - was >= Config.heartCooldown then
			last[key] = nil
			removed += 1
		end
	end
	return removed
end

-- What a heart pays the owner: whole coins, never above the wallet cap, never negative.
function Logic.bonus(income: any): number
	if type(income) ~= "number" or income ~= income or income <= 0 then
		return 0
	end
	return math.min(math.floor(income * Config.heartBonusSeconds), Config.maxCoins)
end

-- Firework gate: one burst per factory per cooldown, however much happens there.
function Logic.celebrate(last: { [number]: number }, plot: number, now: number): boolean
	if now ~= now then
		return false
	end
	local was = last[plot]
	if was and now - was < Config.celebrateCooldown then
		return false
	end
	last[plot] = now
	return true
end

export type Facts = { count: number, fever: boolean }

-- Did this factory just start a Sugar Fever or buy a new machine since `seen`?
-- The first sight (seen == nil) is a baseline and never celebrates. Going back
-- (a rebirth) only moves the baseline. `machineAt` tells whether purchase #n is a machine.
function Logic.bigMoment(seen: Facts?, now: Facts, machineAt: (number) -> boolean): boolean
	if not seen then
		return false
	end
	if now.fever and not seen.fever then
		return true
	end
	for i = seen.count + 1, now.count do
		if machineAt(i) then
			return true
		end
	end
	return false
end

return Logic
