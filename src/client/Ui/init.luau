--!strict
local Tween = game:GetService("TweenService")
local Market = game:GetService("MarketplaceService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local catalog = require(shared:WaitForChild("ShopCatalog"))
local locale = require(shared:WaitForChild("Locales"))
local Language = require(script.Parent.Language)
local Layout = require(script.Layout)
local Calendar = require(script.Calendar)
local Flag = require(script.Parent.Reveal.Flag)
local Teaser = require(script.Parent.Reveal.Teaser)
local winter = require(shared.HolidayConfig)
local portrait = require(script.Portrait)
local short = require(shared:WaitForChild("Format"))
local purchases = require(shared:WaitForChild("Purchases"))
local features = require(shared:WaitForChild("FeatureConfig"))
local function percent(fraction: number): number
	return math.floor(fraction * 100 + 0.5)
end
local A = require(script.Art)
local box, icon = A.box, A.icon
local ink, cream, pink, mint, purple, gold, white = A.ink, A.cream, A.pink, A.mint, A.purple, A.gold, A.white
local offset = UDim2.fromOffset
local Ui = {}
export type Actions = {
	click: () -> (),
	shopOpened: () -> (),
	quote: () -> (),
	buyPass: (string) -> (),
	buyProduct: (string) -> (),
	claimGift: () -> (),
	claimHoliday: () -> (),
	rebirth: () -> (),
	setSetting: (string, boolean | string) -> (),
}
export type Entry = { en: string, pl: string, id: string? }
local function pop(g: GuiObject)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.93
	scale.Parent = g
	Tween:Create(scale, TweenInfo.new(0.23, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end
local function label(
	p: Instance,
	str: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3?,
	left: boolean?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = offset(x, y)
	l.Size = offset(w, h)
	l.Font = Enum.Font.BuilderSansBold
	l.TextColor3 = color or ink
	l.Text = str
	l.TextScaled = true
	l.TextWrapped = true
	if left then
		l.TextXAlignment = Enum.TextXAlignment.Left
	end
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = size
	c.Parent = l
	l.Parent = p
	return l
end
local function makeButton(
	p: Instance,
	name: string,
	str: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	click: (() -> ())?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.Position = offset(x, y)
	b.Size = offset(w, h)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	A.round(b, 15)
	A.paint(b)
	A.stroke(b, ink, 2)
	if str ~= "" then
		label(b, str, 5, 3, w - 10, h - 6, 18, if color == purple then white else ink)
	end
	if click then
		b.Activated:Connect(click)
		local function hover(to: Color3)
			Tween:Create(b, TweenInfo.new(0.16), { BackgroundColor3 = to }):Play()
		end
		b.MouseEnter:Connect(function()
			hover(color:Lerp(white, 0.27))
		end)
		b.MouseLeave:Connect(function()
			hover(color)
		end)
	else
		b.Selectable = false
		b.Active = false
	end
	b.Parent = p
	return b
end
function Ui.mount(playerGui: PlayerGui, actions: Actions)
	local languageChanged = Instance.new("BindableEvent")
	local windowOpened = Instance.new("BindableEvent")
	local function button(
		p: Instance,
		name: string,
		str: string,
		x: number,
		y: number,
		w: number,
		h: number,
		color: Color3,
		click: (() -> ())?
	)
		if not click then
			return makeButton(p, name, str, x, y, w, h, color, nil)
		end
		return makeButton(p, name, str, x, y, w, h, color, function()
			actions.click()
			click()
		end)
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "CandyUI"
	gui.DisplayOrder = 20
	gui.AutoLocalize = false
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	local root = box(gui, "Safe", 0, 0, 0, 0, nil)
	root.Size = UDim2.fromScale(1, 1)
	local stopHearts = require(script.LayoutHearts)(root)
	local hud = box(root, "HUD", 0, 0, 0, 0, nil)
	local wallet = box(hud, "Wallet", 10, 8, 174, 56, ink, 20)
	A.stroke(wallet, cream, 2)
	icon(wallet, "coins", 6, 6, 44)
	local balance = label(wallet, "", 54, 1, 112, 32, 28, white, true)
	local rate = label(wallet, "", 54, 31, 112, 21, 17, mint, true)
	local menu = box(hud, "Menu", 0, 0, 0, 0, nil)
	local shade = box(root, "Shade", 0, 0, 0, 0, ink)
	shade.Size = UDim2.fromScale(1, 1)
	shade.Active = true
	shade.BackgroundTransparency = 1
	local veil = Instance.new("ScreenGui")
	veil.Name = "CandyBackdrop"
	veil.ResetOnSpawn = false
	veil.DisplayOrder = gui.DisplayOrder - 1
	veil.ScreenInsets = Enum.ScreenInsets.None
	veil.Enabled = false
	local overlay = box(veil, "Dim", 0, 0, 0, 0, ink)
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 0.38
	veil.Parent = playerGui
	local lang = Language.get()
	local function t(key: string): string
		return locale.get(lang, key)
	end
	local income, recipe, day, reward, away = 0, 0, 1, 0, 0
	local ready, available = false, false
	-- The next rebirth raises income and prices only up to rebirthCap; after that it only pays Golden Recipes.
	local function rebirthGain(): string
		local rule = purchases.rebirth
		if rule.rebirthCap and recipe >= rule.rebirthCap then
			return t("gainMax")
		end
		return string.format(t("gain"), percent(rule.incomeBonus), percent(rule.priceGrowth - 1))
	end
	local holiday: { claimed: number, available: number }? = nil
	local onPad = false
	local upgrades: (() -> ())? = nil
	local upgradeTitle = ""
	local owned: { [string]: boolean } = {}
	local quotes: { [string]: number } = {}
	local album: { [number]: Entry } = {}
	local settings: { [string]: boolean } = { music = true, effects = true, tradeRequests = true }
	local prices: { [string]: number } = {}
	local requested: { [string]: boolean } = {}
	local active = ""
	local page = 1
	-- Step-by-step HUD (Reveal): which menu buttons exist now and which still carry a "New!" tag.
	local shownKeys: { [string]: boolean } = { shop = true, album = true, gift = true, rebirth = true, settings = true }
	local tagged: { [string]: boolean } = {}
	local menuButtons: { [string]: TextButton } = {}
	local menuSlot = { step = 0, width = 0, button = 0 }
	local menuKeys = { "shop", "album", "gift", "rebirth", "settings" }
	local passes = true
	local width, height = 0, 0
	local function drawShop(p: Frame, w: number, h: number, refresh: () -> ())
		for i, key in { "passes", "products" } do
			local selectPass = i == 1
			local half = math.floor((w - 8) / 2)
			button(
				p,
				key,
				t(key),
				(i - 1) * (half + 8),
				0,
				half,
				44,
				if passes == selectPass then purple else A.pastel,
				function()
					local oldList = p:FindFirstChildOfClass("ScrollingFrame")
					if oldList then
						oldList.CanvasPosition = Vector2.zero
					end
					passes = selectPass
					if not passes then
						actions.quote()
					end
					refresh()
				end
			)
		end
		local list = Instance.new("ScrollingFrame")
		list.Name = "Items"
		list.Position = offset(0, 51)
		list.Size = offset(w, h - 51)
		list.ScrollingDirection = Enum.ScrollingDirection.Y
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.ScrollBarThickness = 10
		list.ScrollBarImageColor3 = purple
		list.Parent = p
		local columns = if w >= 490 and h < 300 then 2 else 1
		local cell = math.floor((w - 14) / columns)
		local index = 0
		local y = 0
		for i, item in catalog do
			if passes ~= item.pass or item.enabled == false then
				continue
			end
			local id = item.id
			local live = item.robloxId > 0
			local has = passes and owned[id]
			local availableHeight = h - 51
			local rows = math.max(1, math.floor((availableHeight - 22) / 85))
			local bh = math.clamp(math.floor((availableHeight - 22) / rows) - 7, 76, 100)
			local row =
				box(list, id, (index % columns) * cell, math.floor(index / columns) * (bh + 7), cell - 6, bh, white, 16)
			local contentWidth = cell + 2
			local x = if cell >= 410 then 65 else 10
			if x > 10 then
				local badge = box(row, "Badge", 7, bh / 2 - 24, 48, 48, ({ cream, A.pastel, mint })[i % 3 + 1], 16)
				icon(badge, id, 4, 4, 40, i)
			end
			local desc = t(id .. "Info")
			local amount = quotes[id] or 0
			if item.minutes and amount > 0 then
				desc = string.format(desc, short(amount), item.minutes)
			elseif item.minutes then
				desc = t("noQuote")
			end
			local tw = contentWidth - x - 132
			label(row, t(id), x, 5, tw, 26, 20, ink, true)
			label(row, desc, x, 31, tw, math.min(43, bh - 36), 16, A.dark, true)
			-- the price is whatever Roblox answers; until then (or without an answer) the button stays inactive
			local robux = prices[id]
			local buy: (() -> ())? = nil
			if live and not has and robux and (not item.minutes or amount > 0) then
				buy = function()
					if item.pass then
						actions.buyPass(id)
					else
						actions.buyProduct(id)
					end
				end
			end
			local caption = if not live
				then t("soon")
				elseif has then t("owned")
				elseif robux then string.format(t("price"), robux)
				else "..."
			button(
				row,
				"Buy",
				caption,
				contentWidth - 121,
				if live then bh / 2 - 22 else bh / 2 - 11,
				104,
				44,
				if buy then mint else A.pastel,
				buy
			)
			if live and not requested[id] then
				requested[id] = true
				task.spawn(function()
					local ok, info = pcall(function()
						return Market:GetProductInfoAsync(
							item.robloxId,
							if item.pass then Enum.InfoType.GamePass else Enum.InfoType.Product
						)
					end)
					if ok and info.PriceInRobux then
						prices[id] = info.PriceInRobux
						if active == "shop" and passes == item.pass and gui.Parent then
							refresh()
						end
					else
						requested[id] = nil -- not for sale or no answer: ask again next time the shop opens
					end
				end)
			end
			index += 1
			y = math.ceil(index / columns) * (bh + 7)
		end
		list.CanvasSize = offset(0, y)
	end
	local function drawAlbum(p: Frame, w: number, h: number, refresh: () -> ())
		local cols = if h > w then 2 else 3
		local cw, ch = math.floor((w + 8) / cols) - 8, math.floor((h - 48) / (6 / cols)) - 8
		for i = 0, 5 do
			local n = (page - 1) * 6 + i + 1
			local entry = album[n]
			local tile = box(
				p,
				"Slot" .. n,
				(i % cols) * (cw + 8),
				math.floor(i / cols) * (ch + 8),
				cw,
				ch,
				if entry then white else A.pastel,
				15
			)
			local side = math.max(1, math.min(ch - 18, cw - 6, 110))
			if not entry or not entry.id or not portrait(tile, entry.id, side) then
				side = math.min(side, 80)
				icon(tile, "monster", (cw - side) / 2, (ch - 18 - side) / 2, side, n, not entry)
			end
			label(
				tile,
				if entry and entry.id
					then t("m_" .. entry.id)
					elseif entry then (if lang == "pl" then entry.pl else entry.en)
					else t("unknown"),
				3,
				ch - 20,
				cw - 6,
				19,
				16
			)
		end
		for i, key in { "prev", "next" } do
			local b = button(p, key, "", if i == 1 then 0 else w - 48, h - 44, 48, 44, mint, function()
				page = (page - 1 + (if i == 1 then -1 else 1)) % 4 + 1
				refresh()
			end)
			icon(b, key, 6, 4, 36)
		end
		label(p, t("pg" .. page) .. "  •  " .. string.format(t("page"), page), 54, h - 46, w - 108, 24, 21)
		label(p, string.format(t("bonus"), percent(features.pageBonus)), 54, h - 22, w - 108, 21, 15, A.dark)
	end
	local function drawSettings(p: Frame, w: number, h: number, refresh: () -> ())
		local step = math.min(80, math.floor(h / 4))
		for i, key in { "music", "effects", "tradeRequests", "language" } do
			local y = (h - 4 * step) / 2 + (i - 1) * step
			local row = box(p, key, 0, y, w, step - 5, white, 16)
			label(row, t(key), 14, 0, w - 150, step - 5, 21, ink, true)
			local value = if key == "language" then "lang" elseif settings[key] then "on" else "off"
			button(
				row,
				"Toggle",
				t(value),
				w - 122,
				(step - 49) / 2,
				114,
				44,
				if key == "language" then purple elseif settings[key] then mint else A.pastel,
				function()
					if key == "language" then
						local codes = locale.languages
						lang = codes[(table.find(codes, lang) or 0) % #codes + 1]
						Language.set(lang)
						languageChanged:Fire()
					else
						settings[key] = not settings[key]
					end
					refresh()
					actions.setSetting(key, if key == "language" then lang else settings[key])
				end
			)
		end
	end
	local function show(key: string)
		if key == "" then
			for _, b in menu:GetChildren() do
				local caption = b:FindFirstChildOfClass("TextLabel")
				if caption then
					caption.Text = t(b.Name .. "Tab")
				end
			end
		end
		local changed = active ~= key
		if changed and key == "shop" then
			actions.shopOpened()
			if not passes then
				actions.quote()
			end
		end
		local scroll = shade:FindFirstChildWhichIsA("ScrollingFrame", true)
		local position = if scroll then scroll.CanvasPosition else Vector2.zero
		active = key
		if changed and key ~= "" then
			windowOpened:Fire(key)
		end
		shade:ClearAllChildren()
		shade.Visible = key ~= ""
		veil.Enabled = shade.Visible
		hud.Visible = not shade.Visible
		rate.Text = string.format(t("rate"), short(income))
		if not shade.Visible then
			return
		end
		local tall = height > width
		local side = if tall then 12 else math.clamp((width - 345) / 2, 12, 145)
		if key == "shop" and height < 400 then
			side = 12
		end
		local wide = key == "shop" or key == "album"
		local pw = math.floor(math.min(width - side * 2, if wide then 554 else 416))
		local ph = math.floor(math.min(height - 18, if wide then 474 else 356))
		local panel = box(shade, "Panel", width / 2, height / 2, pw, ph, cream, 24)
		panel.AnchorPoint = Vector2.new(0.5, 0.5)
		A.stroke(panel, ink, 4)
		local head = box(panel, "Header", 0, 0, pw, 58, purple, 22)
		A.paint(head)
		icon(head, if key == "winter" then "gift" else key, 10, 7, 44)
		label(head, if key == "winter" then Calendar.title(lang) else t(key), 62, 5, pw - 126, 46, 29, white, true)
		local close = button(head, "Close", "", pw - 52, 7, 44, 44, pink, function()
			show("")
		end)
		icon(close, "close", 4, 4, 36)
		local w, h = pw - 28, ph - 82
		local body = box(panel, "Body", 14, 68, w, h, nil)
		local function refresh()
			show(key)
		end
		if key == "winter" and holiday then
			Calendar.draw(body, w, h, holiday, label)
			local half = math.floor((w - 8) / 2)
			button(body, "Daily", t("gift"), 0, h - 44, half, 44, purple, function()
				show("gift")
			end)
			local nextGift = winter.gifts[holiday.claimed + 1]
			local canClaim = nextGift and holiday.available > 0
			local caption = if canClaim
				then t("claim") .. " +" .. short(nextGift)
				elseif not nextGift then t("claimed")
				else os.date("!%d.%m", winter.firstGift + holiday.claimed * winter.daySeconds) .. " UTC"
			button(
				body,
				"ClaimWinter",
				caption,
				w - half,
				h - 44,
				half,
				44,
				if canClaim then mint else A.pastel,
				if canClaim then actions.claimHoliday else nil
			)
		elseif key == "shop" then
			drawShop(body, w, h, refresh)
		elseif key == "album" then
			drawAlbum(body, w, h, refresh)
		elseif key == "settings" then
			drawSettings(body, w, h, refresh)
		else
			local gift = key == "gift"
			local reset = key == "rebirth"
			local size = math.clamp(h - 152, 0, 90)
			if size >= 30 then
				icon(body, key, (w - size) / 2, 0, size)
			else
				size = 0
			end
			local space = h - size - 54
			local title = if reset
				then string.format(t("level"), recipe + 1)
				elseif gift then string.format(t("day"), day)
				else string.format(t("coins"), short(away))
			label(body, title, 0, size, w, space * 0.32, 25, A.dark)
			if reset or gift then
				label(
					body,
					if gift then string.format(t("coins"), short(reward)) else t("loss"),
					0,
					size + space * 0.32,
					w,
					space * 0.31,
					if gift then 24 else 18
				)
				label(
					body,
					if gift then t("keep") else rebirthGain(),
					0,
					size + space * 0.63,
					w,
					space * 0.37,
					17,
					A.dark
				)
			else
				label(body, t("away"), 8, size + space * 0.32, w - 16, space * 0.68, 19)
			end
			local action: (() -> ())? = nil
			local caption = "ok"
			if gift then
				caption = if available then "claim" else "claimed"
				if available then
					action = actions.claimGift
				end
			elseif reset then
				caption = if not ready then "locked" elseif onPad then "confirm" else "findPad"
				if ready and onPad then
					action = actions.rebirth
				end
			else
				action = function()
					show("")
				end
			end
			local actionWidth = w
			local open = upgrades
			if gift and holiday and winter.active(workspace:GetServerTimeNow()) then
				actionWidth = math.floor((w - 10) / 2)
				button(body, "Winter", Calendar.title(lang), actionWidth + 10, h - 44, actionWidth, 44, gold, function()
					show("winter")
				end)
			elseif reset and open then
				actionWidth = math.floor((w - 10) / 2)
				button(body, "Upgrades", upgradeTitle, actionWidth + 10, h - 44, actionWidth, 44, gold, function()
					show("")
					open()
				end)
			end
			button(body, "Action", t(caption), 0, h - 44, actionWidth, 44, if action then mint else A.pastel, action)
		end
		if changed then
			pop(panel)
		elseif key == "shop" then
			local list = body:FindFirstChildOfClass("ScrollingFrame")
			if list then
				list.CanvasPosition = position
			end
		end
	end
	local goal = box(hud, "NextPurchase", 10, 72, 174, 36, ink, 14)
	A.stroke(goal, cream, 2)
	local nextName = label(goal, "", 6, 1, 162, 17, 15, cream)
	local nextPrice = label(goal, "", 6, 17, 162, 18, 16, mint)
	goal.Visible = false
	local teaser = Teaser.new(goal, nextName, nextPrice)
	local teaserLanguage = Language.changed:Connect(teaser.redraw)
	local rain = box(hud, "Rain", 10, 72, 174, 36, ink, 14)
	A.stroke(rain, mint, 2)
	local rainText = label(rain, "", 5, 1, 164, 34, 16, white)
	rain.Visible = false
	local walletScale = Instance.new("UIScale")
	walletScale.Parent = wallet
	local goalScale = Instance.new("UIScale")
	goalScale.Parent = goal
	local toast: Frame? = nil
	local function placeToast(f: Frame)
		local r = Layout.compute(width, height).event
		f.Position = offset(r.x, r.y)
		f.Size = offset(r.w, r.h)
	end
	-- Visible buttons sit against the right edge in menu order; the fresh ones pop out with a "New!" tag.
	local function arrange(fresh: { [string]: boolean }?, animate: boolean)
		local list = {}
		for _, key in menuKeys do
			if shownKeys[key] then
				table.insert(list, key)
			end
		end
		local left = menuSlot.width - #list * menuSlot.step + (menuSlot.step - menuSlot.button)
		for key, b in menuButtons do
			local at = table.find(list, key)
			b.Visible = at ~= nil
			if not at then
				continue
			end
			local target = offset(left + (at - 1) * menuSlot.step, 0)
			if fresh and fresh[key] then
				b.Position = target
				Flag.mark(b)
			else
				if animate and b.Position ~= target then
					Tween:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Position = target }):Play()
				else
					b.Position = target
				end
				if tagged[key] and not b:FindFirstChild("RevealTag") then
					Flag.mark(b, true)
				end
			end
		end
	end
	local function layout()
		width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if width < 240 or height < 220 then
			return
		end
		menu:ClearAllChildren()
		local map = Layout.compute(width, height)
		walletScale.Scale = map.scale
		goalScale.Scale = map.scale
		wallet.Position = offset(map.wallet.x, map.wallet.y)
		goal.Position = offset(map.goal.x, map.goal.y)
		rain.Position = offset(map.rain.x, map.rain.y)
		rain.Size = offset(map.rain.w, map.rain.h)
		rainText.Size = UDim2.new(1, -10, 1, -2)
		if toast then
			placeToast(toast)
		end
		local step = map.button + map.gap
		menu.Position = offset(map.menu.x, map.menu.y)
		menu.Size = offset(map.menu.w, map.menu.h)
		menuSlot.step, menuSlot.width, menuSlot.button = step, map.menu.w, map.button
		table.clear(menuButtons)
		for i, key in menuKeys do
			local b = button(
				menu,
				key,
				"",
				(i - 1) * step,
				0,
				map.button,
				map.menu.h,
				({ pink, mint, gold, A.blue, cream })[i],
				function()
					tagged[key] = nil
					show(key)
				end
			)
			menuButtons[key] = b
			local size = if map.phone then 29 else 38
			icon(b, key, (map.button - size) / 2, 1, size)
			label(b, t(key .. "Tab"), 2, size - 1, map.button - 4, map.menu.h - size, if map.phone then 12 else 14)
		end
		arrange(nil, false)
		show(active)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local counter = Instance.new("NumberValue")
	counter.Parent = gui
	balance.Text = short(0)
	counter.Changed:Connect(function(value)
		balance.Text = short(math.round(value))
	end)
	local animation: Tween? = nil
	local handle = {
		language = function()
			return lang
		end,
		languageChanged = languageChanged.Event,
		windowOpened = windowOpened.Event,
	}
	function handle.setGoal(info: { name: string, price: number, caption: string, count: number? }?, coins: number)
		goal.Visible = info ~= nil
		teaser.set(if info then info.count else nil)
		if info then
			nextName.Text = info.name
			nextPrice.Text = if info.price == 0 then info.caption else string.format(t("coins"), short(info.price))
			nextPrice.TextColor3 = if coins >= info.price then mint else gold
		end
	end
	function handle.setRain(seconds: number, by: string)
		rain.Visible = seconds > 0
		if rain.Visible then
			rainText.Text = string.format("%s  %d:%02d", t("rain"), math.floor(seconds / 60), seconds % 60)
				.. (if by == "" then "" else "\n" .. by)
		end
	end
	function handle.setCoins(n: number)
		if animation then
			animation:Cancel()
		end
		if n <= counter.Value then
			counter.Value = n
			return
		end
		local tween = Tween:Create(counter, TweenInfo.new(0.28, Enum.EasingStyle.Quad), { Value = n })
		animation = tween
		tween:Play()
	end
	function handle.setIncome(n: number)
		if income == n then
			return
		end
		income = n
		rate.Text = string.format(t("rate"), short(n))
		if active == "shop" and not passes then
			show(active)
		end
	end
	function handle.setUpgrades(title: string, open: () -> ())
		upgradeTitle = title
		upgrades = open
		if active == "rebirth" then
			show(active)
		end
	end
	-- Reveal: which menu buttons exist now; fresh ones announce themselves with a bounce and a "New!" tag.
	function handle.setMenu(shown: { [string]: boolean }, fresh: { [string]: boolean })
		shownKeys = table.clone(shown)
		for key, on in fresh do
			if on then
				tagged[key] = true
			end
		end
		arrange(fresh, true)
	end
	function handle.isOpen(): boolean
		return active ~= ""
	end
	function handle.close()
		if active ~= "" then
			show("")
		end
	end
	function handle.setOnPad(touching: boolean)
		onPad = touching
		if touching or active == "rebirth" then
			show("rebirth")
		end
	end
	function handle.setSettings(values: any)
		local language = values.language
		local changed = false
		if locale.isSupported(language) and lang ~= language then
			lang = language
			Language.set(language)
			languageChanged:Fire()
			changed = true
		end
		for key in settings do
			if type(values[key]) == "boolean" and settings[key] ~= values[key] then
				settings[key] = values[key]
				changed = true
			end
		end
		if changed then
			show(active)
		end
	end
	function handle.setShop(ids: { [string]: boolean }, amounts: { [string]: number })
		quotes = amounts
		owned = ids
		if active == "shop" then
			show(active)
		end
	end
	function handle.setRebirth(count: number, canReset: boolean)
		if count > recipe and active == "rebirth" then
			show("")
		end
		recipe, ready = count, canReset
		if active == "rebirth" then
			show(active)
		end
	end
	function handle.setAlbum(entries: { [number]: Entry })
		album = entries
		if active == "album" then
			show(active)
		end
	end
	function handle.setHoliday(state: { claimed: number, available: number })
		holiday = state
		if active == "winter" or active == "gift" then
			show(active)
		end
	end
	function handle.setGift(numberOfDay: number, amount: number, canClaim: boolean)
		day, reward, available = numberOfDay, amount, canClaim
		if active == "gift" then
			show(active)
		end
	end
	function handle.showOffline(amount: number)
		away = amount
		show("offline")
	end
	local pending: { string } = {}
	local function displayNext()
		if toast or not gui.Parent or #pending == 0 then
			return
		end
		local message = table.remove(pending, 1) or ""
		local f = box(root, "Toast", 0, 0, 0, 0, ink, 14)
		placeToast(f)
		A.stroke(f, mint, 2)
		label(f, message, 6, 2, 0, 0, 18, white).Size = UDim2.new(1, -12, 1, -4)
		pop(f)
		toast = f
		task.delay(2.4, function()
			f:Destroy()
			toast = nil
			displayNext()
		end)
	end
	function handle.notify(key: string, value: string?)
		table.insert(pending, if value then string.format(t(key), value) else t(key))
		displayNext()
	end
	function handle.destroy()
		stopHearts()
		if animation then
			animation:Cancel()
		end
		teaserLanguage:Disconnect()
		teaser.destroy()
		languageChanged:Destroy()
		windowOpened:Destroy()
		veil:Destroy()
		gui:Destroy()
	end
	return handle
end
return Ui
