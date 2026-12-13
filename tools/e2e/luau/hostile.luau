-- A hacked client (Client): junk into every remote, then a flood.
local net = game:GetService("ReplicatedStorage"):FindFirstChild("Net")
if not net then
	return { net = false }
end
local junk = { 0 / 0, math.huge, -1, 1.5, "x", string.rep("x", 20000), true, {}, { coins = 1e12 } }
local fired, events = 0, 0
for _, event in net:GetChildren() do
	if event:IsA("RemoteEvent") then
		events += 1
		for _, value in junk do
			event:FireServer(value)
			event:FireServer(value, value)
			fired += 2
		end
		event:FireServer()
	end
end
for i = 1, 200 do
	for _, name in { "ClaimGift", "Rebirth", "Quote", "ServeGourmet" } do
		local event = net:FindFirstChild(name)
		if event then
			event:FireServer(if name == "ServeGourmet" then i else nil)
			fired += 1
		end
	end
end
task.wait(1.5)
return { net = true, events = events, fired = fired }
