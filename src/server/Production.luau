--!strict
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local E = if shared then require(shared.Economy) else require("../shared/Economy")
local F = if shared then require(shared.FeatureConfig) else require("../shared/FeatureConfig")
local Album = if shared then require(shared.Features.Album) else require("../shared/Features/Album")
local Gobbler = if shared then require(shared.Features.Gobbler) else require("../shared/Features/Gobbler")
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
	local function step(now: number)
		while now > last do
			local stop = if last < g.rainEnd then math.min(now, g.rainEnd) else now
			local sales, total, bonus = 0, 0, 0
			for _, e in entries do
				if e.model and not e.leaving and e.session.state ~= "closed" then
					local p = e.session.data
					local before = p.pile
					local current = rate(e, last)
					E.accrue(p, current, stop - last)
					sales += (p.pile - before) / (if e.effects then e.effects.fillMult else 1)
					if e.effects and current > 0 then
						bonus = math.max(bonus, e.effects.rainSecondsAdd)
					end
					total += current
				end
			end
			local nextState, full = Gobbler.feed(g, stop, sales, total)
			g = live.rain(g, nextState, stop)
			last = stop
			if full then
				g.rainEnd += bonus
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
			g = live.rain(g, Gobbler.rain(g, now), now)
			announce(by)
		end,
	}
end
return Production
