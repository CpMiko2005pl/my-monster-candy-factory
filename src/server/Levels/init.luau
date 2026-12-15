--!strict
-- Server side of machine levels: LevelUp(id, 1 | 10 | -1) and the Lv_<id> attributes on PlotN.Factory.
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local C = if shared then require(shared.Purchases) else nil
local Levels = if shared then require(shared.Levels) else require("../shared/Levels")
local ServerLevels = {}

local function config(c: any?): any
	return c or C
end

-- Publishes every level and the price factor, so the client can price levels itself.
function ServerLevels.sync(m: any, p: any, discount: number, c: any?)
	local cfg = config(c)
	if m:GetAttribute("PriceMult") ~= discount then
		m:SetAttribute("PriceMult", discount)
	end
	for i, item in cfg.purchases do
		local level = if i <= p.count then Levels.get(p, item.id) else nil
		if m:GetAttribute("Lv_" .. item.id) ~= level then
			m:SetAttribute("Lv_" .. item.id, level)
		end
	end
end

-- Caller has already run the production step, so income earned at the old rate is booked first.
function ServerLevels.up(player: any, e: any, id: string, amount: number, c: any?): number
	local cfg = config(c)
	local p = e.session.data
	local bought = Levels.buy(cfg, p, id, amount, e.effects and e.effects.priceMult or 1)
	if bought > 0 then
		player:SetAttribute("Coins", p.coins)
		if e.model then
			e.model:SetAttribute("Lv_" .. id, Levels.get(p, id))
		end
	end
	return bought
end

-- The free belt to the wallet: income is collected for the player, like the old auto pass.
function ServerLevels.belt(p: any, c: any?): boolean
	return Levels.belt(config(c), p)
end

return ServerLevels
