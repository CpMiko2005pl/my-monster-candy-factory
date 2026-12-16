--!strict
local client = script.Parent.Parent
local A = require(client.Ui.Art)
local Language = require(client.Language)
local t = Language.t
local T = require(script.Parent.Text)
local short = require(game:GetService("ReplicatedStorage").Shared.Format)
local W = require(script.Parent.Widgets)
local offset = UDim2.fromOffset

local function card(list: ScrollingFrame, id: string, buy: (string) -> ())
	local frame = A.box(list, id, 4, 0, 0, 80, A.pastel, 14)
	frame.Size = UDim2.new(1, -14, 0, 80)
	local name = W.text(frame, 19, true)
	name.Position = offset(10, 4)
	name.Size = UDim2.new(0.61, -14, 0, 23)
	local progress = W.text(frame, 15, true)
	progress.Position = offset(10, 28)
	progress.Size = UDim2.new(0.61, -14, 0, 17)
	local track, fill = W.bar(frame)
	track.Position = offset(10, 48)
	track.Size = UDim2.new(0.61, -18, 0, 6)
	local gain = W.text(frame, 16, true)
	gain.Position = offset(10, 56)
	gain.Size = UDim2.new(0.61, -14, 0, 20)
	gain.TextColor3 = A.dark
	local badge = W.text(frame, 14)
	badge.Position = UDim2.new(0.61, 0, 0, 2)
	badge.Size = UDim2.new(0.39, -9, 0, 19)
	local button, label = W.button(frame, "Buy", A.mint, 20, function()
		buy(id)
	end, true)
	button.Size = UDim2.new(0.39, -10, 0, 48)
	local wasCompact: boolean? = nil
	-- Compact cards (phone in landscape) are 50 px tall and sit in two columns, so six rows fit at once.
	local function fit(compact: boolean)
		if wasCompact == compact then
			return
		end
		wasCompact = compact
		local w = if compact then 0.62 else 0.61
		frame.Size = if compact then UDim2.new(0.5, -8, 0, 50) else UDim2.new(1, -14, 0, 80)
		name.Position = offset(10, if compact then 1 else 4)
		name.Size = UDim2.new(w, -14, 0, if compact then 19 else 23)
		progress.Position = offset(10, if compact then 19 else 28)
		progress.Size = UDim2.new(w, -14, 0, if compact then 14 else 17)
		track.Position = offset(10, if compact then 47 else 48)
		track.Size = UDim2.new(w, -18, 0, if compact then 3 else 6)
		gain.Position = offset(10, if compact then 33 else 56)
		gain.Size = UDim2.new(w, -14, 0, if compact then 14 else 20)
		badge.Visible = not compact
		button.Size = if compact then UDim2.new(0.38, -6, 0, 44) else UDim2.new(0.39, -10, 0, 48)
	end
	return function(row: any, best: boolean, x: UDim2, disabled: boolean, compact: boolean)
		frame.Visible = row ~= nil
		if not row then
			return
		end
		fit(compact)
		frame.Position = x
		frame.BackgroundColor3 = if best then A.gold else A.pastel
		W.set(name, t("p_" .. id))
		W.set(progress, t("lvShort") .. " " .. row.level .. "   →   ★ " .. row.target)
		fill.Size = UDim2.fromScale(row.fraction, 1)
		fill.BackgroundColor3 = if best then A.mint else A.gold
		W.set(gain, if row.n > 0 then "+" .. short(row.gain) .. "/s" else "")
		W.set(badge, if best then "★ " .. t("lvBest") else "")
		button.Position = if compact then UDim2.new(0.62, 0, 0, 3) else UDim2.new(0.61, 0, 0, if best then 24 else 16)
		button.BackgroundColor3 = if row.ready then A.mint else W.grey
		button.Interactable = row.ready and not disabled
		W.set(label, if row.n > 0 then W.price(row) elseif row.fraction == 1 then "MAX" else t("lvLocked"))
	end
end

return function(gui: PlayerGui, actions: any)
	local screen = Instance.new("ScreenGui")
	screen.Name = "LevelUI"
	screen.DisplayOrder = 40
	screen.ResetOnSpawn = false
	screen.AutoLocalize = false
	screen.Enabled = false
	screen.Parent = gui
	local dim = A.box(screen, "Shade", 0, 0, 0, 0, A.ink)
	dim.Size = UDim2.fromScale(1, 1)
	dim.Active = true
	dim.BackgroundTransparency = 0.28
	local panel = A.box(dim, "Panel", 0, 0, 0, 0, A.ink, 20)
	A.stroke(panel, A.cream, 3)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(1, -18, 1, -14)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(540, 600)
	limit.Parent = panel
	local title = W.text(panel, 25, true)
	title.Position = offset(15, 6)
	title.Size = UDim2.new(0.46, -18, 0, 42)
	title.TextColor3 = A.cream
	local wallet = W.text(panel, 21)
	wallet.TextColor3 = A.gold
	wallet.Position = UDim2.new(0.46, 0, 0, 6)
	wallet.Size = UDim2.new(0.54, -64, 0, 42)
	local close, x = W.button(panel, "Close", A.pink, 24, actions.close)
	close.Position = UDim2.new(1, -55, 0, 5)
	close.Size = offset(46, 44)
	W.set(x, "×")
	local modes = {}
	for i, amount in { 1, 10, -1 } do
		local b = W.button(panel, "Mode" .. i, A.mint, 19, function()
			actions.mode(amount)
		end)
		b.Position = UDim2.new((i - 1) / 3, 12 - (i - 1) * 5, 0, 55)
		b.Size = UDim2.new(1 / 3, -14, 0, 44)
		modes[amount] = b
	end
	local list = Instance.new("ScrollingFrame")
	list.Name = "Items"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = offset(6, 106)
	list.Size = UDim2.new(1, -12, 1, -168)
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = A.cream
	list.Parent = panel
	local all, caption = W.button(panel, "All", A.mint, 19, actions.all)
	all.Position = UDim2.new(0, 10, 1, -55)
	all.Size = UDim2.new(1, -20, 0, 46)
	local compact = false
	local refresh: (() -> ())? = nil
	local function layout()
		compact = panel.AbsoluteSize.Y < 350 and panel.AbsoluteSize.X >= 410
		title.Size = if compact then UDim2.new(0.26, -18, 0, 42) else UDim2.new(0.46, -18, 0, 42)
		wallet.Position = UDim2.new(if compact then 0.26 else 0.46, 0, 0, 6)
		wallet.Size = if compact then UDim2.new(0.20, -6, 0, 42) else UDim2.new(0.54, -64, 0, 42)
		for i, n in { 1, 10, -1 } do
			local b = modes[n]
			b.Position = if compact
				then UDim2.new(0.46 + (i - 1) * 0.18, -(i - 1) * 20, 0, 5)
				else UDim2.new((i - 1) / 3, 12 - (i - 1) * 5, 0, 55)
			b.Size = if compact then UDim2.new(0.18, -28, 0, 44) else UDim2.new(1 / 3, -14, 0, 44)
		end
		list.Position = offset(6, if compact then 56 else 106)
		list.Size = UDim2.new(1, -12, 1, if compact then -110 else -168)
		all.Position = UDim2.new(0, 10, 1, if compact then -50 else -55)
		all.Size = UDim2.new(1, -20, 0, if compact then 44 else 46)
		if refresh then
			refresh()
		end
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local cards = {}
	local function draw(rows: any, best: any, coins: number, mode: number, running: boolean, near: boolean)
		refresh = function()
			draw(rows, best, coins, mode, running, near)
		end
		W.set(title, t("lvTitle"))
		W.set(wallet, "● " .. short(coins))
		for amount, b in modes do
			W.set(
				b.TextLabel,
				T.get(Language.get(), if amount < 0 then "max" elseif amount == 1 then "once" else "ten")
			)
			b.BackgroundColor3 = if amount == mode then A.mint else A.dark
			b.TextLabel.TextColor3 = if amount == mode then A.ink else A.white
		end
		local seen = {}
		for i, row in rows do
			local id = row.id
			seen[id] = true
			if not cards[id] then
				cards[id] = card(list, id, actions.buy)
			end
			local at = if compact
				then UDim2.new(((i - 1) % 2) * 0.5, 3, 0, math.floor((i - 1) / 2) * 54 + 2)
				else offset(4, (i - 1) * 86)
			cards[id](row, row == best, at, running or not near, compact)
		end
		for id, update in cards do
			if not seen[id] then
				update(nil, false, offset(0, 0), true, compact)
			end
		end
		list.CanvasSize = offset(0, if compact then math.ceil(#rows / 2) * 54 + 4 else #rows * 86)
		all.Interactable = running or (near and best ~= nil)
		all.BackgroundColor3 = if running then A.pink elseif best and near then A.mint else W.grey
		W.set(caption, t(if running then "lvStop" elseif near then "lvAll" else "lvHome"))
	end
	return screen, draw
end
