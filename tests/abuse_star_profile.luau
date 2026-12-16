--!strict
local Profile = require("../src/server/Profile")
local Session = require("../src/server/Session")
local Stars = require("../src/server/Stars")
local C = require("../src/shared/Stars/Config")
local Trade = require("../src/shared/Trade/Config")
local serde = require("@lune/serde")
local purchases = serde.decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
local p: any = require("../src/shared/Economy").new()
local function valid(data: any)
	return Profile.valid(purchases, data)
end
assert(valid(p))
Profile.prepare(p, "en")
assert(p.stars == 0 and p.starsEarned == 0 and next(p.items) == nil)
local player: any = { SetAttribute = function() end }
Stars.start(function()
	return p
end)
local unknown = Stars.add(player, 1, "other")
print("Unknown reward accepted", unknown)
for id, item in C.items do
	p.items[id] = if item.tradeable then C.limit else 1
end
p.tradeLog = table.create(Trade.journalCap, string.rep("a", 64))
assert(valid(p))
print("Prepared profile bytes", #serde.encode("json", p))
local now = 0
local memory = Session.memory()
local function open(token: string)
	local s = Session.new(memory, 1, token, { lease = 10, attempts = 1 }, function()
		return now
	end, function() end)
	return s, Session.load(
		s,
		function()
			return p
		end,
		valid,
		function()
			return true
		end
	)
end
local s, ok = open("one")
assert(ok and Session.save(s, false))
s.data.items.mint = 1
s.data.tradeLog[1] = "pending"
local _, busy = open("two")
assert(not busy)
now = 11
local nextSession, loaded = open("two")
assert(loaded and not Session.save(s, false))
local isolated = nextSession.data.items.mint == C.limit and nextSession.data.tradeLog[1] ~= "pending"
print("Saved inventory and journal isolated", isolated)
for _, bad in
	{
		table.create(Trade.journalCap + 1, "id"),
		false,
		{ [2] = "id" },
		{ x = "id" },
		{ 1 },
		{ "" },
		{
			string.rep("x", 65),
		},
		{
			"\255",
		},
	}
do
	p.tradeLog = bad
	assert(not valid(p), "invalid journal accepted")
end
assert(isolated and not unknown)
