--!strict
-- Pure guide math, no Roblox objects, so it can be tested outside Studio.
local Logic = {}

export type PickState = {
	purchases: number,
	coins: number,
	pileAmount: number,
	nextPrice: number?, -- nil when nothing is left to buy
}

-- How full a buy pad looks: 0 empty, 1 affordable. A free item is always full.
function Logic.fill(coins: number, price: number): number
	if price <= 0 then
		return 1
	end
	return math.clamp(coins / price, 0, 1)
end

function Logic.affordable(coins: number, price: number): boolean
	return coins >= price
end

-- Coin pile stages 0..5 by "seconds of income" so the pile stays readable all game.
local STAGE_SECONDS = { 0.5, 5, 15, 30, 60 }
local STAGE_COINS = { 1, 20, 100, 500, 2000 } -- fallback before any income exists

function Logic.stage(amount: number, income: number?): number
	if amount <= 0 then
		return 0
	end
	local limits = if income and income > 0 then STAGE_SECONDS else STAGE_COINS
	local value = if income and income > 0 then amount / income else amount
	local stage = 1
	for i, limit in limits do
		if value >= limit then
			stage = i
		end
	end
	return stage
end

-- Where a new player should go: free machine first, then coins, then the pad they can afford.
function Logic.pick(state: PickState): string?
	if state.purchases <= 0 then
		return "pad"
	end
	local price = state.nextPrice
	if price ~= nil and state.coins >= price then
		return "pad"
	end
	if state.pileAmount > 0 then
		return "pile"
	end
	return if price ~= nil then "pile" else nil
end

-- Guidance retires after 5 purchases and only returns after 40 s without progress.
function Logic.shouldShow(purchases: number, idleSeconds: number): boolean
	return purchases < 5 or idleSeconds >= 40
end

-- Keep the destination marker, but never draw a floating or truncated trail across the plaza.
function Logic.trailCount(distance: number, height: number, spacing: number, capacity: number): number
	if height > spacing or distance > capacity * spacing then
		return 0
	end
	return math.max(0, math.floor(distance / spacing))
end

return Logic
