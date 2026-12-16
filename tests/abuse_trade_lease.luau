--!strict
local Session = require("../src/server/Session")
local now = 0
local memory = Session.memory()
local during: any
local function open(id: number, token: string)
	local s = Session.new(
		function(key, transform)
			if during then
				during()
			end
			return memory(key, transform)
		end,
		id,
		token,
		{ lease = 10, attempts = 1 },
		function()
			return now
		end,
		function() end
	)
	local ok = Session.load(s, function()
		return { stars = 20 }
	end, function()
		return true
	end, function()
		return true
	end)
	return if ok then s else nil
end
local a = assert(open(1, "a"))
local b = assert(open(2, "b"))
local blocked = false
during = function()
	during = nil
	blocked = b.state == "saving" and not Session.save(b, true)
end
assert(Session.save(a, false, true, b))
assert(blocked and b.state == "active", "partner can leave or spend before first save completes")
during = function()
	during = nil
	assert(a.state == "saving" and not Session.save(a, false))
end
assert(Session.save(b, false, true, a))
assert(a.state == "active")
now = 11
local nextB = assert(open(2, "new"))
assert(not Session.save(b, false, true, a))
assert(a.state == "active" and nextB.state == "active")
