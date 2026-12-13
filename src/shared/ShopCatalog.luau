--!strict
export type Item = { id: string, robloxId: number, price: number, pass: boolean, minutes: number? }
local items: { Item } = {
	{ id = "boots", robloxId = 0, price = 79, pass = true },
	{ id = "auto", robloxId = 0, price = 149, pass = true },
	{ id = "double", robloxId = 0, price = 199, pass = true },
	{ id = "vip", robloxId = 0, price = 249, pass = true },
	{ id = "haunted", robloxId = 0, price = 299, pass = true },
	{ id = "ice", robloxId = 0, price = 299, pass = true },
	{ id = "galaxy", robloxId = 0, price = 399, pass = true },
	{ id = "small", robloxId = 0, price = 25, pass = false, minutes = 15 },
	{ id = "large", robloxId = 0, price = 79, pass = false, minutes = 60 },
	{ id = "rain", robloxId = 0, price = 49, pass = false },
}
return table.freeze(items)
