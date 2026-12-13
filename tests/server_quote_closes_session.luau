--!strict
local S = require("../src/server/Session")
local E = require("../src/shared/Economy")
local settings = require("../src/shared/Settings")
local catalog = require("../src/shared/ShopCatalog")
local R = require("../src/server/Store/Receipts")
local db, archive = S.memory(), S.memory()
local down, now = false, 100
local function update(key, f)
	if down then
		error("datastore throttled")
	end
	return db(key, f)
end
local s = S.new(update, 42, "a", settings, function()
	return now
end, function() end)
assert(S.load(s, E.new, function()
	return true
end, function()
	return true
end))
s.data.coins = 500 -- progress made since the last save
local items = {}
for i, v in catalog do
	items[i] = table.clone(v)
	items[i].robloxId = i
	items[i].enabled = nil -- exercise the pack code even while the catalog has it off
end
local shop = R.new(
	items,
	100,
	function()
		return s
	end,
	S.save,
	archive,
	function()
		return 10
	end
)
down = true -- one hiccup
local value = shop.quote(42, 8)
print("quote:", value, "state:", s.state)
assert(value == nil and s.state == "active")
down = false
now += 5
assert(S.save(s, true))
local again = S.new(update, 42, "b", settings, function()
	return now
end, function() end)
local ok = S.load(again, E.new, function()
	return true
end, function()
	return true
end)
print("rejoin after 5 s:", ok)
assert(ok and again.data.coins == 500 and again.data.quotes == nil)
