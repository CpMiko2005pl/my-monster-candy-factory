--!strict
-- Wires the playtime gifts into the game: the ClaimPlaytime remote through Guard, the package
-- on the plot, and the attributes the client reads. Runtime calls Gifts.start(progress) after Clicks.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Gifts"):WaitForChild("Config"))
local Logic = require(shared:WaitForChild("Gifts"):WaitForChild("Logic"))
local S = require(shared:WaitForChild("Settings"))
local Guard = require(script.Parent.Guard)
local Service = require(script.Service)

local Gifts = {}
local boxes: { [Player]: Model } = {}

local function plotOf(player: Player): Model?
	for i = 1, S.plots do
		local plot = workspace:FindFirstChild("Plot" .. i)
		if plot and plot:IsA("Model") and plot:GetAttribute("Owner") == player.UserId then
			return plot
		end
	end
	return nil
end

local function part(parent: Instance, name: string, cf: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.CFrame = cf
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Parent = parent
	return p
end

-- The waiting package: four parts, no physics, gone the moment it is opened.
local function showBox(player: Player, claim: (Player) -> ())
	if boxes[player] then
		return
	end
	local plot = plotOf(player)
	if not plot then
		return
	end
	local base = plot:GetPivot() * CFrame.new(-6, 1.2, 18)
	local model = Instance.new("Model")
	model.Name = "PlaytimeGift"
	model:SetAttribute("Owner", player.UserId)
	local box = part(model, "Box", base, Vector3.new(3, 2, 3), Color3.fromHex("FF6FB5"))
	part(model, "Lid", base * CFrame.new(0, 1.25, 0), Vector3.new(3.4, 0.6, 3.4), Color3.fromHex("965AEB"))
	part(model, "RibbonA", base * CFrame.new(0, 0.1, 0), Vector3.new(0.7, 2.7, 3.5), Color3.fromHex("FFCC54"))
	part(model, "RibbonB", base * CFrame.new(0, 0.1, 0), Vector3.new(3.5, 2.7, 0.7), Color3.fromHex("FFCC54"))
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 32
	click.Parent = box
	click.MouseClick:Connect(function(who)
		if who == player then
			claim(who)
		end
	end)
	model.Parent = plot
	boxes[player] = model
end

local function hideBox(player: Player)
	local model = boxes[player]
	if model then
		boxes[player] = nil
		model:Destroy()
	end
end

function Gifts.start(progress: (Player) -> any?)
	local net = storage:WaitForChild("Net", 30)
	if not net then
		warn("Gifts: Net folder missing")
		return
	end
	local clicks: any = nil
	local clicksModule = script.Parent:FindFirstChild("Clicks")
	if clicksModule and clicksModule:IsA("ModuleScript") then
		clicks = require(clicksModule)
	end
	local resultRemote = Instance.new("RemoteEvent")
	resultRemote.Name = "GiftResult"
	resultRemote.Parent = net

	local guard = Guard.new({ ClaimPlaytime = Config.claimCooldown }, os.clock)
	local service
	-- The one way in, for the remote and for clicking the package alike: Guard first.
	local function claim(player: Player)
		if guard.allow(player.UserId, "ClaimPlaytime") then
			service.claim(player)
		end
	end
	service = Service.new({
		now = os.clock,
		unix = os.time,
		serverNow = function()
			return workspace:GetServerTimeNow()
		end,
		allowed = function(player: any)
			local plot = plotOf(player)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			return plot ~= nil
				and progress(player) ~= nil
				and root ~= nil
				and root:IsA("BasePart")
				and humanoid ~= nil
				and humanoid.Health > 0
				and (root.Position - plot:GetPivot().Position).Magnitude <= S.requestRadius
		end,
		state = function(player: any)
			local p: any = progress(player)
			if not p then
				return nil
			end
			if p.playtime == nil or not Logic.valid(p.playtime) then
				p.playtime = Logic.new()
			end
			return p.playtime
		end,
		store = function(player: any, state)
			local p: any = progress(player)
			if p then
				p.playtime = state
			end
		end,
		rate = function(player: any)
			local income = player:GetAttribute("Income")
			return if type(income) == "number" and income == income and income > 0 then income else 0
		end,
		pay = function(player: any, coins: number)
			local p: any = progress(player)
			if p then
				p.coins = math.min(2 ^ 53 - 1, p.coins + coins)
				player:SetAttribute("Coins", p.coins)
			end
		end,
		fever = function(player: any): boolean
			if clicks and type(clicks.fever) == "function" then
				local ok, started = pcall(clicks.fever, player)
				return ok and started == true
			end
			return false
		end,
		publish = function(player: any, view)
			player:SetAttribute("PlayGift", view.describe)
			player:SetAttribute("PlayGiftNextAt", view.nextAt)
			player:SetAttribute("PlayGiftReady", view.ready)
			player:SetAttribute("GiftDecor", if view.decor then Config.decor else "")
			if view.ready then
				showBox(player, claim)
			else
				hideBox(player)
			end
		end,
		result = function(player: any, reward)
			resultRemote:FireClient(player, reward.kind, reward.coins)
		end,
	})

	local remote = Instance.new("RemoteEvent")
	remote.Name = "ClaimPlaytime"
	remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if select("#", ...) == 0 then
			claim(player)
		end
	end)
	remote.Parent = net

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 then
			return
		end
		elapsed = 0
		for _, player in Players:GetPlayers() do
			if progress(player) then
				service.stepPlayer(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		guard.remove(player.UserId)
		service.remove(player)
		hideBox(player)
	end)
end

return Gifts
