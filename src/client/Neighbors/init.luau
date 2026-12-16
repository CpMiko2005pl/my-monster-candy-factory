--!strict
-- Neighbors on the client: a small button revealed after two minutes (a veteran sees it
-- at once), the list of factories on this server with Visit and ♥, and "back to my
-- factory". The server moves, counts and pays; this file only asks and shows.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local client = script.Parent
local Scope = require(client.App.Scope)
local Language = require(client.Language)
local Juice = require(client.Juice)
local Fx = require(client.Fx)
local A = require(client.Ui.Art)
local Layout = require(client.Ui.Layout)
local Logic = require(shared.Neighbors.Logic)
local Text = require(shared.Neighbors.Text)
local Settings = require(shared.Settings)
local Plates = require(script.Plates)

local Neighbors = {}

local function t(kind: string): string
	return Text(Language.get(), kind)
end

local function pill(parent: Instance, name: string, color: Color3, stroke: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	b.BackgroundColor3 = color
	b.TextColor3 = A.cream
	b.TextScaled = true
	b.AutoLocalize = false
	b.Parent = parent
	A.round(b, 14)
	A.stroke(b, stroke, 2)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 17
	limit.MinTextSize = 10
	limit.Parent = b
	return b
end

function Neighbors.start()
	local scope = Scope.new()
	local plates = Plates.start()
	scope.add(plates.destroy)

	local gui = Instance.new("ScreenGui")
	gui.Name = "Neighbors"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 11
	gui.AutoLocalize = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	scope.add(function()
		gui:Destroy()
	end)

	-- Pills on the left edge below the wallet cluster: on a 360 px phone the free band
	-- runs from about 130 to 255 px (joystick below), so the list button and the home
	-- button share the upper slot and only two pills ever show at once. Targets are 48 px.
	local openButton = pill(gui, "Open", A.ink, A.mint)
	openButton.Visible = false
	local homeButton = pill(gui, "Home", A.ink, A.gold)
	homeButton.Visible = false
	local heartButton = pill(gui, "Heart", A.ink, A.pink)
	heartButton.Visible = false
	heartButton.TextColor3 = Color3.fromHex("FF6FB5")

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(330, 120)
	panel.BackgroundColor3 = A.ink
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui
	A.round(panel, 16)
	A.stroke(panel, A.purple, 3)
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(14, 6)
	title.Size = UDim2.fromOffset(240, 36)
	title.TextColor3 = A.cream
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.AutoLocalize = false
	title.Parent = panel
	local closeButton = pill(panel, "Close", A.pink, A.cream)
	closeButton.Position = UDim2.fromOffset(278, 6)
	closeButton.Size = UDim2.fromOffset(44, 44)
	closeButton.Text = "X"
	local rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.Position = UDim2.fromOffset(10, 50)
	rows.Size = UDim2.fromOffset(310, 10)
	rows.Parent = panel
	local panelHome = pill(panel, "BackHome", A.dark, A.gold)
	panelHome.Size = UDim2.fromOffset(310, 48)

	-- The slots come from Ui/Layout (left row, right of the stars button); the heart sits beside the home pill.
	local function place()
		local map = Layout.compute(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
		local a, w, b = map.social, map.socialWide, map.socialHeart
		openButton.Position = UDim2.fromOffset(a.x, a.y)
		openButton.Size = UDim2.fromOffset(a.w, a.h)
		homeButton.Position = UDim2.fromOffset(w.x, w.y)
		homeButton.Size = UDim2.fromOffset(w.w, w.h)
		heartButton.Position = UDim2.fromOffset(b.x, b.y)
		heartButton.Size = UDim2.fromOffset(b.w, b.h)
		Layout.reserve("social", if homeButton.Visible then w else nil)
		Layout.reserve("socialHeart", if heartButton.Visible then b else nil)
		openButton.Text = if a.w < 90 then "♥" else "♥ " .. t("neighbors")
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)

	local remotes: { [string]: RemoteEvent } = {}
	local visiting: number? = nil
	local revealed = false

	local function refreshTexts()
		openButton.Text = "♥ " .. t("neighbors")
		place()
		openButton.Font = Language.font(openButton.Text)
		homeButton.Text = t("backHome")
		homeButton.Font = Language.font(homeButton.Text)
		heartButton.Text = "♥"
		title.Text = t("neighbors")
		title.Font = Language.font(title.Text)
		panelHome.Text = t("backHome")
		panelHome.Font = Language.font(panelHome.Text)
	end

	local function send(name: string, ...: any)
		local remote = remotes[name]
		if remote then
			remote:FireServer(...)
		end
	end

	local function rebuild()
		for _, child in rows:GetChildren() do
			child:Destroy()
		end
		local y = 0
		local found = 0
		for i = 1, Settings.plots do
			local plot = workspace:FindFirstChild("Plot" .. i)
			local owner = plot and plot:GetAttribute("Owner")
			local who = if type(owner) == "number" then Players:GetPlayerByUserId(owner) else nil
			if not who or who == player then
				continue
			end
			found += 1
			local row = Instance.new("Frame")
			row.Name = "Row" .. i
			row.BackgroundTransparency = 1
			row.Position = UDim2.fromOffset(0, y)
			row.Size = UDim2.fromOffset(310, 50)
			row.Parent = rows
			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Position = UDim2.fromOffset(4, 3)
			name.Size = UDim2.fromOffset(140, 44)
			name.TextColor3 = A.cream
			name.TextScaled = true
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.AutoLocalize = false
			local shown = Logic.shortName(who.DisplayName)
			name.Text = if shown ~= "" then shown else who.Name
			name.Font = Language.font(name.Text)
			name.Parent = row
			local nameLimit = Instance.new("UITextSizeConstraint")
			nameLimit.MaxTextSize = 17
			nameLimit.MinTextSize = 10
			nameLimit.Parent = name
			local visit = pill(row, "Visit", A.dark, A.mint)
			visit.Position = UDim2.fromOffset(150, 3)
			visit.Size = UDim2.fromOffset(98, 44)
			visit.Text = t("visit")
			visit.Font = Language.font(visit.Text)
			visit.Activated:Connect(function()
				send("Visit", i)
			end)
			local heart = pill(row, "Heart", A.dark, A.pink)
			heart.Position = UDim2.fromOffset(254, 3)
			heart.Size = UDim2.fromOffset(52, 44)
			heart.Text = "♥"
			heart.TextColor3 = Color3.fromHex("FF6FB5")
			heart.Activated:Connect(function()
				send("NeighborHeart", i)
			end)
			y += 54
		end
		if found == 0 then
			local empty = Instance.new("TextLabel")
			empty.BackgroundTransparency = 1
			empty.Position = UDim2.fromOffset(4, 0)
			empty.Size = UDim2.fromOffset(302, 44)
			empty.TextColor3 = A.pastel
			empty.TextScaled = true
			empty.AutoLocalize = false
			empty.Text = t("alone")
			empty.Font = Language.font(empty.Text)
			empty.Parent = rows
			y = 48
		end
		rows.Size = UDim2.fromOffset(310, y)
		panelHome.Position = UDim2.fromOffset(10, 54 + y)
		panel.Size = UDim2.fromOffset(330, 54 + y + 58)
	end

	local function showVisiting()
		homeButton.Visible = visiting ~= nil
		heartButton.Visible = visiting ~= nil
		openButton.Visible = revealed and visiting == nil
		place()
	end

	openButton.Activated:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			rebuild()
		end
	end)
	closeButton.Activated:Connect(function()
		panel.Visible = false
	end)
	homeButton.Activated:Connect(function()
		send("VisitHome")
	end)
	panelHome.Activated:Connect(function()
		send("VisitHome")
		panel.Visible = false
	end)
	heartButton.Activated:Connect(function()
		if visiting then
			send("NeighborHeart", visiting)
		end
	end)
	scope.listen(Players.PlayerAdded, function()
		if panel.Visible then
			rebuild()
		end
	end)
	scope.listen(Players.PlayerRemoving, function()
		if panel.Visible then
			rebuild()
		end
	end)
	scope.listen(Language.changed, function()
		refreshTexts()
		if panel.Visible then
			rebuild()
		end
	end)
	refreshTexts()

	-- Revealed like the rest of the HUD: a veteran (at load) at once, a fresh factory
	-- after two minutes of the visit (docs/ODSLONA.md).
	local stopped = false
	scope.add(function()
		stopped = true
	end)
	task.spawn(function()
		while not stopped and not player:GetAttribute("Ready") do
			task.wait(0.5)
		end
		if stopped then
			return
		end
		local rebirths = player:GetAttribute("Rebirths")
		local ownCount: any = 0
		for i = 1, Settings.plots do
			local plot = workspace:FindFirstChild("Plot" .. i)
			if plot and plot:GetAttribute("Owner") == player.UserId then
				local factory = plot:FindFirstChild("Factory")
				ownCount = if factory then factory:GetAttribute("Count") else 0
			end
		end
		local began = os.clock()
		while not stopped and not Logic.unlocked(os.clock() - began, rebirths, ownCount) do
			task.wait(1)
		end
		if not stopped then
			revealed = true
			showVisiting()
		end
	end)

	task.spawn(function()
		local net = game:GetService("ReplicatedStorage"):WaitForChild("Net", 30)
		if not net or stopped then
			return
		end
		for _, name in { "Visit", "VisitHome", "NeighborHeart" } do
			local remote = net:WaitForChild(name, 30)
			if remote and remote:IsA("RemoteEvent") then
				remotes[name] = remote
			end
		end
		local incoming = net:WaitForChild("Neighbors", 30)
		if not incoming or not incoming:IsA("RemoteEvent") or stopped then
			return
		end
		scope.listen(incoming.OnClientEvent, function(kind: any, value: any)
			if type(kind) ~= "string" then
				return
			end
			if kind == "visited" then
				local plot = Logic.plotIndex(value, Settings.plots)
				if plot then
					visiting = plot
					panel.Visible = false
					showVisiting()
				end
			elseif kind == "home" then
				visiting = nil
				showVisiting()
			elseif kind == "liked" then
				if type(value) == "string" and value ~= "" then
					Juice.banner(string.format(t("likedYou"), Logic.shortName(value)), Color3.fromHex("FF6FB5"))
					Fx.heart(true)
				end
			elseif kind == "heartOk" then
				Juice.banner(t("heartSent"), Color3.fromHex("FF6FB5"))
				Fx.heart(false)
			elseif kind == "celebrate" then
				local plot = Logic.plotIndex(value, Settings.plots)
				if plot then
					plates.celebrate(plot)
					Fx.firework()
				end
			end
		end)
	end)

	return scope.destroy
end

return Neighbors
