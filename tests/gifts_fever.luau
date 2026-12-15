--!strict
-- The fever package runs on the real Clicks rules: a gift Frenzy pays exactly like a tapped one.
local Clicks = require("../src/server/Clicks/Service")
local Config = require("../src/shared/Clicks/Config")

local clock = 1000
local coins = 0
local attrs: { [string]: number } = {}
local allowedFlag = true
local player = { UserId = 7 }
local service = Clicks.new({
	now = function()
		return clock
	end,
	serverNow = function()
		return 5e6 + clock
	end,
	allowed = function()
		return allowedFlag
	end,
	rate = function()
		return 100
	end,
	pay = function(_, paid)
		coins += paid
	end,
	publish = function(_, key, value)
		attrs[key] = value
	end,
})

assert(service.forceFever(player), "the gift Frenzy did not start")
assert(attrs.FeverUntil and attrs.FeverUntil > 5e6 + clock, "FeverUntil is not in server time")
assert(attrs.Combo == Config.comboMax)

-- Taps inside the gift Frenzy are worth the Frenzy rate and stay under the Frenzy cap.
local paidFever = 0
for _ = 1, 40 do
	clock += 0.25
	paidFever += service.tap(player, 2)
end
assert(paidFever > 0, "taps in the gift Frenzy paid nothing")
assert(
	paidFever <= (Config.feverCap * Config.feverSeconds + Config.bank * 2) * 100,
	`the gift Frenzy paid {paidFever}, over the cap`
)

-- The Frenzy ends on time, like any other.
clock += Config.feverSeconds + 1
service.step()
assert(attrs.FeverUntil == 0)

-- A stranger's taps pay nothing even while a forced Frenzy runs on their bar.
allowedFlag = false
service.forceFever(player)
local before = coins
for _ = 1, 20 do
	clock += 0.25
	service.tap(player, 5)
end
assert(coins == before, "a stranger earned from the gift Frenzy")

print("gifts fever ok", paidFever)
