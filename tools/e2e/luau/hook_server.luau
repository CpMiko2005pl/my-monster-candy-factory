-- TEST ONLY, runs inside the game next to Server: publishes progress and grants coins on request.
local Http = game:GetService("HttpService")
local Runtime = require(game:GetService("ServerScriptService").Server.Runtime)
while task.wait(0.1) do
	local player = game:GetService("Players"):GetPlayers()[1]
	local progress = player and Runtime.progress(player) :: any
	if progress then
		local grant = workspace:GetAttribute("E2EGrant")
		if grant then
			progress.coins = grant
			workspace:SetAttribute("E2EGrant", nil)
		end
		workspace:SetAttribute(
			"E2EProgress",
			Http:JSONEncode({ settings = progress.settings, pile = progress.pile, count = progress.count })
		)
	end
end
