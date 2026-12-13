--!strict
local players = game:GetService("Players")
local player = players.LocalPlayer
local collection = game:GetService("CollectionService")
local social = game:GetService("SocialService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local http = game:GetService("HttpService")
local C = require(shared:WaitForChild("SocialConfig"))
local Boards = require(script:WaitForChild("Boards"))
local pl = string.sub(game:GetService("LocalizationService").RobloxLocaleId, 1, 2) == "pl"
local screens: { [Instance]: BillboardGui } = {}
local Client = {}
local Invite = require(script:WaitForChild("Invite"))
local invite = Invite.new(C.inviteCooldown, function()
	return social:CanSendGameInviteAsync(player)
end, function()
	social:PromptGameInvite(player)
end)

local function attach(part: Instance, event: RemoteEvent)
	if screens[part] or not part:IsA("BasePart") then
		return
	end
	local owner = part:GetAttribute("Owner")
	local mine = owner == player.UserId
	local gui = Instance.new("BillboardGui")
	gui.Name = "FactoryHearts"
	gui.Adornee = part
	gui.Size = UDim2.fromOffset(184, 62)
	gui.Enabled = false
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.8, 0)
	gui.AlwaysOnTop = true
	gui.Active = true
	gui.ResetOnSpawn = false
	local button = Instance.new("TextButton")
	button.Name = "Action"
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = Color3.fromHex("2A2350")
	button.Font = Enum.Font.FredokaOne
	button.TextSize = if mine then 16 else 19
	button.TextColor3 = Color3.fromHex(if mine then "5FE3B4" else "FF6FB5")
	button.AutoLocalize = false
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 20)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = button.TextColor3
	stroke.Thickness = 3
	stroke.Parent = button
	local action = if mine
		then (if pl then "Zaproś znajomych" else "Invite friends")
		else (if pl then "Daj serce" else "Give a heart")
	local function refresh()
		button.Text = action
		if mine then
			local percent = math.round(C.friendBonus * 100)
			local cap = percent * C.friendCap
			button.Text ..= string.format(
				if pl then "\n+%d%% za gracza (do %d%%)" else "\n+%d%% each (up to %d%%)",
				percent,
				cap
			)
		end
	end
	refresh()
	button.Activated:Connect(function()
		if mine then
			if invite(time()) == false then
				button.Text = if pl then "Niedostępne" else "Unavailable"
				task.delay(2, refresh)
			end
		else
			event:FireServer(owner)
		end
	end)
	screens[part] = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function display(stat: string)
	local render = Boards.create(stat, pl)
	local function refresh()
		local encoded = shared:GetAttribute("Top" .. stat)
		if encoded then
			local rows = http:JSONDecode(encoded)
			if #rows > 0 then
				render(rows, true)
				return
			end
		end
		local rows = {}
		for _, p in players:GetPlayers() do
			local folder = p:FindFirstChild("leaderstats")
			local score = folder and folder:FindFirstChild(stat)
			if score and score:IsA("IntValue") then
				table.insert(rows, { name = p.Name, value = score.Value })
			end
		end
		table.sort(rows, function(a, b)
			if a.value == b.value then
				return a.name < b.name
			end
			return a.value > b.value
		end)
		render(rows, false)
	end
	shared:GetAttributeChangedSignal("Top" .. stat):Connect(refresh)
	task.spawn(function()
		repeat
			refresh()
			task.wait(3)
		until shared:GetAttribute("Top" .. stat) and shared:GetAttribute("Top" .. stat) ~= "[]"
	end)
end

function Client.start()
	for stat in C.stores do
		display(stat)
	end
	local event = shared:WaitForChild("GiveHeart") :: RemoteEvent
	task.spawn(function()
		while true do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			for part, gui in screens do
				if root and root:IsA("BasePart") and part:IsA("BasePart") then
					gui.Enabled = (root.Position - part.Position).Magnitude <= C.heartDistance
				else
					gui.Enabled = false
				end
			end
			task.wait(0.2)
		end
	end)
	event.OnClientEvent:Connect(function(part)
		local gui = screens[part]
		local button = gui and gui:FindFirstChild("Action")
		if button and button:IsA("TextButton") then
			button.Text = if pl then "Serce oddane!" else "Heart given!"
			task.delay(3, function()
				button.Text = if pl then "Daj serce" else "Give a heart"
			end)
		end
	end)
	collection:GetInstanceAddedSignal("FactoryHearts"):Connect(function(part)
		attach(part, event)
	end)
	collection:GetInstanceRemovedSignal("FactoryHearts"):Connect(function(part)
		if screens[part] then
			screens[part]:Destroy()
			screens[part] = nil
		end
	end)
	for _, part in collection:GetTagged("FactoryHearts") do
		attach(part, event)
	end
end
return Client
