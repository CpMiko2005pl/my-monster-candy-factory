--!strict
-- Server rules of the toys that pay (docs/ZABAWKI.md): picking a ripe bush, pulling a charged lever.
-- No Roblox types are needed, so the Lune tests run the real rules with a fake environment.
local Config = if script
	then require(game:GetService("ReplicatedStorage").Shared.Toys.Config)
	else require("../../shared/Toys/Config")
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Toys.Logic)
	else require("../../shared/Toys/Logic")
local Levels = if script
	then require(game:GetService("ReplicatedStorage").Shared.Levels)
	else require("../../shared/Levels")

export type Deps = {
	now: () -> number, -- monotonic seconds
	-- Root part position in the player's own plot space, nil when the player may not play (no plot, dead, no session).
	where: (player: any) -> any?,
	progress: (player: any) -> any?,
	purchases: any, -- Purchases.json
	income: (player: any) -> number,
	pay: (player: any, coins: number) -> (),
	allow: (player: any) -> boolean, -- rate limit (Guard), asked only for well formed packets
}

-- Paying toys: how many of them stand on a plot, where, and how long they need between two uses.
local spots = {
	garden = function(index: number)
		return Config.garden.bushes[index]
	end,
	lever = function(index: number)
		return if index == 1 then Config.lever.at else nil
	end,
}
local waits = { garden = Config.garden.regrow, lever = Config.lever.cooldown }

local Service = {}

function Service.new(deps: Deps)
	local used: { [any]: { [string]: number } } = {}
	local self = {}

	-- Returns the coins paid, 0 when the request is refused.
	function self.request(player: any, kind: any, index: any): number
		local spot = type(kind) == "string" and spots[kind] and type(index) == "number" and spots[kind](index)
		if not spot then
			return 0
		end
		local rules = Config[kind]
		local p = deps.progress(player)
		local item = p and Levels.index(deps.purchases, rules.unlock)
		if not p or not item or not Levels.owned(deps.purchases, p, item) then
			return 0
		end
		local at = deps.where(player)
		-- written as "not <=" so a NaN position is refused too
		if
			not at
			or not (Logic.flat(at.X, at.Z, spot.x, spot.z) <= rules.reach + Config.request.slack)
			or not (math.abs(at.Y) <= 40)
		then
			return 0
		end
		local key = kind .. index
		local row = used[player] or {}
		local now = deps.now()
		if Logic.left(row[key], waits[kind], now) > 0 then
			return 0
		end
		local coins = Logic.coins(deps.income(player), rules.seconds, Config.maxCoins)
		row[key] = now
		used[player] = row
		if coins > 0 then
			deps.pay(player, coins)
		end
		return coins
	end

	-- A Toy packet exactly as the client fired it: (kind, index), nothing else.
	function self.packet(player: any, ...: any): number
		local kind, index = ...
		if
			select("#", ...) ~= 2
			or type(kind) ~= "string"
			or #kind > 16
			or type(index) ~= "number"
			or index ~= index
			or index % 1 ~= 0
			or index < 1
			or index > 16
			or not deps.allow(player)
		then
			return 0
		end
		return self.request(player, kind, index)
	end

	function self.remove(player: any)
		used[player] = nil
	end
	return self
end

return Service
