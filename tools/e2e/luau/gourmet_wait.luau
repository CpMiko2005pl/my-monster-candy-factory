-- Client: waits for the SERVE button, turning the camera to the gourmet's spot like a player would.
local player = game:GetService("Players").LocalPlayer
local gui = player.PlayerGui
local spot
for i = 1, 6 do
	local plot = workspace:FindFirstChild("Plot" .. i)
	if plot and plot:GetAttribute("Owner") == player.UserId then
		spot = plot:GetPivot() * Vector3.new(28.5, 2, 10)
		break
	end
end
if not spot then
	return { error = "brak działki" }
end
local root = player.Character.HumanoidRootPart
local camera = workspace.CurrentCamera
local flat = Vector3.new(root.Position.X - spot.X, 0, root.Position.Z - spot.Z)
flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis
camera.CFrame = CFrame.lookAt(root.Position + flat * 16 + Vector3.new(0, 11, 0), spot)
local limit = os.clock() + ARGS.seconds
while os.clock() < limit do
	local gourmet = gui:FindFirstChild("Gourmet")
	if gourmet and gourmet.Enabled and gourmet:FindFirstChild("Serve") then
		return { button = true, coins = player:GetAttribute("Coins"), text = gourmet.Serve.Text }
	end
	task.wait(0.2)
end
return { button = false, hidden = gui:FindFirstChild("Gourmet") ~= nil }
