--!strict
return table.freeze({
	daySeconds = 86400,
	gifts = table.freeze({ 10, 50, 250, 1000, 5000, 25000, 100000 }),
	offlineFraction = 0.25,
	offlineLimit = 7200,
	speciesCount = 24,
	pageSize = 6,
	pageBonus = 0.03,
	fillSeconds = 600,
	rainSeconds = 120,
	rainMultiplier = 2,
	orderMin = 40,
	orderMax = 50,
	orderLifetime = 20,
	tipSeconds = 10,
	flavors = table.freeze({ "strawberry", "lime", "chili", "fizzy", "mint", "jelly", "thunder", "galaxy" }),
})
