--!strict
local Levels = if script then require(script.Parent.Levels) else require("./Levels")
local Economy = if script then require(script.Parent.Economy) else require("./Economy")
local M = {}
local MAX = 2 ^ 53 - 1
local intro = { "tap", "level", "collect", "buy", "catch", "tap", "gourmet", "level", "fever", "collect" }
local pool = { "tap", "level", "catch", "collect", "gourmet", "buy", "fever" }
local goals: { [string]: number } = { tap = 75, level = 3, collect = 35, buy = 1, catch = 1, gourmet = 1, fever = 1 }
local easy = { 30, 1, 15, 1, 1, 45, 1, 2, 1, 25 }
local timeout = 70
local horizon = 60
M.giftEvery = 5
-- Reward in seconds of the player's income when the goal was picked; every giftEvery-th goal pays the gift.
M.rewardSeconds = 7
M.giftSeconds = 15
-- The first goals (the intro cards) pay more, so a new player feels them: seconds of income per card number.
M.introSeconds = { 30, 30, 25, 25, 20, 20, 15, 15, 15, 15 }

-- Seconds of income the goal number `index` pays.
function M.seconds(index: number): number
	return M.introSeconds[index] or (if index % M.giftEvery == 0 then M.giftSeconds else M.rewardSeconds)
end

local function reward(index: number, rate: number): number
	return math.min(MAX, math.floor(rate * M.seconds(index)))
end

local function available(c: any, p: any, kind: string, rate: number, need: number): boolean
	local budget = p.coins + p.pile + horizon * rate
	if kind == "buy" then
		return p.count < #c.purchases and Economy.price(c, p) <= budget
	elseif kind == "level" then
		for i, item in c.purchases do
			if Levels.owned(c, p, i) then
				local left = Levels.cap(c, p, i) - Levels.get(p, item.id)
				if left > 0 then
					local cost, n = Levels.quote(c, p, i, math.min(need, left))
					if cost <= budget then
						budget -= cost
						need -= n
						if need <= 0 then
							return true
						end
					end
				end
			end
		end
		return false
	end
	return true
end

local function make(c: any, p: any, index: number, rate: number, previous: string?, fallback: boolean?): any
	local kind = intro[index]
	local n = easy[index]
	if fallback or (kind and not available(c, p, kind, rate, n)) then
		kind = if previous == "tap" then "collect" else "tap"
		n = goals[kind]
	elseif not kind then
		for offset = 0, #pool - 1 do
			local candidate = pool[1 + (index - #intro - 1 + offset) % #pool]
			if candidate ~= previous and available(c, p, candidate, rate, goals[candidate]) then
				kind = candidate
				break
			end
		end
		n = goals[kind]
	end
	local goal = if kind == "collect" then math.clamp(math.floor(n * rate), 1, MAX) else n
	return { index = index, kind = kind, done = 0, goal = goal, rate = rate, reward = reward(index, rate), elapsed = 0 }
end

local function integer(x: any): boolean
	return type(x) == "number" and x >= 0 and x <= MAX and x % 1 == 0
end

local function valid(m: any): boolean
	return type(m) == "table"
		and integer(m.index)
		and m.index > 0
		and goals[m.kind] ~= nil
		and integer(m.done)
		and integer(m.goal)
		and m.done < m.goal
		and m.goal <= (if m.kind == "collect" then MAX else goals[m.kind])
		and type(m.rate) == "number"
		and m.rate > 0
		and m.rate <= MAX
		and m.reward == reward(m.index, m.rate)
		and type(m.elapsed) == "number"
		and m.elapsed >= 0
		and m.elapsed <= timeout
end

-- Replace the whole record: Session saves shallow snapshots. One event can pay at most once.
function M.record(c: any, p: any, rate: number, event: string, amount: number): number
	local m = p.mission
	rate = if rate > 0 then rate else Economy.rate(c, p)
	local base = if rate > 0 then rate else c.purchases[1].value
	if not valid(m) then
		local index = if type(m) == "table" and integer(m.index) and m.index > 0 then m.index else 1
		p.mission = make(c, p, index, base)
		return 0
	end
	if event == "rebirth" then
		local nextMission = table.clone(m)
		nextMission.rate = base
		nextMission.reward = reward(m.index, base)
		if m.kind == "collect" then
			nextMission.goal = math.max(1, math.floor((easy[m.index] or goals.collect) * base))
			nextMission.done = math.floor(m.done / m.goal * nextMission.goal)
		end
		p.mission = nextMission
		return 0
	end
	if p.count == 0 or rate <= 0 or not (amount > 0 and amount < math.huge) then
		return 0
	end
	if event == "online" and m.kind ~= "tap" and m.kind ~= "collect" then
		if m.elapsed + amount >= timeout then
			p.mission = make(c, p, m.index, rate, m.kind, true)
		else
			p.mission = table.clone(m)
			p.mission.elapsed += amount
		end
	elseif event == m.kind and integer(amount) then
		if m.done + amount >= m.goal then
			local paid = math.min(m.reward, MAX - p.coins)
			p.coins += paid
			p.mission = make(c, p, m.index + 1, rate, m.kind)
			return paid
		end
		p.mission = table.clone(m)
		p.mission.done += amount
	end
	return 0
end
return M
