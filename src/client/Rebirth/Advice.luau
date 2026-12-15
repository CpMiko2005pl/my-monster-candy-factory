--!strict
-- What to buy first in the Golden Recipes panel: one upgrade, never more. Pure logic, tested in tests/rebirth_party.luau.
-- Order: a head start (free items right after the rebirth), then belt income, then cheaper prices, then the rest.
local Advice = {}

Advice.order = table.freeze({ "start", "belt", "discount", "tips", "window", "runner", "gobbler", "rain", "offline" })

-- `cost(id)` is the price of the next level (nil when maxed), `free` the number of unspent Golden Recipes.
-- Returns the first upgrade of the order that the player can pay for now, else nil.
function Advice.pick(cost: (string) -> number?, free: number): string?
	for _, id in Advice.order do
		local price = cost(id)
		if price and price <= free then
			return id
		end
	end
	return nil
end

return Advice
