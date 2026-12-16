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

-- Second line of the big plate: "★ 3 · 18/24 · ⭐ 40 · ♥ 12". ★ rebirths and the purchase
-- count are the same facts as the Brag head tag; ⭐ appears only when the Stars attribute
-- exists at all, ♥ always (the friendly counter from Social, never a ranking).
function Logic.plateSub(rebirths: any, count: any, total: any, stars: any, hearts: any): string
	local text = string.format("★ %d · %d/%d", whole(rebirths), whole(count), math.max(whole(total), 1))
	if type(stars) == "number" and stars == stars then
		text ..= string.format(" · ⭐ %d", whole(stars))
	end
	text ..= string.format(" · ♥ %d", whole(hearts))
	return text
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
