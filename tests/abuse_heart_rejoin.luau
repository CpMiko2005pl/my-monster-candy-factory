--!strict
-- The Straż rejoin case: a heart pays the owner 10 seconds of income once per pair per
-- 10 minutes, and leaving + rejoining the same server (Service.remove) must not reset
-- that. remove() drops only the pairs whose cooldown already expired.
local Service = require("../src/server/Neighbors/Service")
local Logic = require("../src/shared/Neighbors/Logic")
local Config = require("../src/shared/Neighbors/Config")
local time = 0
local paid = 0
local function yes()
	return true
end
local function position()
	return { X = 0, Z = 0 }
end
local service = Service.new({
	now = function()
		return time
	end,
	plots = 2,
	progress = yes,
	where = position,
	plotPos = position,
	allow = yes,
	ownerOf = function()
		return 2
	end,
	id = function(player)
		return player
	end,
	name = tostring,
	countHeart = yes,
	income = function()
		return 1
	end,
	pay = function(_, n)
		paid += n
	end,
	tell = function() end,
} :: any)
assert(service.heart(1, 2))
service.remove(1)
time = Config.heartGap + 1
assert(not service.heart(1, 2) and paid == Config.heartBonusSeconds, "rejoining bypassed the pair cooldown")
time = Config.heartCooldown
assert(service.heart(1, 2))

-- Pruning drops exactly the expired pairs; a live pair survives anyone's leave.
do
	local last: { [string]: number } = { ["1:2"] = 0, ["3:2"] = Config.heartCooldown - 1, ["4:2"] = 0 / 0 }
	local removed = Logic.pruneHearts(last, Config.heartCooldown)
	assert(removed == 2 and last["1:2"] == nil and last["4:2"] == nil and last["3:2"] ~= nil)
	assert(Logic.pruneHearts(last, Config.heartCooldown) == 0)
	assert(Logic.pruneHearts(last, 2 * Config.heartCooldown - 1) == 1 and next(last) == nil)
end

print("abuse_heart_rejoin OK")
