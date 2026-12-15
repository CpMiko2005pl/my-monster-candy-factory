--!strict
-- Wires clicking into the game: the Tap remote, one Guard per player and the Combo / FeverUntil attributes.
-- Runtime calls Clicks.start(progress) once, after Net.start has created ReplicatedStorage.Net.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Clicks"):WaitForChild("Config"))
local S = require(shared:WaitForChild("Settings"))
local Guard = require(script.Parent.Guard)
local Service = require(script.Service)

local Clicks = {}
local running: any = nil

-- Starts a Frenzy for the playtime gift (docs/PREZENTY.md). False before start or when not allowed.
function Clicks.fever(player: Player): boolean
	return running ~= nil and running.forceFever(player)
end

local function plotOf(player: Player): Model?
	for i = 1, S.plots do
		local plot = workspace:FindFirstChild("Plot" .. i)
		if plot and plot:IsA("Model") and plot:GetAttribute("Owner") == player.UserId then
			return plot
		end
	end
	return nil
end

function Clicks.start(progress: (Player) -> any?, onPaid: ((Player, number) -> ())?)
	local net = storage:WaitForChild("Net", 30)
	if not net then
		warn("Clicks: Net folder missing")
		return
	end
	local guard = Guard.new({ Tap = 1 / (Config.sendPerSecond * 1.6) }, os.clock)
	local service = Service.new({
		now = os.clock,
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
				and (root.Position - plot:GetPivot().Position).Magnitude <= S.serveRadius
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
				if onPaid then
					onPaid(player, coins)
				end
			end
		end,
		publish = function(player: any, key: string, value: number)
			player:SetAttribute(key, value)
		end,
	})
	running = service
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Tap"
	remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local count = ...
		if
			guard.allow(player.UserId, "Tap")
			and select("#", ...) == 1
			and Guard.id(count)
			and count <= Config.maxPerPacket
		then
			service.tap(player, count)
		end
	end)
	remote.Parent = net
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.2 then
			elapsed = 0
			service.step()
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		guard.remove(player.UserId)
		service.remove(player)
	end)
end

return Clicks
