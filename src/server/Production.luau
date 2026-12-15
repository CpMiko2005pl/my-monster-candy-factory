--!strict
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local E = if shared then require(shared.Economy) else require("../shared/Economy")
local F = if shared then require(shared.FeatureConfig) else require("../shared/FeatureConfig")
local Album = if shared then require(shared.Features.Album) else require("../shared/Features/Album")
local Gobbler = if shared then require(shared.Features.Gobbler) else require("../shared/Features/Gobbler")
local FeedConfig = if shared then require(shared.Feed.Config) else require("../shared/Feed/Config")
local LiveConfig = if script then require(script.Parent.LiveConfig) else require("./LiveConfig")
local Pets = if script then require(script.Parent.Pets) else require("./Pets/Logic")
local Production = {}
function Production.new(c: any, entries: any, start: number, announce: (string) -> (), config: any?)
	local live = config or LiveConfig.new(F, c)
	local g = Gobbler.new()
	local last = start
	local function rate(e: any, t: number, offline: boolean?): number
		local p = e.session.data
		local amount = Gobbler.income(
			if offline then Gobbler.new() else g,
			t,
			E.rate(live.economy(), p) * (if e.effects then e.effects.incomeMult else 1),
			Album.multiplier(p.album) * Pets.multiplier(p),
			(e.income or 1) * (if offline then 1 else e.friends or 1)
		)
		return if offline then amount else live.income(amount, g, t)
	end
	-- The longest unlocked duration applies once to a shared storm.
	local function extend(after: any, now: number)
		local adjusted = live.rain(g, after, now)
		if after.rainEnd > g.rainEnd then
			local bonus = 0
			for _, e in entries do
				if e.model and not e.leaving and e.effects and e.session.state ~= "closed" then
					bonus = math.max(bonus, e.effects.rainSecondsAdd)
				end
			end
			local cycles = (after.rainEnd - math.max(g.rainEnd, now)) / F.rainSeconds
			adjusted.rainEnd += cycles * bonus
		end
		return adjusted
	end
	local function step(now: number)
		while now > last do
			local stop = if last < g.rainEnd then math.min(now, g.rainEnd) else now
			local sales, total = 0, 0
			for _, e in entries do
				if e.model and not e.leaving and e.session.state ~= "closed" then
					local p = e.session.data
					local before = p.pile
					local current = rate(e, last)
					E.accrue(p, current, stop - last)
					sales += (p.pile - before) / (if e.effects then e.effects.fillMult else 1)
					total += current
				end
			end
			-- Sales fill only the first salesShare of the belly; players feed the rest (Feed.feedTap).
			local room = F.fillSeconds * FeedConfig.salesShare - g.fill
			local capped = if total > 0 and room > 0 then math.min(sales, room * total) else 0
			local nextState, full = Gobbler.feed(g, stop, capped, total)
			g = extend(nextState, stop)
			last = stop
			if full then
				announce("")
			end
		end
	end
	return {
		rate = rate,
		step = step,
		state = function()
			return g.fill / F.fillSeconds, g.rainEnd
		end,
		rain = function(now: number, by: string)
			step(now)
			g = extend(Gobbler.rain(g, now), now)
			announce(by)
		end,
		announceRain = announce,
		-- One feeding portion from players. Returns (fill 0..1, just became full); the caller
		-- announces the rain with the helpers' names through announceRain.
		feedTap = function(amount: number, now: number): (number, boolean)
			step(now)
			if not (amount > 0 and amount < math.huge) then
				return g.fill / F.fillSeconds, false
			end
			local fill = g.fill + amount
			if fill < F.fillSeconds then
				g = { fill = fill, rainEnd = g.rainEnd }
				return fill / F.fillSeconds, false
			end
			g = extend(Gobbler.rain({ fill = 0, rainEnd = g.rainEnd }, now), now)
			return 0, true
		end,
	}
end
return Production
