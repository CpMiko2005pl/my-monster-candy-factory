--!strict
local C = if script then require(script.Parent.Parent.FeatureConfig) else require("../FeatureConfig")
local Gobbler = {}
export type State = { fill: number, rainEnd: number }

function Gobbler.new(): State
	return { fill = 0, rainEnd = 0 }
end

function Gobbler.valid(s: any): boolean
	return type(s) == "table"
		and type(s.fill) == "number"
		and s.fill >= 0
		and s.fill < C.fillSeconds
		and type(s.rainEnd) == "number"
		and s.rainEnd >= 0
		and s.rainEnd < math.huge
end

local function extend(s: State, now: number, cycles: number): number
	return math.max(now, s.rainEnd) + cycles * C.rainSeconds
end
function Gobbler.rain(s: State, now: number): State
	return { fill = s.fill, rainEnd = extend(s, now, 1) }
end

function Gobbler.feed(s: State, now: number, sales: number, totalRate: number): (State, boolean)
	if not (sales > 0 and sales < math.huge and totalRate > 0 and totalRate < math.huge) then
		return s, false
	end
	-- Measure sales in seconds at the current aggregate rate, including active bonuses.
	local fill = s.fill + sales / totalRate
	if fill < C.fillSeconds then
		return { fill = fill, rainEnd = s.rainEnd }, false
	end
	local cycles = math.floor(fill / C.fillSeconds)
	return { fill = fill % C.fillSeconds, rainEnd = extend(s, now, cycles) }, true
end

function Gobbler.income(s: State, now: number, base: number, album: number, passes: number): number
	return base * album * passes * (if now < s.rainEnd then C.rainMultiplier else 1)
end
return Gobbler
