--!strict
-- Neighbors (docs/SASIEDZI.md): six factories on one server should read as one small town.
-- All numbers live here; the server counts the money, the client only asks and shows.
return table.freeze({
	-- HUD: the neighbors button appears with the rest of the step-by-step HUD (docs/ODSLONA.md).
	revealSeconds = 120, -- a fresh factory sees the button after two minutes of this visit
	veteranPurchases = 4, -- a saved factory this far along (or any rebirth) sees it at once

	-- The big plate over an occupied factory, and the free-plot board.
	plateDistance = 320, -- studs: the whole town (plots sit on a ring of radius 94)
	plateHeight = 19, -- studs above the plot origin, over the roofs
	freeHeight = 7.5, -- studs: the free-plot board hangs lower, by the gate sign

	-- Visits: the server moves the visitor to the gate spawn of the target plot.
	visitGap = 2, -- seconds between two visit requests of one player (Guard)
	homeGap = 2, -- seconds between two "back home" requests (Guard)
	gate = { x = -2, y = 6, z = 31 }, -- the spawn spot in front of a plot gate (Runtime uses the same)

	-- A heart for someone else's factory: a small server-counted thank-you, never a ranking.
	-- It works from anywhere (the ♥ on the neighbors list too): the per-pair cooldown below
	-- is the whole gate, so a child never has to learn "go there first" to be kind.
	heartGap = 1, -- seconds between two heart packets of one player (Guard)
	heartCooldown = 600, -- seconds before the same player may heart the same factory again
	heartBonusSeconds = 10, -- the owner gets this many seconds of their own income

	-- Distant cheering: a firework over a factory whose owner starts a Sugar Fever or buys a machine.
	celebrateCooldown = 10, -- seconds: at most one firework per factory
	fireworkHeight = 29, -- studs above the plot origin: high over the roofs, seen across the town
	fireworkParts = 14, -- pooled client shapes per burst at the top quality level
	fireworkSize = 2.6, -- studs across one shape: big candy shapes, readable from the next street

	maxCoins = 2 ^ 53 - 1,
})
