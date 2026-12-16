--!strict
-- Trading on the client: a "Trade" button next to a nearby player (or after tapping one),
-- the invitation card, and the two-column trade window. The client only asks; the server
-- holds the offers, the ready flags and the countdown, and performs the swap.
-- Trade.start(send, on) returns the function that stops everything.
local Players = game:GetService("Players")
local UserInput = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local tradeShared = shared:WaitForChild("Trade")
local Config = require(tradeShared:WaitForChild("Config"))
local Text = require(tradeShared:WaitForChild("Text"))
local Language = require(script.Parent.Language)

local Trade = {}
local player = Players.LocalPlayer
local NAVY = Color3.fromHex("2A2350")
local PINK = Color3.fromHex("FF6FB5")
local MINT = Color3.fromHex("5FE3B4")
local CREAM = Color3.fromHex("FFF1DC")
local GOLD = Color3.fromHex("FFCA44")
local TILE_COLORS = {
	Color3.fromHex("965AEB"),
	Color3.fromHex("FF6FB5"),
	Color3.fromHex("5FE3B4"),
	Color3.fromHex("FFCA44"),
	Color3.fromHex("6FC3FF"),
	Color3.fromHex("FF9E6F"),
}
-- Same emoji the Star Shop shows per item (src/client/Stars), so a child sees one picture per thing.
local ICONS: { [string]: string } = {
	mint = "🍃",
	scoop = "🥄",
	berry = "🍇",
	magnet = "🧲",
	bow = "🎀",
	lamp = "🍭",
	turbo = "⚡",
	crown = "👑",
}
local GRAY = Color3.fromHex("8B84B8")

local function t(key: string): string
	return Text.get(Language.get(), key)
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function label(parent: Instance, size: UDim2, position: UDim2, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = position
	l.BackgroundTransparency = 1
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.BuilderSansBold
	l.Parent = parent
	return l
end

local function button(parent: Instance, size: UDim2, position: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = color
	b.TextColor3 = NAVY
	b.TextScaled = true
	b.Font = Enum.Font.BuilderSansBold
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 12)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.Parent = b
	return b
end

function Trade.start(send: (string, ...any) -> (), on: (string, (...any) -> ()) -> ()): () -> ()
	local connections: { RBXScriptConnection } = {}
	local alive = true
	local gui = Instance.new("ScreenGui")
	gui.Name = "TradeGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 35 -- modal like the quest panel (30): above CandyUI (20), below the loading veil (100)
	gui.Parent = player:WaitForChild("PlayerGui")

	local nearButton = button(gui, UDim2.fromOffset(210, 56), UDim2.new(0.5, -105, 1, -150), PINK)
	nearButton.Name = "NearButton"
	nearButton.TextColor3 = Color3.new(1, 1, 1)
	nearButton.Visible = false
	local nearStroke = Instance.new("UIStroke")
	nearStroke.Color = NAVY
	nearStroke.Thickness = 3
	nearStroke.Parent = nearButton

	local toast = label(gui, UDim2.new(0.9, 0, 0, 34), UDim2.new(0.05, 0, 1, -196), GOLD)
	toast.Name = "Toast"
	toast.TextStrokeColor3 = NAVY
	toast.TextStrokeTransparency = 0.4
	toast.Visible = false

	-- Invitation card (also reused as the "waiting for an answer" card for the sender).
	local card = Instance.new("Frame")
	card.Name = "InviteCard"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.42) -- centred, so a short phone screen never cuts it off
	card.Size = UDim2.fromOffset(340, 164)
	card.BackgroundColor3 = NAVY
	card.BackgroundTransparency = 0.08
	card.Visible = false
	card.Parent = gui
	corner(card, 16)
	local cardTitle = label(card, UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 6), CREAM)
	local cardBarTrack = Instance.new("Frame")
	cardBarTrack.Position = UDim2.fromOffset(12, 40)
	cardBarTrack.Size = UDim2.new(1, -24, 0, 8)
	cardBarTrack.BackgroundColor3 = Color3.fromHex("171233")
	cardBarTrack.Parent = card
	corner(cardBarTrack, 4)
	local cardBar = Instance.new("Frame")
	cardBar.Size = UDim2.fromScale(1, 1)
	cardBar.BackgroundColor3 = GOLD
	cardBar.BorderSizePixel = 0
	cardBar.Parent = cardBarTrack
	corner(cardBar, 4)
	local acceptButton = button(card, UDim2.fromOffset(150, 48), UDim2.fromOffset(12, 56), MINT)
	local declineButton = button(card, UDim2.fromOffset(150, 48), UDim2.fromOffset(178, 56), CREAM)
	local cardToggle = button(card, UDim2.fromOffset(316, 44), UDim2.fromOffset(12, 112), Color3.fromHex("4A3F8F"))
	cardToggle.TextColor3 = CREAM

	-- The trade window: my offer on the left, their offer on the right, my backpack under mine.
	local window = Instance.new("Frame")
	window.Name = "TradeWindow"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromScale(0.94, 0.94)
	window.BackgroundColor3 = NAVY
	window.BackgroundTransparency = 0.04
	window.Visible = false
	window.Parent = gui
	corner(window, 18)
	local windowLimit = Instance.new("UISizeConstraint")
	windowLimit.MaxSize = Vector2.new(720, 540)
	windowLimit.MinSize = Vector2.new(330, 290)
	windowLimit.Parent = window
	local titleLabel = label(window, UDim2.new(1, -270, 0, 34), UDim2.fromOffset(12, 6), CREAM)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	local requestsButton = button(window, UDim2.fromOffset(196, 44), UDim2.new(1, -252, 0, 2), Color3.fromHex("4A3F8F"))
	requestsButton.TextColor3 = CREAM
	local closeButton = button(window, UDim2.fromOffset(44, 44), UDim2.new(1, -50, 0, 2), PINK)
	closeButton.Text = "X"
	closeButton.TextColor3 = Color3.new(1, 1, 1)

	local grids: { UIGridLayout } = {}
	local colFrames: { Frame } = {}
	local function column(name: string, xScale: number): (TextLabel, TextLabel, ScrollingFrame, TextLabel, TextLabel)
		local col = Instance.new("Frame")
		col.Name = name
		col.Position = UDim2.new(xScale, 6, 0, 46)
		col.BackgroundColor3 = Color3.fromHex("3A3170")
		col.ClipsDescendants = true
		col.Parent = window
		corner(col, 12)
		table.insert(colFrames, col)
		local head = label(col, UDim2.new(0.52, 0, 0, 26), UDim2.fromOffset(6, 3), CREAM)
		head.TextXAlignment = Enum.TextXAlignment.Left
		-- Ready badge: green check when done picking, gray while still choosing.
		local badge = label(col, UDim2.new(0.46, -4, 0, 26), UDim2.new(0.54, 0, 0, 3), NAVY)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = GRAY
		corner(badge, 13)
		local badgeLimit = Instance.new("UITextSizeConstraint")
		badgeLimit.MaxTextSize = 15
		badgeLimit.Parent = badge
		local stars = label(col, UDim2.new(1, -12, 0, 22), UDim2.fromOffset(6, 30), GOLD)
		stars.TextXAlignment = Enum.TextXAlignment.Left
		local tiles = Instance.new("ScrollingFrame")
		tiles.Position = UDim2.fromOffset(6, 54)
		tiles.Size = UDim2.new(1, -12, 1, -58)
		tiles.BackgroundTransparency = 1
		tiles.BorderSizePixel = 0
		tiles.ScrollBarThickness = 4
		tiles.CanvasSize = UDim2.new(0, 0, 0, 0)
		tiles.AutomaticCanvasSize = Enum.AutomaticSize.Y
		tiles.Parent = col
		local grid = Instance.new("UIGridLayout")
		grid.CellPadding = UDim2.fromOffset(6, 6)
		grid.Parent = tiles
		table.insert(grids, grid)
		local empty = label(col, UDim2.new(1, -20, 1, -64), UDim2.fromOffset(10, 56), CREAM)
		empty.TextScaled = false
		empty.TextSize = 16
		empty.TextWrapped = true
		empty.TextYAlignment = Enum.TextYAlignment.Center
		empty.Visible = false
		return head, stars, tiles, badge, empty
	end
	local myHead, myStars, myTiles, myBadge, myEmpty = column("Mine", 0)
	local theirHead, theirStars, theirTiles, theirBadge, theirEmpty = column("Theirs", 0.5)

	-- Star stepper and backpack live in a strip under both columns: big - / value / + on the
	-- left (hold to go faster), my things in one scrolling row on the right.
	local strip = Instance.new("Frame")
	strip.BackgroundTransparency = 1
	strip.Parent = window
	local minusButton = button(strip, UDim2.fromOffset(52, 52), UDim2.fromOffset(0, 4), GOLD)
	minusButton.Text = "−"
	(minusButton:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = 36
	local starValue = label(strip, UDim2.fromOffset(96, 52), UDim2.fromOffset(56, 4), GOLD)
	local plusButton = button(strip, UDim2.fromOffset(52, 52), UDim2.fromOffset(156, 4), GOLD)
	plusButton.Text = "+"
	(plusButton:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = 36
	local packTiles = Instance.new("ScrollingFrame")
	packTiles.Position = UDim2.fromOffset(216, 0)
	packTiles.Size = UDim2.new(1, -216, 1, 0)
	packTiles.BackgroundTransparency = 1
	packTiles.BorderSizePixel = 0
	packTiles.ScrollBarThickness = 4
	packTiles.ScrollingDirection = Enum.ScrollingDirection.X
	packTiles.CanvasSize = UDim2.new(0, 0, 0, 0)
	packTiles.AutomaticCanvasSize = Enum.AutomaticSize.X
	packTiles.Parent = strip
	local packGrid = Instance.new("UIGridLayout")
	packGrid.CellPadding = UDim2.fromOffset(6, 6)
	packGrid.FillDirection = Enum.FillDirection.Vertical -- one row, scrolling sideways
	packGrid.FillDirectionMaxCells = 1
	packGrid.Parent = packTiles
	table.insert(grids, packGrid)
	local earnLabel = label(strip, UDim2.new(1, -216, 1, -8), UDim2.fromOffset(216, 4), GOLD)
	earnLabel.TextScaled = false
	earnLabel.TextSize = 15
	earnLabel.TextWrapped = true
	earnLabel.Visible = false
	local readyButton = button(window, UDim2.fromOffset(200, 50), UDim2.new(0.5, -100, 1, -58), MINT)
	local cancelButton = button(window, UDim2.fromOffset(130, 50), UDim2.new(1, -138, 1, -58), CREAM)
	local countdownLabel = label(window, UDim2.fromOffset(180, 180), UDim2.new(0.5, -90, 0.5, -90), GOLD)
	countdownLabel.BackgroundTransparency = 0.15
	countdownLabel.BackgroundColor3 = NAVY
	corner(countdownLabel, 90)
	countdownLabel.TextStrokeColor3 = NAVY
	countdownLabel.TextStrokeTransparency = 0.2
	countdownLabel.Visible = false
	local countdownLimit = Instance.new("UITextSizeConstraint")
	countdownLimit.MaxTextSize = 130
	countdownLimit.Parent = countdownLabel

	-- One layout pass sizes tiles and columns for the screen the window really got.
	local function layout()
		local size = window.AbsoluteSize
		local tile = if size.Y < 430 or size.X < 700 then Config.tilePhone else Config.tilePc
		for _, grid in grids do
			grid.CellSize = UDim2.fromOffset(tile, tile)
		end
		local stripH = tile + 10
		strip.Position = UDim2.new(0, 8, 1, -62 - stripH)
		strip.Size = UDim2.new(1, -16, 0, stripH)
		for i, col in colFrames do
			col.Position = UDim2.new(if i == 1 then 0 else 0.5, 6, 0, 46)
			col.Size = UDim2.new(0.5, -12, 1, -46 - 62 - stripH - 4)
		end
	end

	local state: any = nil
	local candidate: Player? = nil
	local inviteEnds = 0
	local inviteTotal = Config.inviteSeconds
	local cardMode = "" -- "invite" | "sent" | ""
	local requestsOn = true
	local gotSettings = false
	local toastToken = 0
	local iCancelled = false -- so a partner cancel can say who did it
	local holdToken = 0

	local function showToast(text: string)
		toastToken += 1
		local token = toastToken
		toast.Text = text
		toast.Font = Language.font(text)
		toast.Visible = true
		task.spawn(function()
			task.wait(3.5)
			if alive and toastToken == token then
				toast.Visible = false
			end
		end)
	end

	-- Item names belong to Gwiazdki: Shared.Stars.Text(code, id). Read lazily and through
	-- pcall, so a missing Stars module only costs the pretty name, never the window. Only a
	-- success is cached: the folder may replicate after the first render.
	local starsText: any = nil
	local function itemName(info: any, id: string): string
		if starsText == nil then
			local folder = shared:FindFirstChild("Stars")
			local mod = folder and folder:FindFirstChild("Text")
			if mod ~= nil and mod:IsA("ModuleScript") then
				local ok, loaded = pcall(require, mod)
				if ok and type(loaded) == "function" then
					starsText = loaded
				end
			end
		end
		if starsText then
			local ok, name = pcall(starsText, Language.get(), id)
			if ok and type(name) == "string" and #name > 0 then
				return name
			end
		end
		local entry = info and info[id]
		local key = entry and entry.nameKey
		if type(key) == "string" then
			local text = Language.t(key)
			if text ~= key then
				return text
			end
		end
		return id
	end

	local function tileColor(id: string): Color3
		local sum = 0
		for i = 1, #id do
			sum += string.byte(id, i)
		end
		return TILE_COLORS[sum % #TILE_COLORS + 1]
	end

	local function makeTile(parent: Instance, id: string, count: number, info: any): TextButton
		local b = Instance.new("TextButton")
		b.BackgroundColor3 = tileColor(id)
		b.Text = ""
		b.AutoButtonColor = true
		b.Parent = parent
		corner(b, 12)
		local entry = info and info[id]
		if entry and type(entry.icon) == "string" and #entry.icon > 0 then
			local img = Instance.new("ImageLabel")
			img.Size = UDim2.fromScale(0.72, 0.55)
			img.Position = UDim2.fromScale(0.14, 0.02)
			img.BackgroundTransparency = 1
			img.Image = entry.icon
			img.Parent = b
		else
			local pic = label(b, UDim2.fromScale(1, 0.55), UDim2.fromScale(0, 0.02), Color3.new(1, 1, 1))
			pic.Text = ICONS[id] or "🎁"
			local picLimit = Instance.new("UITextSizeConstraint")
			picLimit.MaxTextSize = 40
			picLimit.Parent = pic
		end
		local name = label(b, UDim2.new(1, -6, 0.42, 0), UDim2.new(0, 3, 0.56, 0), Color3.new(1, 1, 1))
		name.Text = itemName(info, id)
		name.Font = Language.font(name.Text)
		name.TextScaled = false
		name.TextSize = 13
		name.TextWrapped = true
		name.TextStrokeColor3 = NAVY
		name.TextStrokeTransparency = 0.55
		if count > 1 then
			local amount = label(b, UDim2.fromOffset(38, 24), UDim2.new(1, -40, 0, 2), NAVY)
			amount.BackgroundTransparency = 0
			amount.BackgroundColor3 = CREAM
			corner(amount, 12)
			amount.Text = "×" .. count
			local amountLimit = Instance.new("UITextSizeConstraint")
			amountLimit.MaxTextSize = 16
			amountLimit.Parent = amount
		end
		return b
	end

	local function clearTiles(frame: Instance)
		for _, child in frame:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
	end

	local function sendOffer(offer: any)
		send("Trade", "offer", offer.stars, offer.items)
	end

	local function render()
		nearButton.Text = t("trade")
		acceptButton.Text = t("accept")
		declineButton.Text = t("decline")
		cancelButton.Text = t("cancel")
		requestsButton.Text = if requestsOn then t("requestsOn") else t("requestsOff")
		requestsButton.Font = Language.font(requestsButton.Text)
		cardToggle.Text = requestsButton.Text
		cardToggle.Font = requestsButton.Font
		earnLabel.Text = "⭐ " .. t("earnStars")
		earnLabel.Font = Language.font(earnLabel.Text)
		if state == nil then
			return
		end
		titleLabel.Text = string.format(t("tradeWith"), state.partnerName)
		titleLabel.Font = Language.font(titleLabel.Text)
		myHead.Text = t("myOffer")
		theirHead.Text = t("theirOffer")
		myStars.Text = `⭐ {state.mine.stars} / {state.myStars}`
		theirStars.Text = `⭐ {state.theirs.stars}`
		starValue.Text = `⭐ {state.mine.stars}`
		for badge, isReady in { [myBadge] = state.myReady, [theirBadge] = state.theirReady } do
			badge.BackgroundColor3 = if isReady then MINT else GRAY
			badge.Text = if isReady then "✔ " .. t("ready") else t("choosing")
			badge.Font = Language.font(badge.Text)
		end
		myEmpty.Text = t("emptyMine") .. "\n⬇"
		myEmpty.Font = Language.font(myEmpty.Text)
		myEmpty.Visible = next(state.mine.items) == nil
		theirEmpty.Text = t("emptyTheirs")
		theirEmpty.Font = Language.font(theirEmpty.Text)
		theirEmpty.Visible = next(state.theirs.items) == nil
		earnLabel.Visible = #state.backpack == 0 and state.myStars == 0
		clearTiles(myTiles)
		clearTiles(theirTiles)
		clearTiles(packTiles)
		local function draft(): any
			return { stars = state.mine.stars, items = table.clone(state.mine.items) }
		end
		-- tile connections die with their tile at the next render, so they are not tracked here
		for id, count in state.mine.items do
			local tile = makeTile(myTiles, id, count, state.info)
			tile.MouseButton1Click:Connect(function()
				local offer = draft()
				local left = (offer.items[id] or 0) - 1
				offer.items[id] = if left > 0 then left else nil
				sendOffer(offer)
			end)
		end
		for id, count in state.theirs.items do
			makeTile(theirTiles, id, count, state.info).Active = false
		end
		for _, entry in state.backpack do
			local id = entry.id
			local tile = makeTile(packTiles, id, entry.count, state.info)
			tile.MouseButton1Click:Connect(function()
				local offer = draft()
				offer.items[id] = math.min((offer.items[id] or 0) + 1, entry.count)
				sendOffer(offer)
			end)
		end
		readyButton.Text = t("ready")
		readyButton.BackgroundColor3 = if state.myReady then GOLD else MINT
		countdownLabel.Visible = state.phase == "countdown"
		if countdownLabel.Visible then
			countdownLabel.Text = tostring(state.countdown)
		end
	end

	local function hideAll()
		window.Visible = false
		card.Visible = false
		cardMode = ""
		state = nil
	end

	table.insert(
		connections,
		nearButton.MouseButton1Click:Connect(function()
			if candidate ~= nil then
				send("Trade", "request", candidate.UserId)
			end
		end)
	)
	table.insert(
		connections,
		acceptButton.MouseButton1Click:Connect(function()
			if cardMode == "invite" then
				send("Trade", "respond", true)
				card.Visible = false
				cardMode = ""
			end
		end)
	)
	table.insert(
		connections,
		declineButton.MouseButton1Click:Connect(function()
			if cardMode == "invite" then
				send("Trade", "respond", false)
			elseif cardMode == "sent" then
				send("Trade", "cancel")
			end
			card.Visible = false
			cardMode = ""
		end)
	)
	table.insert(
		connections,
		cardToggle.MouseButton1Click:Connect(function()
			send("Trade", "setRequests", not requestsOn)
		end)
	)
	table.insert(
		connections,
		closeButton.MouseButton1Click:Connect(function()
			iCancelled = true
			send("Trade", "cancel")
		end)
	)
	table.insert(
		connections,
		cancelButton.MouseButton1Click:Connect(function()
			iCancelled = true
			send("Trade", "cancel")
		end)
	)
	table.insert(
		connections,
		requestsButton.MouseButton1Click:Connect(function()
			send("Trade", "setRequests", not requestsOn)
		end)
	)
	table.insert(
		connections,
		readyButton.MouseButton1Click:Connect(function()
			if state ~= nil then
				send("Trade", "ready", not state.myReady)
			end
		end)
	)
	-- Hold - or +: one step at once, then repeats that grow (1, then 5, then 10).
	local function hold(b: TextButton, sign: number)
		table.insert(
			connections,
			b.MouseButton1Down:Connect(function()
				holdToken += 1
				local token = holdToken
				task.spawn(function()
					local repeats = 0
					while alive and holdToken == token and state ~= nil do
						local step = if repeats < 4 then 1 elseif repeats < 9 then 5 else 10
						local offer = { stars = state.mine.stars, items = table.clone(state.mine.items) }
						offer.stars = math.clamp(offer.stars + sign * step, 0, math.min(state.myStars, Config.maxStars))
						sendOffer(offer)
						repeats += 1
						task.wait(if repeats == 1 then Config.holdDelay else Config.holdStep)
					end
				end)
			end)
		)
		local function stop()
			holdToken += 1
		end
		table.insert(connections, b.MouseButton1Up:Connect(stop))
		table.insert(connections, b.MouseLeave:Connect(stop))
	end
	hold(minusButton, -1)
	hold(plusButton, 1)
	table.insert(connections, window:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
	table.insert(
		connections,
		Language.changed:Connect(function()
			render()
		end)
	)

	on("Trade", function(kind: any, data: any)
		if type(kind) ~= "string" or type(data) ~= "table" then
			return
		end
		if kind == "invite" then
			cardMode = "invite"
			pcall(function()
				require(script.Parent.Fx).invite()
			end)
			cardTitle.Text = string.format(t("invite"), tostring(data.name))
			cardTitle.Font = Language.font(cardTitle.Text)
			acceptButton.Visible = true
			declineButton.Text = t("decline")
			inviteTotal = if type(data.seconds) == "number" and data.seconds > 0
				then data.seconds
				else Config.inviteSeconds
			inviteEnds = os.clock() + inviteTotal
			card.Visible = true
		elseif kind == "invited" then
			cardMode = "sent"
			cardTitle.Text = string.format(t("waiting"), tostring(data.name))
			cardTitle.Font = Language.font(cardTitle.Text)
			acceptButton.Visible = false
			declineButton.Text = t("cancel")
			inviteTotal = if type(data.seconds) == "number" and data.seconds > 0
				then data.seconds
				else Config.inviteSeconds
			inviteEnds = os.clock() + inviteTotal
			card.Visible = true
		elseif kind == "inviteGone" then
			card.Visible = false
			cardMode = ""
		elseif kind == "state" then
			card.Visible = false
			cardMode = ""
			iCancelled = false
			local opening = not window.Visible
			state = data
			window.Visible = true
			layout()
			render()
			if opening then
				send("Trade", "sync") -- the requests toggle may have changed in Options meanwhile
			end
		elseif kind == "done" then
			hideAll()
			showToast("🎉 " .. t("done"))
			-- A short party through the shared Fx/Juice, no screen flashes.
			pcall(function()
				local fx = require(script.Parent.Fx)
				fx.tradeDone()
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root ~= nil and root:IsA("BasePart") then
					fx.stage.confetti(root.Position + Vector3.new(0, 3, 0), 40, 14, TILE_COLORS)
				end
				require(script.Parent.Juice).banner(t("done"), GOLD)
			end)
		elseif kind == "closed" then
			local key = data.key
			if key == "reasonCancel" and not iCancelled then
				key = "partnerCancelled"
			end
			hideAll()
			if type(key) == "string" then
				showToast(t(key))
			end
		elseif kind == "note" then
			if type(data.key) == "string" then
				showToast(t(data.key))
			end
		elseif kind == "settings" then
			gotSettings = true
			requestsOn = data.requests ~= false
			render()
		end
	end)

	-- Tapping another player's character picks them as the trade candidate.
	table.insert(
		connections,
		UserInput.InputEnded:Connect(function(input: InputObject, processed: boolean)
			if processed or window.Visible then
				return
			end
			if
				input.UserInputType ~= Enum.UserInputType.MouseButton1
				and input.UserInputType ~= Enum.UserInputType.Touch
			then
				return
			end
			local camera = workspace.CurrentCamera
			if camera == nil then
				return
			end
			local chars: { Instance } = {}
			for _, other in Players:GetPlayers() do
				if other ~= player and other.Character ~= nil then
					table.insert(chars, other.Character)
				end
			end
			if #chars == 0 then
				return
			end
			local ray = camera:ViewportPointToRay(input.Position.X, input.Position.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = chars
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
			if hit ~= nil then
				local who = Players:GetPlayerFromCharacter(hit.Instance:FindFirstAncestorOfClass("Model"))
				if who ~= nil and who ~= player then
					candidate = who
				end
			end
		end)
	)

	local function myRoot(): BasePart?
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		return if root ~= nil and root:IsA("BasePart") then root else nil
	end

	-- Four checks a second: the nearby-player button and the invitation timer bar.
	task.spawn(function()
		while alive do
			task.wait(0.25)
			if not alive then
				return
			end
			if card.Visible and cardMode ~= "" then
				local left = math.clamp((inviteEnds - os.clock()) / inviteTotal, 0, 1)
				cardBar.Size = UDim2.fromScale(left, 1)
				if left <= 0 then
					card.Visible = false
					cardMode = ""
				end
			end
			if window.Visible or card.Visible then
				nearButton.Visible = false
				continue
			end
			local root = myRoot()
			local best: Player? = nil
			local bestDist = Config.requestRadius
			if root ~= nil then
				-- keep a tapped candidate while still in range, otherwise take the nearest player
				local pool = Players:GetPlayers()
				for _, other in pool do
					if other == player then
						continue
					end
					local char = other.Character
					local otherRoot = char and char:FindFirstChild("HumanoidRootPart")
					if otherRoot ~= nil and otherRoot:IsA("BasePart") then
						local dist = (otherRoot.Position - root.Position).Magnitude
						if other == candidate and dist <= Config.requestRadius then
							best = candidate
							bestDist = dist
							break
						elseif dist < bestDist then
							best = other
							bestDist = dist
						end
					end
				end
			end
			candidate = best
			nearButton.Visible = best ~= nil
			if best ~= nil then
				nearButton.Text = `{t("trade")}: {best.DisplayName}`
				nearButton.Font = Language.font(nearButton.Text)
			end
		end
	end)

	-- The remote may appear a moment after this module starts: ask until the server answers.
	task.spawn(function()
		for _ = 1, 20 do
			if not alive or gotSettings then
				return
			end
			send("Trade", "sync")
			task.wait(1)
		end
	end)

	render()
	return function()
		alive = false
		for _, connection in connections do
			connection:Disconnect()
		end
		gui:Destroy()
	end
end

return Trade
