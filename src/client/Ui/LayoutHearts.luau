--!strict
local collection = game:GetService("CollectionService")
local run = game:GetService("RunService")
local Layout = require(script.Parent.Layout)

-- Only the replicated count, never the interactive invite/like button.
return function(root: Frame)
	local signs: { [BasePart]: BillboardGui } = {}
	local function track(node: Instance)
		if node:IsA("BasePart") then
			local count = node:FindFirstChildWhichIsA("BillboardGui")
			if count then
				signs[node] = count
			end
		end
	end
	local added = collection:GetInstanceAddedSignal("FactoryHearts"):Connect(track)
	local removed = collection:GetInstanceRemovedSignal("FactoryHearts"):Connect(function(node)
		if node:IsA("BasePart") then
			signs[node] = nil
		end
	end)
	for _, node in collection:GetTagged("FactoryHearts") do
		track(node)
	end
	local size = Vector2.zero
	local bounds = { x = 0, y = 0, w = 96, h = 48 }
	local map = Layout.compute(0, 0)
	local draw = run.PreRender:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		if root.AbsoluteSize ~= size then
			size = root.AbsoluteSize
			map = Layout.compute(size.X, size.Y)
		end
		for part, count in signs do
			local visible = true
			if map.phone then
				local point, on = camera:WorldToScreenPoint(part.Position)
				if on then
					bounds.x, bounds.y = point.X - 48, point.Y - 24
					visible = not (
						Layout.overlaps(bounds, map.joystick)
						or Layout.overlaps(bounds, map.jump)
						or Layout.overlaps(bounds, map.center)
						or Layout.overlaps(bounds, map.combo)
						or Layout.overlaps(bounds, map.upgrade)
					)
				end
			end
			if count.Enabled ~= visible then
				count.Enabled = visible
			end
		end
	end)
	return function()
		draw:Disconnect()
		added:Disconnect()
		removed:Disconnect()
		for _, count in signs do
			count.Enabled = true
		end
	end
end
