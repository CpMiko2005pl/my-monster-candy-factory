--!strict
local player = game:GetService("Players").LocalPlayer
local start = script:FindFirstChild("Start")
local loading = if start and start:IsA("ModuleScript")
	then require(start).show(player:WaitForChild("PlayerGui"))
	else nil
local app = script:WaitForChild("App")
local scope = require(app:WaitForChild("Scope")).new()
local net = require(app:WaitForChild("Network"))()
local interface = require(app:WaitForChild("Interface"))(net)
local guests = require(app:WaitForChild("Guests"))(net, interface.hud)
local factories = require(app:WaitForChild("Factories"))(interface.hud, guests)
if loading then
	scope.add(loading.destroy)
end
scope.add(interface.destroy)
scope.add(net.destroy)
scope.add(guests.destroy)
scope.add(factories.destroy)
scope.add(require(app:WaitForChild("World"))(interface.hud).destroy)
local function ready()
	if loading and player:GetAttribute("Ready") then
		loading.ready()
	end
end
scope.listen(player:GetAttributeChangedSignal("Ready"), ready)
ready()
script.Destroying:Connect(scope.destroy)
