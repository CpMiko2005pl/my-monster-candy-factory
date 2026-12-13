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
local COIN_H = 0.36
local COIN_D = 2.35

return function(anchor: BasePart, amount: number, income: number?): Handle
	local model = Kit.model(workspace, "GuidePile")
	local skirt = Kit.disc(model, "Skirt", 8.5, 0.2, Kit.cream)
	local rim = Kit.disc(model, "Rim", 7.9, 0.18, Kit.cream)
	local inner = Kit.disc(model, "Inner", 7.3, 0.22, Color3.fromHex("FFE3B3"))
	local icing: { Part } = {}
	for i = 1, 12 do
		icing[i] = Kit.part(model, "Icing", V(0.6, 0.6, 0.6), Kit.cream, Enum.PartType.Ball)
	end

	-- A coin is a warm disc with a lighter band around its edge and a lighter face on top.
	type Coin = { part: Part, band: Part, face: Part, stack: number, level: number, turn: number }
	local coins: { Coin } = {}
	for s, at in STACKS do
		for level = 1, MAX_HIGH do
			local shade = if level % 2 == 0 then Kit.goldDeep else Kit.goldWarm
			local p = Kit.disc(model, "Coin", COIN_D, 0.34, shade)
			local band = Kit.disc(model, "CoinBand", COIN_D + 0.16, 0.12, Kit.goldFace)
			local face = Kit.disc(model, "CoinFace", 1.7, 0.08, Kit.goldFace)
			table.insert(coins, {
				part = p,
				band = band,
				face = face,
				stack = s,
				level = level,
				turn = (s * 7 + level * 3) % 6 * 0.3 + at.X * 0.01,
			})
		end
	end
	local loose: { { part: Part, band: Part, face: Part, offset: Vector3, turn: number } } = {}
	for i = 1, 9 do
		local angle = i * 2.4
		local radius = if i % 2 == 0 then 3.0 else 2.6
		local p = Kit.disc(model, "Loose", 1.8, 0.3, Kit.goldWarm)
		local band = Kit.disc(model, "LooseBand", 1.94, 0.1, Kit.goldFace)
		local face = Kit.disc(model, "LooseFace", 1.3, 0.08, Kit.goldFace)
		table.insert(loose, {
			part = p,
			band = band,
			face = face,
			offset = V(math.cos(angle) * radius, 0, math.sin(angle) * radius),
			turn = angle,
		})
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
	local drawnStage, drawnAt = -1, anchor.Position -- nothing moves between two hops

	local function step(dt: number)
		if not anchor.Parent then
			if model.Parent then
				model.Parent = nil
			end
			return
		end
		local spot = anchor.Position
		if bounce <= 0 and stage == drawnStage and spot == drawnAt then
			return
		end
		drawnStage, drawnAt = if bounce - dt <= 0 then stage else -1, spot
		bounce = math.max(0, bounce - dt)
		local hop = math.sin(math.clamp(bounce / 0.35, 0, 1) * math.pi)
		local stretch = 1 + 0.16 * hop
		local base = CFrame.new(anchor.Position)
		skirt.CFrame = Kit.flat(base * CFrame.new(0, 0.05, 0))
		rim.CFrame = Kit.flat(base * CFrame.new(0, 0.2, 0))
		inner.CFrame = Kit.flat(base * CFrame.new(0, 0.3, 0))
		for i, blob in icing do
			local angle = (i - 1) / #icing * math.pi * 2
			blob.CFrame = base * CFrame.new(math.cos(angle) * 4.05, 0.3, math.sin(angle) * 4.05)
		end
		local heights = HEIGHTS[stage + 1]
		for _, coin in coins do
			local at = STACKS[coin.stack]
			local y = 0.4 + (coin.level - 0.5) * COIN_H * stretch + hop * 0.35
			local shown = if coin.level <= heights[coin.stack] then 0 else 1
			coin.part.CFrame = Kit.flat(base * CFrame.new(at.X, y, at.Z) * CFrame.Angles(0, coin.turn, 0))
			coin.part.Transparency = shown
			coin.band.CFrame = coin.part.CFrame
			coin.band.Transparency = shown
			coin.face.CFrame = Kit.flat(base * CFrame.new(at.X, y + 0.19, at.Z) * CFrame.Angles(0, coin.turn, 0))
			coin.face.Transparency = shown
		end
		local looseCount = SCATTERED[stage + 1]
		for i, item in loose do
			local y = 0.56 + hop * 0.2
			local shown = if i <= looseCount then 0 else 1
			item.part.CFrame =
				Kit.flat(base * CFrame.new(item.offset.X, y, item.offset.Z) * CFrame.Angles(0, item.turn, 0))
			item.part.Transparency = shown
			item.band.CFrame = item.part.CFrame
			item.band.Transparency = shown
			item.face.CFrame =
				Kit.flat(base * CFrame.new(item.offset.X, y + 0.17, item.offset.Z) * CFrame.Angles(0, item.turn, 0))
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
