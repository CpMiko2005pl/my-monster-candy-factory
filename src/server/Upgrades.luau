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
end
function Upgrades.rebirth(e: any)
	local p = e.session.data
	apply(e, Recipes.sync(config, p.recipes, p.rebirths))
	p.count = e.effects.startCount
end
function Upgrades.change(e: any, name: string, id: string?, now: number): boolean
	local old = e.session.data.recipes
	if name == "BuyRecipe" and id then
		local state, bought = Recipes.buy(config, old, id)
		if bought then
			apply(e, state)
			return true
		end
	elseif name == "RefundRecipes" and e.session.data.count == 0 then
		local state, points = Recipes.reset(config, old, now)
		if points > 0 then
			apply(e, state)
			return true
		end
	end
	return false
end
return Upgrades
