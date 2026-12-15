--!strict
export type Item = { id: string, robloxId: number, price: number, pass: boolean, minutes: number?, enabled: boolean? }
-- enabled = false takes a product off sale: not shown, no quote, no receipt accepted. The code stays.
local items: { Item } = {
	{ id = "boots", robloxId = 0, price = 79, pass = true },
	-- Off sale: every player gets the belt to the wallet for free (Levels.belt).
	{ id = "auto", robloxId = 0, price = 149, pass = true, enabled = false },
	{ id = "double", robloxId = 0, price = 199, pass = true },
	{ id = "vip", robloxId = 0, price = 249, pass = true },
	{ id = "haunted", robloxId = 0, price = 299, pass = true },
	{ id = "ice", robloxId = 0, price = 299, pass = true },
	{ id = "galaxy", robloxId = 0, price = 399, pass = true },
	{ id = "small", robloxId = 0, price = 25, pass = false, minutes = 15, enabled = false },
	{ id = "large", robloxId = 0, price = 79, pass = false, minutes = 60, enabled = false },
	{ id = "rain", robloxId = 0, price = 49, pass = false },
}
return table.freeze(items)
