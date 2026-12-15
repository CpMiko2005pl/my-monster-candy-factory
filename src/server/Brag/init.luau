--!strict
-- Wires showing off into the game: the Brag attribute (the tag over the head) and one
-- announcement remote for everyone. Runtime calls Brag.start(progress). Nothing here
-- accepts a client request, so there is nothing to abuse: the facts come from the profile.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("Shared")
local Config = require(shared:WaitForChild("Brag"):WaitForChild("Config"))
local Features = require(shared:WaitForChild("FeatureConfig"))
local Purchases = require(shared:WaitForChild("Purchases"))
local Service = require(script.Service)

local Brag = {}

function Brag.start(progress: (Player) -> any?)
	local net = storage:WaitForChild("Net", 30)
	if not net then
		warn("Brag: Net folder missing")
		return
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Brag"
	remote.Parent = net

	local galaxyIndex = math.huge
	for i, item in Purchases.purchases do
		if item.id == Config.galaxyId then
			galaxyIndex = i
		end
	end
	local fullMask = 2 ^ Features.speciesCount - 1

	local service = Service.new({
		now = os.clock,
		facts = function(player: any)
			local p: any = progress(player)
			if not p then
				return nil
			end
			local ahead: any = p.ahead
			return {
				rebirths = p.rebirths or 0,
				count = p.count or 0,
				albumFull = p.album ~= nil and p.album.mask == fullMask,
				galaxy = (p.count or 0) >= galaxyIndex or (ahead ~= nil and ahead[Config.galaxyId] == true),
			}
		end,
		name = function(player: any): string
			return (player :: Player).DisplayName
		end,
		tag = function(player: any, text: string)
			player:SetAttribute("Brag", text)
		end,
		announce = function(kind: string, name: string)
			remote:FireAllClients(kind, name)
		end,
		total = #Purchases.purchases,
	})

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 then
			return
		end
		elapsed = 0
		for _, player in Players:GetPlayers() do
			service.stepPlayer(player)
		end
		service.step()
	end)
	Players.PlayerRemoving:Connect(function(player)
		service.remove(player)
	end)
end

return Brag
