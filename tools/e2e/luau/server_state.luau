-- The server's truth about the only player. Server datamodel.
local player = game:GetService("Players"):GetPlayers()[1]
if not player then
	return { player = false }
end
local out = { player = true, net = game:GetService("ReplicatedStorage"):FindFirstChild("Net") ~= nil }
for _, key in { "Ready", "Coins", "Income", "Rebirths", "CanRebirth", "FriendMultiplier" } do
	out[key] = player:GetAttribute(key)
end
local plot
for i = 1, 6 do
	local p = workspace:FindFirstChild("Plot" .. i)
	if p and p:GetAttribute("Owner") == player.UserId then
		plot = p
		break
	end
end
local character = player.Character
local root = character and character:FindFirstChild("HumanoidRootPart")
if root then
	out.pos = { root.Position.X, root.Position.Y, root.Position.Z }
end
if plot then
	out.plot = plot.Name
	local origin = plot:GetPivot()
	local spawnAt = origin * Vector3.new(4, 3, 26)
	out.origin = { spawnAt.X, spawnAt.Y, spawnAt.Z }
	local cam, look = origin * Vector3.new(0, 34, 58), origin * Vector3.new(0, 4, -4)
	out.cam = { cam.X, cam.Y, cam.Z }
	out.look = { look.X, look.Y, look.Z }
	local factory = plot:FindFirstChild("Factory")
	if factory then
		out.count = factory:GetAttribute("Count")
		out.price = factory:GetAttribute("Price")
		out.amount = factory:GetAttribute("Amount")
		for _, name in { "Pad", "Pile" } do
			local part = factory:FindFirstChild(name)
			if part then
				out[name] = { part.Position.X, part.Position.Y, part.Position.Z }
			end
		end
		local built = {}
		for _, child in factory:GetChildren() do
			if child:IsA("Model") and child:FindFirstChildWhichIsA("BasePart", true) then
				table.insert(built, child.Name)
			end
		end
		out.built = built
	end
end
local published = workspace:GetAttribute("E2EProgress")
if published then
	out.settings = HTTP:JSONDecode(published).settings
end
out.rain = (workspace:GetAttribute("RainUntil") or 0) > workspace:GetServerTimeNow()
return out
