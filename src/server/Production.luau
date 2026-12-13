--!strict
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local E = if shared then require(shared.Economy) else require("../shared/Economy")
local F = if shared then require(shared.FeatureConfig) else require("../shared/FeatureConfig")
local Album = if shared then require(shared.Features.Album) else require("../shared/Features/Album")
local Gobbler = if shared then require(shared.Features.Gobbler) else require("../shared/Features/Gobbler")
local Production = {}
function Production.new(c: any, entries: any, start: number, announce: (string) -> ())
	local g = Gobbler.new()
	local last = start
	local function rate(e: any, t: number, offline: boolean?): number
		local p = e.session.data
		return Gobbler.income(
			if offline then Gobbler.new() else g,
			t,
			E.rate(c, p),
			Album.multiplier(p.album),
			e.income or 1
		)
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
					sales += p.pile - before
					total += current
				end
			end
			local nextState, full = Gobbler.feed(g, stop, sales, total)
			g = nextState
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
			g = Gobbler.rain(g, now)
			announce(by)
		end,
	}
end
return Production
