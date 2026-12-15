--!strict
-- Golden Recipes panel: a tree of permanent upgrades. Wiring is described in docs/PRZEPISY.md.
local Tween = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Recipes = require(shared:WaitForChild("Recipes"))
local config: Recipes.Config = require(shared:WaitForChild("Recipes"):WaitForChild("Config")) :: any
local A = require(script.Parent:WaitForChild("Ui"):WaitForChild("Art"))
local Icons = require(script.Icons)
local Advice = require(script.Parent:WaitForChild("Rebirth"):WaitForChild("Advice"))
local texts = require(script.Text)
local Language = require(script.Parent:WaitForChild("Language"))
local ink, cream, pink, mint, purple, gold, white = A.ink, A.cream, A.pink, A.mint, A.purple, A.gold, A.white
local box = A.box
local RecipeUi = {}
local BRANCH_COLORS: { [string]: Color3 } = { build = purple, earn = pink, bonus = mint }
local MIN_BUTTON = 44

export type Actions = { buy: (string) -> (), refund: () -> (), click: (() -> ())? }
export type Handle = {
	open: () -> (),
	recommended: () -> string?,
	close: () -> (),
	toggle: () -> (),
	isOpen: () -> boolean,
	set: (state: Recipes.State, now: number, refund: { open: boolean, free: number }?) -> (),
	setLanguage: (language: string) -> (),
	destroy: () -> (),
}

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
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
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
	c.MinTextSize = 12
	c.Parent = l
	l.Parent = p
	return l
end

local function button(
	p: Instance,
	name: string,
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
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, math.max(h, MIN_BUTTON))
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	A.round(b, 15)
	A.paint(b)
	A.stroke(b, ink, 2)
	if click then
		b.Activated:Connect(click)
		b.MouseEnter:Connect(function()
			Tween:Create(b, TweenInfo.new(0.16), { BackgroundColor3 = color:Lerp(white, 0.27) }):Play()
		end)
		b.MouseLeave:Connect(function()
			Tween:Create(b, TweenInfo.new(0.16), { BackgroundColor3 = color }):Play()
		end)
	else
		b.Selectable = false
		b.Active = false
	end
	b.Parent = p
	return b
end

local function shownText(template: string, value: number, unit: string): string
	return (string.format(template, tostring(value) .. unit))
end

function RecipeUi.mount(playerGui: PlayerGui, actions: Actions): Handle
	local gui = Instance.new("ScreenGui")
	gui.Name = "RecipeUI"
	gui.DisplayOrder = 22
	gui.AutoLocalize = false
	gui.ResetOnSpawn = false
	gui.Enabled = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	local root = box(gui, "Safe", 0, 0, 0, 0, nil)
	root.Size = UDim2.fromScale(1, 1)
	local dim = box(root, "Dim", 0, 0, 0, 0, ink)
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundTransparency = 0.38
	dim.Active = true

	local lang = Language.get()
	local state: Recipes.State = Recipes.new()
	local now = 0
	local isOpen = false
	local recommended: string? = nil
	local showFirst = false -- the next build scrolls to the recommended card
	local recommendedY = 0
	local refundOpen, refundFree, confirming = true, 0, false
	local panel: Frame? = nil
	local scroll = Vector2.zero
	local connections: { RBXScriptConnection } = {}
	local sizeWatch: RBXScriptConnection? = nil

	local function t(key: string): string
		return ((texts :: any)[lang] or (texts :: any).en)[key] or key
	end
	local function pick(names: any): string
		return names[lang] or names.en
	end
	local function click()
		if actions.click then
			actions.click()
		end
	end

	local function drawCard(list: Instance, u: Recipes.Upgrade, x: number, y: number, w: number): number
		local level = Recipes.level(state, u.id)
		local maxLevel = #u.costs
		local cost = Recipes.cost(config, state, u.id)
		local free = Recipes.available(config, state)
		local wide = w >= 330
		local h = if wide then 92 else 152
		local first = u.id == recommended
		local lift = if first then 24 else 0 -- room for the "Buy first" strip
		local frame = box(list, u.id, x, y, w, h + lift, if first then cream:Lerp(gold, 0.35) else white, 16)
		A.stroke(frame, if first then gold else ink, if first then 4 else 2)
		local card = frame
		if first then
			local strip = box(frame, "First", 10, 4, math.min(w - 20, 190), 20, gold, 10)
			A.stroke(strip, ink, 1.5)
			Icons.star(strip, 4, 1, 18)
			label(strip, t("first"), 24, 1, math.min(w - 20, 190) - 28, 18, 15, ink)
			card = box(frame, "Body", 0, lift, w, h, nil)
			recommendedY = y
		end
		local badge = box(card, "Badge", 8, 8, 48, 48, cream, 14)
		Icons.draw(badge, u.id, 4, 4, 40)
		local value = u.shown[math.min(level + 1, maxLevel)]
		local info = shownText(pick(u.info), value, u.unit)
		local py
		if wide then
			local textWidth = w - 64 - 132
			label(card, pick(u.name), 62, 5, textWidth, 24, 19, ink, true)
			label(card, info, 62, 30, textWidth, 36, 15, A.dark, true)
			py = h - 20
		else
			label(card, pick(u.name), 62, 8, w - 70, 44, 19, ink, true)
			label(card, info, 10, 60, w - 20, 36, 14, A.dark, true)
			py = h - 34
		end
		local px = if wide then 62 else 10
		for i = 1, maxLevel do
			local pip = box(card, "Pip", px + (i - 1) * 16, py, 12, 12, if i <= level then gold else A.pastel, 6)
			A.stroke(pip, ink, 1.5)
		end
		local levelText = label(
			card,
			string.format(t("level"), level, maxLevel),
			px + 4 + maxLevel * 16,
			py - 3,
			if wide then 70 else math.max(40, w - 124 - px - maxLevel * 16 - 8),
			18,
			14,
			A.dark,
			true
		)
		levelText.TextTransparency = 0.1
		local bx, by, bw = w - 124, (h - 44) / 2, 116
		if not wide then
			bx, by, bw = w - 124, h - 52, 116
		end
		local affordable = cost ~= nil and cost <= free
		local buy = button(
			card,
			"Buy",
			bx,
			by,
			bw,
			MIN_BUTTON,
			if affordable then mint else A.pastel,
			if affordable
				then function()
					click()
					actions.buy(u.id)
				end
				else nil
		)
		if cost then
			Icons.star(buy, 6, 9, 26)
			label(buy, string.format("%s %d", t("buy"), cost), 34, 4, bw - 40, 36, 19, ink)
		else
			label(buy, t("max"), 4, 4, bw - 8, 36, 20, A.dark)
		end
		return h + lift
	end

	local function build()
		local old = panel
		if old then
			old:Destroy()
			panel = nil
		end
		for _, c in connections do
			c:Disconnect()
		end
		table.clear(connections)
		local size = root.AbsoluteSize
		local width, height = size.X, size.Y
		if width < 50 or height < 50 then
			return
		end
		local tall = height > width
		local compact = height < 420 and not tall
		local pw = math.floor(math.min(width - 24, 720))
		local ph = math.floor(math.min(height - 18, if tall then 760 else 520))
		local frame = box(root, "Panel", width / 2, height / 2, pw, ph, cream, 24)
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		A.stroke(frame, ink, 4)
		panel = frame
		local head = box(frame, "Header", 0, 0, pw, 58, purple, 22)
		A.paint(head)
		Icons.star(head, 10, 9, 40)
		local free = Recipes.available(config, state)
		local right = pw - 52
		local close = button(head, "Close", pw - 52, 7, 44, 44, pink, function()
			click()
			isOpen = false
			gui.Enabled = false
		end)
		A.icon(close, "close", 4, 4, 36)
		local counter = box(head, "Counter", right - 110, 9, 104, 40, ink, 20)
		Icons.star(counter, 6, 7, 26)
		label(counter, tostring(free), 36, 2, 64, 24, 24, white, false)
		label(counter, t("spare"), 36, 22, 64, 15, 12, A.pastel, false)
		right -= 118
		local spent = Recipes.spent(config, state)
		local dayFree = Recipes.canReset(config, state, now)
		-- the server refunds only before the first purchase after a rebirth
		local canRefund = dayFree and refundOpen
		local refundCaption = if canRefund
			then (if confirming then "refundConfirm" else "refund")
			elseif dayFree then "refundLocked"
			elseif spent > 0 then "refundDone"
			else "refundNone"
		local function refundButton(parent: Instance, x: number, y: number, w: number)
			local b = button(
				parent,
				"Refund",
				x,
				y,
				w,
				MIN_BUTTON,
				if canRefund then gold else A.pastel,
				if canRefund
					then function()
						click()
						if refundFree > 0 and not confirming then
							confirming = true
							build()
							return
						end
						confirming = false
						actions.refund()
					end
					else nil
			)
			label(b, t(refundCaption), 6, 4, w - 12, 36, 18, ink)
		end
		local titleWidth = right - 66
		if compact then
			titleWidth -= 170
			refundButton(head, right - 170, 7, 164)
		end
		label(head, t("title"), 62, 5, math.max(titleWidth, 80), 46, 29, white, true)
		local top = 66
		if not compact then
			local narrow = pw < 500
			refundButton(frame, 14, 66, if narrow then pw - 28 else 190)
			local g = state.granted
			local m = config.mastery
			local pct = math.floor(math.min(m.cap, m.perRebirth * math.max(0, g - m.after)) * 100 + 0.5)
			local masteryText = if pct > 0
				then string.format(t("mastery"), pct)
				else string.format(t("masteryLocked"), m.after + 1)
			if narrow then
				label(frame, t("refundHint"), 14, 114, pw - 28, 20, 14, A.dark, true)
				label(frame, masteryText, 14, 136, pw - 28, 20, 14, A.dark, true)
				top = 162
			else
				label(frame, t("refundHint"), 214, 64, pw - 228, 24, 16, A.dark, true)
				label(frame, masteryText, 214, 88, pw - 228, 22, 15, A.dark, true)
				top = 116
			end
		end
		local hintHeight = if state.granted == 0 then 34 else 0
		local bw, bh = pw - 28, ph - top - 12 - hintHeight
		local list = Instance.new("ScrollingFrame")
		list.Name = "Tree"
		list.Position = UDim2.fromOffset(14, top)
		list.Size = UDim2.fromOffset(bw, bh)
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.ScrollingDirection = Enum.ScrollingDirection.Y
		list.ScrollBarThickness = 10
		list.ScrollBarImageColor3 = purple
		list.AutomaticCanvasSize = Enum.AutomaticSize.None
		list.Parent = frame
		local usable = bw - 14
		local cols = 1
		local gap = 10
		local cw = math.floor((usable - gap * (cols - 1)) / cols)
		local bottom = 0
		local ytop = 0
		for index, branch in config.branches do
			local color = BRANCH_COLORS[branch.id] or purple
			local bx = if cols == 3 then (index - 1) * (cw + gap) else 0
			local y = if cols == 3 then 0 else ytop
			local pill = box(list, "Branch", bx, y, cw, 40, color, 20)
			A.stroke(pill, ink, 2)
			label(pill, pick(branch.name), 10, 3, cw - 20, 34, 22, if color == purple then white else ink)
			local stemTop = y + 36
			y += 48
			local cardX, cardW = bx + 30, cw - 30
			for _, u in config.upgrades do
				if u.branch ~= branch.id then
					continue
				end
				local h = drawCard(list, u, cardX, y, cardW)
				local stub = box(list, "Stub", bx + 14, y + h / 2 - 3, 18, 6, color)
				stub.ZIndex = 0
				local node = box(list, "Node", bx + 6, y + h / 2 - 9, 18, 18, color, 9)
				A.stroke(node, ink, 2)
				y += h + 8
			end
			local stem = box(list, "Stem", bx + 12, stemTop, 6, y - stemTop - 14, color)
			stem.ZIndex = 0
			bottom = math.max(bottom, y)
			ytop = y + 6
		end
		list.CanvasSize = UDim2.fromOffset(0, bottom + 4)
		if showFirst and recommended then
			showFirst = false
			scroll = Vector2.new(0, math.max(0, math.min(recommendedY - 56, bottom + 4 - bh)))
		end
		list.CanvasPosition = scroll
		table.insert(
			connections,
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				scroll = list.CanvasPosition
			end)
		)
		if state.granted == 0 then
			local hint = label(frame, t("empty"), 14, ph - 12 - hintHeight, pw - 28, 30, 15, A.dark)
			hint.Name = "Empty"
		end
	end

	sizeWatch = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if isOpen then
			build()
		end
	end)
	local handle = {} :: Handle
	function handle.recommended(): string?
		return recommended
	end
	function handle.open()
		isOpen = true
		showFirst = recommended ~= nil
		gui.Enabled = true
		if root.AbsoluteSize.X < 50 then
			-- The layout of a freshly enabled gui is not ready yet; the size signal builds the panel then.
			return
		end
		build()
	end
	function handle.close()
		confirming = false
		isOpen = false
		gui.Enabled = false
	end
	function handle.toggle()
		if isOpen then
			handle.close()
		else
			handle.open()
		end
	end
	function handle.isOpen()
		return isOpen
	end
	-- refund: the server's answer whether a refund works now and how many free starter purchases it would undo.
	function handle.set(newState: Recipes.State, time: number, refund: { open: boolean, free: number }?)
		state, now = newState, time
		recommended = Advice.pick(function(id: string)
			return Recipes.cost(config, state, id)
		end, Recipes.available(config, state))
		refundOpen = if refund then refund.open else true
		refundFree = if refund then refund.free else 0
		confirming = false
		if isOpen then
			build()
		end
	end
	-- Kept for old callers: the language now comes from Language.luau and follows its changes by itself.
	function handle.setLanguage(_language: string) end
	local languageWatch = Language.changed:Connect(function(code: string)
		lang = code
		if isOpen then
			build()
		end
	end)
	function handle.destroy()
		for _, c in connections do
			c:Disconnect()
		end
		languageWatch:Disconnect()
		if sizeWatch then
			sizeWatch:Disconnect()
		end
		gui:Destroy()
	end
	return handle
end
return RecipeUi
