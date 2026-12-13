--!strict
local Guard = {}

function Guard.finite(value: any): boolean
	return type(value) == "number" and value > -math.huge and value < math.huge
end

function Guard.id(value: any): boolean
	return Guard.finite(value) and value > 0 and value < 2 ^ 53 and value % 1 == 0
end

function Guard.text(value: any, maxBytes: number): boolean
	return type(value) == "string"
		and #value > 0
		and #value <= maxBytes
		and not string.find(value, "%c")
		and utf8.len(value) ~= nil
end

function Guard.new(cooldowns: { [string]: number }, now: () -> number)
	local deadlines: { [number]: { [string]: number } } = {}
	local function allow(userId: number, event: string): boolean
		if not Guard.id(userId) or type(event) ~= "string" then
			return false
		end
		local delay = cooldowns[event]
		if not Guard.finite(delay) or delay <= 0 then
			return false
		end
		local current = now()
		local row = deadlines[userId] or {}
		if not Guard.finite(current) or (row[event] and current < row[event]) then
			return false
		end
		row[event] = current + delay
		deadlines[userId] = row
		return true
	end
	return {
		allow = allow,
		remove = function(userId: number)
			if Guard.id(userId) then
				deadlines[userId] = nil
			end
		end,
	}
end

return Guard
