--!strict
-- Server rules of feeding. No Roblox types are needed, so Lune tests run them with a fake environment.
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Feed.Logic)
	else require("../../shared/Feed/Logic")
local Config = if script
	then require(game:GetService("ReplicatedStorage").Shared.Feed.Config)
	else require("../../shared/Feed/Config")

export type Deps = {
	now: () -> number,
	bonus: ((any) -> number)?,
	reward: ((any, string) -> ())?,
	allowed: (player: any) -> boolean, -- session active, alive, near the plaza
	fill: () -> number, -- belly fill 0..1, before this tap
	feed: (amountSeconds: number) -> boolean, -- adds to the belly, true when it just became full
	candyDistance: (player: any, candyId: number) -> number,
	rate: (player: any) -> number,
	payParty: (player: any, capCoins: number) -> number, -- pays from the partyShare budget, returns paid
	name: (player: any) -> string,
}

local Service = {}

function Service.new(deps: Deps)
	local state = Logic.new()
	local self = {}

	local function names(list: { any }): string
		local parts = {}
		for _, who in list do
			table.insert(parts, deps.name(who))
		end
		return table.concat(parts, ", ")
	end

	function self.snapshot(): { phase: string, helpers: string, catchUntil: number }
		local now = deps.now()
		local phase = Logic.phase(state, deps.fill(), now)
		local list = if phase == "catch" then table.clone(state.catchOrder) else Logic.helpers(state)
		return { phase = phase, helpers = names(list), catchUntil = if phase == "catch" then state.catchUntil else 0 }
	end

	-- Returns (accepted taps, names of every helper when the belly just became full).
	function self.tap(player: any, count: any): (number, string?)
		if player == nil or not deps.allowed(player) then
			return 0, nil
		end
		local now = deps.now()
		if Logic.phase(state, deps.fill(), now) ~= "feed" then
			return 0, nil
		end
		local accepted = Logic.accept(state, player, count, now)
		if accepted <= 0 then
			return 0, nil
		end
		Logic.record(state, player, accepted)
		local extra = if deps.bonus then deps.bonus(player) else 0
		if deps.feed(accepted * (Config.perTapSeconds + extra)) then
			if deps.reward then
				for _, helper in Logic.helpers(state) do
					deps.reward(helper, "feed")
				end
			end
			local who = names(Logic.helpers(state))
			Logic.startCatch(state, now)
			return accepted, who
		end
		return accepted, nil
	end

	-- Returns the coins paid for the first candy this helper catches in this cycle.
	function self.catch(player: any, candyId: any): number
		if player == nil or not deps.allowed(player) then
			return 0
		end
		if type(candyId) ~= "number" or deps.candyDistance(player, candyId) > Config.catchRadius then
			return 0
		end
		if not Logic.claim(state, player, candyId, deps.now()) then
			return 0
		end
		if deps.reward then
			deps.reward(player, "catch")
		end
		return deps.payParty(player, Logic.rewardCap(deps.rate(player)))
	end

	function self.remove(player: any)
		Logic.remove(state, player)
	end

	function self.state(): Logic.State
		return state
	end
	return self
end

return Service
