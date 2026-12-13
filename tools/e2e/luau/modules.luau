-- Which optional parts of the game exist and whether the built place has them as modules (Client).
local player = game:GetService("Players").LocalPlayer
local client = player.PlayerScripts:FindFirstChild("Client")
local out = {}
for _, name in { "Customers", "Monsters", "WorldFx", "Social", "Holiday", "Start" } do
	local m = client and client:FindFirstChild(name)
	out[name] = m ~= nil and m:IsA("ModuleScript")
end
return out
