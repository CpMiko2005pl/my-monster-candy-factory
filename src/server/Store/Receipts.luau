--!strict
local settings = if script
	then require(game:GetService("ReplicatedStorage").Shared.Settings)
	else require("../../shared/Settings")
local Receipts = {}
type Item = { id: string, robloxId: number, pass: boolean, minutes: number?, enabled: boolean? }
type Update = (string, (any) -> any) -> any
local function positive(n: any): boolean
	return type(n) == "number" and n > 0 and n < 2 ^ 53 and n % 1 == 0
end

function Receipts.new(
	catalog: { Item },
	limit: number,
	find: (number) -> any,
	save: (any, boolean) -> boolean,
	archive: Update,
	rate: (any) -> number,
	waitForLoad: ((number) -> ())?
)
	assert(positive(limit))
	local products: { [number]: Item } = {}
	for _, item in catalog do
		-- A product that is off sale gets no quote and no receipt: Roblox keeps the receipt pending.
		if not item.pass and item.enabled ~= false and positive(item.robloxId) then
			assert(not products[item.robloxId], "Duplicate product ID")
			products[item.robloxId] = item
		end
	end

	local pause = waitForLoad or (if script then task.wait else nil)
	local function ready(user: number, receipt: boolean?)
		if not positive(user) then
			return nil
		end
		local s = find(user)
		if receipt and pause then
			for _ = 1, settings.receiptLoadAttempts do
				if s and s.state ~= "loading" then
					break
				end
				pause(settings.receiptLoadDelay)
				s = find(user)
			end
		end
		if not s or s.key ~= tostring(user) then
			return nil
		end
		while s.state == "saving" and s.now() < s.expires do
			s.pause(0.1)
			if find(user) ~= s then
				return nil
			end
		end
		if s.state == "active" and s.now() >= s.expires then
			s.state = "closed"
		end
		return if s.state == "active" then s else nil
	end

	-- Save a private snapshot. An ambiguous timeout must never be followed by a stale autosave.
	local function commit(s: any, changes: any): boolean
		local coinsBefore = s.data.coins
		local draft = table.clone(s)
		draft.data = table.clone(s.data)
		draft.committingReceipt = changes.receipts ~= nil
		for key, value in changes do
			draft.data[key] = value
		end
		s.state = "saving"
		local ok, saved = pcall(save, draft, false)
		if not ok or not saved then
			-- A failed quote was never displayed and grants nothing. Keep the live
			-- session only when the store still considers our lease valid.
			s.state = if changes.quotes
					and ok
					and draft.state == "active"
					and s.now() < s.expires
				then "active"
				else "closed"
			return false
		end
		for key, value in changes do
			s.data[key] = if key == "coins" then s.data.coins + (value - coinsBefore) else value
		end
		s.expires = draft.expires
		s.state = draft.state
		return true
	end

	local function amount(data: any, item: Item): number?
		if not item.minutes then
			return nil
		end
		local current = math.floor(rate(data) * 60 * item.minutes)
		local floorAmount = if data.quotes then data.quotes[item.id] or 0 else 0
		local value = math.max(current, floorAmount)
		return if positive(value) and positive(data.coins + value) then value else nil
	end

	local function quote(user: number, id: number): number?
		local item = products[id]
		if not item or not item.minutes then
			return nil
		end
		local s = ready(user)
		if not s then
			return nil
		end
		local value = amount(s.data, item)
		if not value then
			return nil
		end
		local quotes = table.clone(s.data.quotes or {})
		if quotes[item.id] ~= value then
			quotes[item.id] = value
			if not commit(s, { quotes = quotes }) then
				return nil
			end
		end
		return if find(user) == s and s.state == "active" then value else nil
	end

	local function checkArchive(key: string, user: number): boolean
		-- Commit the read so UpdateAsync retries on conflict, even on a cached miss.
		local result = archive(key, function(old)
			return if old == nil then 0 else old
		end)
		assert(result == 0 or result == user, "Invalid purchase archive")
		return result == user
	end
	local function grant(s: any, user: number, item: Item, key: string): boolean
		local data = s.data
		local ids = table.clone(data.receipts or {})
		if table.find(ids, key) then
			return true
		end
		if data.archived and checkArchive(key, user) then
			return true
		end
		local changes: any = { receipts = ids }
		if #ids >= limit then
			local oldest = assert(table.remove(ids, 1))
			-- Only archive a previously committed ID, before evicting it from the profile.
			local result = archive(oldest, function(old)
				return if old == nil or old == 0 or old == user then user else nil
			end)
			if result ~= user then
				return false
			end
			changes.archived = true
		end
		if find(user) ~= s or s.now() >= s.expires then
			return false
		end
		table.insert(ids, key)
		if item.id == "rain" then
			changes.rainCredits = (data.rainCredits or 0) + 1
			if not positive(changes.rainCredits) then
				return false
			end
		else
			local value = amount(data, item)
			if not value then
				return false
			end
			changes.coins = data.coins + value
		end
		s.state = "active"
		return commit(s, changes)
	end

	local function process(info: any): boolean
		if type(info) ~= "table" then
			return false
		end
		local key = info.PurchaseId
		local item = products[info.ProductId]
		if not item or type(key) ~= "string" or #key == 0 or #key > 50 then
			return false
		end
		local s = ready(info.PlayerId, true)
		if not s then
			return false
		end
		s.state = "saving"
		local ok, result = pcall(grant, s, info.PlayerId, item, key)
		if s.state == "saving" then
			s.state = "active"
		end
		return ok and result == true
	end
	return { quote = quote, process = process }
end
return Receipts
