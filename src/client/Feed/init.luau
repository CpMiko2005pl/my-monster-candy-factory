--!strict
-- Feeding the Great Glutton on the plaza: the shared belly bar, the list of helpers, a big
-- "Feed me!" button near the giant, flying candies and the catchable plaza candies after the burp.
-- Feed.start(send, on) returns the function that stops everything. The server counts every tap.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local feedShared = shared:WaitForChild("Feed")
local Config = require(feedShared:WaitForChild("Config"))
local StarConfig = require(shared.Stars.Config)
local Logic = require(feedShared:WaitForChild("Logic"))
local Text = require(feedShared:WaitForChild("Text"))
local World = require(shared:WaitForChild("WorldConfig"))
local short = require(shared:WaitForChild("Format"))
local Language = require(script.Parent.Language)
local Juice = require(script.Parent.Juice)
local Layout = require(script.Parent.Ui.Layout)
local Guide = require(script.Parent.Guide)
local GuideText = require(script.Parent.Guide.Text)

local Feed = {}
local player = Players.LocalPlayer
local NAVY = Color3.fromHex("2A2350")
local PINK = Color3.fromHex("FF6FB5")
local GOLD = Color3.fromHex("FFCA44")
local CREAM = Color3.fromHex("FFF1DC")
local MOUTH = Vector3.new(0, 20, -10)

local function t(key: string): string
	return Text(Language.get(), key)
end

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function Feed.start(send: (string, ...any) -> (), on: (string, (...any) -> ()) -> ()): () -> ()
	local connections: { RBXScriptConnection } = {}
	local gui = Instance.new("ScreenGui")
	gui.Name = "FeedGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Shared bar: belly percent, phase line and who helped. Top centre, clear of joystick and jump.
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.zero -- placed by Ui/Layout (map.feed), below the mission card and the event row
	bar.BackgroundColor3 = NAVY
	bar.BackgroundTransparency = 0.15
	bar.Visible = false
	bar.Parent = gui
	corner(bar, 14)
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 22)
	title.Position = UDim2.fromOffset(8, 3)
	title.BackgroundTransparency = 1
	title.TextColor3 = CREAM
	title.TextScaled = true
	title.Font = Enum.Font.BuilderSansBold
	title.Parent = bar
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(10, 28)
	track.Size = UDim2.new(1, -20, 0, 14)
	track.BackgroundColor3 = Color3.fromHex("171233")
	track.Parent = bar
	corner(track, 7)
	local fillBar = Instance.new("Frame")
	fillBar.Size = UDim2.fromScale(0, 1)
	fillBar.BackgroundColor3 = PINK
	fillBar.BorderSizePixel = 0
	fillBar.Parent = track
	corner(fillBar, 7)
	local helpers = Instance.new("TextLabel")
	helpers.Size = UDim2.new(1, -16, 0, 18)
	helpers.Position = UDim2.fromOffset(8, 44)
	helpers.BackgroundTransparency = 1
	helpers.TextColor3 = GOLD
	helpers.TextScaled = true
	helpers.Font = Enum.Font.BuilderSansBold
	helpers.Parent = bar

	local button = Instance.new("TextButton")
	button.Name = "FeedButton"
	button.AnchorPoint = Vector2.zero -- placed by Ui/Layout (map.feedButton), above the combo bar
	button.BackgroundColor3 = PINK
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.Font = Enum.Font.BuilderSansBold
	button.AutoButtonColor = true
	button.Visible = false
	button.Parent = gui
	corner(button, 18)
	local stroke = Instance.new("UIStroke")
	stroke.Color = NAVY
	stroke.Thickness = 3
	stroke.Parent = button

	-- Flying candies and catchable candies share one small folder; nothing is created per tap.
	local folder = Instance.new("Folder")
	folder.Name = "FeedFx"
	folder.Parent = workspace
	type Fly = { part: Part, from: Vector3, at: number }
	local flies: { Fly } = {}
	for i = 1, 6 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 1.4
		p.Color = World.candies[i % #World.candies + 1]
		flies[i] = { part = p, from = Vector3.zero, at = -9 }
	end
	type Candy = { part: Part, id: number, pos: Vector3, sent: boolean, live: boolean }
	local candies: { Candy } = {}
	for i = 1, Config.candies do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Shape = if i % 3 == 0 then Enum.PartType.Cylinder else Enum.PartType.Ball
		p.Size = Vector3.one * 2.4
		p.Material = Enum.Material.Neon -- stands out from the plaza decorations, so it reads as catchable
		p.Color = World.candies[i % #World.candies + 1]
		local x, z = Logic.candyXZ(i)
		candies[i] = { part = p, id = i, pos = Vector3.new(x, 1.9, z), sent = false, live = false }
	end

	local flyNext = 1
	local lastTap = -9
	local pending, lastSend = 0, 0
	local clock = 0
	local announcedCatch = 0

	local function root(): BasePart?
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		return if r and r:IsA("BasePart") then r else nil
	end
	local function nearGiant(): boolean
		local r = root()
		if not r then
			return false
		end
		return r.Position.X * r.Position.X + r.Position.Z * r.Position.Z <= Config.maxDistance ^ 2
	end
	local function phase(): string
		local v = workspace:GetAttribute("FeedPhase")
		return if type(v) == "string" then v else "fill"
	end

	-- The way to the plaza: a sign over the Glutton and arrows from the player while he waits for food or candy rain.
	local road = Guide.road.new(phase)
	local firstShown = false
	local framed = false
	local lastGo = -9

	local function throwCandy()
		local r = root()
		if not r then
			return
		end
		local fly = flies[flyNext]
		flyNext = flyNext % #flies + 1
		fly.from = r.Position + Vector3.new(0, 3, 0)
		fly.at = clock
		fly.part.Parent = folder
	end

	button.Activated:Connect(function()
		local now = os.clock()
		if phase() == "feed" and not nearGiant() then
			-- far away the button shows the way instead of feeding
			road.poke()
			if now - lastGo > 4 then
				lastGo = now
				Juice.banner(GuideText.get(Language.get(), "go"), GOLD)
			end
			return
		end
		if phase() ~= "feed" or not nearGiant() or now - lastTap < 1 / 12 then
			return
		end
		lastTap = now
		pending = math.min(pending + 1, 20)
		throwCandy()
		local rest = button.Size
		button.Size = UDim2.fromOffset(rest.X.Offset + 12, rest.Y.Offset + 4)
		task.delay(0.08, function()
			button.Size = rest
		end)
	end)

	on("FeedReward", function(coins: any)
		if type(coins) == "number" and coins > 0 then
			Juice.banner(string.format(t("gotReward"), short(coins)), GOLD)
		end
	end)

	local function place()
		local size = gui.AbsoluteSize
		local map = Layout.compute(size.X, size.Y)
		bar.Position = UDim2.fromOffset(map.feed.x, map.feed.y)
		bar.Size = UDim2.fromOffset(map.feed.w, map.feed.h)
		button.Position = UDim2.fromOffset(map.feedButton.x, map.feedButton.y)
		button.Size = UDim2.fromOffset(map.feedButton.w, map.feedButton.h)
		Layout.reserve("feed", if bar.Visible then map.feed else nil)
		Layout.reserve("feedButton", if button.Visible then map.feedButton else nil)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)

	local function refreshTexts()
		local p = phase()
		local hunger = workspace:GetAttribute("Hunger")
		local level = if type(hunger) == "number" then math.clamp(hunger, 0, 1) else 0
		local names = workspace:GetAttribute("FeedHelpers")
		local shown = p == "feed" or p == "catch"
		bar.Visible = shown
		place()
		if shown then
			title.Text = if p == "catch"
				then t("catchNow")
				else string.format(t("belly"), math.floor(level * 100 + 0.5))
			fillBar.Size = UDim2.fromScale(if p == "catch" then 1 else level, 1)
			helpers.Text = if type(names) == "string" and names ~= ""
				then string.format(t("helpers"), names)
				else t("noHelpers")
		end
		local near = nearGiant()
		if p == "feed" and not firstShown then
			firstShown = true
			Juice.banner(GuideText.get(Language.get(), "first"), GOLD)
		end
		-- once per feeding, when the player reaches the plaza: the camera backs off so the Glutton fills the view
		if p == "fill" then
			framed = false
		elseif near and not framed and Guide.show.at(Vector3.new(0, 16, 0), 62) then
			framed = true
		end
		button.Visible = p == "feed"
		place()
		button.Text = if near then t("feedMe") else t("goPlaza")
		button.BackgroundColor3 = if near then PINK else Color3.fromHex("8A7FB8")
		if p == "catch" then
			local untilServer = workspace:GetAttribute("FeedCatchUntil")
			if type(untilServer) == "number" and untilServer ~= announcedCatch and untilServer > 0 then
				announcedCatch = untilServer
				Juice.banner(t("rainNow"), GOLD)
				for _, candy in candies do
					candy.sent, candy.live = false, true
					candy.part.Parent = folder
				end
			end
		end
	end

	table.insert(connections, workspace:GetAttributeChangedSignal("FeedPhase"):Connect(refreshTexts))
	table.insert(connections, workspace:GetAttributeChangedSignal("FeedHelpers"):Connect(refreshTexts))
	table.insert(connections, workspace:GetAttributeChangedSignal("FeedCatchUntil"):Connect(refreshTexts))
	table.insert(connections, workspace:GetAttributeChangedSignal("Hunger"):Connect(refreshTexts))
	table.insert(connections, Language.changed:Connect(refreshTexts))

	local poll = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt)
			clock += dt
			if pending > 0 and clock - lastSend >= 1 / Config.sendPerSecond then
				lastSend = clock
				local count = math.min(pending, Config.maxPerPacket)
				pending -= count
				send("Feed", count)
			end
			for _, fly in flies do
				local k = (clock - fly.at) / 0.5
				if k >= 1 then
					fly.part.Parent = nil
				elseif k >= 0 then
					local pos = fly.from:Lerp(MOUTH, k) + Vector3.new(0, math.sin(k * math.pi) * 6, 0)
					fly.part.CFrame = CFrame.new(pos) * CFrame.Angles(clock * 9, clock * 7, 0)
				end
			end
			local p = phase()
			local r = root()
			local reach = StarConfig.candyReach
				+ (
					if p == "catch" and (player:GetAttribute("Star_magnet") or 0) > 0
						then StarConfig.magnetRadius
						else 0
				)
			for _, candy in candies do
				if not candy.live then
					continue
				end
				if p ~= "catch" then
					candy.live = false
					candy.part.Parent = nil
					continue
				end
				local bob = candy.pos + Vector3.new(0, math.sin(clock * 2.4 + candy.id) * 0.35, 0)
				candy.part.CFrame = CFrame.new(bob) * CFrame.Angles(0, clock * 2 + candy.id, 0)
				if r and not candy.sent and (r.Position - candy.pos).Magnitude <= reach then
					candy.sent, candy.live = true, false
					candy.part.Parent = nil
					send("FeedCatch", candy.id)
				end
			end
			poll += dt
			if poll >= 0.25 then
				poll = 0
				refreshTexts()
			end
		end)
	)
	refreshTexts()

	return function()
		for _, c in connections do
			c:Disconnect()
		end
		road.destroy()
		gui:Destroy()
		folder:Destroy()
	end
end

return Feed
