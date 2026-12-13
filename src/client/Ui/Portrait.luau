--!strict
local module = script.Parent.Parent:FindFirstChild("Monsters")
local monsters = if module and module:IsA("ModuleScript") then require(module) else nil

return function(tile: Frame, id: string, size: number)
	if not monsters then
		return false
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait"
	view.Size = UDim2.fromOffset(size, size)
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = UDim2.new(0.5, 0, 0.5, -10)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(205, 195, 220)
	view.LightDirection = Vector3.new(-1, -1, 1)
	view.LightColor = Color3.fromRGB(255, 244, 222)
	-- Keep a still pose so the album never adds actors to the world animation loop.
	local actor = monsters.create(id, view, CFrame.identity)
	local model = actor.model:Clone()
	actor.destroy()
	model.Parent = view
	local center, extent = model:GetBoundingBox()
	local target = center.Position
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	local distance = math.max(extent.X, extent.Y, extent.Z) * 2.1
	camera.CFrame = CFrame.lookAt(target + Vector3.new(0.14, 0.08, -1) * distance, target)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = tile
	return true
end
