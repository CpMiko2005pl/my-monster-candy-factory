--!strict
local C = if script
	then require(game:GetService("ReplicatedStorage").Shared.Surprises.Config)
	else require("../../shared/Surprises/Config")
-- Leave a whole number of legal intervals before the shared slot.
return function(now: number, party: number): number
	local remaining = party - now
	if remaining <= C.maxGap then
		return party
	end
	local slots = math.random(math.ceil(remaining / C.maxGap), math.floor(remaining / C.minGap))
	local low = math.max(C.minGap, remaining - (slots - 1) * C.maxGap)
	local high = math.min(C.maxGap, remaining - (slots - 1) * C.minGap)
	return now + low + math.random() * (high - low)
end
