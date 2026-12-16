--!strict
local player = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage").Shared
local C = require(shared.Stars.Config)
local text = require(shared.Stars.Text)
local short = require(shared.Format)
local client = script.Parent
local Scope = require(client.App.Scope)
local Language = require(client.Language)
local A = require(client.Ui.Art)
local Layout = require(client.Ui.Layout)
local Flag = require(client.Reveal.Flag)
local World = require(script.World)
local tween = game:GetService("TweenService")
local ids = {}
for id in C.items do
	table.insert(ids, id)
end
table.sort(ids, function(a, b)
	return C.items[a].price < C.items[b].price
end)
local icons = {
	mint = "🍃",
	scoop = "🥄",
	berry = "🍇",
	magnet = "🧲",
	bow = "🎀",
	lamp = "🍭",
	turbo = "⚡",
	crown = "👑",
}
local function t(key: string)
	return text(Language.get(), key)
end

local function words(
	parent: Instance,
	name: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	background: Color3?
)
	local b = if background then Instance.new("TextButton") else Instance.new("TextLabel")
	b.Name = name
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.Text = value
	b.TextColor3 = color
	b.Font = Language.font(value)
	b.TextScaled = true
	b.AutoLocalize = false
	b.BackgroundTransparency = if background then 0 else 1
	if background then
		b.BackgroundColor3 = background
		A.round(b, 12)
	end
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = size
	cap.Parent = b
	b.Parent = parent
	return b
end

return function(gui: PlayerGui, net: any)
	local scope = Scope.new()
	local function screen(name: string, order: number)
		local g = Instance.new("ScreenGui")
		g.Name = name
		g.DisplayOrder = order
		g.ResetOnSpawn = false
		g.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.Parent = gui
		scope.add(function()
			g:Destroy()
		end)
		return g
	end
	local hud = screen("StarButton", 18)
	local toggle = words(hud, "Stars", "⭐", 0, 0, 66, 46, 19, A.ink, A.gold) :: TextButton
	A.stroke(toggle, A.ink, 2)
	toggle.Visible = false
	local reward = require(script.Reward)(hud, toggle, t)
	local shop = screen("StarShop", 28)
	shop.Enabled = false
	local shade = A.box(shop, "Shade", 0, 0, 0, 0, A.ink)
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundTransparency = 0.25
	shade.Active = true
	local pending: { [string]: number } = {}
	local function close()
		table.clear(pending)
		shop.Enabled = false
	end
	local dimensions: Vector2? = nil
	local language = ""
	local prices: { [string]: TextButton } = {}
	local balance: TextLabel? = nil
	local tips: { [string]: TextLabel } = {}
	local function updatePrices()
		local bal = player:GetAttribute("Stars") or 0
		if balance then
			balance.Text = "⭐ " .. short(bal)
		end
		for id, button in prices do
			local cost = C.items[id].price
			local owned = (player:GetAttribute("Star_" .. id) or 0) > 0
			local can = not owned and bal >= cost
			button.Text = if owned then t("owned") elseif can then "⭐ " .. cost .. "\n " else "⭐ " .. cost
			button.BackgroundColor3 = if can then A.gold elseif owned then A.mint else Color3.fromHex("E1DBEC")
			tips[id].Visible = can
			button.AutoButtonColor = can
			button.Active = can
		end
	end
	-- The shop stays open after a purchase: the bought card pops (scale only, no flash) and turns mint with "✔ Masz".
	local function celebrate(id: string)
		local button = prices[id]
		if not button or not button.Parent then
			return
		end
		local scale = Instance.new("UIScale")
		scale.Parent = button
		local up =
			tween:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.3 })
		up.Completed:Once(function()
			local down = tween:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Sine), { Scale = 1 })
			down.Completed:Once(function()
				scale:Destroy()
			end)
			down:Play()
		end)
		up:Play()
		local card = button.Parent :: Frame
		local base = card.BackgroundColor3
		card.BackgroundColor3 = A.mint
		tween:Create(card, TweenInfo.new(0.9, Enum.EasingStyle.Sine), { BackgroundColor3 = base }):Play()
		local star = Instance.new("TextLabel")
		star.BackgroundTransparency = 1
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.new(1, -43, 0.5, 0)
		star.Size = UDim2.fromOffset(40, 40)
		star.Text = "⭐"
		star.TextScaled = true
		star.AutoLocalize = false
		star.ZIndex = 5
		star.Parent = card
		local fly = tween:Create(
			star,
			TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = UDim2.new(1, -43, 0.5, -34), TextTransparency = 1, Size = UDim2.fromOffset(56, 56) }
		)
		fly.Completed:Once(function()
			star:Destroy()
		end)
		fly:Play()
	end
	local function draw()
		local size = hud.AbsoluteSize
		local map = Layout.compute(size.X, size.Y)
		toggle.Position = UDim2.fromOffset(map.stars.x, map.stars.y)
		toggle.Size = UDim2.fromOffset(map.stars.w, map.stars.h)
		if (not shop.Enabled and not toggle.Visible) or size.X < 200 then
			return
		end
		if dimensions == size and language == Language.get() then
			updatePrices()
			return
		end
		dimensions = size
		language = Language.get()
		table.clear(prices)
		shade:ClearAllChildren()
		local w, h = math.min(660, size.X - 18), math.min(432, size.Y - 12)
		local panel = A.box(shade, "Panel", (size.X - w) / 2, (size.Y - h) / 2, w, h, A.cream, 20)
		panel.Visible = false
		A.stroke(panel, A.ink, 3)
		local compact = h < 300
		local top = if compact then 70 else 80
		local y = if compact then 2 else 5
		local head = A.box(panel, "Header", 0, 0, w, if compact then 48 else 54, A.ink, 17)
		words(head, "Title", t("shop"), 10, y, w - 174, 44, 28, A.cream, nil)
		balance = words(head, "Balance", "⭐", w - 159, y, 96, 44, 23, A.gold, nil) :: TextLabel
		local exit = words(head, "Close", "×", w - 50, y, 44, 44, 34, A.ink, A.pink) :: TextButton
		exit.Activated:Connect(close)
		words(panel, "Hint", t("hint"), 8, top - 22, w - 16, 22, 16, A.dark, nil)
		local list = Instance.new("ScrollingFrame")
		list.Name = "Items"
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.Position = UDim2.fromOffset(6, top)
		list.Size = UDim2.fromOffset(w - 12, h - top - 6)
		list.ScrollBarThickness = 4
		list.ScrollBarImageColor3 = A.purple
		list.Parent = panel
		local cols = if w >= 498 then 2 else 1
		local rows = math.ceil(#ids / cols)
		local cw = math.floor((w - 16) / cols)
		local rh = math.max(48, math.floor((h - top - 6) / rows))
		list.CanvasSize = UDim2.fromOffset(0, rh * rows)
		-- Prepare two cards per frame, usually before the first visit.
		for i, id in ids do
			if i % 2 == 1 then
				task.wait()
				if not panel.Parent then
					return
				end
			end
			local item = C.items[id]
			local card = A.box(
				list,
				id,
				((i - 1) % cols) * cw,
				math.floor((i - 1) / cols) * rh,
				cw - 5,
				rh - 4,
				if item.tradeable then A.white else A.pastel,
				12
			)
			local m = (rh - 4) / 2
			if item.tradeable then
				World.preview(card, id, m)
			else
				words(card, "Icon", icons[id], 3, m - 19, 34, 38, 27, A.ink, nil)
			end
			local label = words(card, "Name", t(id), 39, m - 22, cw - 119, 25, 19, A.ink, nil)
			label.TextXAlignment = Enum.TextXAlignment.Left
			local detail = words(
				card,
				"Kind",
				t(if item.tradeable then "trade" else "permanent"),
				39,
				m + 3,
				cw - 119,
				17,
				14,
				A.dark,
				nil
			)
			detail.TextXAlignment = Enum.TextXAlignment.Left
			local price = words(card, "Buy", "⭐", cw - 76, m - 22, 66, 44, 18, A.ink, A.gold) :: TextButton
			prices[id] = price
			local caption =
				words(price, "Affordable", t("afford"), 2, 23, 62, 18, 14, Color3.fromHex("00642C"), nil) :: TextLabel
			caption.Visible = false
			tips[id] = caption
			tween
				:Create(
					caption,
					TweenInfo.new(0.68, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Position = UDim2.fromOffset(2, 20) }
				)
				:Play()

			price.Activated:Connect(function()
				if price.Active then
					pending[id] = os.clock()
					net.send("StarBuy", id)
				end
			end)
		end
		updatePrices()
		panel.Visible = true
	end
	local queued = false
	local function redraw()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if shop.Parent then
				draw()
			end
		end)
	end
	local routed = false
	local function near()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		return root and root:IsA("BasePart") and (root.Position - World.stall).Magnitude <= C.stallReach
	end
	local function stopRoute()
		player:SetAttribute("StarRoute", nil)
		reward.hide()
	end
	local routeId = 0
	local function route()
		routeId += 1
		local id = routeId
		task.delay(40, function()
			if hud.Parent and id == routeId then
				player:SetAttribute("StarRoute", nil)
			end
		end)
		player:SetAttribute("StarRoute", World.stall)
	end
	local function open()
		routed = true
		stopRoute()
		shop.Enabled = true
		draw()
	end
	toggle.Activated:Connect(function()
		if near() then
			open()
		else
			route()
		end
	end)
	scope.add(stopRoute)
	scope.listen(hud:GetPropertyChangedSignal("AbsoluteSize"), draw)
	scope.listen(Language.changed, draw)
	local last = player:GetAttribute("Stars")
	local earned = player:GetAttribute("StarsEarned")
	local function refresh()
		local n = player:GetAttribute("Stars") or 0
		toggle.Text = "⭐ " .. short(n)
		if not toggle.Visible and (n > 0 or (player:GetAttribute("StarsEarned") or 0) > 0) then
			toggle.Visible = true
			if last == 0 and player:GetAttribute("Ready") then
				Flag.mark(toggle, false, true)
			end
		end
		if last and n > last and player:GetAttribute("Ready") then
			local delta = n - last
			local previous = earned or 0
			task.defer(function()
				if not hud.Parent then
					return
				end
				local feed = (player:GetAttribute("StarsEarned") or 0) - previous >= C.rewards.feed
				reward.fly(delta, feed)
			end)
			if not routed and last == 0 and previous == 0 then
				task.delay(2.4, function()
					if hud.Parent and not routed then
						routed = true
						reward.welcome()
						route()
					end
				end)
			end
		end
		last = n
		earned = player:GetAttribute("StarsEarned")
		redraw()
	end
	local function synced()
		task.defer(refresh)
	end
	scope.listen(player:GetAttributeChangedSignal("Stars"), synced)
	scope.listen(player:GetAttributeChangedSignal("StarsEarned"), synced)
	for _, id in ids do
		scope.listen(player:GetAttributeChangedSignal("Star_" .. id), function()
			redraw()
			local sent = pending[id]
			pending[id] = nil
			if sent and os.clock() - sent < 5 and shop.Enabled and (player:GetAttribute("Star_" .. id) or 0) > 0 then
				require(client.Fx).starBuy()
				celebrate(id)
			end
		end)
	end
	scope.add(World.start(gui, open))
	refresh()
	return { close = close, destroy = scope.destroy }
end
