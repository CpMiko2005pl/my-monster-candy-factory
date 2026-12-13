--!strict
-- Every number of the daily quests lives here. Minutes are minutes of income at the rate when the quest is completed.
export type Def = {
	id: string,
	event: string,
	tier: string,
	goal: number?,
	paceMax: number?,
	minutes: number,
	fast: number?,
	slow: number?,
	needsUndiscovered: number?,
}
local short, long = 0.5, 1
return table.freeze({
	daySeconds = 86400,
	perDay = 3,
	minRate = 2,
	-- Purchase times of tools/balance.py ignore tips and the Glutton, so real play is 0.7..0.85 of them.
	paceFast = 0.7,
	paceSlow = 0.85,
	paceMin = 260,
	maxProgress = 100000,
	collectGap = 10,
	feedSlack = 2,
	caps = table.freeze({ collect = 1, gourmet = 1, buy = 1, discover = 1, rebirth = 1, feed = 120, online = 120 }),
	minSeconds = 180,
	maxSeconds = 900,
	-- Seconds per unit: fast = a perfect player, slow = a relaxed one.
	quests = table.freeze({
		{ id = "collect_s", event = "collect", tier = "short", goal = 30, minutes = short, fast = 10, slow = 20 },
		{ id = "gourmet_s", event = "gourmet", tier = "short", goal = 5, minutes = short, fast = 40, slow = 90 },
		{ id = "feed_s", event = "feed", tier = "short", goal = 300, minutes = short, fast = 1, slow = 1.5 },
		{ id = "online_s", event = "online", tier = "short", goal = 300, minutes = short, fast = 1, slow = 1 },
		{ id = "buy_s", event = "buy", tier = "short", paceMax = 600, minutes = short },
		{
			id = "discover_s",
			event = "discover",
			tier = "short",
			goal = 1,
			minutes = short,
			fast = 200,
			slow = 700,
			needsUndiscovered = 6,
		},
		{ id = "collect_l", event = "collect", tier = "long", goal = 45, minutes = long, fast = 10, slow = 20 },
		{ id = "gourmet_l", event = "gourmet", tier = "long", goal = 8, minutes = long, fast = 40, slow = 90 },
		{ id = "feed_l", event = "feed", tier = "long", goal = 600, minutes = long, fast = 1, slow = 1.5 },
		{ id = "online_l", event = "online", tier = "long", goal = 600, minutes = long, fast = 1, slow = 1 },
		{ id = "buy_l", event = "buy", tier = "long", paceMax = 1050, minutes = long },
		{
			id = "discover_l",
			event = "discover",
			tier = "long",
			goal = 2,
			minutes = long,
			fast = 100,
			slow = 450,
			needsUndiscovered = 8,
		},
		{ id = "rebirth_l", event = "rebirth", tier = "long", paceMax = 1050, minutes = long },
	} :: { Def }),
})
