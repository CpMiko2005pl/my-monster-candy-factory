--!strict
-- Playtime gifts (docs/GRYWALNOSC.md point 11): fixed contents, shown before opening, no draw of any kind.
-- Times are minutes of play counted by the server and added up over one UTC day, so changing
-- servers never hands out the same package twice. Coin gifts together pay 30+60+180 = 270 seconds
-- of income, under 5% of a 30-40 minute run; the Frenzy and the belt skin pay no coins at all.
return table.freeze({
	daySeconds = 86400,
	claimCooldown = 1, -- Guard limit for ClaimPlaytime, seconds
	decor = "rainbow", -- permanent belt skin from package 4
	at = table.freeze({ 180, 480, 900, 1500, 2400 }), -- 3, 8, 15, 25, 40 minutes
	rewards = table.freeze({
		table.freeze({ kind = "coins", seconds = 30 }),
		table.freeze({ kind = "coins", seconds = 60 }),
		table.freeze({ kind = "fever", seconds = 0 }),
		table.freeze({ kind = "decor", seconds = 0 }),
		table.freeze({ kind = "coins", seconds = 180 }),
	}),
})
