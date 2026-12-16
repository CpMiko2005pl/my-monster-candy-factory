--!strict
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local F = if shared then require(shared.FeatureConfig) else require("../shared/FeatureConfig")
local E = if shared then require(shared.Economy) else require("../shared/Economy")
local Album = if shared then require(shared.Features.Album) else require("../shared/Features/Album")
local Gift = if shared then require(shared.Features.DailyGift) else require("../shared/Features/DailyGift")
local Playtime = if shared then require(shared.Gifts.Logic) else require("../shared/Gifts/Logic")
local Offline = if shared then require(shared.Features.Offline) else require("../shared/Features/Offline")
local Pets = if script then require(script.Parent.Pets) else require("./Pets/Logic")
local Locales = if shared then require(shared.Locales) else require("../shared/Locales")
local Calendar = if script then require(script.Parent.Holiday.Calendar) else require("./Holiday/Calendar")
local Holiday = if shared then require(shared.HolidayConfig) else require("../shared/HolidayConfig")
local Stars = if script then require(script.Parent.Stars) else require("./Stars")
local Trade = if shared then require(shared.Trade.Config) else require("../shared/Trade/Config")
local Guard = if script then require(script.Parent.Guard) else require("./Guard")
local Profile = {}
local function integer(v: any): boolean
	return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v % 1 == 0
end
local function validStore(p: any): boolean
	if p.tradeLog ~= nil then
		local log = p.tradeLog
		if type(log) ~= "table" or #log > Trade.journalCap then
			return false
		end
		local count = 0
		for i, id in log do
			if not Guard.id(i) or i > #log or not Guard.text(id, 64) then
				return false
			end
			count += 1
		end
		if count ~= #log then
			return false
		end
	end
	if
		(p.archived ~= nil and type(p.archived) ~= "boolean") or (p.rainCredits ~= nil and not integer(p.rainCredits))
	then
		return false
	end
	if p.receipts ~= nil then
		if type(p.receipts) ~= "table" then
			return false
		end
		local count = 0
		for i, id in p.receipts do
			if not integer(i) or i < 1 or i > #p.receipts or type(id) ~= "string" or #id == 0 or #id > 50 then
				return false
			end
			count += 1
		end
		if count ~= #p.receipts then
			return false
		end
	end
	if p.quotes ~= nil then
		if type(p.quotes) ~= "table" then
			return false
		end
		for key, value in p.quotes do
			if (key ~= "small" and key ~= "large") or not integer(value) then
				return false
			end
		end
	end
	return true
end
function Profile.redeem(s: any, save: any, activate: () -> ()): boolean
	if s.state ~= "active" or (s.data.rainCredits or 0) == 0 then
		return false
	end
	s.data.rainCredits -= 1
	if not save(s, false, true) then
		s.state = "closed"
		return false
	end
	activate()
	return true
end
function Profile.valid(c: any, p: any): boolean
	if not E.valid(c, p) or not Stars.valid(p) or not validStore(p) or not Pets.valid(p.pets) then
		return false
	end
	local h = p.holiday
	if
		h ~= nil
		and (type(h) ~= "table" or not integer(h.claimed) or h.claimed > #Holiday.gifts or not integer(h.lastAt))
	then
		return false
	end
	local prefs = p.settings
	return (p.album == nil or Album.valid(p.album))
		and (p.gift == nil or Gift.valid(p.gift))
		and Playtime.valid(p.playtime)
		and (p.offline == nil or Offline.valid(p.offline))
		and (
			prefs == nil
			or (
				type(prefs) == "table"
				and type(prefs.music) == "boolean"
				and type(prefs.effects) == "boolean"
				and Locales.isSupported(prefs.language)
			)
		)
end
function Profile.prepare(p: any, language: string)
	p.stars = p.stars or 0
	p.starsEarned = p.starsEarned or 0
	p.items = p.items or {}
	p.pets = p.pets or Pets.new()
	p.holiday = p.holiday or { claimed = 0, lastAt = 0 }
	p.album = p.album or Album.new()
	p.gift = p.gift or Gift.new()
	p.playtime = p.playtime or Playtime.new()
	p.offline = p.offline or Offline.new()
	p.settings = p.settings or { music = true, effects = true, language = Locales.resolve(language, nil) }
end
function Profile.enter(s: any, rate: number, effects: any?): number
	local p = s.data
	local now = s.now()
	local state, coins = Offline.enter(p.offline, now, s.token, rate)
	if effects and p.offline.token ~= "" and state ~= p.offline then
		local elapsed = math.clamp(now - p.offline.lastSeen, 0, F.offlineLimit + effects.offlineLimitAdd)
		coins = math.floor(rate * (F.offlineFraction + effects.offlineFractionAdd) * elapsed)
	end
	p.offline = state
	p.coins += coins
	return coins
end
function Profile.claim(p: any, now: number): number
	local state, coins = Gift.claim(p.gift, now)
	p.gift = state
	p.coins += coins
	return coins
end
function Profile.holiday(p: any, now: number): number
	local state, coins = Calendar.claim(p.holiday, now, Holiday)
	if not state or not coins then
		return 0
	end
	p.holiday = state
	p.coins += coins
	return coins
end
function Profile.snapshot(e: any, now: number)
	local p = e.session.data
	local album = {}
	for i = 1, F.speciesCount do
		if bit32.extract(p.album.mask, i - 1) == 1 then
			album[i] = true
		end
	end
	local day = p.gift.nextDay
	e.day = math.floor(now / F.daySeconds)
	return {
		holiday = { claimed = p.holiday.claimed, available = Calendar.available(p.holiday, now, Holiday) },
		album = album,
		gift = { day = day, coins = F.gifts[day], available = e.day > p.gift.lastDay },
		owned = e.owned or {},
		quotes = e.quotes or {},
		settings = p.settings,
		recipes = p.recipes,
		refund = { open = p.count <= (p.startCount or 0), free = p.startCount or 0 },
	}
end
return Profile
