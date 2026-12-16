--!strict
-- Pure trading rules: what a legal offer is and how often one player may ask another.
-- No Roblox services, so Lune tests run this file directly. The server is the only caller
-- that matters: the client may reuse isAmount for its steppers, never as a check.
local Config = if script then require(script.Parent.Config) else require("./Config")

export type Offer = { stars: number, items: { [string]: number } }

local Logic = {}

-- A whole amount the game can hold: finite (not NaN, not an infinity), no fraction, inside range.
function Logic.isAmount(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and value > -math.huge
		and value < math.huge
		and value % 1 == 0
		and value >= min
		and value <= max
end

-- Item ids come from the Stars config: short plain strings, nothing else ever reaches storage.
function Logic.isId(value: any): boolean
	return type(value) == "string"
		and #value >= 1
		and #value <= Config.maxIdBytes
		and not string.find(value, "%c")
		and utf8.len(value) ~= nil
end

function Logic.empty(): Offer
	return { stars = 0, items = {} }
end

function Logic.copy(offer: Offer): Offer
	return { stars = offer.stars, items = table.clone(offer.items) }
end

function Logic.isEmpty(offer: Offer): boolean
	return offer.stars == 0 and next(offer.items) == nil
end

function Logic.equal(a: Offer, b: Offer): boolean
	if a.stars ~= b.stars then
		return false
	end
	for id, count in a.items do
		if b.items[id] ~= count then
			return false
		end
	end
	for id in b.items do
		if a.items[id] == nil then
			return false
		end
	end
	return true
end

-- Turns whatever a client sent into an offer, or nil plus a reason key for the log.
-- known(id) says the item exists in the Stars config, tradeable(id) that it may change hands.
-- Owned amounts are read on the server at this moment, never taken from the client.
function Logic.normalize(
	stars: any,
	items: any,
	ownedStars: number,
	ownedItems: { [string]: number },
	known: (string) -> boolean,
	tradeable: (string) -> boolean
): (Offer?, string?)
	if not Logic.isAmount(ownedStars, 0, 2 ^ 53 - 1) then
		return nil, "owned"
	end
	if not Logic.isAmount(stars, 0, Config.maxStars) then
		return nil, "stars"
	end
	if stars > ownedStars then
		return nil, "stars"
	end
	if items ~= nil and type(items) ~= "table" then
		return nil, "items"
	end
	local offer: Offer = { stars = stars, items = {} }
	local kinds = 0
	if items ~= nil then
		for id, count in items do
			kinds += 1
			if kinds > Config.maxItemKinds then
				return nil, "kinds"
			end
			if not Logic.isId(id) or not known(id) or not tradeable(id) then
				return nil, "item"
			end
			if not Logic.isAmount(count, 1, Config.maxPerItem) then
				return nil, "count"
			end
			local owned = ownedItems[id]
			if not Logic.isAmount(owned, 0, 2 ^ 53 - 1) or count > owned then
				return nil, "count"
			end
			offer.items[id] = count
		end
	end
	return offer, nil
end

export type Limiter = {
	lastAt: { [number]: number },
	pairAt: { [string]: { number } },
}

function Logic.limiter(): Limiter
	return { lastAt = {}, pairAt = {} }
end

local function pairKey(fromId: number, toId: number): string
	return fromId .. ">" .. toId
end

-- One ask per requestCooldown per sender, and at most pairLimit asks to the same player per pairWindow.
function Logic.canRequest(state: Limiter, fromId: number, toId: number, now: number): boolean
	local last = state.lastAt[fromId]
	if last ~= nil and now - last < Config.requestCooldown then
		return false
	end
	local times = state.pairAt[pairKey(fromId, toId)]
	if times == nil then
		return true
	end
	local fresh = 0
	for _, at in times do
		if now - at < Config.pairWindow then
			fresh += 1
		end
	end
	return fresh < Config.pairLimit
end

function Logic.recordRequest(state: Limiter, fromId: number, toId: number, now: number)
	state.lastAt[fromId] = now
	local key = pairKey(fromId, toId)
	local times = state.pairAt[key] or {}
	local kept: { number } = {}
	for _, at in times do
		if now - at < Config.pairWindow then
			table.insert(kept, at)
		end
	end
	table.insert(kept, now)
	state.pairAt[key] = kept
end

function Logic.forget(state: Limiter, userId: number)
	state.lastAt[userId] = nil
	for key in state.pairAt do
		local fromText, toText = string.match(key, "^(%d+)>(%d+)$")
		if tonumber(fromText) == userId or tonumber(toText) == userId then
			state.pairAt[key] = nil
		end
	end
end

return Logic
