--!strict
local config = require(game:GetService("ReplicatedStorage").Shared.HolidayConfig)
local RunService = game:GetService("RunService")
local Holiday = {}
local root: Folder?
local connection: RBXScriptConnection?
local hats: { [Model]: Model } = {}
local lights: { BasePart } = {}
local ice, red = Color3.fromHex("F4FCFF"), Color3.fromHex("EB2352")
local V, at = Vector3.new, CFrame.new

local function ball(parent: Instance, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = parent
	return part
end

local function follow(monster: Model, hat: Model)
	local box, size = monster:GetBoundingBox()
	hat:PivotTo(box * at(0, size.Y / 2 - hat:GetAttribute("Inset"), 0))
end

function Holiday.hat(monster: Model): Model?
	local folder = root
	if not folder or not config.active(workspace:GetServerTimeNow()) then
		return nil
	end
	if hats[monster] then
		return hats[monster]
	end
	local count = 0
	for _ in hats do
		count += 1
	end
	if count >= config.maxHats then
		return nil
	end
	local _, size = monster:GetBoundingBox()
	local w = math.min(size.X, size.Z) * 0.68
	if w <= 0 then
		return nil
	end
	local hat = Instance.new("Model")
	hat.Name = "WinterHat"
	hat:SetAttribute("Inset", 0.08 * w)
	hat.PrimaryPart = ball(hat, V(1, 0.28, 0.96) * w, ice)
	ball(hat, V(0.82, 0.8, 0.8) * w, red).CFrame = at(0, 0.25 * w, 0)
	ball(hat, V(0.8, 0.36, 0.4) * w, red).CFrame = at(0.23 * w, 0.47 * w, 0) * CFrame.Angles(0, 0, -0.36)
	ball(hat, Vector3.one * 0.34 * w, ice).CFrame = at(0.58 * w, 0.3 * w, 0)
	follow(monster, hat)
	hats[monster] = hat
	hat.Parent = folder
	return hat
end

function Holiday.destroy()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if root then
		root:Destroy()
		root = nil
	end
	for _, bulb in lights do
		bulb.LocalTransparencyModifier = 0
	end
	table.clear(lights)
	table.clear(hats)
end

function Holiday.start()
	if root or not config.active(workspace:GetServerTimeNow()) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "WinterFx"
	root = folder
	local snow: { Part } = {}
	for i = 1, config.flakes do
		snow[i] = ball(folder, Vector3.one * (0.1 + 0.04 * (i % 3)), ice)
		snow[i].Material = Enum.Material.Neon
	end
	folder.Parent = workspace
	local elapsed, pending, pulse, scan = 0, 0, 1, 3
	connection = RunService.Heartbeat:Connect(function(dt)
		pending += dt
		if pending < 1 / 30 then
			return
		end
		elapsed += pending
		pulse += pending
		scan += pending
		pending = 0
		if scan >= 3 then
			scan = 0
			local scene = workspace:FindFirstChild("Holiday")
			table.clear(lights)
			if scene then
				for _, bulb in scene:GetChildren() do
					if bulb.Name == "Twinkle" and bulb:IsA("BasePart") then
						table.insert(lights, bulb)
					end
				end
			end
		end
		if pulse >= 0.125 then
			if not config.active(workspace:GetServerTimeNow()) then
				Holiday.destroy()
				return
			end
			pulse = 0
			for i, bulb in lights do
				bulb.LocalTransparencyModifier = 0.3 + 0.3 * math.sin(elapsed * 3 + i * 2.4)
			end
		end
		for monster, hat in hats do
			if monster.Parent and hat.Parent then
				follow(monster, hat)
			else
				hats[monster] = nil
				hat:Destroy()
			end
		end
		local camera = workspace.CurrentCamera
		if camera then
			local p = camera.CFrame.Position + camera.CFrame.LookVector * 16
			for i, flake in snow do
				local x = (i * 13.7 + math.sin(elapsed + i) - p.X) % 36 - 18
				local y = (i * 7.9 - elapsed * (3 + i % 3) - p.Y) % 26 - 13
				local z = (i * 9.3 + elapsed * 0.6 - p.Z) % 36 - 18
				flake.Position = p + V(x, y, z)
			end
		end
	end)
end
return Holiday
