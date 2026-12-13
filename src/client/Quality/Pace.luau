--!strict
-- How often something is worth moving. Pure.
-- Levels: 1 weak phone, 2 phone, 3 computer.
local Pace = {}

type Tier = { reach: { number }, every: { number }, beyond: number }
-- `reach`: distance in studs up to which the matching `every` (seconds between moves) applies.
-- Values are a little under 2, 4, 6 and 12 frames at 60 per second, so a late frame does not skip a turn.
local tiers: { Tier } = {
	{ reach = { 45, 85, 170 }, every = { 0.03, 0.06, 0.19 }, beyond = 0.5 },
	{ reach = { 45, 85, 170 }, every = { 0, 0.03, 0.06 }, beyond = 0.25 },
	{ reach = { 75, 130, 260 }, every = { 0, 0.03, 0.06 }, beyond = 0.12 },
}

-- ahead, side: position in camera space; slope: half of the picture's width at distance 1; radius: size of the thing.
-- nil: off screen, do not move it at all.
function Pace.interval(
	level: number,
	distance: number,
	ahead: number,
	side: number,
	slope: number,
	radius: number
): number?
	if distance > radius then
		-- Distance to the side plane of the picture, not just to its centre line.
		local outside = (side - ahead * slope) / math.sqrt(1 + slope * slope)
		if ahead < -radius or outside > radius then
			return nil
		end
	end
	local tier = tiers[level]
	for i, reach in tier.reach do
		if distance < reach then
			return tier.every[i]
		end
	end
	return tier.beyond
end

-- Customers one site may show: rank 1 is the site closest to the camera.
function Pace.guests(level: number, quota: number): number
	if level >= 3 then
		return quota
	end
	return if level == 2 then math.ceil(quota * 0.6) else math.ceil(quota * 0.35)
end

return Pace
