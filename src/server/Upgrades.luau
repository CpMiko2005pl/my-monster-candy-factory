--!strict
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local Recipes = if shared then require(shared.Recipes) else require("../shared/Recipes")
local config = if shared
	then require(shared.Recipes.Config)
	else require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Recipes/Config.json"))
local Upgrades = {}
local function apply(e: any, state: any)
	e.session.data.recipes = state
	e.effects = Recipes.effects(config, state)
end
function Upgrades.load(e: any)
	local p = e.session.data
	apply(e, Recipes.load(config, p.recipes, p.rebirths))
	if p.startCount == nil then
		p.startCount = e.effects.startCount
	end
end
function Upgrades.rebirth(e: any)
	local p = e.session.data
	apply(e, Recipes.sync(config, p.recipes, p.rebirths))
	p.startCount = e.effects.startCount
	p.count = p.startCount
end
function Upgrades.change(e: any, name: string, id: string?, now: number): boolean
	local p = e.session.data
	local old = p.recipes
	if name == "BuyRecipe" and id then
		local state, bought = Recipes.buy(config, old, id)
		if bought then
			apply(e, state)
			return true
		end
	elseif name == "RefundRecipes" and p.count <= p.startCount then
		local state, points = Recipes.reset(config, old, now)
		if points > 0 then
			p.count = 0
			p.startCount = 0
			p.levels, p.ahead = nil, nil
			apply(e, state)
			return true
		end
	end
	return false
end
return Upgrades
