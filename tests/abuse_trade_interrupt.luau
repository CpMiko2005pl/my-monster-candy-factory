--!strict
-- The Straż interruption case, finished by the ledger: both profiles start at 20/20,
-- a trade moves 5 stars and 1 mint from player 1 to player 2, and the "server" dies
-- at every single step of the protocol. Whatever step was reached, both players who
-- log in again (fresh Session and Ledger instances over the same stores, i.e. another
-- server) end at 15/25 with the item moved once, or — before the commit point —
-- untouched at 20/20. Run through Session.memory plus failure switches per key.
local Session = require("../src/server/Session")
local Ledger = require("../src/server/Trade/Ledger")
local Service = require("../src/server/Trade/Service")
local Stars = require("../src/server/Stars")
local TradeConfig = require("../src/shared/Trade/Config")

local function world()
	local now = 1000
	local counter = 0
	local profileMem = Session.memory()
	local tradeMem = Session.memory()
	local w: any = { profileDown = {} :: { [string]: boolean }, tradeDown = {} :: { [string]: boolean } }
	local tradeCalls = 0
	local function profileUpdate(key: string, transform: (any) -> any)
		if w.profileDown[key] then
			error("profile store down")
		end
		return profileMem(key, transform)
	end
	local function tradeUpdate(key: string, transform: (any) -> any)
		tradeCalls += 1
		if w.tradeDown[key] or w.tradeDown.all or (w.tradeAfterFirst and tradeCalls > 1) then
			error("trade store down")
		end
		return tradeMem(key, transform)
	end
	local function clock()
		return now
	end
	function w.ledger()
		return Ledger.new(tradeUpdate, clock)
	end
	function w.loginRaw(user: number)
		counter += 1
		local s = Session.new(
			profileUpdate,
			user,
			"tok" .. counter,
			{ lease = 10, attempts = 1 },
			clock,
			function() end
		)
		assert(
			Session.load(s, function()
				return { stars = 20, starsEarned = 0, items = { mint = 2 }, tradeLog = {} }
			end, function()
				return true
			end, function()
				return true
			end),
			"login failed for " .. user
		)
		return s
	end
	-- What Runtime does at join: settle the ledger, save durably, only then mark done.
	function w.login(user: number)
		local s = w.loginRaw(user)
		local ids, ok = w.ledger().settle(user, s.data)
		assert(ok, "settle could not read the ledger")
		if #ids > 0 then
			assert(Session.save(s, false, true), "settled profile did not save")
			w.ledger().done(user, ids)
		end
		return s
	end
	function w.armAfterFirst()
		tradeCalls = 0
		w.tradeAfterFirst = true
	end
	function w.expire()
		now += 11 -- past every lease: the old server is gone
	end
	function w.tx(): any
		return {
			id = "tx1",
			a = 1,
			b = 2,
			aGives = { stars = 5, items = { mint = 1 } },
			bGives = { stars = 0, items = {} },
			at = now,
			state = "committed",
		}
	end
	function w.done(user: number, stars: number, mint: number)
		local s = w.login(user)
		assert(
			s.data.stars == stars and (s.data.items.mint or 0) == mint,
			`player {user}: {s.data.stars}/{s.data.items.mint or 0}, wanted {stars}/{mint}`
		)
		return s
	end
	return w
end

-- Crash before the commit point: nothing happened, on either side, ever.
do
	local w = world()
	w.login(1)
	w.login(2)
	w.expire()
	w.done(1, 20, 2)
	w.done(2, 20, 2)
end

-- Crash after the first index write only. Player 2 may even play first; once player 1
-- settles (and repairs player 2's index), player 2's next login finishes the trade.
do
	local w = world()
	w.login(1)
	w.login(2)
	assert(w.ledger().put(1, w.tx()))
	w.expire()
	w.done(2, 20, 2) -- not discoverable for player 2 yet, and nothing was taken
	w.expire()
	w.done(1, 15, 1)
	w.expire()
	w.done(2, 25, 3)
end

-- Crash after the commit (both indexes), before any profile save.
do
	local w = world()
	w.login(1)
	w.login(2)
	assert(w.ledger().commit(w.tx()))
	w.expire()
	local a, b = w.done(1, 15, 1), w.done(2, 25, 3)
	assert(a.data.stars + b.data.stars == 40)
	assert(#a.data.tradeLog == 1 and a.data.tradeLog[1] == b.data.tradeLog[1])
end

-- The original Straż case: only the first profile save landed before the crash.
do
	local w = world()
	local a, b = w.login(1), w.login(2)
	assert(w.ledger().commit(w.tx()))
	assert(Ledger.applyTo(a.data, w.tx(), 1) and Ledger.applyTo(b.data, w.tx(), 2))
	assert(Session.save(a, false, true))
	w.expire()
	local c, d = w.login(1), w.login(2)
	print("total after interruption", c.data.stars + d.data.stars)
	assert(c.data.stars == 15 and d.data.stars == 25, `expected 15/25, got {c.data.stars}/{d.data.stars}`)
	assert(c.data.items.mint == 1 and d.data.items.mint == 3)
end

-- Crash after both saves, before the index cleanup: no second application, and the
-- settle at login removes the stale index entries.
do
	local w = world()
	local a, b = w.login(1), w.login(2)
	assert(w.ledger().commit(w.tx()))
	assert(Ledger.applyTo(a.data, w.tx(), 1) and Ledger.applyTo(b.data, w.tx(), 2))
	assert(Session.save(a, false, true) and Session.save(b, false, true))
	w.expire()
	w.done(1, 15, 1)
	w.done(2, 25, 3)
	local listA = w.ledger().read(1)
	local listB = w.ledger().read(2)
	assert(#listA == 0 and #listB == 0, "settled trades leave the indexes")
end

-- The settle itself applies, but saving that profile fails: the next login retries
-- and still applies exactly once (the mark only ever persists with the delta).
do
	local w = world()
	w.login(1)
	w.login(2)
	assert(w.ledger().commit(w.tx()))
	w.expire()
	local b = w.loginRaw(2)
	local ids, ok = w.ledger().settle(2, b.data)
	assert(ok and #ids == 1 and b.data.stars == 25)
	w.profileDown["2"] = true
	assert(not Session.save(b, false, true))
	w.profileDown["2"] = false
	w.expire()
	w.done(1, 15, 1)
	w.done(2, 25, 3)
end

-- Store failures during the commit: a dead ledger commits nothing; a failed second
-- index write is compensated; when even the compensation fails, the trade stays
-- committed through the first index and heals at login.
do
	local w = world()
	w.login(1)
	w.login(2)
	w.tradeDown.all = true
	assert(not w.ledger().commit(w.tx()))
	w.tradeDown.all = false
	w.expire()
	w.done(1, 20, 2)
	w.done(2, 20, 2)
end
do
	local w = world()
	w.login(1)
	w.login(2)
	w.tradeDown["2"] = true
	assert(not w.ledger().commit(w.tx()), "the first entry must be taken back")
	w.tradeDown["2"] = false
	local list = w.ledger().read(1)
	assert(#list == 0)
	w.expire()
	w.done(1, 20, 2)
	w.done(2, 20, 2)
end
do
	local w = world()
	w.login(1)
	w.login(2)
	w.armAfterFirst()
	assert(w.ledger().commit(w.tx()), "uncompensated first entry stays committed")
	w.tradeAfterFirst = false
	w.expire()
	w.done(1, 15, 1)
	w.expire()
	w.done(2, 25, 3)
end

-- A repeated settle (two logins racing through other servers) applies once.
do
	local w = world()
	w.login(1)
	w.login(2)
	assert(w.ledger().commit(w.tx()))
	w.expire()
	local a = w.done(1, 15, 1)
	local ids, ok = w.ledger().settle(1, a.data)
	assert(ok and #ids == 0 and a.data.stars == 15)
end

-- The whole stack: a real Service swap whose second durable profile save fails.
-- The wallets are not rolled back, the players hear a save error, and both sides
-- finish at 15/25 on their next login, with one shared journal id.
do
	local w = world()
	local sessions: { [any]: any } = {}
	local function player(id: number): any
		return { id = id, mark = "0/home", SetAttribute = function() end }
	end
	local a, b = player(1), player(2)
	sessions[a], sessions[b] = w.login(1), w.login(2)
	local function progress(p: any)
		local s = sessions[p]
		return if s then s.data else nil
	end
	Stars.start(progress)
	local clock = 0
	local done, closed = 0, 0
	local ledger = w.ledger()
	local function yes()
		return true
	end
	local function mint(id: string)
		return id == "mint"
	end
	local service: any = Service.new({
		now = function()
			return clock
		end,
		allowed = yes,
		profile = progress,
		distance = function()
			return 1
		end,
		findPlayer = function()
			return b
		end,
		name = tostring,
		userId = function(p: any)
			return p.id
		end,
		stars = Stars.get,
		addStars = function(p: any, n: number)
			return Stars.add(p, n, "trade")
		end,
		takeStars = Stars.take,
		items = Stars.items,
		giveItem = Stars.give,
		removeItem = Stars.remove,
		knownItem = mint,
		tradeableItem = mint,
		itemInfo = function()
			return nil
		end,
		requestsEnabled = yes,
		mark = function(p: any)
			return p.mark
		end,
		journalHas = function(p: any, id: string)
			return table.find(progress(p).tradeLog, id) ~= nil
		end,
		journalAdd = function(p: any, id: string)
			local log = progress(p).tradeLog
			table.insert(log, id)
			while #log > TradeConfig.journalCap do
				table.remove(log, 1)
			end
		end,
		commitTrade = function(tx: any)
			return ledger.commit(tx)
		end,
		forgetTrade = function(p: any, id: string)
			ledger.done(p.id, { id })
		end,
		save = function(p: any, partner: any)
			return Session.save(sessions[p], false, true, sessions[partner])
		end,
		newId = function()
			return "swap1"
		end,
		send = function(_: any, kind: string, data: any)
			if kind == "done" then
				done += 1
			elseif kind == "closed" and data.key == "reasonSave" then
				closed += 1
			end
		end,
	} :: any)
	assert(service.request(a, 2, true) and service.respond(b, true))
	assert(service.setOffer(a, 5, { mint = 1 }) and service.setReady(a, true) and service.setReady(b, true))
	w.profileDown["2"] = true -- player 2's profile key dies during the durable saves
	clock += TradeConfig.countdownSeconds
	service.tick()
	assert(done == 0 and closed == 2, "a failed durable save is reported, not hidden")
	assert(sessions[a].data.stars == 15 and sessions[b].data.stars == 25, "no rollback of a committed trade")
	w.profileDown["2"] = false
	w.expire() -- the server is gone; both players land on another one
	local c, d = w.login(1), w.login(2)
	assert(c.data.stars == 15 and d.data.stars == 25 and c.data.stars + d.data.stars == 40)
	assert(c.data.items.mint == 1 and d.data.items.mint == 3)
	assert(#c.data.tradeLog == 1 and c.data.tradeLog[1] == "swap1" and d.data.tradeLog[1] == "swap1")
	local listA = w.ledger().read(1)
	local listB = w.ledger().read(2)
	assert(#listA == 0 and #listB == 0)
	assert(c.data.starsEarned == 0 and d.data.starsEarned == 0, "trading never earns ranking stars")
end

print("abuse_trade_interrupt OK")
