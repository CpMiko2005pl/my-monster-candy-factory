--!strict
local Session = require("../src/server/Session")
local L = require("../src/server/Social/Logic")
local C = require("../src/shared/SocialConfig")
local settings = require("../src/shared/Settings")
local db = Session.memory()
local clock = 0
local function open(token: string)
	local s = Session.new(db, 42, token, settings, function()
		return clock
	end, function() end)
	local ok = Session.load(s, function()
		return { coins = 19 }
	end, function(p)
		return L.valid(p.social)
	end, function()
		return true
	end)
	return s, ok
end

local first, loaded = open("a")
assert(loaded)
local _, duplicate = open("b")
assert(not duplicate)
first.data.social = assert(L.heart(L.new(), 7, 42, 42, 0, clock))
assert(Session.save(first, true))
local second, reloaded = open("c")
assert(reloaded and second.data.social.total == 1 and second.data.coins == 19)
assert(not L.heart(second.data.social, 7, 42, 42, 0, clock))
assert(Session.save(second, true))
clock = C.day
local third, again = open("d")
assert(again)
third.data.social = assert(L.heart(third.data.social, 7, 42, 42, 0, clock))
assert(third.data.social.total == 2 and third.data.coins == 19)
assert(Session.save(third, true))
db("42", function(record)
	record.data.social.voters["7"] = "bad"
	return record
end)
local broken, ok = open("e")
assert(not ok and not Session.save(broken, true))
print("Social session OK")
