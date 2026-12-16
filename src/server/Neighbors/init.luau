--!strict
-- Wires the neighborhood into the game: Visit, VisitHome and NeighborHeart requests behind
-- one Guard, teleports to a plot gate, hearts counted by Social, fireworks seen by everyone.
-- Runtime calls Neighbors.start(progress) once, after Net.start created ReplicatedStorage.Net.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Neighbors"):WaitForChild("Config"))
local S = require(shared:WaitForChild("Settings"))
local Purchases = require(shared:WaitForChild("Purchases"))
local Guard = require(script.Parent.Guard)
local Social = require(script.Parent.Social)
local Service = require(script.Service)

local Neighbors = {}

local function plotModel(index: number): Model?
	local plot = workspace:FindFirstChild("Plot" .. index)
	return if plot and plot:IsA("Model") then plot else nil
end

local function plotIndexOf(player: Player): number?
	for i = 1, S.plots do
		local plot = plotModel(i)
		if plot and plot:GetAttribute("Owner") == player.UserId then
			return i
		end
	end
	return nil
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return root
end

function Neighbors.start(progress: (Player) -> any?)
	local net = storage:WaitForChild("Net", 30)
	if not net then
		warn("Neighbors: Net folder missing")
		return
	end
	local guard = Guard.new({
		Visit = Config.visitGap,
		VisitHome = Config.homeGap,
		NeighborHeart = Config.heartGap,
	}, os.clock)

	local out = Instance.new("RemoteEvent") -- server to client: visited, home, liked, heartOk, celebrate
	out.Name = "Neighbors"
	out.Parent = net

	local machines: { [number]: boolean } = {}
	for i, item in Purchases.purchases do
		machines[i] = item.kind == "machine"
	end

	local service = Service.new({
		now = os.clock,
		progress = progress,
		plots = S.plots,
		ownerOf = function(index: number)
			local plot = plotModel(index)
			local id = plot and plot:GetAttribute("Owner")
			return if type(id) == "number" then Players:GetPlayerByUserId(id) else nil
		end,
		plotOf = plotIndexOf,
		where = function(player: Player)
			local root = rootOf(player)
			return if root then root.Position else nil
		end,
		plotPos = function(index: number)
			local plot = plotModel(index)
			return if plot then plot:GetPivot().Position else nil
		end,
		teleport = function(player: Player, index: number): boolean
			local plot = plotModel(index)
			local char = player.Character
			local root = rootOf(player)
			if not plot or not char or not root then
				return false
			end
			char:PivotTo(plot:GetPivot() * CFrame.new(Config.gate.x, Config.gate.y, Config.gate.z))
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			return true
		end,
		income = function(player: Player): number
			local income = player:GetAttribute("Income")
			return if Guard.finite(income) and income > 0 then income else 0
		end,
		pay = function(player: Player, coins: number)
			local p: any = progress(player)
			if p then
				p.coins = math.min(Config.maxCoins, p.coins + coins)
				player:SetAttribute("Coins", p.coins)
			end
		end,
		countHeart = function(voter: Player, index: number): boolean
			return Social.visitHeart(voter, index, Config.heartReach)
		end,
		allow = function(player: Player, kind: string): boolean
			return guard.allow(player.UserId, kind)
		end,
		tell = function(player: Player, kind: string, value: any)
			out:FireClient(player, kind, value)
		end,
		celebrate = function(index: number)
			out:FireAllClients("celebrate", index)
		end,
		facts = function(player: Player)
			local p: any = progress(player)
			if not p then
				return nil
			end
			local untilTime = player:GetAttribute("FeverUntil")
			return {
				count = p.count or 0,
				fever = type(untilTime) == "number" and untilTime > workspace:GetServerTimeNow(),
			}
		end,
		machineAt = function(index: number): boolean
			return machines[index] == true
		end,
		name = function(player: Player): string
			return player.DisplayName
		end,
		id = function(player: Player): number
			return player.UserId
		end,
	})

	local function remote(name: string, fn: (Player, ...any) -> ())
		local event = Instance.new("RemoteEvent")
		event.Name = name
		event.OnServerEvent:Connect(fn)
		event.Parent = net
	end
	remote("Visit", function(player: Player, ...: any)
		service.visit(player, ...)
	end)
	remote("VisitHome", function(player: Player, ...: any)
		service.home(player, ...)
	end)
	remote("NeighborHeart", function(player: Player, ...: any)
		service.heart(player, ...)
	end)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.5 then
			return
		end
		elapsed = 0
		for _, player in Players:GetPlayers() do
			service.stepPlayer(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		guard.remove(player.UserId)
		service.remove(player)
	end)
end

return Neighbors
