--!strict
-- Pure playtime-gift rules: the clock, one claim per package, and what a package pays.
-- The server feeds in unix time (for the UTC day) and the seconds played today; Lune drives both by hand.
local Config = if script then require(script.Parent.Config) else require("./Config")

export type State = {
	day: number, -- UTC day the counters belong to, -1 when never played
	claimed: number, -- packages already opened today, 0..5
	elapsed: number, -- seconds played today, banked by the server
	decor: boolean, -- the package 4 belt skin, kept for good
}

export type Reward = { index: number, kind: string, seconds: number, coins: number }

local Logic = {}

function Logic.new(): State
	return { day = -1, claimed = 0, elapsed = 0, decor = false }
end

function Logic.valid(s: any): boolean
	if s == nil then
		return true
	end
	return type(s) == "table"
		and type(s.day) == "number"
		and s.day % 1 == 0
		and s.day >= -1
		and s.day < 2 ^ 53
		and type(s.claimed) == "number"
		and s.claimed % 1 == 0
		and s.claimed >= 0
		and s.claimed <= #Config.at
		and type(s.elapsed) == "number"
		and s.elapsed >= 0
		and s.elapsed <= Config.daySeconds
		and type(s.decor) == "boolean"
end

local function dayOf(unix: number): number
	return math.floor(unix / Config.daySeconds)
end

-- The state as it counts today: a new UTC day restarts the packages, the belt skin stays.
-- A clock that went back keeps the stored day, so nothing can be earned twice that way.
function Logic.roll(s: State, unix: number): State
	local today = dayOf(unix)
	if today <= s.day then
		return s
	end
	return { day = today, claimed = 0, elapsed = 0, decor = s.decor }
end

-- Seconds played today never shrink and never pass the last threshold by more than the day allows.
function Logic.bank(s: State, unix: number, playedToday: number): State
	local rolled = Logic.roll(s, unix)
	local elapsed = math.clamp(math.max(rolled.elapsed, playedToday), 0, Config.daySeconds)
	if elapsed == rolled.elapsed and rolled == s then
		return s
	end
	return { day = rolled.day, claimed = rolled.claimed, elapsed = elapsed, decor = rolled.decor }
end

function Logic.nextIndex(s: State): number?
	return if s.claimed < #Config.at then s.claimed + 1 else nil
end

-- Seconds until the next package can be opened, 0 when it is waiting, nil when all are open.
function Logic.remaining(s: State): number?
	local index = Logic.nextIndex(s)
	if not index then
		return nil
	end
	return math.max(0, Config.at[index] - s.elapsed)
end

function Logic.available(s: State): number?
	local index = Logic.nextIndex(s)
	if index and s.elapsed >= Config.at[index] then
		return index
	end
	return nil
end

-- Opens the waiting package once. Coin packages need a running factory (rate > 0), otherwise
-- the package stays closed instead of paying nothing. Returns the new state and the reward, or nil.
function Logic.claim(s: State, unix: number, rate: number): (State, Reward?)
	local rolled = Logic.roll(s, unix)
	local index = Logic.available(rolled)
	if not index then
		return rolled, nil
	end
	local reward = Config.rewards[index]
	local coins = 0
	if reward.kind == "coins" then
		if not (rate > 0 and rate < math.huge) then
			return rolled, nil
		end
		coins = math.floor(rate * reward.seconds)
		if coins <= 0 then
			return rolled, nil
		end
	end
	local nextState: State = {
		day = rolled.day,
		claimed = rolled.claimed + 1,
		elapsed = rolled.elapsed,
		decor = rolled.decor or reward.kind == "decor",
	}
	return nextState, { index = index, kind = reward.kind, seconds = reward.seconds, coins = coins }
end

-- "index:at:kind:seconds" of the next package for the client label, "" when all are open.
function Logic.describe(s: State): string
	local index = Logic.nextIndex(s)
	if not index then
		return ""
	end
	local reward = Config.rewards[index]
	return string.format("%d:%d:%s:%d", index, Config.at[index], reward.kind, reward.seconds)
end

return Logic
