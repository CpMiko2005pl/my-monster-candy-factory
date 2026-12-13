--!strict
local C = if script then require(script.Parent.Parent.FeatureConfig) else require("../FeatureConfig")
local DailyGift = {}
export type State = { nextDay: number, lastDay: number }

function DailyGift.new(): State
	return { nextDay = 1, lastDay = -1 }
end

function DailyGift.valid(s: any): boolean
	return type(s) == "table"
		and type(s.nextDay) == "number"
		and s.nextDay % 1 == 0
		and s.nextDay >= 1
		and s.nextDay <= #C.gifts
		and type(s.lastDay) == "number"
		and s.lastDay % 1 == 0
		and (s.lastDay >= 0 or (s.lastDay == -1 and s.nextDay == 1))
end

function DailyGift.claim(s: State, now: number): (State, number)
	local day = math.floor(now / C.daySeconds)
	if not (day > s.lastDay and day < math.huge) then
		return s, 0
	end
	return { nextDay = s.nextDay % #C.gifts + 1, lastDay = day }, C.gifts[s.nextDay]
end
return DailyGift
