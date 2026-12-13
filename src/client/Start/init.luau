--!strict
-- Loading screen: full-screen title, a monster chewing a candy, one bar. See docs/START.md.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Language = require(script.Parent:WaitForChild("Language"))

export type Handle = {
	ready: () -> (),
	destroy: () -> (),
}

local NAVY = Color3.fromHex("2A2350")
local PURPLE = Color3.fromHex("965AEB")
local PINK = Color3.fromHex("FF6FB5")
local MINT = Color3.fromHex("5FE3B4")
local CREAM = Color3.fromHex("FFF1DC")
local BAR_BG = Color3.fromHex("3A2F6B")
local MIN_SECONDS = 1
local MAX_SECONDS = 12
local FADE_SECONDS = 0.6

local function corner(parent: Instance, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = parent
end

local function frame(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	color: Color3,
	zIndex: number?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = position
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = zIndex or 1
	f.Parent = parent
	return f
end

local function circle(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	color: Color3,
	zIndex: number
): Frame
	local f = frame(parent, name, size, position, color, zIndex)
	corner(f, 0.5)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.Parent = f
	return f
end

local function label(
	parent: Instance,
	name: string,
	size: UDim2,
	text: string,
	color: Color3,
	maxText: number
): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Size = size
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.Font = Language.font(text)
	t.TextScaled = true
	t.TextWrapped = true
	t.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxText
	limit.MinTextSize = 12
	limit.Parent = t
	return t
end

local function show(playerGui: PlayerGui): Handle
	local gui = Instance.new("ScreenGui")
	gui.Name = "StartGui"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local root = Instance.new("CanvasGroup")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.GroupTransparency = 0
	root.Parent = gui
	-- Gradient lives on a background frame: on the CanvasGroup itself it would tint every child.
	local bg = frame(root, "Bg", UDim2.fromScale(1, 1), UDim2.new(), NAVY, 0)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(PURPLE, NAVY)
	gradient.Rotation = 90
	gradient.Parent = bg

	for i, spot in { { 0.06, 0.12, PINK }, { 0.88, 0.18, MINT }, { 0.12, 0.82, MINT }, { 0.9, 0.78, PINK } } do
		local dot = circle(
			root,
			"Decor" .. i,
			UDim2.fromScale(0.045, 0.045),
			UDim2.fromScale(spot[1] :: number, spot[2] :: number),
			spot[3] :: Color3,
			1
		)
		dot.BackgroundTransparency = 0.45
	end

	local column = frame(root, "Column", UDim2.fromScale(0.92, 0.92), UDim2.fromScale(0.5, 0.5), CREAM, 2)
	column.AnchorPoint = Vector2.new(0.5, 0.5)
	column.BackgroundTransparency = 1
	local columnSize = Instance.new("UISizeConstraint")
	columnSize.MaxSize = Vector2.new(560, 620)
	columnSize.MinSize = Vector2.new(240, 280)
	columnSize.Parent = column
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 14)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = column

	local title = label(column, "Title", UDim2.new(1, 0, 0, 104), "My Monster Candy Factory", CREAM, 44)
	title.LayoutOrder = 1

	local monster = frame(column, "Monster", UDim2.fromScale(0.62, 0.42), UDim2.new(), CREAM, 2)
	monster.BackgroundTransparency = 1
	monster.LayoutOrder = 2
	local monsterRatio = Instance.new("UIAspectRatioConstraint")
	monsterRatio.AspectRatio = 1.15
	monsterRatio.Parent = monster
	local monsterSize = Instance.new("UISizeConstraint")
	monsterSize.MaxSize = Vector2.new(300, 260)
	monsterSize.MinSize = Vector2.new(150, 130)
	monsterSize.Parent = monster

	for _, side in { -1, 1 } do
		local horn = frame(
			monster,
			"Horn",
			UDim2.fromScale(0.15, 0.24),
			UDim2.fromScale(if side < 0 then 0.2 else 0.65, 0.0),
			MINT,
			1
		)
		horn.Rotation = side * 18
		corner(horn, 0.4)
	end
	circle(monster, "Body", UDim2.fromScale(0.72, 0.72), UDim2.fromScale(0.14, 0.16), PINK, 2)
	circle(monster, "Belly", UDim2.fromScale(0.32, 0.32), UDim2.fromScale(0.34, 0.62), CREAM, 3)
	for _, x in { 0.3, 0.56 } do
		local eye = circle(monster, "Eye", UDim2.fromScale(0.17, 0.17), UDim2.fromScale(x, 0.27), CREAM, 4)
		circle(eye, "Pupil", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.25, 0.3), NAVY, 5)
	end
	local mouth = frame(monster, "Mouth", UDim2.fromScale(0.3, 0.12), UDim2.fromScale(0.35, 0.56), NAVY, 4)
	corner(mouth, 0.5)
	for _, x in { 0.18, 0.62 } do
		local tooth = frame(mouth, "Tooth", UDim2.fromScale(0.2, 0.42), UDim2.fromScale(x, 0), CREAM, 5)
		corner(tooth, 0.3)
	end

	local candy = frame(monster, "Candy", UDim2.fromScale(0.34, 0.2), UDim2.fromScale(0.58, 0.52), CREAM, 6)
	candy.BackgroundTransparency = 1
	for _, x in { 0.0, 0.72 } do
		local wrap = frame(candy, "Wrap", UDim2.fromScale(0.28, 0.62), UDim2.fromScale(x, 0.19), CREAM, 6)
		wrap.Rotation = 45
		corner(wrap, 0.25)
	end
	local candyCore = circle(candy, "Core", UDim2.fromScale(0.52, 0.9), UDim2.fromScale(0.24, 0.05), MINT, 7)
	circle(candyCore, "Stripe", UDim2.fromScale(0.45, 0.45), UDim2.fromScale(0.27, 0.27), CREAM, 8)

	local bar = frame(column, "Bar", UDim2.new(0.86, 0, 0, 20), UDim2.new(), BAR_BG, 2)
	bar.LayoutOrder = 3
	corner(bar, 0.5)
	local barSize = Instance.new("UISizeConstraint")
	barSize.MaxSize = Vector2.new(380, 20)
	barSize.MinSize = Vector2.new(160, 20)
	barSize.Parent = bar
	local fill = frame(bar, "Fill", UDim2.fromScale(0, 1), UDim2.new(), MINT, 3)
	corner(fill, 0.5)

	local hint = label(column, "Hint", UDim2.new(1, 0, 0, 26), Language.t("loading"), MINT, 20)
	hint.LayoutOrder = 4
	local languageChanged = Language.changed:Connect(function()
		local text = Language.t("loading")
		hint.Text = text
		hint.Font = Language.font(text)
	end)
	hint.TextTransparency = 0.15

	local shownAt = os.clock()
	local readyFlag = false
	local fading = false
	local dead = false
	local connection: RBXScriptConnection? = nil
	local tween: Tween? = nil

	local handle: Handle
	local function destroy()
		if dead then
			return
		end
		dead = true
		languageChanged:Disconnect()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if tween then
			tween:Cancel()
			tween = nil
		end
		gui:Destroy()
	end

	local function startFade()
		if fading or dead then
			return
		end
		fading = true
		fill.Size = UDim2.fromScale(1, 1)
		tween = TweenService:Create(
			root,
			TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ GroupTransparency = 1 }
		)
		local active = tween
		active.Completed:Connect(function()
			destroy()
		end)
		active:Play()
	end

	connection = RunService.RenderStepped:Connect(function()
		if dead then
			return
		end
		local elapsed = os.clock() - shownAt
		local chew = 0.5 + 0.5 * math.sin(elapsed * 5.2)
		mouth.Size = UDim2.fromScale(0.3, 0.07 + 0.09 * chew)
		candy.Position = UDim2.fromScale(0.6 - 0.07 * chew, 0.52 + 0.02 * math.sin(elapsed * 2.6))
		candy.Rotation = -10 + 14 * chew
		if not fading then
			fill.Size = UDim2.fromScale(0.85 * (1 - math.exp(-elapsed / 4)), 1)
			if (readyFlag and elapsed >= MIN_SECONDS) or elapsed >= MAX_SECONDS then
				startFade()
			end
		end
	end)

	handle = {
		ready = function()
			readyFlag = true
		end,
		destroy = destroy,
	}
	return handle
end

return { show = show }
