--!strict
local L = require("../src/server/Social/Logic")
local C = require("../src/shared/SocialConfig")
local Invite = require("../src/client/Social/Invite")
assert(L.friend(function(id)
	return id == 42
end, 42))
assert(not L.friend(function()
	error("offline")
end, 42))
assert(not L.friend(function()
	return false
end, 42))
local calls = 0
local enabled = false
local click = Invite.new(C.inviteCooldown, function()
	return enabled
end, function()
	calls += 1
end)
assert(calls == 0)
assert(click(0) == false and calls == 0)
enabled = true
assert(click(1) == nil and calls == 0)
assert(click(C.inviteCooldown) == true and calls == 1)
local broken = Invite.new(0, function()
	error("offline")
end, function()
	calls += 1
end)
assert(broken(0) == false and calls == 1)

local q = L.queue()
local records = {}
local function update(stat, key, transform)
	records[key] = transform(records[key]) or records[key]
end
local function noop() end
q.offer("Rebirths", "7", 0)
q.offer("Rebirths", "9", 0 / 0)
q.flush(update, noop, noop)
assert(records["7"] == 0 and records["9"] == nil)
q.offer("Rebirths", "7", 3)
local attempts = 0
q.flush(function(stat, key, transform)
	attempts += 1
	update(stat, key, transform)
	if attempts == 1 then
		error("lost acknowledgement")
	end
end, noop, noop)
assert(attempts == 2 and records["7"] == 3)
q.offer("Rebirths", "7", 2)
q.flush(update, noop, noop)
assert(records["7"] == 3)
local a = L.new()
local snapshot = table.clone({ social = a })
local updated = assert(L.heart(a, 3, 5, 5, 0, 1))
assert(snapshot.social.total == 0 and next(snapshot.social.voters) == nil)
assert(not L.heart(updated, 3, 5, 5, 0, 2))
print("Social services OK")
