--!strict
local Stars = require(script.Parent)
local Guard = require(script.Parent.Parent.Guard)
local storage = game:GetService("ReplicatedStorage")
local C = require(storage.Shared.Stars.Config)
local Shop = {}

function Shop.start(entries: any, progress: (Player) -> any)
	local guard = Guard.new({ StarBuy = C.cooldown }, os.clock)
	local event = Instance.new("RemoteEvent")
	event.Name = "StarBuy"
	event.OnServerEvent:Connect(function(player: Player, ...: any)
		local id = ...
		if not guard.allow(player.UserId, "StarBuy") or select("#", ...) ~= 1 or not Guard.text(id, 32) then
			return
		end
		local item = C.items[id]
		local p = progress(player)
		local e = entries[player]
		if
			not item
			or not p
			or not e
			or e.plot:GetAttribute("Owner") ~= player.UserId
			or p.items[id]
			or p.stars < item.price
		then
			return
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if
			not root
			or not root:IsA("BasePart")
			or not hum
			or not (hum.Health > 0 and root.Position.Magnitude <= C.islandRadius)
		then
			return
		end
		if Stars.take(player, item.price) and not Stars.give(player, id, 1) then
			Stars.add(player, item.price, "refund")
		end
	end)
	event.Parent = storage:WaitForChild("Net")
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		guard.remove(player.UserId)
	end)
end
return Shop
