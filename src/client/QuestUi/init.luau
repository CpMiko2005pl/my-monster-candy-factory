--!strict
-- Daily quests and gift codes. Mount once, then call setQuests with the server's snapshot (docs/ZADANIA.md).
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Text = require(shared:WaitForChild("Quests"):WaitForChild("Text"))
local short = require(shared:WaitForChild("Format"))
local A = require(script.Parent:WaitForChild("Ui"):WaitForChild("Art"))
local Language = require(script.Parent:WaitForChild("Language"))
local box = A.box
local ink, cream, pink, mint, purple, gold, white = A.ink, A.cream, A.pink, A.mint, A.purple, A.gold, A.white
local offset = UDim2.fromOffset
local QuestUi = {}
export type Actions = { click: () -> (), claim: (number) -> (), redeem: (string) -> () }
export type Row = {
	id: string,
	event: string,
	unit: string,
	goal: number,
	progress: number,
	minutes: number,
	reward: number,
	done: boolean,
	claimed: boolean,
}
export type View = { resetIn: number, rows: { Row } }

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
	else
		b.Selectable = false
		b.Active = false
	end
	b.Parent = p
	return b
end

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 3600 then
		return string.format("%dh %02dm", seconds // 3600, seconds % 3600 // 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function QuestUi.mount(playerGui: PlayerGui, actions: Actions)
	local function t(key: string): string
		local texts = Text[Language.get()] or Text.en
		return texts[key] or Text.en[key] or key
	end
	-- The launcher sits under the Ui layers, so its dim backdrop and panels cover it.
	local launcherGui = Instance.new("ScreenGui")
	launcherGui.Name = "QuestLauncher"
	launcherGui.DisplayOrder = 18
	launcherGui.ResetOnSpawn = false
	launcherGui.AutoLocalize = false
	launcherGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	launcherGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	launcherGui.Parent = playerGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "QuestUI"
	gui.DisplayOrder = 30
	gui.ResetOnSpawn = false
	gui.AutoLocalize = false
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
	local launchRoot = box(launcherGui, "Safe", 0, 0, 0, 0, nil)
	launchRoot.Size = UDim2.fromScale(1, 1)

	local view: View = { resetIn = 0, rows = {} }
	local arrived = os.clock()
	local pending: { [number]: boolean } = {}
	local message, messageColor = "", ink
	local typed = ""
	local ready = true
	local opened = false
	local width, height = 0, 0
	local timerLabel: TextLabel? = nil
	local messageLabel: TextLabel? = nil
	local alive = true

	local toggle: () -> ()
	local closePanel: () -> ()
	local launcher = button(launchRoot, "Quests", "", 0, 0, 56, 56, gold, nil)
	launcher.Active = true
	launcher.Selectable = true
	launcher.Activated:Connect(function()
		actions.click()
		toggle()
	end)
	-- a clipboard: board, clip and three ticked lines
	local pad = box(launcher, "Pad", 13, 11, 30, 36, white, 5)
	A.stroke(pad, ink, 2)
	box(pad, "Clip", 8, -5, 14, 8, purple, 3)
	for i = 0, 2 do
		box(pad, "Tick", 5, 8 + i * 9, 5, 5, mint, 2)
		box(pad, "Line", 13, 9 + i * 9, 12, 3, ink, 2)
	end
	local badge = box(launcher, "Badge", 34, -6, 26, 26, pink, 13)
	A.stroke(badge, ink, 2)
	local badgeText = label(badge, "", 2, 1, 22, 22, 16, white)

	local function unclaimed(): number
		local n = 0
		for i, row in view.rows do
			if row.done and not row.claimed and not pending[i] then
				n += 1
			end
		end
		return n
	end

	local function progressText(row: Row, value: number): string
		if row.unit == "seconds" then
			return clock(value) .. " / " .. clock(row.goal)
		end
		return string.format("%d / %d", math.floor(value), row.goal)
	end

	local function title(row: Row): string
		local key = if row.event == "discover" then (if row.goal > 1 then "discover_l" else "discover_s") else row.event
		local text = t(key)
		text = text:gsub("{n}", short(row.goal))
		text = text:gsub("{m}", tostring(math.floor(row.goal / 60 + 0.5)))
		return text
	end

	local function minutesText(minutes: number): string
		return string.format(
			t("reward"),
			if minutes % 1 == 0 then tostring(minutes) else string.format("%.1f", minutes)
		)
	end

	local function refreshBadge()
		local n = unclaimed()
		badge.Visible = n > 0
		badgeText.Text = tostring(n)
	end

	local build: () -> ()
	local function setMessage(text: string, color: Color3)
		message, messageColor = text, color
		if messageLabel then
			messageLabel.Text = text
			messageLabel.TextColor3 = color
		end
	end

	local function drawRow(parent: Instance, i: number, row: Row, y: number, w: number, h: number)
		local frame = box(parent, "Quest" .. i, 0, y, w, h, white, 16)
		A.stroke(frame, if row.claimed then A.pastel else purple, 2)
		local bw = 108
		local tw = w - bw - 24
		label(frame, title(row), 12, 4, tw, 26, 20, ink, true)
		local track = box(frame, "Track", 12, 33, tw, 18, A.pastel, 9)
		A.stroke(track, ink, 2)
		local fraction = if row.goal > 0 then math.clamp(row.progress / row.goal, 0, 1) else 0
		if fraction > 0 then
			local fill = box(track, "Fill", 0, 0, 0, 18, if row.done then gold else mint, 9)
			fill.Size = UDim2.fromScale(fraction, 1)
		end
		label(track, progressText(row, row.progress), 4, 0, tw - 8, 18, 14, ink)
		local reward = minutesText(row.minutes)
		if row.done and row.reward > 0 then
			reward ..= "  (" .. string.format(t("rewardCoins"), short(row.reward)) .. ")"
		end
		label(frame, reward, 12, 54, tw, 16, 15, A.dark, true)
		local caption = if row.claimed or pending[i] then t("claimed") elseif row.done then t("claim") else ""
		local action: (() -> ())? = nil
		if row.done and not row.claimed and not pending[i] then
			action = function()
				pending[i] = true
				refreshBadge()
				build()
				actions.claim(i)
			end
		end
		if row.done then
			button(frame, "Claim", caption, w - bw - 8, (h - 44) / 2, bw, 44, if action then mint else A.pastel, action)
		end
	end

	build = function()
		for _, child in root:GetChildren() do
			if child ~= dim then
				child:Destroy()
			end
		end
		timerLabel, messageLabel = nil, nil
		if width < 240 or height < 220 then
			return
		end
		local pw = math.floor(math.min(width - 24, 460))
		local ph = math.floor(math.min(height - 18, 470))
		local panel = box(root, "Panel", width / 2, height / 2, pw, ph, cream, 24)
		panel.AnchorPoint = Vector2.new(0.5, 0.5)
		A.stroke(panel, ink, 4)
		local head = box(panel, "Header", 0, 0, pw, 58, purple, 22)
		A.paint(head)
		label(head, t("quests"), 14, 5, pw - 80, 46, 29, white, true)
		local close = button(head, "Close", "", pw - 52, 7, 44, 44, pink, function()
			closePanel()
		end)
		label(close, "X", 4, 4, 36, 36, 30, ink)
		local w, h = pw - 28, ph - 70
		local body = Instance.new("ScrollingFrame")
		body.Name = "Body"
		body.Position = offset(14, 64)
		body.Size = offset(w, h)
		body.BackgroundTransparency = 1
		body.BorderSizePixel = 0
		body.ScrollBarThickness = 8
		body.ScrollBarImageColor3 = purple
		body.ScrollingDirection = Enum.ScrollingDirection.Y
		body.Parent = panel
		local cw = w - 12
		local rowH = 76
		local y = 0
		for i, row in view.rows do
			drawRow(body, i, row, y, cw, rowH)
			y += rowH + 8
		end
		timerLabel = label(
			body,
			string.format(t("resets"), clock(view.resetIn - (os.clock() - arrived))),
			0,
			y,
			cw,
			22,
			17,
			A.dark
		)
		y += 28
		label(body, t("codeTitle"), 0, y, cw, 22, 19, ink, true)
		y += 26
		local inputFrame = box(body, "CodeBox", 0, y, cw - 122, 44, white, 15)
		A.stroke(inputFrame, ink, 2)
		local input = Instance.new("TextBox")
		input.Name = "Code"
		input.BackgroundTransparency = 1
		input.Position = offset(10, 0)
		input.Size = offset(cw - 142, 44)
		input.Font = Enum.Font.BuilderSansBold
		input.TextSize = 20
		input.TextColor3 = ink
		input.PlaceholderText = t("codeHint")
		input.PlaceholderColor3 = A.dark
		input.TextXAlignment = Enum.TextXAlignment.Left
		input.ClearTextOnFocus = false
		input.MaxVisibleGraphemes = 24
		input.Text = typed
		input.Parent = inputFrame
		input:GetPropertyChangedSignal("Text"):Connect(function()
			if #input.Text > 24 then
				input.Text = string.sub(input.Text, 1, 24)
			end
			typed = input.Text
		end)
		local function submit()
			if not ready or typed == "" then
				return
			end
			ready = false
			actions.click()
			actions.redeem(typed)
			task.delay(1.2, function()
				ready = true
			end)
		end
		input.FocusLost:Connect(function(enter)
			if enter then
				submit()
			end
		end)
		button(body, "Redeem", t("redeem"), cw - 114, y, 114, 44, mint, submit)
		y += 50
		messageLabel = label(body, message, 0, y, cw, 22, 17, messageColor, true)
		y += 26
		body.CanvasSize = offset(0, y)
	end

	local function place()
		local w = launchRoot.AbsoluteSize.X
		launcher.Position = offset(w - 66, if w < 530 then 138 else 72)
	end
	local function layout()
		width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if opened then
			build()
		end
	end
	launchRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	closePanel = function()
		opened = false
		gui.Enabled = false
	end
	toggle = function()
		if opened then
			closePanel()
			return
		end
		opened = true
		message = ""
		gui.Enabled = true
		layout()
	end

	task.spawn(function()
		while alive do
			task.wait(1)
			if timerLabel and timerLabel.Parent then
				timerLabel.Text = string.format(t("resets"), clock(view.resetIn - (os.clock() - arrived)))
			end
		end
	end)
	place()

	local handle = {}
	function handle.setQuests(next: View)
		view = next
		arrived = os.clock()
		table.clear(pending)
		refreshBadge()
		if opened then
			build()
		end
	end
	-- reason: "ok", "invalid_format", "unknown", "expired", "used" or "locked"; coins only for "ok"
	function handle.setCodeResult(reason: string, coins: number)
		ready = true
		if reason == "ok" then
			typed = ""
			setMessage(string.format(t("ok"), short(coins)), mint:Lerp(ink, 0.45))
		else
			setMessage(t(reason), pink:Lerp(ink, 0.35))
		end
		if opened then
			build()
		end
	end
	function handle.open()
		if not opened then
			toggle()
		end
	end
	function handle.close()
		closePanel()
	end
	function handle.toggle()
		toggle()
	end
	function handle.setLauncherVisible(visible: boolean)
		launcherGui.Enabled = visible
	end
	local languageLink = Language.changed:Connect(function()
		message = ""
		if opened then
			build()
		end
	end)
	function handle.destroy()
		alive = false
		languageLink:Disconnect()
		gui:Destroy()
		launcherGui:Destroy()
	end
	refreshBadge()
	return handle
end
return QuestUi
