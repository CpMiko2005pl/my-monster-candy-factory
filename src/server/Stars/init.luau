--!strict
local C = if script
	then require(game:GetService("ReplicatedStorage").Shared.Stars.Config)
	else require("../shared/Stars/Config")
local Stars = {}
local progress: (Player) -> any = function(_player)
	return nil
end

function Stars.start(read: (Player) -> any)
	progress = read
end

local function positive(n: any): boolean
	return type(n) == "number" and n > 0 and n <= C.limit and n % 1 == 0
end

function Stars.valid(p: any): boolean
	for _, key in { "stars", "starsEarned" } do
		local n = p[key]
		if n ~= nil and n ~= 0 and not positive(n) then
			return false
		end
	end
	if p.items == nil then
		return true
	end
	if type(p.items) ~= "table" then
		return false
	end
	for id, n in p.items do
		local item = C.items[id]
		if not item or not positive(n) or (not item.tradeable and n ~= 1) then
			return false
		end
	end
	return true
end

local function publish(player: Player, p: any)
	player:SetAttribute("Stars", p.stars)
	player:SetAttribute("StarsEarned", p.starsEarned)
end

function Stars.sync(player: Player, p: any)
	publish(player, p)
	for id in C.items do
		player:SetAttribute("Star_" .. id, p.items[id] or 0)
	end
end

function Stars.get(player: Player): number
	local p = progress(player)
	return if p then p.stars else 0
end

function Stars.items(player: Player): { [string]: number }
	local p = progress(player)
	return if p then table.clone(p.items) else {}
end

function Stars.add(player: Player, n: number, reason: string): boolean
	local p = progress(player)
	if not p or not positive(n) or type(reason) ~= "string" or n > C.limit - p.stars then
		return false
	end
	if not C.rewards[reason] and reason ~= "trade" and reason ~= "refund" then
		return false
	end
	if C.rewards[reason] then
		if n > C.limit - p.starsEarned then
			return false
		end
		p.starsEarned += n
	end
	p.stars += n
	publish(player, p)
	return true
end

function Stars.take(player: Player, n: number): boolean
	local p = progress(player)
	if not p or not positive(n) or p.stars < n then
		return false
	end
	p.stars -= n
	publish(player, p)
	return true
end

function Stars.give(player: Player, id: string, n: number): boolean
	local p = progress(player)
	local item = C.items[id]
	if not p or not item or not positive(n) then
		return false
	end
	local count = p.items[id] or 0
	if n > (if item.tradeable then C.limit else 1) - count then
		return false
	end
	p.items[id] = count + n
	player:SetAttribute("Star_" .. id, count + n)
	return true
end

function Stars.remove(player: Player, id: string, n: number): boolean
	local p = progress(player)
	local item = C.items[id]
	if not p or not item or not item.tradeable or not positive(n) then
		return false
	end
	local count = p.items[id] or 0
	if count < n then
		return false
	end
	p.items[id] = if count == n then nil else count - n
	player:SetAttribute("Star_" .. id, count - n)
	return true
end
return Stars
