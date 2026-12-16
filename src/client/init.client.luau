--!strict
local player = game:GetService("Players").LocalPlayer
local start = script:FindFirstChild("Start")
local loading = if start and start:IsA("ModuleScript")
	then require(start).show(player:WaitForChild("PlayerGui"))
	else nil
local app = script:WaitForChild("App")
local scope = require(app:WaitForChild("Scope")).new()
local quality = require(script:WaitForChild("Quality"))
quality.start()
scope.add(quality.destroy)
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
scope.add(require(app:WaitForChild("Chat"))().destroy)
scope.add(factories.destroy)
scope.add(require(script:WaitForChild("Missions")).start())
local nudge = script:FindFirstChild("Nudge") -- hint for a stuck child, see docs/DZIECI.md
if nudge and nudge:IsA("ModuleScript") then
	scope.add(require(nudge).start())
end
local clicks = script:FindFirstChild("Clicks")
if clicks and clicks:IsA("ModuleScript") then
	scope.add(require(clicks).start(net.send))
end
local plot = script:FindFirstChild("Plot") -- plot dressing and first-machine preview, see docs/START.md
if plot and plot:IsA("ModuleScript") then
	scope.add(require(plot).start())
end
local gifts = script:FindFirstChild("Gifts") -- playtime gifts, see docs/PREZENTY.md
if gifts and gifts:IsA("ModuleScript") then
	scope.add(require(gifts).start())
end
local brag = script:FindFirstChild("Brag") -- overhead tags and kind announcements, see docs/PREZENTY.md
if brag and brag:IsA("ModuleScript") then
	scope.add(require(brag).start())
end
local feed = script:FindFirstChild("Feed") -- feeding the Great Glutton together, see docs/GLODOMOR.md
if feed and feed:IsA("ModuleScript") then
	scope.add(require(feed).start(net.send, net.on))
end
local toys = script:FindFirstChild("Toys") -- slide, garden and other toys of the mid run, see docs/ZABAWKI.md
if toys and toys:IsA("ModuleScript") then
	scope.add(require(toys).start(net.send))
end
local trade = script:FindFirstChild("Trade") -- trading stars and items with nearby players, see docs/WYMIANA.md
if trade and trade:IsA("ModuleScript") then
	scope.add(require(trade).start(net.send, net.on))
end
local neighbors = script:FindFirstChild("Neighbors") -- factory plates, visits and hearts, see docs/SASIEDZI.md
if neighbors and neighbors:IsA("ModuleScript") then
	scope.add(require(neighbors).start())
end
scope.add(require(app:WaitForChild("World"))(interface.hud).destroy)
local function ready()
	if loading and player:GetAttribute("Ready") then
		loading.ready()
	end
end
scope.listen(player:GetAttributeChangedSignal("Ready"), ready)
ready()
-- Every receiver above is connected: ask the server once to repeat anything sent before that.
local stopped = false
scope.add(function()
	stopped = true
end)
task.spawn(function()
	local folder = game:GetService("ReplicatedStorage"):WaitForChild("Net", 30)
	if not folder or not folder:WaitForChild("ClientReady", 30) then
		return
	end
	while not stopped and not player:GetAttribute("Ready") do
		player:GetAttributeChangedSignal("Ready"):Wait()
	end
	if not stopped then
		net.send("ClientReady")
	end
end)
script.Destroying:Connect(scope.destroy)
