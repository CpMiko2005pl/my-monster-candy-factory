--!strict
-- Every number of player trading. Read by the server (rules) and the client (ranges, timers).
return table.freeze({
	requestRadius = 20, -- click / proximity ask: the other player must stand this close
	tradeRadius = 60, -- an open trade ends when the two walk farther apart than this
	inviteSeconds = 20, -- time to accept or decline an invitation
	countdownSeconds = 3, -- both ready: visible countdown before the swap, still cancellable
	sessionSeconds = 180, -- an open trade window closes itself after this
	requestCooldown = 5, -- one invitation per sender per this many seconds
	pairLimit = 3, -- invitations to the same player inside pairWindow
	pairWindow = 60,
	remoteCooldown = 0.2, -- Guard gap for the Trade remote as a whole
	maxStars = 100000, -- most Candy Stars in one offer
	maxItemKinds = 8, -- most different items in one offer
	maxPerItem = 999, -- most copies of one item in one offer
	maxIdBytes = 32, -- longest accepted item id
	journalCap = 30, -- trade ids kept in each profile (p.tradeLog)
	ledgerStore = "CandyTrades_v1", -- DataStore with one trade index record per player
	ledgerCap = 20, -- most unfinished trades kept in one player's index record
	ledgerRetention = 2592000, -- seconds (30 days): older index entries are dropped on read
	ledgerAttempts = 3, -- tries per ledger write before the caller gives up
	tilePc = 88, -- item tile size in px on a big screen
	tilePhone = 68, -- item tile size in px on a small screen
	holdDelay = 0.35, -- press-and-hold on -/+ starts repeating after this
	holdStep = 0.25, -- repeat gap while holding -/+ (above remoteCooldown)
})
