--!strict
-- Rate rules with no Roblox types, so they can be tested: a minimum gap, a purchase streak and a flicker limit.
local Pace = {}

-- allow(now) is true at most once per `gap` seconds.
function Pace.gap(gap: number): (number) -> boolean
	local last = -1e9
	return function(now)
		if now - last >= gap then
			last = now
			return true
		end
		return false
	end
end

-- hit(now) returns how many hits fall inside the last `window` seconds, this one included.
function Pace.streak(window: number): (number) -> number
	local times: { number } = {}
	return function(now)
		table.insert(times, now)
		while #times > 0 and now - times[1] > window do
			table.remove(times, 1)
		end
		return #times
	end
end

-- Nothing may flash more than `perSecond` times a second. try(now) says whether one more flash is allowed.
function Pace.flicker(perSecond: number): (number) -> boolean
	local times: { number } = {}
	return function(now)
		while #times > 0 and now - times[1] >= 1 do
			table.remove(times, 1)
		end
		if #times >= perSecond then
			return false
		end
		table.insert(times, now)
		return true
	end
end

return Pace
