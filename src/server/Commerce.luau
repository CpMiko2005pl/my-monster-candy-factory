--!strict
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage").Shared
local S = require(shared.Settings)
local catalog = require(shared.ShopCatalog)
local Session = require(script.Parent.Session)
local Profile = require(script.Parent.Profile)
local Marketplace = require(script.Parent.Store.Marketplace)
local Net = require(script.Parent.Net)
local analytics = require(script.Parent.Services).analytics
local Commerce = {}
local shop: any
local function player(uid: number)
	return Players:GetPlayerByUserId(uid)
end
function Commerce.character(char: Model, e: any)
	local h = char:FindFirstChildOfClass("Humanoid")
	if h and e.effects then
		h.WalkSpeed = (e.speed or S.baseSpeed) * e.effects.walkSpeed
	end
	if h and e.vip and not h.DisplayName:match("^%[VIP%]") then
		h.DisplayName = "[VIP] " .. h.DisplayName
	end
end
function Commerce.apply(p: Player, e: any)
	local effects = shop.passes.effects(p.UserId)
	e.income = effects.income
	e.auto = effects.auto
	e.vip = effects.vip
	e.speed = effects.speed
	local owned = effects.skins
	owned.auto = effects.auto or nil
	owned.vip = effects.vip or nil
	owned.boots = if effects.speed then true else nil
	owned.double = if effects.income >= S.benefits.double then true else nil
	e.owned = owned
	e.plot:SetAttribute(
		"Theme",
		if owned.galaxy then "galaxy" elseif owned.ice then "ice" elseif owned.haunted then "haunted" else "default"
	)
	e.plot:SetAttribute("VIP", effects.vip)
	if p.Character then
		Commerce.character(p.Character, e)
	end
end
function Commerce.join(p: Player, e: any)
	shop.passes.refresh(p.UserId)
	if not e.leaving then
		Commerce.apply(p, e)
	end
end
function Commerce.leave(p: Player)
	shop.passes.remove(p.UserId)
end
function Commerce.quote(p: Player, e: any)
	local quotes = {}
	for _, item in catalog do
		if item.minutes and item.enabled ~= false and item.robloxId > 0 then
			quotes[item.id] = shop.quote(p.UserId, item.robloxId)
			if e.leaving then
				return
			end
		end
	end
	e.quotes = quotes
	Net.snapshot(p, e)
end
function Commerce.redeem(p: Player, e: any, production: any, step: () -> ())
	local s = e.session
	if (s.data.rainCredits or 0) > 0 and s.state == "active" and not e.leaving then
		local by = p.DisplayName
		task.spawn(function()
			Profile.redeem(s, Session.save, function()
				production.rain(time(), by)
				step()
			end)
		end)
	end
end
function Commerce.start(entries: any, production: any, step: () -> (), refresh: any, closing: () -> boolean)
	local archive = Session.memory()
	if not game:GetService("RunService"):IsStudio() then
		local store = game:GetService("DataStoreService"):GetDataStore(S.receiptStore)
		archive = function(key, transform)
			return store:UpdateAsync(key, transform)
		end
	end
	local function find(uid: number)
		local p = player(uid)
		local e = p and entries[p]
		if e and e.model and not e.leaving and not closing() and e.plot:GetAttribute("Owner") == uid then
			return e.session
		end
		return nil
	end
	shop = Marketplace.bind({
		market = game:GetService("MarketplaceService"),
		enums = Enum,
		catalog = catalog,
		player = player,
		find = find,
		save = function(draft, release)
			local uid = tonumber(draft.key)
			local s = uid and find(uid)
			local p = uid and player(uid)
			local amount = if s then draft.data.coins - s.data.coins else 0
			local ok = Session.save(draft, release)
			if p and s then
				if not ok then
					analytics.saveError(p, "purchase")
				elseif amount > 0 then
					analytics.earn(p, "pack", amount, draft.data.coins)
				end
			end
			return ok
		end,
		archive = archive,
		limit = S.receiptLimit,
		benefits = S.benefits,
		attempts = S.attempts,
		pause = task.wait,
		rate = function(data)
			for _, e in entries do
				if e.session.data == data then
					-- Offline rate: no rain and no friend bonus in a price that outlives them.
					return production.rate(e, time(), true)
				end
			end
			return 0
		end,
		changed = function(uid)
			local p = player(uid)
			if not p or not find(uid) then
				return
			end
			local e = entries[p]
			step()
			Commerce.apply(p, e)
			refresh(p, e)
			Commerce.redeem(p, e, production, step)
		end,
	})
end
return Commerce
