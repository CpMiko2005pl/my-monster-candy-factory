--!strict
-- Durable trade ledger (docs/WYMIANA.md, "Trwałość"): the record that lets a swap between
-- two profile keys finish after a crash between the two profile saves.
--
-- A separate DataStore holds one index record per player, keyed by UserId:
-- { v = 1, txs = { tx, ... } }, where a tx is the whole committed trade
-- { id, a, b, aGives, bGives, at, state = "committed" } (both UserIds, both offers).
-- Commit writes the tx into both indexes BEFORE any profile moves. A profile applies a tx
-- together with writing its id into p.tradeLog, in the same single-key profile save, so
-- the delta and the "applied" mark always land atomically for that player. At login,
-- settle() applies every committed tx the profile has not journaled yet and first repairs
-- the partner's index, so even a crash between the two index writes heals forward.
-- Indexes are capped (Config.ledgerCap) and entries older than Config.ledgerRetention
-- are dropped on read; applied ids leave the index via forget() or the next settle().
-- No Roblox services here: Lune tests run this on Session.memory and failing stores.
local Logic = if script
	then require(game:GetService("ReplicatedStorage").Shared.Trade.Logic)
	else require("../../shared/Trade/Logic")
local Config = if script
	then require(game:GetService("ReplicatedStorage").Shared.Trade.Config)
	else require("../../shared/Trade/Config")

export type Store = (string, (any) -> any) -> any
export type Get = (string) -> any
export type Tx = {
	id: string,
	a: number,
	b: number,
	aGives: Logic.Offer,
	bGives: Logic.Offer,
	at: number,
	state: string,
}

local LIMIT = 2 ^ 53 - 1
local Ledger = {}

local function userOk(value: any): boolean
	return Logic.isAmount(value, 1, LIMIT)
end

local function idOk(value: any): boolean
	return type(value) == "string" and #value >= 1 and #value <= 64 and not string.find(value, "%c")
end

local function offerOk(offer: any): boolean
	if type(offer) ~= "table" or not Logic.isAmount(offer.stars, 0, Config.maxStars) then
		return false
	end
	if type(offer.items) ~= "table" then
		return false
	end
	local kinds = 0
	for id, count in offer.items do
		kinds += 1
		if kinds > Config.maxItemKinds or not Logic.isId(id) or not Logic.isAmount(count, 1, Config.maxPerItem) then
			return false
		end
	end
	return true
end

function Ledger.validTx(tx: any): boolean
	if type(tx) ~= "table" or tx.state ~= "committed" or not idOk(tx.id) then
		return false
	end
	if not userOk(tx.a) or not userOk(tx.b) or tx.a == tx.b or not Logic.isAmount(tx.at, 0, LIMIT) then
		return false
	end
	if not offerOk(tx.aGives) or not offerOk(tx.bGives) then
		return false
	end
	return not (Logic.isEmpty(tx.aGives) and Logic.isEmpty(tx.bGives))
end

local function journaled(profile: any, id: string): boolean
	if type(profile.tradeLog) ~= "table" then
		return false
	end
	for _, seen in profile.tradeLog do
		if seen == id then
			return true
		end
	end
	return false
end

local function offerCopy(offer: Logic.Offer): Logic.Offer
	return { stars = offer.stars, items = table.clone(offer.items) }
end

local function txCopy(tx: Tx): Tx
	local copy: any = {
		id = tx.id,
		a = tx.a,
		b = tx.b,
		aGives = offerCopy(tx.aGives),
		bGives = offerCopy(tx.bGives),
		at = tx.at,
		state = "committed",
	}
	-- Set in the partner's copy once that side's profile saved the trade, so a later
	-- settle knows it no longer has to repair (re-add) the finished side's index.
	if (tx :: any).aDone == true then
		copy.aDone = true
	end
	if (tx :: any).bDone == true then
		copy.bDone = true
	end
	return copy
end

-- Applies one committed tx to a profile table (stars/items/tradeLog only) and journals the
-- id in the same table, so one profile save persists delta and mark together. Already
-- journaled ids, foreign txs and malformed profiles change nothing and return false.
-- A debit larger than the current balance (the player spent in the small window before
-- this side settled) is clamped to what is there, never below zero; credits are clamped
-- to the amount limit. In every normal path settle runs at login before any spending.
function Ledger.applyTo(profile: any, tx: any, userId: number): boolean
	if type(profile) ~= "table" or not Ledger.validTx(tx) or (userId ~= tx.a and userId ~= tx.b) then
		return false
	end
	if profile.tradeLog ~= nil and type(profile.tradeLog) ~= "table" then
		return false
	end
	if journaled(profile, tx.id) then
		return false
	end
	local stars = profile.stars
	if stars ~= 0 and not Logic.isAmount(stars, 0, LIMIT) then
		return false
	end
	if profile.items ~= nil and type(profile.items) ~= "table" then
		return false
	end
	local gives: Logic.Offer = if userId == tx.a then tx.aGives else tx.bGives
	local gets: Logic.Offer = if userId == tx.a then tx.bGives else tx.aGives
	local items = profile.items or {}
	for id in gives.items do
		local owned = items[id]
		if owned ~= nil and owned ~= 0 and not Logic.isAmount(owned, 0, LIMIT) then
			return false
		end
	end
	for id in gets.items do
		local owned = items[id]
		if owned ~= nil and owned ~= 0 and not Logic.isAmount(owned, 0, LIMIT) then
			return false
		end
	end
	local debit = math.min(gives.stars, stars)
	profile.stars = stars - debit + math.min(gets.stars, LIMIT - (stars - debit))
	for id, count in gives.items do
		local owned = items[id] or 0
		local left = owned - math.min(count, owned)
		items[id] = if left > 0 then left else nil
	end
	for id, count in gets.items do
		local owned = items[id] or 0
		items[id] = owned + math.min(count, LIMIT - owned)
	end
	profile.items = items
	local log = profile.tradeLog or {}
	table.insert(log, tx.id)
	while #log > Config.journalCap do
		table.remove(log, 1)
	end
	profile.tradeLog = log
	return true
end

-- update is the only writer (UpdateAsync in production). get, when given, is a plain
-- read (GetAsync): reading an index at every login must not spend a profile-style write.
function Ledger.new(update: Store, now: () -> number, pause: ((number) -> ())?, get: Get?)
	local self = {}

	local function call(key: string, transform: (any) -> any): boolean
		for i = 1, Config.ledgerAttempts do
			local ok = pcall(update, key, transform)
			if ok then
				return true
			end
			if pause and i < Config.ledgerAttempts then
				pause(2 ^ (i - 1))
			end
		end
		return false
	end

	-- One clean index list out of whatever is stored: valid, unexpired, first per id.
	local function pruned(old: any): ({ Tx }?, boolean)
		if type(old) ~= "table" or type(old.txs) ~= "table" then
			return nil, false
		end
		local kept: { Tx } = {}
		local seen: { [string]: boolean } = {}
		local dropped = false
		for _, tx in old.txs do
			if Ledger.validTx(tx) and now() - tx.at < Config.ledgerRetention and not seen[tx.id] then
				seen[tx.id] = true
				table.insert(kept, txCopy(tx))
			else
				dropped = true
			end
		end
		return kept, dropped
	end

	-- Reads one player's committed txs and stores the pruned list back when anything was
	-- dropped. A missing record reads as empty; a malformed one or a store error gives
	-- ok=false, and the caller must not let the player act on an unknown ledger.
	function self.read(userId: number): ({ Tx }, boolean)
		if get and userOk(userId) then
			local value: any = nil
			local read = false
			for i = 1, Config.ledgerAttempts do
				local okCall, result = pcall(get, tostring(userId))
				if okCall then
					value, read = result, true
					break
				end
				if pause and i < Config.ledgerAttempts then
					pause(2 ^ (i - 1))
				end
			end
			if not read then
				return {}, false
			end
			if value == nil then
				return {}, true
			end
			local kept, dropped = pruned(value)
			if kept == nil then
				return {}, false
			end
			if dropped then
				call(tostring(userId), function(old)
					local fresh = if old == nil then {} else pruned(old)
					return if fresh then { v = 1, txs = fresh } else nil
				end)
			end
			return kept, true
		end
		local found: { Tx }? = nil
		local corrupt = false
		local ok = userOk(userId)
			and call(tostring(userId), function(old)
				if old == nil then
					found = {}
					return nil
				end
				local kept, dropped = pruned(old)
				if kept == nil then
					corrupt = true
					return nil
				end
				found = kept
				return if dropped then { v = 1, txs = kept } else nil
			end)
		if not ok or corrupt or found == nil then
			return {}, false
		end
		return found, true
	end

	-- Appends the tx to one player's index (no duplicate per id). False when the store
	-- fails, the stored record is malformed, or the index already holds the cap.
	function self.put(userId: number, tx: Tx): boolean
		local done = false
		if not userOk(userId) or not Ledger.validTx(tx) or (userId ~= tx.a and userId ~= tx.b) then
			return false
		end
		local ok = call(tostring(userId), function(old)
			local kept: { Tx } = {}
			if old ~= nil then
				local list = pruned(old)
				if list == nil then
					return nil
				end
				kept = list
			end
			for _, seen in kept do
				if seen.id == tx.id then
					done = true
					return nil
				end
			end
			if #kept >= Config.ledgerCap then
				return nil
			end
			table.insert(kept, txCopy(tx))
			done = true
			return { v = 1, txs = kept }
		end)
		return ok and done
	end

	-- Drops the given ids from one player's index (after that profile saved them).
	function self.forget(userId: number, ids: { string }): boolean
		if not userOk(userId) or #ids == 0 then
			return true
		end
		local drop: { [string]: boolean } = {}
		for _, id in ids do
			drop[id] = true
		end
		return call(tostring(userId), function(old)
			if old == nil then
				return nil
			end
			local list = pruned(old)
			if list == nil then
				return nil
			end
			local kept: { Tx } = {}
			for _, tx in list do
				if not drop[tx.id] then
					table.insert(kept, tx)
				end
			end
			return { v = 1, txs = kept }
		end)
	end

	-- One side is durably finished: mark that in the partner's copy (when it is still
	-- there) and drop the ids from this player's own index.
	function self.done(userId: number, ids: { string }): boolean
		if not userOk(userId) then
			return false
		end
		local txs, ok = self.read(userId)
		if not ok then
			return false
		end
		local byId: { [string]: Tx } = {}
		for _, tx in txs do
			byId[tx.id] = tx
		end
		for _, id in ids do
			local tx = byId[id]
			if tx and (userId == tx.a or userId == tx.b) then
				local other = if userId == tx.a then tx.b else tx.a
				call(tostring(other), function(old)
					if old == nil then
						return nil
					end
					local list = pruned(old)
					if list == nil then
						return nil
					end
					for _, copy in list do
						if copy.id == id then
							if userId == tx.a then
								(copy :: any).aDone = true
							else
								(copy :: any).bDone = true
							end
							return { v = 1, txs = list }
						end
					end
					return nil
				end)
			end
		end
		return self.forget(userId, ids)
	end

	-- The commit point of a trade: the tx lands in the first index, then the second.
	-- If the second write fails, the first entry is removed again; only when even that
	-- removal fails does the tx stay committed through the first index alone, and then
	-- commit still returns true, because settle() on that side repairs the partner's
	-- index before applying. Returns false only when nothing durable was committed.
	function self.commit(tx: Tx): boolean
		if type(tx) == "table" and tx.at == nil then
			tx.at = math.floor(now())
		end
		if type(tx) == "table" and tx.state == nil then
			tx.state = "committed"
		end
		if not Ledger.validTx(tx) then
			return false
		end
		if not self.put(tx.a, tx) then
			return false
		end
		if self.put(tx.b, tx) then
			return true
		end
		return not self.forget(tx.a, { tx.id })
	end

	-- Login reconciliation for one player: repairs the partner index of every committed
	-- tx, applies each tx the profile has not journaled yet, and cleans the ids that
	-- were already durable. Newly applied ids are returned; the caller must save the
	-- profile (durably) and only then done() them. ok=false means the ledger could
	-- not be read, so the profile must not be played on.
	function self.settle(userId: number, profile: any): ({ string }, boolean)
		local txs, ok = self.read(userId)
		if not ok then
			return {}, false
		end
		local applied: { string } = {}
		local stale: { string } = {}
		for _, tx in txs do
			if userId ~= tx.a and userId ~= tx.b then
				table.insert(stale, tx.id)
				continue
			end
			local other = if userId == tx.a then tx.b else tx.a
			local otherDone = if userId == tx.a then (tx :: any).bDone == true else (tx :: any).aDone == true
			if not otherDone then
				self.put(other, tx)
			end
			if journaled(profile, tx.id) then
				table.insert(stale, tx.id)
			elseif Ledger.applyTo(profile, tx, userId) then
				table.insert(applied, tx.id)
			end
		end
		if #stale > 0 then
			self.done(userId, stale)
		end
		return applied, true
	end

	return self
end

return Ledger
