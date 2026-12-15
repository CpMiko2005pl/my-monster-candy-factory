--!strict
-- Server side of the playtime gifts. Plain deps, no Roblox types, so Lune tests run the real
-- clock and claim rules with a fake world. Played seconds are banked into the saved profile
-- about once a second, which is what stops a server change from paying a package twice.
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Gifts.Logic)
	else require("../../shared/Gifts/Logic")
local Config = if script
	then require(game:GetService("ReplicatedStorage").Shared.Gifts.Config)
	else require("../../shared/Gifts/Config")

export type View = {
	claimed: number,
	describe: string, -- Logic.describe of the next package, "" when all are open
	ready: boolean,
	nextAt: number, -- server time the next package opens, 0 when none is left
	decor: boolean,
}

export type Deps = {
	now: () -> number, -- monotonic seconds
	unix: () -> number, -- UTC seconds, for the day
	serverNow: () -> number, -- the clock clients share (Workspace:GetServerTimeNow)
	allowed: (player: any) -> boolean, -- own factory, alive, close enough, session active
	state: (player: any) -> Logic.State?, -- the saved gift counters, nil when not loaded
	store: (player: any, state: Logic.State) -> (), -- replaces the saved counters
	rate: (player: any) -> number, -- normal income per second
	pay: (player: any, coins: number) -> (),
	fever: (player: any) -> boolean, -- starts a Sugar Frenzy right now
	publish: (player: any, view: View) -> (), -- attributes and the package on the plot
	result: (player: any, reward: Logic.Reward) -> (), -- tells the owner what was inside
}

local Service = {}

function Service.new(deps: Deps)
	type Anchor = { mono: number, elapsed: number, day: number, shown: string }
	local anchors: { [any]: Anchor } = {}
	local self = {}

	local function viewOf(state: Logic.State): View
		local remaining = Logic.remaining(state)
		return {
			claimed = state.claimed,
			describe = Logic.describe(state),
			ready = Logic.available(state) ~= nil,
			nextAt = if remaining then deps.serverNow() + remaining else 0,
			decor = state.decor,
		}
	end

	local function show(player: any, anchor: Anchor, state: Logic.State, force: boolean?)
		local view = viewOf(state)
		-- nextAt is recomputed from the remaining seconds, so it is stable while time passes.
		local key = string.format(
			"%d|%s|%s|%d",
			view.claimed,
			view.describe,
			tostring(view.ready),
			math.floor(view.nextAt + 0.5)
		)
		if force or key ~= anchor.shown then
			anchor.shown = key
			deps.publish(player, view)
		end
	end

	-- Brings the saved counters up to this second and returns them, or nil when not loaded.
	local function settle(player: any): (Logic.State?, Anchor?)
		local saved = deps.state(player)
		if not saved then
			return nil, nil
		end
		local now = deps.now()
		local rolled = Logic.roll(saved, deps.unix())
		local anchor = anchors[player]
		if not anchor or anchor.day ~= rolled.day then
			anchor = { mono = now, elapsed = rolled.elapsed, day = rolled.day, shown = "" }
			anchors[player] = anchor
		end
		local played = anchor.elapsed + math.max(0, now - anchor.mono)
		local banked = Logic.bank(rolled, deps.unix(), played)
		if banked ~= saved then
			deps.store(player, banked)
		end
		return banked, anchor
	end

	-- Opens the waiting package for this player. Returns the reward, or nil when nothing is due.
	function self.claim(player: any): Logic.Reward?
		if not deps.allowed(player) then
			return nil
		end
		local state, anchor = settle(player)
		if not state or not anchor then
			return nil
		end
		local index = Logic.available(state)
		if not index then
			show(player, anchor, state)
			return nil
		end
		-- The Frenzy must really start before the package counts as opened.
		if Config.rewards[index].kind == "fever" and not deps.fever(player) then
			return nil
		end
		local nextState, reward = Logic.claim(state, deps.unix(), deps.rate(player))
		if not reward then
			if nextState ~= state then
				deps.store(player, nextState)
			end
			return nil
		end
		deps.store(player, nextState)
		if reward.coins > 0 then
			deps.pay(player, reward.coins)
		end
		show(player, anchor, nextState, true)
		deps.result(player, reward)
		return reward
	end

	-- Banks this second of play and flips the package to "ready" when its minute comes.
	function self.stepPlayer(player: any)
		local state, anchor = settle(player)
		if state and anchor then
			show(player, anchor, state)
		end
	end

	function self.remove(player: any)
		settle(player) -- one last bank; the final save in Runtime picks it up
		anchors[player] = nil
	end

	function self.tracked(player: any): boolean
		return anchors[player] ~= nil
	end

	return self
end

return Service
