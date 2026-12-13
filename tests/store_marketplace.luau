--!strict
local M = require("../src/server/Store/Marketplace")
local settings = require("../src/shared/Settings")
local catalog = require("../src/shared/ShopCatalog")
local S = require("../src/server/Session")
local E = require("../src/shared/Economy")
local items = {}
for i, v in catalog do
	items[i] = table.clone(v)
	items[i].robloxId = i
	items[i].enabled = nil -- exercise the pack code even while the catalog has it off
end
local enums = {
	ReceiptType = { DeveloperProduct = "product" },
	ReceiptDecision = { Processed = "done", NotProcessedYet = "retry" },
	ProductPurchaseDecision = { PurchaseGranted = "granted", NotProcessedYet = "pending" },
}
local player = { UserId = 42 }
local present = true
local session = S.new(S.memory(), 42, "x", settings, os.time, function() end)
local refreshed = 0
local signal = {}
function signal:Connect(f)
	self.fire = f
end
local market = { PromptGamePassPurchaseFinished = signal }
function market:BindReceiptHandler(kind, f)
	assert(kind == "product")
	self.handle = f
end
function market:UserOwnsGamePassAsync(user, id)
	return user == 42 and id == 1
end
local cfg = {
	market = market,
	enums = enums,
	catalog = items,
	attempts = settings.attempts,
	pause = function() end,
	benefits = { double = 2, vip = 1.1, speed = 24 },
	limit = 2,
	find = function()
		return if present then session else nil
	end,
	save = S.save,
	archive = S.memory(),
	rate = function()
		return 1
	end,
	player = function()
		return if present then player else nil
	end,
	changed = function(user)
		assert(user == 42)
		refreshed += 1
	end,
}
local shop = M.bind(cfg)
assert(not market.ProcessReceipt)
local r = { PlayerId = 42, ProductId = 8, PurchaseId = "a" }
assert(market.handle(r) == "retry")
assert(S.load(session, E.new, function()
	return true
end, function()
	return true
end))
assert(market.handle(r) == "done" and session.data.coins == 900)
assert(shop.passes.refresh(42).speed == 24)
signal.fire(player, 2, false)
assert(not shop.passes.effects(42).auto)
signal.fire(player, 2, true)
assert(shop.passes.effects(42).auto and refreshed == 2)
present = false
signal.fire(player, 3, true)
assert(shop.passes.effects(42).income == 1)
assert(market.handle(r) == "retry")
local fallback = table.clone(market)
fallback.handle = nil
cfg.market = fallback
cfg.legacy = true
M.bind(cfg)
assert(not fallback.handle and fallback.ProcessReceipt(r) == "pending")
present = true
assert(fallback.ProcessReceipt(r) == "granted" and session.data.coins == 900)
