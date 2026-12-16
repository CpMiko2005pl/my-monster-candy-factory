--!strict
-- Unit rules of the durable trade ledger (src/server/Trade/Ledger.luau): what a valid
-- committed tx is, how one profile applies it exactly once, and how the per-player
-- index records stay capped, pruned and honest about store failures.
local Ledger = require("../src/server/Trade/Ledger")
local Session = require("../src/server/Session")
local Config = require("../src/shared/Trade/Config")

local function tx(id: string): any
	return {
		id = id,
		a = 1,
		b = 2,
		aGives = { stars = 5, items = { mint = 1 } },
		bGives = { stars = 3, items = {} },
		at = 100,
		state = "committed",
	}
end

-- Validation: only the exact committed shape ever reaches a profile.
assert(Ledger.validTx(tx("ok")))
for _, bad in
	{
		{ a = 2 }, -- same player on both sides (patched below)
	}
do
	local copy = tx("bad")
	for key, value in bad do
		copy[key] = value
	end
	assert(not Ledger.validTx(copy), "accepted a=self trade")
end
do
	local nan = tx("nan")
	nan.aGives.stars = 0 / 0
	assert(not Ledger.validTx(nan))
	local fraction = tx("fraction")
	fraction.bGives.items = { mint = 1.5 }
	assert(not Ledger.validTx(fraction))
	local empty = tx("empty")
	empty.aGives, empty.bGives = { stars = 0, items = {} }, { stars = 0, items = {} }
	assert(not Ledger.validTx(empty), "two empty offers are not a trade")
	local pending = tx("pending")
	pending.state = "pending"
	assert(not Ledger.validTx(pending))
	local longId = tx(string.rep("x", 65))
	assert(not Ledger.validTx(longId))
	local many = tx("many")
	many.aGives.items = {}
	for i = 1, Config.maxItemKinds + 1 do
		many.aGives.items["item" .. i] = 1
	end
	assert(not Ledger.validTx(many))
	local gift = tx("gift")
	gift.bGives = { stars = 0, items = {} }
	assert(Ledger.validTx(gift), "a one-sided gift stays legal")
end

-- applyTo: the delta and the journal mark move together, exactly once, per side.
do
	local a: any = { stars = 20, items = { mint = 2 } }
	local b: any = { stars = 20, items = { mint = 2 }, tradeLog = {} }
	assert(Ledger.applyTo(a, tx("t1"), 1))
	assert(a.stars == 18 and a.items.mint == 1 and a.tradeLog[1] == "t1", "a pays 5 and gets 3")
	assert(not Ledger.applyTo(a, tx("t1"), 1) and a.stars == 18, "a journaled tx never applies twice")
	assert(Ledger.applyTo(b, tx("t1"), 2))
	assert(b.stars == 22 and b.items.mint == 3, "b gets 5 and pays 3")
	assert(not Ledger.applyTo(b, tx("t1"), 3), "a third player is not part of the trade")
	assert(a.stars + b.stars == 40 and a.items.mint + b.items.mint == 4, "nothing is created or lost")
end

-- A side that spent before settling clamps at zero instead of going negative, and a
-- malformed profile is refused without any mutation.
do
	local spent: any = { stars = 2, items = { mint = 1 }, tradeLog = {} }
	assert(Ledger.applyTo(spent, tx("t2"), 1))
	assert(spent.stars == 3 and spent.items.mint == nil, `clamped settle gave {spent.stars}`)
	local bad: any = { stars = -1, items = {}, tradeLog = {} }
	assert(not Ledger.applyTo(bad, tx("t3"), 1) and bad.stars == -1 and #bad.tradeLog == 0)
	local badItems: any = { stars = 20, items = "no", tradeLog = {} }
	assert(not Ledger.applyTo(badItems, tx("t3"), 1) and badItems.stars == 20)
end

-- The journal in the profile stays capped, so profiles cannot grow with every trade.
do
	local p: any = { stars = 20, items = { mint = 2 }, tradeLog = {} }
	for i = 1, Config.journalCap do
		table.insert(p.tradeLog, "old-" .. i)
	end
	assert(Ledger.applyTo(p, tx("fresh"), 1))
	assert(#p.tradeLog == Config.journalCap and p.tradeLog[#p.tradeLog] == "fresh")
end

-- Index records: capped, de-duplicated, expired entries pruned on read, and a corrupt
-- record or a failing store reports ok=false instead of guessing.
do
	local now = 100
	local memory = Session.memory()
	local ledger = Ledger.new(memory, function()
		return now
	end)
	assert(ledger.commit(tx("c1")))
	local list, ok = ledger.read(1)
	assert(ok and #list == 1 and list[1].at == 100 and list[1].state == "committed")
	assert(ledger.put(1, tx("c1")), "re-putting the same id is a repair, not an error")
	list, ok = ledger.read(2)
	assert(ok and #list == 1)
	for i = 2, Config.ledgerCap do
		assert(ledger.put(1, tx("c" .. i)))
	end
	assert(not ledger.put(1, tx("overflow")), "a full index refuses new trades")
	assert(ledger.forget(1, { "c1" }))
	assert(ledger.put(1, tx("overflow")), "forgetting a settled trade frees its slot")
	now = 100 + Config.ledgerRetention + 1
	list, ok = ledger.read(1)
	assert(ok and #list == 0, "entries older than the retention are dropped")

	memory("9", function()
		return { txs = "no" }
	end)
	local _, corruptOk = ledger.read(9)
	assert(not corruptOk and not ledger.put(9, tx("x")), "a malformed index is never overwritten blind")

	local down = Ledger.new(function()
		error("store down")
	end, function()
		return now
	end)
	local _, downOk = down.read(1)
	assert(not downOk and not down.commit(tx("down")), "a dead store commits nothing")
end

-- settle() drops a tx that sits in the wrong player's index without applying it.
do
	local memory = Session.memory()
	local foreign = tx("foreign")
	foreign.a, foreign.b = 3, 4
	memory("1", function()
		return { v = 1, txs = { foreign } }
	end)
	local ledger = Ledger.new(memory, function()
		return 100
	end)
	local profile: any = { stars = 20, items = {}, tradeLog = {} }
	local applied, ok = ledger.settle(1, profile)
	assert(ok and #applied == 0 and profile.stars == 20)
	local list = ledger.read(1)
	assert(#list == 0, "the foreign entry is cleaned out")
end

-- With a plain get (GetAsync in production), reading an index spends no write at all;
-- a write happens only as the one-time writeback of entries pruned on that read.
do
	local records: { [string]: any } = {}
	local writes = 0
	local ledger = Ledger.new(
		function(key: string, transform: (any) -> any)
			writes += 1
			local value = transform(records[key])
			if value then
				records[key] = value
			end
			return value
		end,
		function()
			return 100 + Config.ledgerRetention + 1
		end,
		nil,
		function(key: string)
			return records[key]
		end
	)
	local fresh = tx("fresh")
	fresh.at = 100 + Config.ledgerRetention
	records["1"] = { v = 1, txs = { tx("stale"), fresh } }
	local list, ok = ledger.read(1)
	assert(ok and #list == 1 and list[1].id == "fresh" and writes == 1, "pruning writes back once")
	list, ok = ledger.read(1)
	assert(ok and #list == 1 and writes == 1, "a clean read spends no write")
	list, ok = ledger.read(2)
	assert(ok and #list == 0 and writes == 1, "a missing index reads as empty, still no write")
end

print("trade_ledger OK")
