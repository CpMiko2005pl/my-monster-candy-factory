--!strict
local config = {
	enabled = true,
	startsAt = 1797120000, -- 2026-12-13 UTC
	firstGift = 1797292800, -- 2026-12-15 UTC
	endsAt = 1798848000, -- 2027-01-02 UTC, exclusive
	daySeconds = 86400,
	gifts = table.freeze({ 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 100, 65, 70, 75, 80, 85, 90, 150 }),
	flakes = 30,
	maxHats = 10,
}
function config.active(now: number): boolean
	return config.enabled and now >= config.startsAt and now < config.endsAt
end
return table.freeze(config)
