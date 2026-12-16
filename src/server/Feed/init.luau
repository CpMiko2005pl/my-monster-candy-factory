--!strict
-- Wires feeding into the game: Feed and FeedCatch remotes guarded per player, and the shared
-- FeedPhase / FeedHelpers / FeedCatchUntil workspace attributes every client shows.
-- Runtime calls Feed.start(progress, production, announceRain) once, after Net.start.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Feed"):WaitForChild("Config"))
local Logic = require(shared:WaitForChild("Feed"):WaitForChild("Logic"))
local Guard = require(script.Parent.Guard)
local Service = require(script.Service)

local Stars = require(script.Parent.Stars)
local StarConfig = require(shared.Stars.Config)
local Feed = {}

-- paid party budget lives in Surprises; read lazily so a missing module pays 0 instead of crashing.
local function payParty(player: Player, cap: number): number
	local ok, surprises = pcall(function()
		return require(script.Parent.Surprises)
	end)
	if ok and surprises and surprises.payParty then
		return surprises.payParty(player, cap)
	end
	return 0
end

function Feed.start(progress: (Player) -> any?, production: any, announceRain: (string) -> ())
	local net = storage:WaitForChild("Net", 30)
	if not net or not production or not production.feedTap then
		warn("Feed: Net folder or production.feedTap missing")
		return
	end
	local guard = Guard.new({
		Feed = 1 / (Config.sendPerSecond * 1.6),
		FeedCatch = 0.3,
	}, os.clock)

	local function rootOf(player: Player): BasePart?
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			return root
		end
		return nil
	end

	local service
	local lastPhase, lastHelpers, lastCatch = "", "", -1
	local function publish()
		local snap = service.snapshot()
		if snap.phase ~= lastPhase then
			lastPhase = snap.phase
			workspace:SetAttribute("FeedPhase", snap.phase)
		end
		if snap.helpers ~= lastHelpers then
			lastHelpers = snap.helpers
			workspace:SetAttribute("FeedHelpers", snap.helpers)
		end
		local catchAt = if snap.catchUntil > 0 then workspace:GetServerTimeNow() + (snap.catchUntil - os.clock()) else 0
		if math.abs(catchAt - lastCatch) > 0.5 then
			lastCatch = catchAt
			workspace:SetAttribute("FeedCatchUntil", catchAt)
		end
	end

	service = Service.new({
		now = os.clock,
		bonus = function(player: any)
			return if progress(player).items.scoop then StarConfig.scoopSeconds else 0
		end,
		reward = function(player: any, reason: string)
			Stars.add(player, StarConfig.rewards[reason], reason)
		end,
		allowed = function(player: any)
			local root = rootOf(player)
			if not root or not progress(player) then
				return false
			end
			local pos = root.Position
			return pos.X * pos.X + pos.Z * pos.Z <= Config.maxDistance ^ 2 and pos.Y > -10 and pos.Y < 60
		end,
		fill = function()
			local hunger = production.state()
			return hunger
		end,
		feed = function(amount: number)
			local _, full = production.feedTap(amount, time())
			return full
		end,
		candyDistance = function(player: any, candyId: number)
			local root = rootOf(player)
			if not root or type(candyId) ~= "number" or candyId ~= candyId or candyId % 1 ~= 0 then
				return math.huge
			end
			local x, z = Logic.candyXZ(candyId)
			local dx, dz = root.Position.X - x, root.Position.Z - z
			return math.sqrt(dx * dx + dz * dz) - (if progress(player).items.magnet then StarConfig.magnetRadius else 0)
		end,
		rate = function(player: any)
			local income = player:GetAttribute("Income")
			return if type(income) == "number" and income == income and income > 0 then income else 0
		end,
		payParty = payParty,
		name = function(player: any)
			return player.DisplayName or player.Name
		end,
	})

	local reward = Instance.new("RemoteEvent")
	reward.Name = "FeedReward"
	reward.Parent = net

	local feed = Instance.new("RemoteEvent")
	feed.Name = "Feed"
	feed.OnServerEvent:Connect(function(player: Player, ...: any)
		local count = ...
		if not guard.allow(player.UserId, "Feed") or select("#", ...) ~= 1 or not Guard.id(count) then
			return
		end
		local _, fullNames = service.tap(player, count)
		publish()
		if fullNames then
			announceRain(fullNames)
		end
	end)
	feed.Parent = net

	local catch = Instance.new("RemoteEvent")
	catch.Name = "FeedCatch"
	catch.OnServerEvent:Connect(function(player: Player, ...: any)
		local candyId = ...
		if not guard.allow(player.UserId, "FeedCatch") or select("#", ...) ~= 1 or not Guard.id(candyId) then
			return
		end
		local paid = service.catch(player, candyId)
		if paid > 0 then
			reward:FireClient(player, paid)
		end
		publish()
	end)
	catch.Parent = net

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.5 then
			elapsed = 0
			publish()
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		guard.remove(player.UserId)
		service.remove(player)
	end)
	publish()
end

return Feed
