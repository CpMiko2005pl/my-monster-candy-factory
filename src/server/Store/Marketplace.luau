--!strict
local Passes = if script then require(script.Parent.Passes) else require("./Passes")
local Receipts = if script then require(script.Parent.Receipts) else require("./Receipts")
local Marketplace = {}

type Options = {
	market: any,
	enums: any,
	legacy: boolean?,
	catalog: { { id: string, robloxId: number, pass: boolean, minutes: number? } },
	attempts: number,
	pause: (number) -> (),
	benefits: { double: number, vip: number, speed: number },
	limit: number,
	find: (number) -> any,
	save: (any, boolean) -> boolean,
	archive: (string, (any) -> any) -> any,
	rate: (any) -> number,
	player: (number) -> any,
	changed: (number) -> (),
}

function Marketplace.bind(o: Options)
	local market = o.market
	local passes = Passes.new(o.catalog, function(user, id)
		return market:UserOwnsGamePassAsync(user, id)
	end, o.pause, o.attempts, o.benefits)
	local function archive(key: string, transform: (any) -> any)
		for i = 1, o.attempts do
			local ok, value = pcall(o.archive, key, transform)
			if ok then
				return value
			end
			if i < o.attempts then
				o.pause(2 ^ (i - 1))
			end
		end
		error("Receipt archive unavailable")
	end
	local products = Receipts.new(o.catalog, o.limit, o.find, o.save, archive, o.rate)
	local function refresh(user: number)
		local ok = pcall(o.changed, user)
		if not ok then
			warn("Store refresh failed")
		end
	end
	local function process(info: any)
		local ok, granted = pcall(products.process, info)
		if ok and granted then
			refresh(info.PlayerId)
			return true
		end
		return false
	end

	if o.legacy then
		local decision = o.enums.ProductPurchaseDecision
		market.ProcessReceipt = function(info)
			return if process(info) then decision.PurchaseGranted else decision.NotProcessedYet
		end
	else
		local decision = o.enums.ReceiptDecision
		market:BindReceiptHandler(o.enums.ReceiptType.DeveloperProduct, function(info)
			return if process(info) then decision.Processed else decision.NotProcessedYet
		end)
	end

	market.PromptGamePassPurchaseFinished:Connect(function(player, id, purchased)
		local user = player.UserId
		if o.player(user) == player and passes.finished(user, id, purchased) then
			refresh(user)
		end
	end)
	return { passes = passes, quote = products.quote }
end
return Marketplace
