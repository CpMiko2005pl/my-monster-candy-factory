--!strict
local C = if script then require(script.Parent.Config) else require("./Config")
local Pace = if script then require(script.Parent.Pace) else require("./Pace")
local Daily = {}
export type Quest = {
	id: string,
	goal: number,
	progress: number,
	minutes: number,
	reward: number,
	done: boolean,
	claimed: boolean,
}
export type State = { day: number, quests: { Quest }, stamps: { collect: number, feed: number, online: number } }
export type Context = { count: number, rebirths: number, undiscovered: number, economy: Pace.Config }
export type Row = {
	id: string,
	event: string,
	unit: string,
	goal: number,
	progress: number,
	minutes: number,
	reward: number,
	done: boolean,
	claimed: boolean,
}
local HUGE_COINS = 1e15
local byId: { [string]: C.Def } = {}
for _, def in C.quests do
	byId[def.id] = def
end

local function dayOf(now: number): number
	return math.floor(now / C.daySeconds)
end
local function sane(n: any): boolean
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end
local function whole(n: any): boolean
	return sane(n) and n % 1 == 0
end

function Daily.new(): State
	return { day = -1, quests = {}, stamps = { collect = -1, feed = -1, online = -1 } }
end

function Daily.valid(s: any): boolean
	if
		type(s) ~= "table"
		or not whole(s.day)
		or s.day < -1
		or type(s.quests) ~= "table"
		or type(s.stamps) ~= "table"
	then
		return false
	end
	for _, key in { "collect", "feed", "online" } do
		if not whole(s.stamps[key]) or s.stamps[key] < -1 then
			return false
		end
	end
	if #s.quests ~= C.perDay and #s.quests ~= 0 then
		return false
	end
	for _, q in s.quests do
		local def = if type(q) == "table" and type(q.id) == "string" then byId[q.id] else nil
		if
			not def
			or not whole(q.goal)
			or q.goal < 1
			or q.goal > C.maxProgress
			or not sane(q.progress)
			or q.progress < 0
			or q.progress > q.goal
			or not sane(q.minutes)
			or q.minutes ~= def.minutes
			or not whole(q.reward)
			or q.reward < 0
			or q.reward > HUGE_COINS
			or type(q.done) ~= "boolean"
			or type(q.claimed) ~= "boolean"
			or (q.done and q.progress ~= q.goal)
			or (not q.done and q.reward ~= 0)
			or (q.claimed and not q.done)
		then
			return false
		end
	end
	return true
end

-- Old saves have no `quests` field: they load as a fresh state.
function Daily.load(raw: any): State
	if Daily.valid(raw) then
		return raw
	end
	return Daily.new()
end

-- Goal the quest would have for this player now, or nil when it cannot be done at this stage.
local function goalFor(def: C.Def, ctx: Context, gaps: { number }): number?
	local event = def.event
	if event == "buy" then
		local n = Pace.most(gaps, ctx.count, def.paceMax :: number)
		if n >= 1 and Pace.span(gaps, ctx.count, n) >= C.paceMin then
			return n
		end
		return nil
	elseif event == "rebirth" then
		local left = Pace.span(gaps, ctx.count, #gaps)
		if ctx.count < #gaps and left >= C.paceMin and left <= (def.paceMax :: number) then
			return 1
		end
		return nil
	elseif event == "discover" then
		return if ctx.undiscovered >= (def.needsUndiscovered or 1) then def.goal else nil
	elseif event == "online" then
		return def.goal
	end
	-- coins, orders and sales need a running machine
	return if ctx.count >= 1 then def.goal else nil
end

-- Estimated seconds a fast and a slow player need for the quest.
function Daily.estimate(def: C.Def, goal: number, ctx: Context): (number, number)
	if def.fast and def.slow then
		return goal * def.fast, goal * def.slow
	end
	local gaps = Pace.gaps(ctx.economy, ctx.rebirths)
	local span = Pace.span(gaps, ctx.count, if def.event == "rebirth" then #gaps else goal)
	return span * C.paceFast, span * C.paceSlow
end

function Daily.eligible(ctx: Context): { { def: C.Def, goal: number } }
	local gaps = Pace.gaps(ctx.economy, ctx.rebirths)
	local list = {}
	for _, def in C.quests do
		local goal = goalFor(def, ctx, gaps)
		if goal then
			table.insert(list, { def = def, goal = goal })
		end
	end
	return list
end

local function shuffle(list: { any }, seed: number)
	local x = seed
	for i = #list, 2, -1 do
		x = (x * 48271) % 2147483647
		local j = x % i + 1
		list[i], list[j] = list[j], list[i]
	end
end

local function newQuests(ctx: Context, day: number, userId: number): { Quest }
	local list = Daily.eligible(ctx)
	shuffle(list, (day * 7919 + math.floor(math.abs(userId)) % 2147483629) % 2147483646 + 1)
	local picked: { Quest } = {}
	local used: { [string]: boolean } = {}
	-- two short quests, then one long one, each about something different when possible
	for _, tier in { "short", "short", "long" } do
		local choice: { def: C.Def, goal: number }? = nil
		local fallback: { def: C.Def, goal: number }? = nil
		for _, entry in list do
			if entry.def.tier == tier and not used[entry.def.id] then
				if not used[entry.def.event] then
					choice = entry
					break
				end
				fallback = fallback or entry
			end
		end
		choice = choice or fallback
		if choice then
			used[choice.def.id], used[choice.def.event] = true, true
			table.insert(picked, {
				id = choice.def.id,
				goal = choice.goal,
				progress = 0,
				minutes = choice.def.minutes,
				reward = 0,
				done = false,
				claimed = false,
			})
		end
	end
	return picked
end

-- Call before every other quest call of a player. A new UTC day replaces the list;
-- finished quests nobody claimed are paid out at that moment (second result), so nothing is lost.
function Daily.roll(s: State, now: number, ctx: Context, userId: number): (State, number)
	if not sane(now) or now < 0 or dayOf(now) <= s.day then
		return s, 0
	end
	local carry = 0
	for _, q in s.quests do
		if q.done and not q.claimed then
			carry += q.reward
		end
	end
	local day = dayOf(now)
	return { day = day, quests = newQuests(ctx, day, userId), stamps = s.stamps }, carry
end

local function coinsFor(minutes: number, rate: number): number
	local r = if sane(rate) and rate > C.minRate then rate else C.minRate
	return math.min(math.floor(r * 60 * minutes), HUGE_COINS)
end
Daily.coins = coinsFor

-- The server's own events only: collect, gourmet, buy, discover, rebirth (amount 1) and feed, online (seconds).
-- `rate` is the income per second now (after a rebirth: of the new run). Returns the new state and how many quests got done.
function Daily.record(s: State, event: string, amount: number, rate: number, now: number): (State, number)
	local cap = C.caps[event]
	if not cap or not sane(amount) or amount <= 0 or not sane(now) or dayOf(now) ~= s.day then
		return s, 0
	end
	amount = math.min(amount, cap)
	local stamps = { collect = s.stamps.collect, feed = s.stamps.feed, online = s.stamps.online }
	local key = event :: any
	if event == "collect" then
		if now - stamps.collect < C.collectGap then
			return s, 0
		end
		stamps.collect = math.floor(now)
	elseif event == "feed" or event == "online" then
		local last = stamps[key]
		if last >= 0 then
			if now < last then
				return s, 0
			end
			amount = math.min(amount, now - last + C.feedSlack)
		end
		stamps[key] = math.floor(now)
	end
	local quests: { Quest } = {}
	local finished = 0
	for i, q in s.quests do
		quests[i] = q
		if not q.done and byId[q.id].event == event then
			local progress = math.min(q.goal, q.progress + amount)
			local done = progress >= q.goal
			if done then
				finished += 1
			end
			quests[i] = {
				id = q.id,
				goal = q.goal,
				progress = progress,
				minutes = q.minutes,
				reward = if done then coinsFor(q.minutes, rate) else 0,
				done = done,
				claimed = false,
			}
		end
	end
	return { day = s.day, quests = quests, stamps = stamps }, finished
end

function Daily.claim(s: State, index: any, now: number): (State, number)
	if not whole(index) or not sane(now) or dayOf(now) ~= s.day then
		return s, 0
	end
	local q = s.quests[index]
	if not q or not q.done or q.claimed then
		return s, 0
	end
	local quests: { Quest } = {}
	for i, other in s.quests do
		quests[i] = if i == index
			then {
				id = q.id,
				goal = q.goal,
				progress = q.progress,
				minutes = q.minutes,
				reward = q.reward,
				done = true,
				claimed = true,
			}
			else other
	end
	return { day = s.day, quests = quests, stamps = s.stamps }, q.reward
end

-- Plain rows for the client plus the seconds left until the quests change.
function Daily.view(s: State, now: number): { resetIn: number, rows: { Row } }
	local rows: { Row } = {}
	for _, q in s.quests do
		local event = byId[q.id].event
		table.insert(rows, {
			id = q.id,
			event = event,
			unit = if event == "feed" or event == "online" then "seconds" else "count",
			goal = q.goal,
			progress = q.progress,
			minutes = q.minutes,
			reward = q.reward,
			done = q.done,
			claimed = q.claimed,
		})
	end
	local left = if sane(now) then (s.day + 1) * C.daySeconds - now else 0
	return { resetIn = math.max(0, math.min(left, C.daySeconds)), rows = rows }
end
return Daily
