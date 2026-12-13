--!strict
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local F = if shared then require(shared.FeatureConfig) else require("../shared/FeatureConfig")
local E = if shared then require(shared.Economy) else require("../shared/Economy")
local Album = if shared then require(shared.Features.Album) else require("../shared/Features/Album")
local Gift = if shared then require(shared.Features.DailyGift) else require("../shared/Features/DailyGift")
local Offline = if shared then require(shared.Features.Offline) else require("../shared/Features/Offline")
local Profile = {}
local function integer(v: any): boolean
	return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v % 1 == 0
end
local function validStore(p: any): boolean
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
	if not save(s, false) then
		s.state = "closed"
		return false
	end
	activate()
	return true
end
function Profile.valid(c: any, p: any): boolean
	if not E.valid(c, p) or not validStore(p) then
		return false
	end
	local prefs = p.settings
	return (p.album == nil or Album.valid(p.album))
		and (p.gift == nil or Gift.valid(p.gift))
		and (p.offline == nil or Offline.valid(p.offline))
		and (
			prefs == nil
			or (
				type(prefs) == "table"
				and type(prefs.music) == "boolean"
				and type(prefs.effects) == "boolean"
				and (prefs.language == "pl" or prefs.language == "en")
			)
		)
end
function Profile.prepare(p: any, language: string)
	p.album = p.album or Album.new()
	p.gift = p.gift or Gift.new()
	p.offline = p.offline or Offline.new()
	p.settings = p.settings or { music = true, effects = true, language = language }
end
function Profile.enter(s: any, rate: number): number
	local p = s.data
	local state, coins = Offline.enter(p.offline, s.now(), s.token, rate)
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
		album = album,
		gift = { day = day, coins = F.gifts[day], available = e.day > p.gift.lastDay },
		owned = e.owned or {},
		quotes = e.quotes or {},
		settings = p.settings,
	}
end
return Profile
