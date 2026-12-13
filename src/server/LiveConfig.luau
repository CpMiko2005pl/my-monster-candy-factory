--!strict
-- Numbers that can be changed from the Creator Hub without a new version (ConfigService).
-- A missing service, missing key or a value outside the limits leaves the value from the files.
local LiveConfig = {}

export type Values = {
	tipSeconds: number,
	orderMin: number,
	orderMax: number,
	rainMultiplier: number,
	rainSeconds: number,
	rebirthBonus: number,
}
type Limit = { key: string, min: number, max: number, whole: boolean? }

LiveConfig.limits = {
	tipSeconds = { key = "tip_seconds", min = 5, max = 60 },
	-- The lower bound is above FeatureConfig.orderLifetime, so offers never overlap.
	orderMin = { key = "order_min_seconds", min = 25, max = 180, whole = true },
	orderMax = { key = "order_max_seconds", min = 25, max = 240, whole = true },
	rainMultiplier = { key = "rain_multiplier", min = 1, max = 3 },
	rainSeconds = { key = "rain_seconds", min = 30, max = 300 },
	rebirthBonus = { key = "rebirth_income_bonus", min = 0.1, max = 1.5 },
} :: { [string]: Limit }

local function fits(value: any, limit: Limit): boolean
	return type(value) == "number" and value >= limit.min and value <= limit.max and (not limit.whole or value % 1 == 0)
end

-- feature = FeatureConfig, purchases = Purchases
function LiveConfig.new(feature: any, purchases: any)
	local defaults: Values = table.freeze({
		tipSeconds = feature.tipSeconds,
		orderMin = feature.orderMin,
		orderMax = feature.orderMax,
		rainMultiplier = feature.rainMultiplier,
		rainSeconds = feature.rainSeconds,
		rebirthBonus = purchases.rebirth.incomeBonus,
	})
	local values: Values = table.clone(defaults)
	local economy: any = purchases

	local function apply(snapshot: any)
		local nextValues = table.clone(defaults)
		for name, limit in LiveConfig.limits do
			local ok, value = pcall(function()
				return snapshot:GetValue(limit.key)
			end)
			if ok and fits(value, limit) then
				(nextValues :: any)[name] = value
			elseif ok and value ~= nil then
				warn(`LiveConfig: ignored {limit.key}`)
			end
		end
		if nextValues.orderMin > nextValues.orderMax then
			warn("LiveConfig: order_min_seconds is above order_max_seconds")
			nextValues.orderMin, nextValues.orderMax = defaults.orderMin, defaults.orderMax
		end
		values = nextValues
		local copy = table.clone(purchases)
		copy.rebirth = table.clone(purchases.rebirth)
		copy.rebirth.incomeBonus = values.rebirthBonus
		economy = copy
	end

	return {
		apply = apply,
		-- Yields. Run it in task.spawn: the file values apply until it succeeds.
		connect = function(service: any, pause: (number) -> (), attempts: number?): boolean
			for i = 1, attempts or 3 do
				local ok, snapshot = pcall(function()
					return service:GetConfigAsync()
				end)
				if ok and snapshot then
					apply(snapshot)
					local listening = pcall(function()
						snapshot.UpdateAvailable:Connect(function()
							if pcall(function()
								snapshot:Refresh()
							end) then
								apply(snapshot)
							end
						end)
					end)
					if not listening then
						warn("LiveConfig: updates unavailable")
					end
					return true
				end
				if i < (attempts or 3) then
					pause(2 ^ (i - 1))
				end
			end
			warn("LiveConfig: unavailable, using file values")
			return false
		end,
		values = function(): Values
			return table.clone(values)
		end,

		-- The helpers below adjust results of the shared modules, which read the files directly.

		-- Use instead of Purchases in Economy.rate.
		economy = function(): any
			return economy
		end,
		-- Pass as the rate argument of Gourmet.serve.
		tipRate = function(rate: number): number
			return rate * values.tipSeconds / defaults.tipSeconds
		end,
		-- after = Gourmet.tick(before, now, delayRoll, flavorRoll, unlocked)
		schedule = function(before: any, after: any, now: number, delayRoll: number): any
			if after.nextAt == before.nextAt then
				return after
			end
			local result = table.clone(after)
			result.nextAt = now + values.orderMin + math.floor(delayRoll * (values.orderMax - values.orderMin + 1))
			return result
		end,
		-- rate = Gobbler.income(state, now, ...)
		income = function(rate: number, state: any, now: number): number
			if now >= state.rainEnd then
				return rate
			end
			return rate * values.rainMultiplier / feature.rainMultiplier
		end,
		-- after = Gobbler.feed(before, now, ...) or Gobbler.rain(before, now)
		rain = function(before: any, after: any, now: number): any
			if after.rainEnd <= before.rainEnd then
				return after
			end
			local start = math.max(now, before.rainEnd)
			local result = table.clone(after)
			result.rainEnd = start + (after.rainEnd - start) * values.rainSeconds / defaults.rainSeconds
			return result
		end,
	}
end

return LiveConfig
