--!strict
-- Server side of machine levels: LevelUp(id, 1 | 10 | -1) and the Lv_<id> attributes on PlotN.Factory.
local shared = if script then game:GetService("ReplicatedStorage").Shared else nil
local C = if shared then require(shared.Purchases) else nil
local Levels = if shared then require(shared.Levels) else require("../shared/Levels")
local E = if shared then require(shared.Economy) else require("../shared/Economy")
local ServerLevels = {}
local PAD_GAP = 9
local extras: { [any]: { [number]: any } } = setmetatable({}, { __mode = "k" }) :: any

local function config(c: any?): any
	return c or C
end

-- Publishes every level and the price factor, so the client can price levels itself.
function ServerLevels.sync(m: any, p: any, discount: number, c: any?)
	local cfg = config(c)
	if m:GetAttribute("PriceMult") ~= discount then
		m:SetAttribute("PriceMult", discount)
	end
	for i, item in cfg.purchases do
		local level = if Levels.owned(cfg, p, i) then Levels.get(p, item.id) else nil
		if m:GetAttribute("Lv_" .. item.id) ~= level then
			m:SetAttribute("Lv_" .. item.id, level)
		end
	end
end

-- Caller has already run the production step, so income earned at the old rate is booked first.
function ServerLevels.up(player: any, e: any, id: string, amount: number, c: any?): number
	local cfg = config(c)
	local p = e.session.data
	local bought = Levels.buy(cfg, p, id, amount, e.effects and e.effects.priceMult or 1)
	if bought > 0 then
		player:SetAttribute("Coins", p.coins)
		if e.model then
			e.model:SetAttribute("Lv_" .. id, Levels.get(p, id))
		end
	end
	return bought
end

-- Plot-space spot of extra pad k (1, 2, ...): in a row beside the main pad, which alternates with the count.
function ServerLevels.spot(count: number, k: number): Vector3
	local alternate = count % 2 == 1
	return Vector3.new((if alternate then 13 else 4) - PAD_GAP * k, 0.56, if alternate then 18 else 14)
end

-- Extra pads PadA1, PadA2 ... for the items after the next one (levels.ahead). Each carries
-- Index, Item (id) and Price. The main Pad keeps the next item, as before.
function ServerLevels.pads(m: any, p: any, discount: number, c: any?)
	local cfg = config(c)
	local extra = {}
	for _, i in Levels.offers(cfg, p) do
		if i > p.count + 1 then
			table.insert(extra, i)
		end
	end
	local most = if cfg.levels and cfg.levels.ahead then cfg.levels.ahead else 0
	local parts = extras[m] or {}
	extras[m] = parts
	for k = 1, most do
		local name = "PadA" .. k
		local pad = parts[k]
		local i = extra[k]
		if not i then
			if pad then
				pad:Destroy()
				parts[k] = nil
			end
			continue
		end
		if not pad then
			pad = Instance.new("Part")
			pad.Name = name
			pad.Anchored = true
			pad.CanCollide = false
			pad.CanTouch = false
			pad.Shape = Enum.PartType.Cylinder
			pad.Material = Enum.Material.SmoothPlastic
			pad.Color = Color3.fromHex("A8F0D6")
			pad.Size = Vector3.new(0.3, 6, 6)
			pad.Parent = m
			parts[k] = pad
		end
		local at = m:GetPivot() * CFrame.new(ServerLevels.spot(p.count, k))
		pad.CFrame = at * CFrame.Angles(0, 0, math.pi / 2)
		pad.Position = at.Position
		pad:SetAttribute("Index", i)
		pad:SetAttribute("Item", cfg.purchases[i].id)
		pad:SetAttribute("Price", E.priceAt(cfg, p, i, discount))
	end
end

-- Index of the item whose pad the player stands on (main pad first), or nil.
function ServerLevels.padAt(m: any, p: any, inside: (any) -> boolean, c: any?): number?
	local cfg = config(c)
	if inside(m.Pad) then
		return if cfg.purchases[p.count + 1] then p.count + 1 else nil
	end
	for _, pad in extras[m] or {} do
		if inside(pad) then
			return pad:GetAttribute("Index")
		end
	end
	return nil
end

-- The free belt to the wallet: income is collected for the player, like the old auto pass.
function ServerLevels.belt(p: any, c: any?): boolean
	return Levels.belt(config(c), p)
end

return ServerLevels
