--!strict
local C = if script then require(script.Parent.Parent.FeatureConfig) else require("../FeatureConfig")
local Gourmet = {}
export type State = { id: number, opened: number, nextAt: number, expires: number, flavor: string }

function Gourmet.new(): State
	return { id = 0, nextAt = 0, opened = 0, expires = 0, flavor = "" }
end

local function finite(n: any): boolean
	return type(n) == "number" and n >= 0 and n < math.huge
end

function Gourmet.valid(s: any): boolean
	if
		type(s) ~= "table"
		or not finite(s.opened)
		or not finite(s.id)
		or s.id % 1 ~= 0
		or not finite(s.nextAt)
		or not finite(s.expires)
	then
		return false
	end
	if s.flavor == "" then
		return s.opened == 0 and s.expires == 0 and (s.id == 0 or s.nextAt > 0)
	end

	return s.id > 0
		and s.expires == s.opened + C.orderLifetime
		and s.nextAt >= s.opened + C.orderMin
		and s.nextAt <= s.opened + C.orderMax
		and type(s.flavor) == "string"
		and table.find(C.flavors, s.flavor) ~= nil
end

local function clear(s: State): State
	return { id = s.id, nextAt = s.nextAt, opened = 0, expires = 0, flavor = "" }
end

-- Rolls are independent uniform server inputs in [0, 1).
function Gourmet.tick(s: State, now: number, delayRoll: number, flavorRoll: number, unlocked: number): State
	if now < s.nextAt or unlocked < 1 then
		return if s.flavor ~= "" and now >= s.expires then clear(s) else s
	end
	local delay = C.orderMin + math.floor(delayRoll * (C.orderMax - C.orderMin + 1))
	if s.nextAt == 0 then
		return { id = s.id, nextAt = now + delay, opened = 0, expires = 0, flavor = "" }
	end
	local index = 1 + math.floor(flavorRoll * math.min(unlocked, #C.flavors))
	return {
		id = s.id + 1,
		nextAt = now + delay,
		opened = now,
		expires = now + C.orderLifetime,
		flavor = C.flavors[index],
	}
end

function Gourmet.serve(s: State, now: number, id: any, rate: number): (State, number)
	if id ~= s.id or s.flavor == "" or not (now >= s.opened and now < s.expires) or not finite(rate) or rate == 0 then
		return s, 0
	end
	return clear(s), math.floor(rate * C.tipSeconds)
end
return Gourmet
