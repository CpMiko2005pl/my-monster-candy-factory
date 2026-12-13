--!strict
local C = if script then require(script.Parent.Parent.FeatureConfig) else require("../FeatureConfig")
local Offline = {}
export type State = { lastSeen: number, token: string }

function Offline.new(): State
	return { lastSeen = 0, token = "" }
end

function Offline.valid(s: any): boolean
	return type(s) == "table"
		and type(s.lastSeen) == "number"
		and s.lastSeen >= 0
		and s.lastSeen % 1 == 0
		and type(s.token) == "string"
		and (s.token ~= "" or s.lastSeen == 0)
end

function Offline.enter(s: State, now: number, token: string, rate: number): (State, number)
	if token == s.token or token == "" or now < 0 or now % 1 ~= 0 then
		return s, 0
	end
	local elapsed = if s.token == "" then 0 else math.clamp(now - s.lastSeen, 0, C.offlineLimit)
	local amount = if rate > 0 and rate < math.huge then math.floor(rate * C.offlineFraction * elapsed) else 0
	return { lastSeen = math.max(now, s.lastSeen), token = token }, amount
end

function Offline.checkpoint(s: State, now: number): State
	if s.token == "" or now % 1 ~= 0 or now <= s.lastSeen then
		return s
	end
	return { lastSeen = now, token = s.token }
end
return Offline
