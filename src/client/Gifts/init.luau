--!strict
-- The playtime gift on the client: a card that always says what is inside the next package
-- and when it opens, a label over the package on the plot, and the rainbow belt skin.
-- The server counts the minutes and pays; this file only asks (ClaimPlaytime) and shows.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local client = script.Parent
local Scope = require(client.App.Scope)
local Language = require(client.Language)
local Juice = require(client.Juice)
local A = require(client.Ui.Art)
local Layout = require(client.Ui.Layout)
local Place = require(script.Place)
local Format = require(shared.Format)
local Text = require(shared.Gifts.Text)

local Gifts = {}
local rainbow = {
	Color3.fromHex("FF6FB5"),
	Color3.fromHex("FF8A5C"),
	Color3.fromHex("FFCC54"),
	Color3.fromHex("5FE3B4"),
	Color3.fromHex("88D9FF"),
	Color3.fromHex("965AEB"),
}

local function t(kind: string): string
	return Text(Language.get(), kind)
end

-- What the next package holds, in the player's words. Coin packages are priced from the
-- live Income attribute, the same number the server will use. "" when all are open.
local function content(): string
	local describe = player:GetAttribute("PlayGift")
	if type(describe) ~= "string" or describe == "" then
		return ""
	end
	local fields = string.split(describe, ":")
	local kind = fields[3]
	local seconds = tonumber(fields[4]) or 0
	if kind == "coins" then
		local income = player:GetAttribute("Income")
		local coins = math.floor((if type(income) == "number" then income else 0) * seconds)
		-- Before the first machine there is no income yet: name the seconds, never "+0".
		return if coins > 0
			then string.format(t("coins"), Format(coins))
			else string.format(t("coinsSeconds"), Format(seconds))
	elseif kind == "fever" then
		return t("fever")
	elseif kind == "decor" then
		return t("decor")
	end
	return ""
end

local function clock(left: number): string
	local s = math.max(0, math.ceil(left))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

function Gifts.start()
	local scope = Scope.new()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PlayGifts"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.AutoLocalize = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	scope.add(function()
		gui:Destroy()
	end)

	local card = Instance.new("TextButton")
	card.Name = "Card"
	card.AutoButtonColor = false
	card.BorderSizePixel = 0
	card.BackgroundColor3 = A.ink
	card.Text = ""
	card.Parent = gui
	A.round(card, 14)
	A.stroke(card, A.cream, 2)
	local badge = A.box(card, "Badge", 5, 5, 36, 36, A.pink, 12)
	A.icon(badge, "gift", 1, 1, 34)
	local head = Instance.new("TextLabel")
	head.Name = "Head"
	head.BackgroundTransparency = 1
	head.TextColor3 = A.white
	head.TextScaled = true
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.Parent = card
	local headLimit = Instance.new("UITextSizeConstraint")
	headLimit.MaxTextSize = 15
	headLimit.Parent = head
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.BackgroundTransparency = 1
	sub.TextColor3 = A.gold
	sub.TextScaled = true
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.Parent = card
	local subLimit = Instance.new("UITextSizeConstraint")
	subLimit.MaxTextSize = 16
	subLimit.Parent = sub

	local claimRemote: RemoteEvent? = nil
	local ready = false
	local function place()
		local s = gui.AbsoluteSize
		local map = Layout.compute(s.X, s.Y)
		local rect = Place.card(map, s.X)
		local w, h = rect.w, rect.h
		local x, y = rect.x, rect.y
		card.Position = UDim2.fromOffset(x, y)
		card.Size = UDim2.fromOffset(w, h)
		badge.Position = UDim2.fromOffset(5, (h - 36) / 2)
		head.Position = UDim2.fromOffset(46, 4)
		head.Size = UDim2.fromOffset(w - 52, 18)
		sub.Position = UDim2.fromOffset(46, 23)
		sub.Size = UDim2.fromOffset(w - 52, 19)
	end

	-- Billboard over the package on the player's own plot, with the same honest label.
	local boxLabel: BillboardGui? = nil
	local boxText: TextLabel? = nil
	local function attachBox(model: Instance)
		if boxLabel or model.Name ~= "PlaytimeGift" or model:GetAttribute("Owner") ~= player.UserId then
			return
		end
		local box = model:FindFirstChild("Box")
		if not box or not box:IsA("BasePart") then
			return
		end
		local gui2 = Instance.new("BillboardGui")
		gui2.Name = "GiftLabel"
		gui2.Adornee = box
		gui2.Size = UDim2.fromOffset(190, 52)
		gui2.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
		gui2.AlwaysOnTop = false
		gui2.MaxDistance = 70
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = A.ink
		label.BackgroundTransparency = 0.15
		label.TextColor3 = A.gold
		label.TextScaled = true
		label.Parent = gui2
		A.round(label, 12)
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 17
		limit.Parent = label
		gui2.Parent = player:WaitForChild("PlayerGui")
		boxLabel = gui2
		boxText = label
		model.Destroying:Connect(function()
			if boxLabel == gui2 then
				boxLabel = nil
				boxText = nil
			end
			gui2:Destroy()
		end)
	end
	for _, plot in workspace:GetChildren() do
		if plot:IsA("Model") and string.match(plot.Name, "^Plot%d+$") then
			scope.listen(plot.ChildAdded, attachBox)
			for _, child in plot:GetChildren() do
				attachBox(child)
			end
		end
	end
	scope.add(function()
		if boxLabel then
			boxLabel:Destroy()
		end
	end)

	-- The rainbow belt: six thin local stripes over the belt of every owner who earned it.
	local striped: { [Instance]: boolean } = {}
	local function decor()
		for _, owner in Players:GetPlayers() do
			if owner:GetAttribute("GiftDecor") ~= "rainbow" then
				continue
			end
			for _, plot in workspace:GetChildren() do
				if not (plot:IsA("Model") and plot:GetAttribute("Owner") == owner.UserId) then
					continue
				end
				local belt = plot:FindFirstChild("Belt", true)
				if belt and belt:IsA("BasePart") and not striped[belt] then
					striped[belt] = true
					local folder = Instance.new("Folder")
					folder.Name = "RainbowBelt"
					local n = #rainbow
					for i = 1, n do
						local stripe = Instance.new("Part")
						stripe.Name = "Stripe"
						stripe.Size = Vector3.new(belt.Size.X / n - 0.15, 0.16, belt.Size.Z + 0.2)
						stripe.CFrame = belt.CFrame
							* CFrame.new(-belt.Size.X / 2 + belt.Size.X * (i - 0.5) / n, belt.Size.Y / 2 + 0.08, 0)
						stripe.Color = rainbow[i]
						stripe.Material = Enum.Material.SmoothPlastic
						stripe.Anchored = true
						stripe.CanCollide = false
						stripe.CanTouch = false
						stripe.CanQuery = false
						stripe.Parent = folder
					end
					folder.Parent = belt.Parent
					belt.Destroying:Connect(function()
						striped[belt] = nil
						folder:Destroy()
					end)
				end
			end
		end
	end

	local function render()
		local describe = player:GetAttribute("PlayGift")
		local openedAll = describe == ""
		ready = player:GetAttribute("PlayGiftReady") == true
		local inside = content()
		if openedAll then
			head.Text = t("title")
			sub.Text = t("done")
		elseif ready then
			head.Text = t("ready")
			sub.Text = t("open") .. ": " .. inside
		else
			local nextAt = player:GetAttribute("PlayGiftNextAt")
			local left = if type(nextAt) == "number" then nextAt - workspace:GetServerTimeNow() else 0
			head.Text = string.format(t("nextIn"), clock(left))
			sub.Text = inside
		end
		head.Font = Language.font(head.Text)
		sub.Font = Language.font(sub.Text)
		card.BackgroundColor3 = if ready then Color3.fromHex("612859") else A.ink
		card.Active = ready
		if boxText then
			boxText.Text = inside
			boxText.Font = Language.font(boxText.Text)
		end
	end

	local lastClaim = 0
	scope.listen(card.Activated, function()
		if ready and claimRemote and os.clock() - lastClaim > 0.4 then
			lastClaim = os.clock()
			claimRemote:FireServer()
		end
	end)
	scope.listen(gui:GetPropertyChangedSignal("AbsoluteSize"), place)
	scope.listen(player:GetAttributeChangedSignal("PlayGift"), render)
	scope.listen(player:GetAttributeChangedSignal("PlayGiftReady"), render)
	scope.listen(player:GetAttributeChangedSignal("PlayGiftNextAt"), render)
	scope.listen(player:GetAttributeChangedSignal("Income"), render)
	scope.listen(player:GetAttributeChangedSignal("GiftDecor"), decor)
	scope.listen(Language.changed, render)
	place()
	render()
	decor()

	local stopped = false
	scope.add(function()
		stopped = true
	end)
	task.spawn(function()
		local net = game:GetService("ReplicatedStorage"):WaitForChild("Net", 30)
		if not net or stopped then
			return
		end
		local remote = net:WaitForChild("ClaimPlaytime", 30)
		if remote and remote:IsA("RemoteEvent") then
			claimRemote = remote
		end
		local result = net:WaitForChild("GiftResult", 30)
		if result and result:IsA("RemoteEvent") and not stopped then
			scope.listen(result.OnClientEvent, function(kind: any, coins: any)
				if type(kind) ~= "string" then
					return
				end
				local text = ""
				if kind == "coins" and type(coins) == "number" then
					text = string.format(t("gotCoins"), Format(coins))
				elseif kind == "fever" then
					text = t("gotFever")
				elseif kind == "decor" then
					text = t("gotDecor")
				end
				if text ~= "" then
					Juice.banner(text)
					Juice.coins(card.AbsolutePosition + card.AbsoluteSize / 2, 5)
				end
				render()
				decor()
			end)
		end
	end)

	-- The countdown and a slow, calm pulse on the package label. Nothing blinks fast.
	task.spawn(function()
		local tick = 0
		while not stopped do
			task.wait(0.5)
			tick += 1
			render()
			if boxLabel then
				boxLabel.StudsOffsetWorldSpace = Vector3.new(0, 3.4 + 0.25 * math.sin(tick * 1.6), 0)
			end
			if tick % 4 == 0 then
				decor()
			end
		end
	end)
	return scope.destroy
end

return Gifts
