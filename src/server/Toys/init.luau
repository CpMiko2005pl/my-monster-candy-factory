--!strict
-- Wires the paying toys into the game: the Toy remote (kind, index) behind one Guard per player.
-- Runtime calls Toys.start(progress) once, after Net.start has created ReplicatedStorage.Net.
local Players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Toys"):WaitForChild("Config"))
local S = require(shared:WaitForChild("Settings"))
local Guard = require(script.Parent.Guard)
local Service = require(script.Service)

local Toys = {}

local function plotOf(player: Player): Model?
	for i = 1, S.plots do
		local plot = workspace:FindFirstChild("Plot" .. i)
		if plot and plot:IsA("Model") and plot:GetAttribute("Owner") == player.UserId then
			return plot
		end
	end
	return nil
end

function Toys.start(progress: (Player) -> any?)
	local net = storage:WaitForChild("Net", 30)
	if not net then
		warn("Toys: Net folder missing")
		return
	end
	local guard = Guard.new({ Toy = Config.request.gap }, os.clock)
	local service = Service.new({
		now = os.clock,
		where = function(player: any)
			local plot = plotOf(player)
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			if not plot or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
				return nil
			end
			local at = plot:GetPivot():PointToObjectSpace(root.Position)
			return if Guard.finite(at.X) and Guard.finite(at.Y) and Guard.finite(at.Z) then at else nil
		end,
		progress = progress,
		purchases = require(shared:WaitForChild("Purchases")),
		income = function(player: any)
			local income = player:GetAttribute("Income")
			return if Guard.finite(income) and income > 0 then income else 0
		end,
		pay = function(player: any, coins: number)
			local p: any = progress(player)
			if p then
				p.coins = math.min(Config.maxCoins, p.coins + coins)
				player:SetAttribute("Coins", p.coins)
			end
		end,
		allow = function(player: any)
			return guard.allow(player.UserId, "Toy")
		end,
	})
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Toy"
	remote.OnServerEvent:Connect(function(player: Player, ...: any)
		service.packet(player, ...)
	end)
	remote.Parent = net
	Players.PlayerRemoving:Connect(function(player)
		guard.remove(player.UserId)
		service.remove(player)
	end)
end

return Toys
