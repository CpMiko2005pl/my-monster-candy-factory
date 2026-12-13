-- Client or Server: size of the world, memory, and (client) frame time over ARGS.seconds.
local Stats = game:GetService("Stats")
local parts, objects = 0, 0
for _, d in workspace:GetDescendants() do
	objects += 1
	if d:IsA("BasePart") then
		parts += 1
	end
end
local out = { parts = parts, objects = objects }
-- work per frame, independent of the frame cap Studio puts on background windows
pcall(function()
	out.renderCpu, out.renderGpu = Stats.RenderCPUFrameTime, Stats.RenderGPUFrameTime
end)
pcall(function()
	out.memory = math.floor(Stats:GetTotalMemoryUsageMb())
end)
local player = game:GetService("Players").LocalPlayer
if player then
	out.gui = #player.PlayerGui:GetDescendants()
	local frames = {}
	local connection = game:GetService("RunService").RenderStepped:Connect(function(dt)
		table.insert(frames, dt * 1000)
	end)
	task.wait(ARGS.seconds)
	connection:Disconnect()
	table.sort(frames)
	if #frames > 0 then
		local sum = 0
		for _, f in frames do
			sum += f
		end
		out.frames = #frames
		out.frameAvg = sum / #frames
		out.frame95 = frames[math.max(1, math.floor(#frames * 0.95))]
		out.frameMax = frames[#frames]
	end
end
return out
