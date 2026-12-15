--!strict
local World = require("./World")
local Store = require("./Store")
local Ledger = require("./Ledger")
local serde = require("@lune/serde")
local args = require("@lune/process").args
local seed = tonumber(args[1]) or 1
local steps = tonumber(args[2]) or 240
local keep: any = nil
if args[3] then
	keep = {}
	for range in string.gmatch(args[3], "[^,]+") do
		local lo, hi = string.match(range, "(%d+)%-(%d+)")
		for k = tonumber(lo), tonumber(hi) do
			keep[k] = true
		end
	end
end
local stats: any = {
	peak = 0,
	budget = 0,
	calls = 0,
	writes = 0,
	waitSeconds = 0,
	errors = 0,
	delays = 0,
	gifts = 0,
	holiday = 0,
	quests = 0,
	codes = 0,
	tips = 0,
	rebirths = 0,
	upgrades = 0,
	pets = 0,
	buys = 0,
	collections = 0,
	replays = 0,
	grants = 0,
	rain = 0,
	joins = 0,
	blocks = 0,
	loss = 0,
	rollback = 0,
	age = 0,
	heap = {},
	tables = {},
	crashes = 0,
	retained = 0,
	history = 0,
	suspended = 0,
}
local db = Store.new(stats)
local users: any = {}
-- Every server tick may run the free belt for every player of that server, so the book follows each tick.
local function make(slot: number)
	local w = World.new(db, slot)
	local tick = w.tick
	w.tick = function(seconds: number?)
		local due = {}
		for _, a in users do
			local e = a.player and w.entries[a.player]
			if e and e.model and not e.leaving and e.session.state == "active" and not a.padding then
				due[a] = w.clock + (seconds or 0.1) >= e.nextAuto
			end
		end
		tick(seconds)
		for a, ready in due do
			if ready and a.player then
				Ledger.belt(w, a, stats)
			end
		end
	end
	return w
end
local worlds = { make(1), make(2) }
local retired = setmetatable({}, { __mode = "k" })
local function size(t: any)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local function check()
	for id, a in users do
		local active = 0
		for _, w in worlds do
			for player, e in w.entries do
				if player.UserId == id and e.session.state == "active" then
					active += 1
					assert(db.read(w, id).owner == e.session.token and e.session.expires > w.unix, "lease")
					assert(a.player == player, "unexpected active session")
					Ledger.check(a.book, e.session.data)
				end
			end
		end
		assert(active == (if a.player then 1 else 0), "active session count")
	end
end
local function join(a: any, slot: number)
	local w = worlds[slot]
	local old = db.read(w, a.id)
	local player = w.join(a.id)
	if old and old.owner and old.expires > w.unix then
		assert(player.kicked and not w.progress(player), "overlapping session")
		stats.blocks += 1
		w.leave(player)
		return
	end
	assert(not player.kicked, "join failed")
	a.player, a.slot = player, slot
	a.record = db.read(w, a.id)
	a.saved = Store.copy(a.book)
	a.at = db.clock
	Ledger.enter(w, a, w.progress(player), old and old.data)
	stats.joins += 1
end
local function leave(a: any)
	local w = worlds[a.slot]
	local p = w.progress(a.player)
	retired[a.player] = db.clock
	w.leave(a.player)
	a.player = nil
	local saved = db.read(w, a.id)
	assert(not saved.owner and Store.same(saved.data, p), "final save mismatch")
	Ledger.check(a.book, saved.data)
end
local function checkpoint(a: any)
	local w = worlds[a.slot]
	local record = db.read(w, a.id)
	if record ~= a.record then
		Ledger.check(a.book, record.data)
		a.record = record
		a.saved = Store.copy(a.book)
		a.at = db.clock
	end
end
local function crash(slot: number)
	for _, a in users do
		if a.player and a.slot == slot then
			local b, s = a.book, a.saved
			local diff = (b.coins - s.coins) + (b.pile - s.pile)
			stats.loss += math.max(0, diff)
			stats.rollback += math.max(0, -diff)
			stats.lostBuys = (stats.lostBuys or 0) + (b.buys or 0) - (s.buys or 0)
			stats.lostRebirths = (stats.lostRebirths or 0) + b.rebirths - s.rebirths
			stats.age = math.max(stats.age, db.clock - a.at)
			assert(Store.same(b.paid, s.paid), "lost receipt")
			assert(db.clock - a.at < worlds[slot].settings.autosave + 10, "missed autosave")
			retired[a.player] = db.clock
			a.book, a.player = s, nil
		end
	end
	table.clear(worlds[slot].sent)
	worlds[slot] = make(slot)
	stats.crashes += 1
end
local function act(a: any, r: number, n: number)
	if not a.player then
		if r <= 35 or n > steps - 24 then
			join(a, 3 - a.slot)
		end
		return
	end
	local w = worlds[a.slot]
	local p = w.progress(a.player)
	local b = a.book
	local function claim(name: string, arg: any?)
		Ledger.claim(w, a, name, arg, stats)
	end
	if r <= 2 then
		leave(a)
		if r == 1 then
			join(a, 3 - a.slot)
		end
	elseif r == 3 then
		join(a, 3 - a.slot)
	elseif r <= 26 then
		if b.count == #w.config.purchases then
			w.stand(a.player, w.padOf(a.player))
			claim("Rebirth")
			w.stand(a.player, w.away())
		else
			Ledger.pad(w, a, true, stats)
		end
	elseif r <= 40 then
		Ledger.pad(w, a, false, stats)
	elseif r <= 46 then
		if b.count > 0 then
			local item = w.config.purchases[1 + n % b.count]
			Ledger.level(w, a, item.id, ({ 1, 10, -1 })[1 + r % 3], stats)
		end
	elseif r <= 54 then
		claim("ClaimQuest", 1 + n % 3)
	elseif r <= 59 then
		claim("ClaimGift")
	elseif r <= 63 then
		claim("ClaimHoliday")
	elseif r <= 67 then
		claim("RedeemCode", "WELCOME")
	elseif r <= 76 then
		local order = w.entries[a.player].order
		claim("ServeGourmet", order.id)
	elseif r <= 80 then
		claim("ChoosePet", if n % 2 == 0 then "none" else "nibbles")
	elseif r <= 85 then
		claim("BuyRecipe", ({ "start", "discount", "belt", "tips", "offline" })[r - 80])
	elseif r == 86 then
		claim("RefundRecipes")
	elseif r <= 90 then
		claim("Quote")
	elseif r <= 97 then
		local product = if r == 91 then "rain" elseif r == 92 then "large" else "small"
		local info = { PlayerId = a.id, PurchaseId = a.id .. "-" .. n, ProductId = w.products[product].robloxId }
		assert(not worlds[3 - a.slot].process(info), "wrong server")
		Ledger.receipt(w, a, info, stats, db)
		if b.paid[info.PurchaseId] then
			a.first = a.first or info
			Ledger.receipt(w, a, info, stats, db)
		end
	elseif a.first then
		Ledger.receipt(w, a, a.first, stats, db)
	end
end
local round = 0
local index = 0
local action = 0
local function resumeSave(w: any)
	if not db.thread then
		return
	end
	local thread = db.thread
	db.thread = nil
	stats.suspended += 1
	for player, e in w.entries do
		if e.session.state == "saving" then
			assert(not w.progress(player), "writable while saving")
			w.fire(player, "SetSetting", "music", false)
		end
	end
	local ok, msg = coroutine.resume(thread)
	assert(ok, tostring(msg))
	assert(coroutine.status(thread) == "dead", "stalled save")
end
local function run()
	for id = 1, 6 do
		local a = { book = Ledger.new(), id = id }
		users[id] = a
		join(a, 1 + id % 2)
		checkpoint(a)
	end
	local floor = math.huge
	local random = seed
	local function roll(max: number)
		random = random * 48271 % 2147483647
		return 1 + random % max
	end
	local crashAt = math.floor(steps / 2) + roll(10)
	for n = 1, steps do
		round = n
		index = 0
		math.randomseed(seed * 10000 + n)
		db.clock += 10
		db.unix += 10
		db.fail = if roll(20) == 1 then roll(2) else 0
		db.delay = roll(10) == 1
		for _, a in users do
			if a.player then
				local w = worlds[a.slot]
				a.book.pile += a.player:GetAttribute("Income") * 10
				Ledger.roll(a.book, w.progress(a.player).quests, math.floor(db.unix / w.features.daySeconds))
			end
		end
		for _, w in worlds do
			table.clear(w.sent)
			w.unix = db.unix
			db.suspend = true
			w.tick(10)
			db.suspend = false
			resumeSave(w)
		end
		check()
		for id, a in users do
			if a.player then
				checkpoint(a)
			end
			local r = roll(100)
			if id == 1 and n % 10 == 0 then
				r = 95
			end
			index = id
			action = r
			if not keep or keep[(n - 1) * 6 + id] then
				if keep then
					print("action", (n - 1) * 6 + id, "round", n, "player", id, "roll", r)
				end
				act(a, r, n)
				if a.player then
					checkpoint(a)
				end
				check()
			end
		end
		if n == crashAt then
			crash(1)
			check()
		end
		floor = math.min(floor, gcinfo())
		if n % 360 == 0 then
			table.insert(stats.heap, math.floor(floor))
			floor = math.huge
			local records = 0
			for _, a in users do
				local p = db.read(worlds[1], a.id).data
				records += #(p.receipts or {})
				stats.history = math.max(stats.history, #(p.receipts or {}))
				assert(stats.history <= worlds[1].settings.receiptLimit, "receipt growth")
			end
			table.insert(stats.tables, records)
			stats.retained = size(retired)
		end
	end
	for _, a in users do
		if a.player then
			leave(a)
		end
		join(a, 2)
		assert(a.player, "unrecovered profile")
		leave(a)
	end
	for _, w in worlds do
		table.clear(w.sent)
		assert(not next(w.entries) and #w.players == 0, "session leak")
	end
	if steps >= 1080 then
		for _ = 1, 200 do
			local garbage = table.create(32768, 0)
			assert(#garbage > 0)
		end
		stats.retained = size(retired)
		stats.crashRefs = 0
		for p in retired do
			if p.Parent then
				stats.crashRefs += 1
			end
		end
		stats.retained -= stats.crashRefs
		assert(stats.retained == 0, "retained player after leave")
	end
	if not keep and steps >= 100 then
		for _, k in
			{
				"suspended",
				"rebirths",
				"upgrades",
				"codes",
				"gifts",
				"grants",
				"rain",
				"quests",
				"pets",
				"tips",
				"errors",
				"blocks",
				"replays",
			}
		do
			assert(stats[k] > 0, "missing coverage " .. k)
		end
	end
	print(serde.encode("json", stats))
end
local ok, msg = pcall(run)
if not ok then
	print("FAIL", seed, round, index, action, tostring(msg))
	error(msg)
end
return stats
