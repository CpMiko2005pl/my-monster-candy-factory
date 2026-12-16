--!strict
-- Hostile Trade requests through Service.handle (the exact entry the remote uses):
-- forged ids, NaN and fractional amounts, unknown and account-bound items, self-trades,
-- double trades, ready/offer spam and request floods. Nothing may move and nothing may error.
local Service = require("../src/server/Trade/Service")
local Config = require("../src/shared/Trade/Config")

local clock = 0
local players: { [number]: any } = {}
local function make(userId: number): any
	local p = {
		UserId = userId,
		Name = "P" .. userId,
		stars = 100,
		items = { hat = 2, perm_upgrade = 1 },
		alive = true,
		pos = 0,
		mark = "0",
		requests = true,
		journal = {},
		inbox = {},
	}
	players[userId] = p
	return p
end
local service = Service.new({
	now = function()
		return clock
	end,
	allowed = function(p: any)
		return p.alive == true
	end,
	distance = function(a: any, b: any)
		return math.abs(a.pos - b.pos)
	end,
	findPlayer = function(userId: number)
		return players[userId]
	end,
	name = function(p: any)
		return p.Name
	end,
	userId = function(p: any)
		return p.UserId
	end,
	stars = function(p: any)
		return p.stars
	end,
	addStars = function(p: any, n: number)
		p.stars += n
		return true
	end,
	takeStars = function(p: any, n: number)
		if p.stars < n then
			return false
		end
		p.stars -= n
		return true
	end,
	items = function(p: any)
		return table.clone(p.items)
	end,
	giveItem = function(p: any, id: string, n: number)
		p.items[id] = (p.items[id] or 0) + n
		return true
	end,
	removeItem = function(p: any, id: string, n: number)
		if (p.items[id] or 0) < n then
			return false
		end
		p.items[id] -= n
		return true
	end,
	knownItem = function(id: string)
		return id == "hat" or id == "belt" or id == "perm_upgrade"
	end,
	tradeableItem = function(id: string)
		return id == "hat" or id == "belt"
	end,
	itemInfo = function(id: string)
		return { nameKey = "item_" .. id }
	end,
	requestsEnabled = function(p: any)
		return p.requests == true
	end,
	setRequestsEnabled = function(p: any, enabled: boolean)
		p.requests = enabled
		return true
	end,
	mark = function(p: any)
		return p.mark
	end,
	journalHas = function(p: any, id: string)
		return table.find(p.journal, id) ~= nil
	end,
	journalAdd = function(p: any, id: string)
		table.insert(p.journal, id)
	end,
	save = function()
		return true
	end,
	newId = function()
		return "fixed-id" -- a broken id source must not allow a second swap (journal check)
	end,
	send = function(p: any, kind: string, data: any)
		table.insert(p.inbox, { kind = kind, data = data })
	end,
})

local a, b, c = make(1), make(2), make(3)
local function totals(): (number, number)
	return a.stars + b.stars + c.stars, (a.items.hat or 0) + (b.items.hat or 0) + (c.items.hat or 0)
end
local stars0, hats0 = totals()
local nan = 0 / 0
local hostile: { any } = {
	nan,
	math.huge,
	-math.huge,
	-1,
	0,
	1.5,
	2 ^ 53,
	"1",
	"",
	string.rep("x", 10000),
	true,
	false,
	{},
	{ 1, 2 },
	{ stars = 1e12 },
	function() end,
}

-- Forged requests of every shape: no invite, no session, no movement, no error.
for _, value in hostile do
	assert(not service.handle(a, "request", value), `request {value} must be refused`)
	assert(not service.handle(a, "respond", value) or value == false)
	assert(not service.handle(a, "ready", value) or type(value) == "boolean")
	assert(not service.handle(a, "offer", value, value))
	assert(not service.handle(a, "setRequests", value) or type(value) == "boolean")
end
for _, action in { "", "Request", "trade", "swap", "give", string.rep("x", 1000) } do
	assert(not service.handle(a, action, 2))
end
assert(not service.handle(a, nil, 2))
assert(not service.handle(a, "request"))
assert(not service.handle(a, "request", 2, 2))
assert(not service.handle(a, "cancel", 1))
assert(not service.handle(nil, "request", 2))
assert(not service.handle(a, "request", 1), "no trading with yourself")
assert(not service.handle(a, "request", 999), "no trading with a player who is not here")
assert(not service.busy(a) and not service.busy(b))

-- Requests switched off: refused kindly, and the switch itself only takes a boolean.
assert(service.handle(b, "setRequests", false))
assert(b.requests == false)
assert(not service.handle(a, "request", 2))
local lastClosed = a.inbox[#a.inbox]
assert(lastClosed.kind == "closed" and lastClosed.data.key == "reasonOff")
assert(service.handle(b, "setRequests", true))

-- Flood: the same pair may be asked at most pairLimit times a minute, one ask per cooldown.
assert(service.handle(a, "request", 2))
assert(not service.handle(a, "request", 2), "a repeat ask does not restart the invite")
assert(service.handle(b, "respond", false))
assert(not service.handle(a, "request", 2), "cooldown after the decline")
clock += Config.requestCooldown + 0.1
assert(service.handle(a, "request", 2))
assert(service.handle(b, "respond", false))
clock += Config.requestCooldown + 0.1
assert(service.handle(a, "request", 2))
assert(service.handle(b, "respond", false))
clock += Config.requestCooldown + 0.1
assert(not service.handle(a, "request", 2), "fourth ask inside a minute is refused")
lastClosed = a.inbox[#a.inbox]
assert(lastClosed.kind == "closed" and lastClosed.data.key == "reasonLimit")
clock += Config.pairWindow + 1

-- Inside a real trade: forged offers never replace the stored one, a third player stays out,
-- and ready spam cannot start the countdown twice or swap twice.
assert(service.handle(a, "request", 2))
assert(service.handle(b, "respond", true))
assert(service.handle(a, "offer", 10, { hat = 1 }))
-- every packet below is invalid as an offer (bad stars, bad items table or bad counts),
-- so the stored offer must survive all of them byte for byte
for _, badStars in { nan, math.huge, -math.huge, -1, 1.5, 2 ^ 53, "10", true, {}, { 10 } } do
	assert(not service.handle(a, "offer", badStars, { hat = 1 }), `stars {badStars} must be refused`)
end
local badItems: { any } = {
	"hat",
	5,
	true,
	{ hat = nan },
	{ hat = -1 },
	{ hat = 0 },
	{ hat = 1.5 },
	{ hat = "1" },
	{ [1] = 1 },
	{ stars = 100 },
}
for _, bad in badItems do
	assert(not service.handle(a, "offer", 10, bad), "a forged items table must be refused")
end
for _, value in hostile do
	service.handle(b, "ready", value)
end
assert(not service.handle(a, "offer", 101, {}), "more stars than owned")
assert(not service.handle(a, "offer", 0, { hat = 3 }), "more hats than owned")
assert(not service.handle(a, "offer", 0, { unknown = 1 }), "unknown item id")
assert(not service.handle(a, "offer", 0, { perm_upgrade = 1 }), "account-bound item")
assert(not service.handle(a, "offer", -5, {}))
assert(not service.handle(a, "offer", 0, { hat = -1 }))
assert(not service.handle(a, "offer", 0, { hat = 0.5 }))
assert(not service.handle(c, "request", 1), "a player in a trade cannot be pulled into another")
assert(not service.handle(c, "request", 2))
assert(not service.handle(a, "request", 3), "nor start a second one")
assert(not service.handle(c, "offer", 5, {}), "no offer without a session")
assert(not service.handle(c, "ready", true))
local state = b.inbox[#b.inbox]
-- the last state b saw still holds a's legal offer, untouched by every forged packet
for i = #b.inbox, 1, -1 do
	if b.inbox[i].kind == "state" then
		state = b.inbox[i]
		break
	end
end
assert(state.data.theirs.stars == 10 and state.data.theirs.items.hat == 1, "forged offers changed nothing")

assert(service.handle(b, "offer", 0, {}))
assert(service.handle(a, "ready", true))
assert(service.handle(a, "ready", true), "ready twice is harmless")
assert(service.handle(b, "ready", true))
assert(not service.handle(b, "ready", true), "ready during the countdown does nothing")
clock += Config.countdownSeconds + 0.1
service.tick()
local stars1, hats1 = totals()
assert(stars1 == stars0 and hats1 == hats0, "the swap moved value, it created none")
assert(a.stars == 90 and b.stars == 110 and a.items.hat == 1 and b.items.hat == 3)
assert(#a.journal == 1 and #b.journal == 1)
service.tick()
assert(a.stars == 90, "a second tick must not swap again")

-- The same trade id twice (broken id source): the journal stops the replay, nothing moves.
clock += Config.pairWindow + Config.requestCooldown + 1
assert(service.handle(a, "request", 2))
assert(service.handle(b, "respond", true))
assert(service.handle(a, "offer", 5, {}))
assert(service.handle(a, "ready", true) and service.handle(b, "ready", true))
clock += Config.countdownSeconds + 0.1
service.tick()
assert(a.stars == 90 and b.stars == 110, "a journaled trade id never swaps twice")
local stars2, hats2 = totals()
assert(stars2 == stars0 and hats2 == hats0)

print("abuse_trade OK")
