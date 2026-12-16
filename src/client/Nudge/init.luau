--!strict
-- A gentle "what now?" card for a child who is stuck, docs/DZIECI.md. Rules live in Shared.Nudge (also played by the
-- kid bots): nothing bought for a while -> one hint at a time, at most one a minute, gone as soon as it is done.
-- A hand points at the button of the most worthwhile machine ("Najbardziej się opłaca"), or at the Upgrade button.
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
local tween = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local client = script.Parent
local Scope = require(client.App.Scope)
local Language = require(client.Language)
local A = require(client.Ui.Art)
local Layout = require(client.Ui.Layout)
local Offers = require(client.Levels.Offers)
local c = require(shared.Purchases)
local S = require(shared.Settings)
local Stars = require(shared.Stars.Config)
local Rules = require(shared.Nudge)
local text = require(shared.Nudge.Text)
local Nudge = {}

local ICONS: { [string]: string } = { level = "⬆", stars = "⭐", feed = "🍬", tap = "👆" }

local function factory(): Model?
	for i = 1, S.plots do
		local plot = workspace:FindFirstChild("Plot" .. i)
		if plot and plot:GetAttribute("Owner") == player.UserId then
			local m = plot:FindFirstChild("Factory")
			return if m and m:IsA("Model") then m else nil
		end
	end
	return nil
end

-- Changes whenever the child buys a pad, a machine level or a star-shop item (or rebirths).
local function signature(m: Model): number
	local total = (m:GetAttribute("Count") or 0) * 1000003
	for key, value in m:GetAttributes() do
		if string.sub(key, 1, 3) == "Lv_" and type(value) == "number" then
			total += value
		end
	end
	for id in Stars.items do
		total += (player:GetAttribute("Star_" .. id) or 0) * 7919
	end
	return total + (player:GetAttribute("Rebirths") or 0) * 104729
end

local function cheapStar(): number
	local least = math.huge
	for id, item in Stars.items do
		if (player:GetAttribute("Star_" .. id) or 0) == 0 then
			least = math.min(least, item.price)
		end
	end
	return least
end

function Nudge.start()
	local scope = Scope.new()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Nudge"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.AutoLocalize = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	scope.add(function()
		Layout.reserve("nudge", nil)
		gui:Destroy()
	end)
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	local card = A.box(root, "Card", 0, 0, 280, 44, A.ink, 16)
	A.stroke(card, A.gold, 2)
	card.Visible = false
	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.AutoLocalize = false
	icon.Size = UDim2.fromOffset(34, 34)
	icon.Position = UDim2.fromOffset(6, 5)
	icon.TextScaled = true
	icon.TextColor3 = A.gold
	icon.Parent = card
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.AutoLocalize = false
	label.TextColor3 = A.cream
	label.TextScaled = true
	label.TextWrapped = true
	label.Font = Enum.Font.FredokaOne
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 20
	fit.Parent = label
	label.Parent = card
	local hand = A.box(root, "Hand", 0, 0, 56, 56, A.ink, 28)
	hand.AnchorPoint = Vector2.new(0.5, 0.5)
	hand.Visible = false
	A.stroke(hand, A.gold, 2)
	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.AutoLocalize = false
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.TextScaled = true
	glyph.Parent = hand

	local kind: string? = nil
	local shownAt, lastShown = 0, -math.huge
	local lastBuy = os.clock()
	local lastSignature: number? = nil
	local bestId: string? = nil
	local lastLanguage, lastSize = "", Vector2.zero

	local function hide()
		kind = nil
		card.Visible = false
		hand.Visible = false
		Layout.reserve("nudge", nil)
	end
	local function place()
		local size = gui.AbsoluteSize
		local map = Layout.compute(size.X, size.Y)
		local w = math.min(if map.phone then 236 else 320, size.X - 16)
		local h = if map.phone then 40 else 46
		local y = map.event.y + map.event.h + 6
		if kind == "feed" then
			y += map.feed.h + 6
		end
		local x = math.clamp(map.event.x + map.event.w / 2 - w / 2, 8, math.max(8, size.X - w - 8))
		card.Size = UDim2.fromOffset(w, h)
		card.Position = UDim2.fromOffset(x, y)
		icon.Size = UDim2.fromOffset(h - 10, h - 10)
		label.Position = UDim2.fromOffset(h, 2)
		label.Size = UDim2.fromOffset(w - h - 8, h - 4)
		hand.Size = UDim2.fromOffset(if map.phone then 46 else 56, if map.phone then 46 else 56)
		Layout.reserve("nudge", { x = x, y = y, w = w, h = h })
	end
	local function words()
		if not kind then
			return
		end
		local language = Language.get()
		label.Text = text(language, kind)
		label.Font = Language.font(label.Text)
		icon.Text = ICONS[kind] or ""
		lastLanguage = language
	end
	local function show(next: string)
		kind, shownAt, lastShown = next, os.clock(), os.clock()
		words()
		place()
		card.Visible = true
		card.BackgroundTransparency = 1
		tween:Create(card, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()
	end

	-- Where the hand points: the sign of the best machine when it is on screen, else the Upgrade button.
	local function target(): GuiObject?
		local pg = player:FindFirstChildOfClass("PlayerGui")
		if not pg or kind ~= "level" then
			return nil
		end
		local tag = pg:FindFirstChild("LevelTag")
		local board = tag and bestId and tag:FindFirstChild(bestId)
		if board and board:IsA("GuiObject") and board.Visible then
			local sign = board:FindFirstChild("Sign")
			local button = sign and sign:FindFirstChildWhichIsA("TextButton", true)
			if button then
				return button
			end
		end
		local launcher = pg:FindFirstChild("LevelLauncher")
		local open = launcher and launcher:FindFirstChild("Upgrade")
		if open and open:IsA("GuiObject") and open.Visible then
			return open
		end
		return nil
	end

	local elapsed, age = 0, 0
	local function frame(dt: number)
		if not kind then
			return
		end
		local size = gui.AbsoluteSize
		if size ~= lastSize or Language.get() ~= lastLanguage then
			lastSize = size
			words()
			place()
		end
		local on = target()
		if not on then
			hand.Visible = false
			return
		end
		age += dt
		local view = root.AbsoluteSize
		local centre = on.AbsolutePosition + on.AbsoluteSize / 2 - root.AbsolutePosition
		local above = centre.Y > view.Y * 0.6
		local bounce = math.abs(math.sin(age * math.pi * 1.4)) * 10
		local reach = on.AbsoluteSize.Y / 2 + hand.AbsoluteSize.Y / 2 - 6
		glyph.Text = if above then "\u{1F447}" else "\u{1F446}"
		hand.Position = UDim2.fromOffset(
			math.clamp(centre.X, 24, view.X - 24),
			centre.Y + (if above then -(reach + 6) - bounce else reach + 6 + bounce)
		)
		hand.Visible = true
	end

	local function poll()
		local m = factory()
		local now = os.clock()
		if not m or not player:GetAttribute("Ready") then
			if kind then
				hide()
			end
			lastBuy = now
			return
		end
		local sig = signature(m)
		if sig ~= lastSignature then
			lastSignature = sig
			lastBuy = now
			if kind then
				hide() -- done: the child bought something
			end
		end
		local _, best = Offers.list(c, Offers.snapshot(c, m, player), 1, m:GetAttribute("PriceMult") or 1, 0)
		bestId = if best then best.id else nil
		local canLevel = c.levels ~= nil and best ~= nil
		local canStars = (player:GetAttribute("Stars") or 0) >= cheapStar()
		local feeding = workspace:GetAttribute("FeedPhase") == "feed"
		local pg = player:FindFirstChildOfClass("PlayerGui")
		local tapHint = pg ~= nil and pg:FindFirstChild("TapHint") ~= nil and (pg.TapHint :: ScreenGui).Enabled
		if kind then
			local gone = now - shownAt > Rules.config.hold
				or (kind == "level" and not canLevel)
				or (kind == "stars" and not canStars)
				or (kind == "feed" and not feeding)
				or (kind == "tap" and (player:GetAttribute("Combo") or 0) > 0)
			if gone then
				hide()
			end
			return
		end
		if (m:GetAttribute("Count") or 0) < 1 then
			return
		end
		local next = Rules.decide({
			idle = now - lastBuy,
			sinceLast = now - lastShown,
			level = canLevel,
			stars = canStars,
			feeding = feeding,
			tapHint = tapHint,
		})
		if next then
			show(next)
		end
	end
	scope.listen(run.PreRender, function(dt: number)
		elapsed += dt
		if elapsed >= 0.25 then
			elapsed = 0
			poll()
		end
		frame(dt)
	end)
	scope.listen(Language.changed, words)
	scope.listen(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
		if kind then
			place()
		end
	end)
	return scope.destroy
end

return Nudge
