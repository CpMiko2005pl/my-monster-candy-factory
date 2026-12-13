--!strict
-- Coin pile that grows in clear stages and hops a little when money lands.
local Kit = require(script.Parent.Kit)
local Logic = require(script.Parent.Logic)

export type Handle = {
	update: (amount: number, income: number?) -> (),
	destroy: () -> (),
}

local V = Vector3.new
local STACKS = { V(-1.8, 0, -0.9), V(1.7, 0, -1.3), V(0.1, 0, 1.5) }
local HEIGHTS = { { 0, 0, 0 }, { 1, 0, 0 }, { 2, 1, 1 }, { 3, 2, 2 }, { 5, 4, 3 }, { 6, 6, 5 } }
local SCATTERED = { 0, 1, 2, 3, 5, 6 }
local MAX_HIGH = 6
local COIN_H = 0.42

return function(anchor: BasePart, amount: number, income: number?): Handle
	local model = Kit.model(workspace, "GuidePile")
	local rim = Kit.disc(model, "Rim", 8.4, 0.3, Kit.cream)

	type Coin = { part: Part, stack: number, level: number, turn: number }
	local coins: { Coin } = {}
	for s, at in STACKS do
		for level = 1, MAX_HIGH do
			local shade = if level % 2 == 0 then Color3.fromHex("F0B62E") else Kit.gold
			local p = Kit.disc(model, "Coin", 2.15, COIN_H, shade, level == MAX_HIGH)
			table.insert(
				coins,
				{ part = p, stack = s, level = level, turn = (s * 7 + level * 3) % 6 * 0.3 + at.X * 0.01 }
			)
		end
	end
	local loose: { { part: Part, offset: Vector3, turn: number } } = {}
	for i = 1, 6 do
		local angle = i * 2.4
		local p = Kit.disc(model, "Loose", 1.7, 0.35, Kit.gold)
		table.insert(loose, { part = p, offset = V(math.cos(angle) * 3.1, 0, math.sin(angle) * 3.1), turn = angle })
	end

	-- The server draws its own three coins next to the pile; hide them locally while we draw ours.
	local hidden: { { part: Part, transparency: number } } = {}
	local parent = anchor.Parent
	if parent then
		for i = 1, 3 do
			local sibling = parent:FindFirstChild("Coin" .. i)
			if sibling and sibling:IsA("Part") then
				table.insert(hidden, { part = sibling, transparency = sibling.Transparency })
				sibling.Transparency = 1
			end
		end
	end

	local currentAmount = amount
	local currentIncome = income
	local stage = Logic.stage(amount, income)
	local bounce = 0

	local function step(dt: number)
		if not anchor.Parent then
			model.Parent = nil
			return
		end
		bounce = math.max(0, bounce - dt)
		local hop = math.sin(math.clamp(bounce / 0.35, 0, 1) * math.pi)
		local stretch = 1 + 0.16 * hop
		local base = CFrame.new(anchor.Position)
		rim.CFrame = Kit.flat(base * CFrame.new(0, 0.02, 0))
		local heights = HEIGHTS[stage + 1]
		for _, coin in coins do
			local at = STACKS[coin.stack]
			local y = 0.25 + (coin.level - 0.5) * COIN_H * stretch + hop * 0.35
			coin.part.CFrame = Kit.flat(base * CFrame.new(at.X, y, at.Z) * CFrame.Angles(0, coin.turn, 0))
			coin.part.Transparency = if coin.level <= heights[coin.stack] then 0 else 1
		end
		local looseCount = SCATTERED[stage + 1]
		for i, item in loose do
			item.part.CFrame = Kit.flat(
				base * CFrame.new(item.offset.X, 0.22 + hop * 0.2, item.offset.Z) * CFrame.Angles(0, item.turn, 0)
			)
			item.part.Transparency = if i <= looseCount then 0 else 1
		end
	end
	Kit.add(step)

	return {
		update = function(newAmount: number, newIncome: number?)
			if newAmount > currentAmount then
				bounce = 0.35
			end
			currentAmount = newAmount
			if newIncome ~= nil then
				currentIncome = newIncome
			end
			stage = Logic.stage(currentAmount, currentIncome)
		end,
		destroy = function()
			Kit.remove(step)
			for _, item in hidden do
				if item.part.Parent then
					item.part.Transparency = item.transparency
				end
			end
			model:Destroy()
		end,
	}
end
