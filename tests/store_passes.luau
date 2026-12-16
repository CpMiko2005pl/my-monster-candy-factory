--!strict
local Passes = require("../src/server/Store/Passes")
local items = require("../src/shared/ShopCatalog")
local settings = require("../src/shared/Settings")
local catalog = {}
for i, v in items do
	catalog[i] = table.clone(v)
	catalog[i].robloxId = i
end
local calls, delays = 0, 0
local mode = "retry"
local function owns(user, id)
	assert(user == 42 and id <= 7 and id > 0)
	calls += 1
	if mode == "fail" or (mode == "retry" and calls == 1) then
		error("offline")
	end
	if mode == "slow" and id == 1 then
		coroutine.yield()
	end
	return mode == "retry" and id ~= 2
end
local function new(list)
	return Passes.new(list, owns, function()
		delays += 1
	end, settings.attempts, { double = 2, vip = 1.1, speed = 24 })
end
local unlisted = {}
for i, v in items do
	unlisted[i] = table.clone(v)
	unlisted[i].robloxId = 0
end
local disabled = new(unlisted)
disabled.refresh(42)
assert(not disabled.finished(42, 0, true) and calls == 0)
local p = new(catalog)
local e = p.refresh(42)
assert(
	e.income == 2.2 and e.speed == 24 and not e.auto and e.vip and e.skins.ice and e.skins.galaxy and e.skins.haunted
)
assert(calls == 8 and delays == 1)
e.skins.ice = false
assert(p.effects(42).skins.ice and calls == 8)
assert(not p.finished(42, 2, false) and not p.finished(42, 8, true) and not p.finished(42, 0, true))
assert(p.finished(42, 2, true) and p.effects(42).auto)
mode = "fail"
assert(p.refresh(42).income == 2.2 and calls == 8 + 7 * settings.attempts)
p.remove(42)
assert(p.effects(42).income == 1 and not p.effects(42).speed)
mode = "slow"
local function slow()
	p.refresh(42)
end
local co = coroutine.create(slow)
assert(coroutine.resume(co))
assert(p.finished(42, 1, true))
assert(coroutine.resume(co) and p.effects(42).speed == 24)
co = coroutine.create(slow)
assert(coroutine.resume(co))
p.remove(42)
assert(coroutine.resume(co) and not p.effects(42).speed)
