-- TEST ONLY speed-up (Server): ask the hook for coins and hop on each pad until ARGS.target items.
-- The purchase itself still goes through the game's own pad check.
local player = game:GetService("Players"):GetPlayers()[1]
local plot
for i = 1, 6 do
	local p = workspace:FindFirstChild("Plot" .. i)
	if p and p:GetAttribute("Owner") == player.UserId then
		plot = p
		break
	end
end
if not plot then
	return { error = "brak działki" }
end
local function factory()
	return plot:FindFirstChild("Factory")
end
local limit = os.clock() + 60
while os.clock() < limit do
	local before = factory():GetAttribute("Count")
	if before >= ARGS.target then
		return { count = before }
	end
	player.Character:PivotTo(plot:GetPivot() * CFrame.new(4, 6, 26))
	workspace:SetAttribute("E2EGrant", 2 ^ 50)
	task.wait(0.5)
	if workspace:GetAttribute("E2EGrant") then
		return { error = "hak testowy nie działa", count = before }
	end
	player.Character:PivotTo(CFrame.new(factory().Pad.Position + Vector3.new(0, 3.2, 0)))
	local wait = os.clock() + 3
	repeat
		task.wait(0.1)
	until factory():GetAttribute("Count") > before or os.clock() > wait
	if factory():GetAttribute("Count") == before then
		return { error = "pad nie sprzedał pozycji " .. (before + 1), count = before }
	end
end
return { error = "za długo", count = factory():GetAttribute("Count") }
