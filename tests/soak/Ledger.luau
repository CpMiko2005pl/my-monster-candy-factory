--!strict
local Store = require("./Store")
local Ledger = {}
local sentinel = { lastDay = true, lockedUntil = true, since = true, collect = true, online = true, feed = true }
local function sane(t: any)
	for k, v in t do
		if type(v) == "number" then
			assert((v >= 0 and v < math.huge) or (v == -1 and sentinel[k]), "invalid number " .. k)
		elseif type(v) == "table" then
			sane(v)
		end
	end
end

function Ledger.new()
	return { coins = 0, pile = 0, count = 0, rebirths = 0, paid = {}, rewards = {}, rain = 0 }
end

function Ledger.check(b: any, p: any)
	sane(p)
	for _, k in { "coins", "pile", "count", "rebirths" } do
		assert(
			b[k] == p[k],
			k
				.. " mismatch expected "
				.. tostring(b[k])
				.. " got "
				.. tostring(p[k])
				.. " pile "
				.. b.pile
				.. "/"
				.. p.pile
				.. " count "
				.. b.count
				.. "/"
				.. p.count
		)
	end
	local mine, theirs = b.levels or {}, p.levels or {}
	for _, t in { mine, theirs } do
		for id in t do
			assert(mine[id] == theirs[id], "level mismatch " .. id)
		end
	end
	assert((p.rainCredits or 0) == b.rain, "rain balance")
end

local function reward(b: any, key: string, value: number)
	assert(not b.rewards[key], "duplicate " .. key)
	b.rewards[key] = true
	b.coins += value
end

function Ledger.roll(b: any, q: any, day: number)
	if q and day > q.day then
		for i, row in q.quests do
			if row.done and not row.claimed then
				reward(b, "quest" .. q.day .. "/" .. i, row.reward)
			end
		end
	end
end

-- The rate of a pack price and of the offline income: no rain, no friends.
function Ledger.baseRate(w: any, a: any, p: any, count: number, rebirths: number): number
	local fx = w.entries[a.player].effects
	-- Level factors (docs/POZIOMY.md) written out here, so the book does not trust shared/Levels.
	local c, levels = w.config, a.book.levels or {}
	local base, mul, pool = 0, 1, 0
	for i = 1, count do
		local item = c.purchases[i]
		local level = levels[item.id] or 1
		local double = 1
		for _, m in (if c.levels then c.levels.marks else {}) do
			double *= if level >= m then 2 else 1
		end
		if item.kind == "machine" then
			base += item.value * (if c.levels then (1 + c.levels.step * (level - 1)) * double else 1)
		else
			mul *= item.value
			pool += if c.levels then c.levels.gateStep * (level - 1) * double else 0
		end
	end
	local modules = w.modules
	local bonus = modules["shared/Features/Album"].multiplier(p.album) * modules["server/Pets"].multiplier(p)
	-- Same order of multiplications as Levels.rate, Economy.rate and Production.rate: a pack price is floored, so
	-- a different order could differ by one coin from the server.
	local rate = base * mul * (1 + pool)
	rate *= 1 + w.config.rebirth.incomeBonus * math.min(rebirths, w.config.rebirth.rebirthCap or math.huge)
	return rate * fx.incomeMult * bonus
end

function Ledger.enter(w: any, a: any, p: any, old: any)
	local b = a.book
	Ledger.roll(b, old and old.quests, math.floor(w.unix / w.features.daySeconds))
	if old and old.offline then
		local fx = w.entries[a.player].effects
		local rate = Ledger.baseRate(w, a, p, b.count, b.rebirths)
		local seconds = math.min(w.unix - old.offline.lastSeen, w.features.offlineLimit + fx.offlineLimitAdd)
		b.coins += math.floor(rate * (w.features.offlineFraction + fx.offlineFractionAdd) * seconds)
		for _, k in { "pets", "recipes", "album", "codes", "gift", "holiday", "receipts", "quotes" } do
			assert(Store.same(old[k], p[k]), "reload " .. k)
		end
	end
	Ledger.check(b, p)
end

function Ledger.claim(w: any, a: any, name: string, arg: any, stats: any)
	local b, player = a.book, a.player
	local entry = w.entries[player]
	local p = entry.session.data
	local day = math.floor(w.unix / w.features.daySeconds)
	local rate = entry.rate
	local order = entry.order
	local fx = entry.effects
	local old = p.recipes
	if name == "ClaimGift" and p.gift.lastDay < day then
		reward(b, "gift" .. day, w.features.gifts[p.gift.nextDay])
		stats.gifts += 1
	elseif name == "ClaimHoliday" then
		local h = w.modules["shared/HolidayConfig"]
		local n = p.holiday.claimed + 1
		if h.active(w.unix) and w.unix >= h.firstGift + (n - 1) * h.daySeconds and h.gifts[n] then
			reward(b, "holiday" .. n, h.gifts[n])
			stats.holiday += 1
		end
	elseif name == "ClaimQuest" then
		local q = p.quests.quests[arg]
		if q and q.done and not q.claimed then
			reward(b, "quest" .. day .. "/" .. arg, q.reward)
			stats.quests += 1
		end
	elseif name == "RedeemCode" and (not p.codes or (not p.codes.used[arg] and w.unix >= p.codes.lockedUntil)) then
		local code = w.modules["server/Codes/List"][arg]
		if code and code.enabled and code.endsAt > w.unix then
			reward(
				b,
				"code" .. arg,
				math.floor(math.max(rate, w.modules["shared/Quests/Config"].minRate) * 60 * code.minutes)
			)
			stats.codes += 1
		end
	elseif name == "ServeGourmet" and order.flavor ~= "" and order.id == arg and w.clock < order.expires then
		local seconds = w.features.tipSeconds
		reward(
			b,
			"tip" .. entry.session.token .. "/" .. b.rebirths .. "/" .. arg,
			math.floor(rate * seconds / seconds * fx.tipMult * seconds)
		)
		stats.tips += 1
	elseif name == "Rebirth" and b.count == #w.config.purchases then
		b.rebirths += 1
		b.coins, b.pile, b.count = 0, 0, fx.startCount
		b.levels = nil
		stats.rebirths += 1
	end
	local pet = p.pets.chosen
	local head = p.startCount
	if arg == nil then
		w.fire(player, name)
	else
		w.fire(player, name, arg)
	end
	if old ~= p.recipes and name == "BuyRecipe" then
		stats.upgrades += 1
	end
	-- Upgrades.change: a refund is only possible while nothing beyond the head start was bought, and it empties the factory.
	if name == "RefundRecipes" and old ~= p.recipes and b.count <= head then
		b.count, b.levels = 0, nil
	end
	if pet ~= p.pets.chosen then
		stats.pets += 1
	end
	Ledger.check(b, p)
end

-- LevelUp(id, amount): the price of each level is worked out here from Purchases.json.
function Ledger.level(w: any, a: any, id: string, amount: number, stats: any)
	local b, player = a.book, a.player
	local c = w.config
	local index = 0
	for i, item in c.purchases do
		if item.id == id then
			index = i
		end
	end
	local r = c.levels
	if r and index >= 1 and index <= b.count then
		local cap = math.clamp(r.per * (b.count - index + 1), r.per, r.max)
		local levels = table.clone(b.levels or {})
		local level = levels[id] or 1
		local n = 0
		while (amount == -1 or n < amount) and level < cap do
			local cost = math.ceil(
				math.ceil(c.purchases[index].level * r.growth ^ (level - 1)) * w.entries[player].effects.priceMult
			)
			if cost > b.coins then
				break
			end
			b.coins -= cost
			level += 1
			n += 1
		end
		if n > 0 then
			levels[id] = level
			b.levels = levels
			stats.levels = (stats.levels or 0) + n
		end
	end
	w.fire(player, "LevelUp", id, amount)
	Ledger.check(b, w.progress(player))
end

-- The free belt: from `beltAt` purchases (or any rebirth) each server tick moves the whole pile to the wallet.
function Ledger.belt(w: any, a: any, stats: any)
	local b, r = a.book, w.config.levels
	if r and r.beltAt and (b.count >= r.beltAt or b.rebirths > 0) then
		local amount = math.floor(b.pile)
		if amount > 0 then
			b.coins += amount
			b.pile -= amount
			stats.belt = (stats.belt or 0) + 1
		end
	end
end

function Ledger.pad(w: any, a: any, buy: boolean, stats: any)
	local b, player = a.book, a.player
	-- The server tick below runs the belt before it looks at the pad or the pile.
	if w.clock >= w.entries[player].nextAuto then
		Ledger.belt(w, a, stats)
	end
	if buy then
		local item = w.config.purchases[b.count + 1]
		if item then
			local cost = math.ceil(
				math.ceil(
					item.price
						* w.config.rebirth.priceGrowth
							^ math.min(b.rebirths, w.config.rebirth.rebirthCap or math.huge)
				) * w.entries[player].effects.priceMult
			)
			if cost <= b.coins then
				b.count += 1
				b.coins -= cost
				b.buys = (b.buys or 0) + 1
				stats.buys += 1
			end
		end
		w.stand(player, w.padOf(player))
	else
		local amount = math.floor(b.pile)
		b.coins += amount
		b.pile -= amount
		stats.collections += 1
		w.stand(player, w.pile())
	end
	a.padding = true -- its belt already ran above, in the order the server uses
	w.tick(0)
	a.padding = nil
	Ledger.check(b, w.progress(player))
	w.stand(player, w.away())
end

function Ledger.receipt(w: any, a: any, info: any, stats: any, db: any)
	local b, p = a.book, w.progress(a.player)
	local item = w.modules["shared/ShopCatalog"][info.ProductId]
	local key = info.PurchaseId
	local rate = Ledger.baseRate(w, a, p, p.count, p.rebirths)
	local value = if item.minutes
		then math.max(math.floor(rate * 60 * item.minutes), (p.quotes or {})[item.id] or 0)
		else 0
	local before = #w.sent
	local processed = w.process(info)
	local duplicate = b.paid[key]
	local activations = 0
	for i = before + 1, #w.sent do
		local m = w.sent[i]
		if m.to == a.player and m.name == "Notice" and m.args[1] == "rain" and m.args[2] == a.player.DisplayName then
			activations += 1
		end
	end
	assert(activations == (if not duplicate and item.id == "rain" then 1 else 0), "rain activation count")
	-- A pack that is off sale is never granted: the receipt stays pending.
	if item.enabled ~= false and (duplicate or value > 0 or not item.minutes) then
		assert(processed, "receipt rejected")
		if duplicate then
			stats.replays += 1
		else
			b.paid[key] = true
			b.coins += value
			stats.grants += 1
			if not item.minutes then
				stats.rain += 1
			end
		end
		local saved = db.read(w, info.PlayerId).data
		assert(table.find(saved.receipts, key) or db.archived(w, key) == info.PlayerId, "receipt not durable")
		if not duplicate then
			Ledger.check(b, saved)
		end
	else
		assert(not processed, "unpriced receipt")
	end
	Ledger.check(b, p)
end
return Ledger
