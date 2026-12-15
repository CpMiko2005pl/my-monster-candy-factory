--!strict
-- Saves remember purchases by position: `count` is the bought prefix of Purchases.json, `ahead` the ids bought early.
-- When the order changes, `orderVersion` goes up and the old order is kept in `legacyOrders`. A save from an older
-- order is mapped by ids: the items it owned stay owned, the new prefix is the longest run of owned items and the
-- rest wait in `ahead`. Nothing is lost and nothing comes for free. Levels are stored by id and need no mapping.
local PurchaseOrder = {}

function PurchaseOrder.version(c: any): number
	return c.orderVersion or 1
end

-- Ids the save owns, or nil when the save cannot be read in the order it was made in.
function PurchaseOrder.owned(c: any, p: any): { [string]: boolean }?
	local version = PurchaseOrder.version(c)
	local from = if p.order == nil then 1 else p.order
	local list: { any }
	if from == version then
		list = {}
		for i, item in c.purchases do
			list[i] = item.id
		end
	else
		list = c.legacyOrders and c.legacyOrders[tostring(from)]
		if type(list) ~= "table" then
			return nil
		end
	end
	if type(p.count) ~= "number" or p.count % 1 ~= 0 or p.count < 0 or p.count > #list then
		return nil
	end
	local owned: { [string]: boolean } = {}
	for i = 1, p.count do
		owned[list[i]] = true
	end
	if type(p.ahead) == "table" then
		for id, flag in p.ahead do
			if flag == true and type(id) == "string" then
				owned[id] = true
			end
		end
	end
	return owned
end

-- Brings a save to the current order. Returns true when it changed anything. A save that cannot be mapped is left
-- alone for the profile validation to judge.
function PurchaseOrder.migrate(c: any, p: any): boolean
	if type(p) ~= "table" or (p.order ~= nil and type(p.order) ~= "number") then
		return false
	end
	local version = PurchaseOrder.version(c)
	if p.order == version then
		return false
	end
	if p.count == 0 and p.ahead == nil then
		p.order = version
		return true
	end
	local owned = PurchaseOrder.owned(c, p)
	if not owned or (p.order or 1) > version then
		return false
	end
	local count = 0
	while c.purchases[count + 1] and owned[c.purchases[count + 1].id] do
		count += 1
	end
	local ahead: { [string]: boolean } = {}
	for i = count + 1, #c.purchases do
		local id = c.purchases[i].id
		if owned[id] then
			ahead[id] = true
		end
	end
	p.count = count
	p.ahead = if next(ahead) then ahead else nil
	p.order = version
	return true
end

return PurchaseOrder
