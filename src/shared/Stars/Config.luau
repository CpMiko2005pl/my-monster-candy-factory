--!strict
local items: { [string]: { price: number, tradeable: boolean } } = {
	mint = { price = 4, tradeable = true },
	scoop = { price = 8, tradeable = false },
	berry = { price = 10, tradeable = true },
	magnet = { price = 14, tradeable = false },
	bow = { price = 18, tradeable = true },
	lamp = { price = 22, tradeable = true },
	turbo = { price = 30, tradeable = false },
	crown = { price = 40, tradeable = true },
}
return {
	items = items,
	rewards = { feed = 5, catch = 1, gourmet = 1 },
	cooldown = 0.4,
	islandRadius = 184,
	stallReach = 14,
	scoopSeconds = 1,
	candyReach = 5,
	magnetRadius = 4,
	turboSeconds = 1,
	limit = 2 ^ 53 - 1,
}
