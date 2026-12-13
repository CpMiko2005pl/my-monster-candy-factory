--!strict
-- Coin pile that grows in clear stages and hops a little when money lands.
local Kit = require(script.Parent.Kit)
local Logic = require(script.Parent.Logic)

export type Handle = {
	update: (amount: number, income: number?) -> (),
	destroy: () -> (),
}

local V = Vector3.new
local STACKS = { V(-1.6, 0, -0.8), V(1.5, 0, -1.1), V(0.1, 0, 1.4) }
local HEIGHTS = { { 0, 0, 0 }, { 1, 0, 0 }, { 2, 1, 1 }, { 4, 3, 3 }, { 7, 5, 5 }, { 9, 8, 7 } }
local SCATTERED = { 0, 1, 2, 4, 6, 9 }
local MAX_HIGH = 9
local COIN_H = 0.4
local COIN_D = 2.35

return function(anchor: BasePart, amount: number, income: number?): Handle
	local model = Kit.model(workspace, "GuidePile")
	local rim = Kit.plate(model, "Rim", 8.6, 0.55, Kit.cream)
	local inner = Kit.plate(model, "Inner", 7.3, 0.45, Color3.fromHex("FFE3B3"))
	local icing: { Part } = {}
	for i = 1, 12 do
		icing[i] = Kit.part(model, "Icing", V(0.6, 0.6, 0.6), Kit.cream, Enum.PartType.Ball)
	end

	-- A coin is a warm squashed ball with a lighter face inset on top, so its edge reads as a bright rim.
	type Coin = { part: Part, face: Part, stack: number, level: number, turn: number }
	local coins: { Coin } = {}
	for s, at in STACKS do
		for level = 1, MAX_HIGH do
			local shade = if level % 2 == 0 then Kit.goldDeep else Kit.goldWarm
			local p = Kit.plate(model, "Coin", COIN_D, COIN_H, shade)
			local face = Kit.disc(model, "CoinFace", 1.7, 0.08, Kit.goldFace)
			table.insert(
				coins,
				{ part = p, face = face, stack = s, level = level, turn = (s * 7 + level * 3) % 6 * 0.3 + at.X * 0.01 }
			)
		end
	end
	local loose: { { part: Part, face: Part, offset: Vector3, turn: number } } = {}
	for i = 1, 9 do
		local angle = i * 2.4
		local radius = if i % 2 == 0 then 3.0 else 2.6
		local p = Kit.plate(model, "Loose", 1.8, 0.36, Kit.goldWarm)
		local face = Kit.disc(model, "LooseFace", 1.3, 0.08, Kit.goldFace)
		table.insert(
			loose,
			{ part = p, face = face, offset = V(math.cos(angle) * radius, 0, math.sin(angle) * radius), turn = angle }
		)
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
		rim.CFrame = base * CFrame.new(0, 0.1, 0)
		inner.CFrame = base * CFrame.new(0, 0.22, 0)
		for i, blob in icing do
			local angle = (i - 1) / #icing * math.pi * 2
			blob.CFrame = base * CFrame.new(math.cos(angle) * 4.05, 0.28, math.sin(angle) * 4.05)
		end
		local heights = HEIGHTS[stage + 1]
		for _, coin in coins do
			local at = STACKS[coin.stack]
			local y = 0.45 + (coin.level - 0.5) * COIN_H * stretch + hop * 0.35
			local shown = if coin.level <= heights[coin.stack] then 0 else 1
			coin.part.CFrame = base * CFrame.new(at.X, y, at.Z) * CFrame.Angles(0, coin.turn, 0)
			coin.part.Transparency = shown
			coin.face.CFrame =
				Kit.flat(base * CFrame.new(at.X, y + COIN_H * 0.42, at.Z) * CFrame.Angles(0, coin.turn, 0))
			coin.face.Transparency = shown
		end
		local looseCount = SCATTERED[stage + 1]
		for i, item in loose do
			local y = 0.42 + hop * 0.2
			local shown = if i <= looseCount then 0 else 1
			item.part.CFrame = base * CFrame.new(item.offset.X, y, item.offset.Z) * CFrame.Angles(0, item.turn, 0)
			item.part.Transparency = shown
			item.face.CFrame =
				Kit.flat(base * CFrame.new(item.offset.X, y + 0.16, item.offset.Z) * CFrame.Angles(0, item.turn, 0))
			item.face.Transparency = shown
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
