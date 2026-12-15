--!strict
local player = game:GetService("Players").LocalPlayer
local tween = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local client = script.Parent
local Scope = require(client.App.Scope)
local Language = require(client.Language)
local Juice = require(client.Juice)
local Fx = require(client.Fx)
local A = require(client.Ui.Art)
local Format = require(shared.Format)
local Chain = require(shared.Missions)
local text = require(shared.Missions.Text)
local slot = client.Ui:FindFirstChild("Layout")
local Layout = if slot then require(slot) else nil
local Missions = {}

local function label(parent: Frame, color: Color3, size: number)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = l
	l.Parent = parent
	return l
end

local function celebrate(card: Frame)
	local at = card.AbsolutePosition + card.AbsoluteSize / 2
	Fx.notify()
	Juice.coins(at, 5)
	for _, plot in workspace:GetChildren() do
		if plot:IsA("Model") and plot:GetAttribute("Owner") == player.UserId then
			Juice.cheer(plot)
			break
		end
	end
	local size = card.AbsoluteSize
	for _, side in { -1, 1 } do
		local half = A.box(card.Parent :: Instance, "Half", 0, 0, size.X / 2, size.Y, nil)
		half.Position = UDim2.fromScale(if side < 0 then 0 else 0.5, 0)
		half.ClipsDescendants = true
		half.ZIndex = 2
		local copy = card:Clone()
		copy.Position = UDim2.fromOffset(if side < 0 then 0 else -size.X / 2, 0)
		copy.Size = UDim2.fromOffset(size.X, size.Y)
		copy.Parent = half
		tween
			:Create(half, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = half.Position + UDim2.fromOffset(side * 35, 18),
				Size = UDim2.fromScale(0.5, 0),
			})
			:Play()
		task.delay(0.34, function()
			half:Destroy()
		end)
	end
end

function Missions.start()
	local scope = Scope.new()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Missions"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.AutoLocalize = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	scope.add(function()
		gui:Destroy()
	end)
	local root = A.box(gui, "Slot", 0, 0, 0, 0, nil)
	local card = A.box(root, "Card", 0, 0, 0, 0, A.ink, 16)
	card.Size = UDim2.fromScale(1, 1)
	A.stroke(card, A.cream, 2)
	local mascot = A.box(card, "Badge", 5, 6, 36, 36, A.purple, 16)
	local title = label(card, A.white, 21)
	title.Name = "Title"
	local count = label(card, A.mint, 17)
	local track = A.box(card, "Track", 0, 0, 0, 8, A.dark, 5)
	local fill = A.box(track, "Progress", 0, 0, 0, 8, A.mint, 5)
	local prize = label(card, A.gold, 17)
	local coin = A.box(card, "Coin", 0, 0, 18, 18, nil)
	A.icon(coin, "coins", 0, 0, 18)
	local function place()
		local s = gui.AbsoluteSize
		local w = math.clamp(s.X - 540, 145, 320)
		local h = 52
		local x, y = math.max(194, (s.X - w) / 2), 8
		if Layout then
			local r = Layout.compute(s.X, s.Y).mission
			x, y, w, h = r.x, r.y, r.w, r.h
		end
		root.Size = UDim2.fromOffset(w, h)
		root.Position = UDim2.fromOffset(x, y)
		mascot.Visible = w >= 196
		mascot.Position = UDim2.fromOffset(5, (h - 36) / 2)
		local left = if mascot.Visible then 46 else 9
		local line = math.floor(h * 0.49)
		local counter = math.min(80, math.floor(w * 0.29))
		local bonus = math.min(66, math.floor(w * 0.27))
		title.Position = UDim2.fromOffset(left, 2)
		title.Size = UDim2.fromOffset(w - left - 9, line)
		local row = line + math.floor((h - line) / 2) - 1
		count.Position = UDim2.fromOffset(left, row - 10)
		count.Size = UDim2.fromOffset(counter, 20)
		track.Position = UDim2.fromOffset(left + counter + 3, row - 4)
		track.Size = UDim2.fromOffset(math.max(1, w - left - counter - bonus - 33), 8)
		prize.Position = UDim2.fromOffset(w - bonus - 6, row - 10)
		prize.Size = UDim2.fromOffset(bonus, 20)
		coin.Position = UDim2.fromOffset(w - bonus - 24, row - 9)
	end
	local index = 0
	local lastKind = ""
	local function render()
		local data = player:GetAttribute("Mission")
		if type(data) ~= "string" then
			return
		end
		local fields = string.split(data, ":")
		local nextIndex = tonumber(fields[1]) or 1
		local kind = fields[2]
		local done = tonumber(fields[3]) or 0
		local goal = tonumber(fields[4]) or 1
		local start = kind == "start"
		if index > 0 and nextIndex > index then
			fill.Size = UDim2.fromScale(1, 1)
			celebrate(card)
		end
		if nextIndex ~= index or lastKind ~= kind then
			local gift = not start and nextIndex % Chain.giftEvery == 0
			for _, v in mascot:GetChildren() do
				if v:IsA("Frame") then
					v:Destroy()
				end
			end
			A.icon(mascot, if gift then "gift" else "monster", 1, 1, 34, 1 + (nextIndex - 1) % 8)
			mascot.BackgroundColor3 = if gift then A.pink else A.purple
			fill.BackgroundColor3 = if gift then A.gold else A.mint
			card.BackgroundColor3 = if gift then Color3.fromHex("612859") else A.ink
			index = nextIndex
			lastKind = kind
		end
		title.Text = text(Language.get(), kind)
		title.Font = Language.font(title.Text)
		count.Text = if start then "0/1" else Format(done) .. "/" .. Format(goal)
		coin.Visible = not start
		prize.Text = if start then Language.t("free") else "+" .. Format(tonumber(fields[5]) or 0)
		prize.Font = Language.font(prize.Text)
		tween:Create(fill, TweenInfo.new(0.14), { Size = UDim2.fromScale(if start then 0 else done / goal, 1) }):Play()
		root.Visible = true
	end
	root.Visible = false
	scope.listen(gui:GetPropertyChangedSignal("AbsoluteSize"), place)
	scope.listen(player:GetAttributeChangedSignal("Mission"), render)
	scope.listen(Language.changed, render)
	place()
	render()
	return scope.destroy
end
return Missions
