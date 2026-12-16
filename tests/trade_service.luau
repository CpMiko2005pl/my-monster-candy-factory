--!strict
-- Trading between two fake players through a fake Stars wallet (the same get/add/take/items/
-- give/remove shape as docs/AKCJA2.md), so the whole flow runs without Studio.
local Service = require("../src/server/Trade/Service")
local Config = require("../src/shared/Trade/Config")

type Fake = {
	UserId: number,
	Name: string,
	stars: number,
	items: { [string]: number },
	alive: boolean,
	pos: number,
	mark: string,
	requests: boolean,
	journal: { string },
	inbox: { any },
}

local function newWorld()
	local clock = 0
	local idCounter = 0
	local players: { [number]: Fake } = {}
	local saveOk: { [Fake]: boolean } = {}
	local world = {}

	local function make(userId: number, name: string): Fake
		local p: Fake = {
			UserId = userId,
			Name = name,
			stars = 0,
			items = {},
			alive = true,
			pos = 0,
			mark = "0",
			requests = true,
			journal = {},
			inbox = {},
		}
		players[userId] = p
		saveOk[p] = true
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
			if p.items[id] == 0 then
				p.items[id] = nil
			end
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
		save = function(p: any)
			return saveOk[p] == true
		end,
		newId = function()
			idCounter += 1
			return "trade-" .. idCounter
		end,
		send = function(p: any, kind: string, data: any)
			table.insert(p.inbox, { kind = kind, data = data })
		end,
	})

	function world.last(p: Fake, kind: string): any
		for i = #p.inbox, 1, -1 do
			if p.inbox[i].kind == kind then
				return p.inbox[i].data
			end
		end
		return nil
	end
	function world.advance(seconds: number)
		clock += seconds
		service.tick()
	end
	world.service = service
	world.make = make
	world.saveOk = saveOk
	return world
end

-- Happy path: invite, accept, two offers, both ready, countdown, one atomic swap.
do
	local w = newWorld()
	local a, b = w.make(1, "Ala"), w.make(2, "Bob")
	a.stars, b.stars = 50, 10
	a.items.hat, b.items.belt = 2, 1
	a.pos, b.pos = 0, 5
	assert(w.service.request(a, 2, true))
	local invite = w.last(b, "invite")
	assert(invite and invite.name == "Ala" and invite.seconds == Config.inviteSeconds)
	assert(w.service.respond(b, true))
	local state = w.last(a, "state")
	assert(state and state.partnerName == "Bob" and state.myStars == 50 and #state.backpack == 1)
	assert(w.service.setOffer(a, 20, { hat = 1 }))
	state = w.last(b, "state")
	assert(state.theirs.stars == 20 and state.theirs.items.hat == 1, "partner sees the offer")
	assert(w.service.setOffer(b, 0, { belt = 1 }))
	assert(w.service.setReady(a, true))
	assert(w.last(b, "state").theirReady == true)
	assert(w.service.setReady(b, true))
	state = w.last(a, "state")
	assert(state.phase == "countdown" and state.countdown == Config.countdownSeconds)
	w.advance(Config.countdownSeconds - 0.5)
	assert(a.stars == 50 and b.stars == 10, "nothing moves during the countdown")
	w.advance(0.6)
	assert(a.stars == 30 and b.stars == 30, `stars after swap: {a.stars}/{b.stars}`)
	assert(a.items.hat == 1 and a.items.belt == 1 and b.items.hat == 1 and b.items.belt == nil)
	assert(w.last(a, "done") and w.last(b, "done"))
	assert(#a.journal == 1 and a.journal[1] == b.journal[1], "one shared trade id in both journals")
	assert(not w.service.busy(a) and not w.service.busy(b))
end

-- A one-sided gift works; two empty offers never reach the countdown.
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	a.stars = 7
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	assert(w.service.setReady(a, true) and w.service.setReady(b, true))
	assert(w.last(a, "state").phase == "offer", "empty + empty stays in the offer phase")
	assert(w.last(a, "note") and w.last(a, "note").key == "reasonEmpty")
	assert(w.service.setOffer(a, 7, {}))
	assert(w.service.setReady(a, true) and w.service.setReady(b, true))
	w.advance(Config.countdownSeconds + 0.1)
	assert(a.stars == 0 and b.stars == 7)
end

-- Changing an offer clears both readies; changing during the countdown stops it.
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	a.stars, b.stars = 30, 30
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	assert(w.service.setOffer(a, 5, {}) and w.service.setOffer(b, 5, {}))
	assert(w.service.setReady(a, true))
	assert(w.service.setOffer(a, 5, {}), "resending the same offer is harmless")
	assert(w.last(a, "state").myReady == true or w.service.setReady(a, true))
	assert(w.service.setOffer(b, 6, {}))
	local state = w.last(a, "state")
	assert(state.myReady == false and state.theirReady == false, "a change clears both readies")
	assert(w.service.setReady(a, true) and w.service.setReady(b, true))
	assert(w.last(a, "state").phase == "countdown")
	assert(w.service.setOffer(a, 1, {}), "an offer change during the countdown is taken")
	state = w.last(a, "state")
	assert(state.phase == "offer" and state.myReady == false, "and it stops the countdown")
	w.advance(10)
	assert(a.stars == 30 and b.stars == 30, "the stopped countdown never swaps")
	-- ready=false during a countdown cancels it too
	assert(w.service.setReady(a, true) and w.service.setReady(b, true))
	assert(w.last(a, "state").phase == "countdown")
	assert(w.service.setReady(b, false))
	assert(w.last(a, "state").phase == "offer")
	w.advance(10)
	assert(a.stars == 30 and b.stars == 30)
end

-- Decline and expiry end an invitation; distance, death, a rebirth mark and leaving end a trade.
-- (One world per case, so the request limiter of one case never masks the next.)
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	assert(w.service.request(a, 2, true))
	assert(w.service.respond(b, false))
	assert(w.last(a, "closed").key == "reasonDeclined")
end
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	assert(w.service.request(a, 2, true))
	w.advance(Config.inviteSeconds + 0.1)
	assert(w.last(a, "closed").key == "reasonExpired")
	assert(not w.service.respond(b, true), "an expired invite cannot be accepted")
end
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	b.pos = Config.tradeRadius + 1
	w.advance(0.1)
	assert(w.last(a, "closed").key == "reasonFar" and not w.service.busy(a))
end
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	b.alive = false
	w.advance(0.1)
	assert(w.last(a, "closed").key == "reasonGone")
end
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	a.mark = "1" -- a rebirth
	w.advance(0.1)
	assert(not w.service.busy(a), "a rebirth ends the trade")
end
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	w.service.leave(b)
	assert(w.last(a, "closed").key == "reasonGone" and not w.service.busy(a))
end

-- Chat asks work from far away, but the pair must come together to accept.
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	b.pos = 200
	assert(not w.service.request(a, 2, true), "the click ask needs proximity")
	assert(w.service.request(a, 2, false), "the chat ask does not")
	assert(not w.service.respond(b, true), "accepting from far away is refused")
	assert(w.last(b, "closed").key == "reasonFar")
end

-- A wallet that changes between ready and the swap cancels the trade with nothing moved.
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	a.stars, b.stars = 40, 0
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	assert(w.service.setOffer(a, 40, {}))
	assert(w.service.setReady(a, true) and w.service.setReady(b, true))
	a.stars = 3 -- spent elsewhere during the countdown
	w.advance(Config.countdownSeconds + 0.1)
	assert(a.stars == 3 and b.stars == 0)
	assert(w.last(a, "closed").key == "reasonChanged")
	assert(#a.journal == 0 and #b.journal == 0)
end

-- A failed save after the swap rolls both wallets back; the journal keeps the id.
do
	local w = newWorld()
	local a, b = w.make(1, "A"), w.make(2, "B")
	a.stars, b.stars = 40, 5
	a.items.hat = 1
	w.saveOk[b] = false
	assert(w.service.request(a, 2, true) and w.service.respond(b, true))
	assert(w.service.setOffer(a, 10, { hat = 1 }))
	assert(w.service.setReady(a, true) and w.service.setReady(b, true))
	w.advance(Config.countdownSeconds + 0.1)
	assert(a.stars == 40 and b.stars == 5 and a.items.hat == 1 and b.items.hat == nil, "rollback restores both")
	assert(w.last(a, "closed").key == "reasonSave")
	assert(#a.journal == 1 and #b.journal == 1, "the id stays journaled so it can never replay")
end

print("trade_service OK")
