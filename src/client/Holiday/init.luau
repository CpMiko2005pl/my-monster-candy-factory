--!strict
local config = require(game:GetService("ReplicatedStorage").Shared.HolidayConfig)
local Quality = require(script.Parent.Quality)
local RunService = game:GetService("RunService")
local Holiday = {}
local root: Folder?
local connection: RBXScriptConnection?
-- `rest`: the hat seen from the part it sits on, `offsets`: every ball of the hat seen from its brim.
type Hat = { model: Model, seat: BasePart, rest: CFrame, parts: { BasePart }, offsets: { CFrame }, last: CFrame }
local hats: { [Model]: Hat } = {}
local moved: { BasePart } = {}
local frames: { CFrame } = {}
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

local function move(part: BasePart, cf: CFrame)
	table.insert(moved, part)
	table.insert(frames, cf)
end

local function flush()
	if #moved > 0 then
		workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moved)
		table.clear(frames)
	end
end

local function follow(hat: Hat)
	local brim = hat.seat.CFrame * hat.rest
	for i, part in hat.parts do
		move(part, brim * hat.offsets[i])
	end
end

-- Height of the top of the head above its centre. Caps and horns count, ears and wings at the side do not.
-- The bounding box of the model is no use: hidden parts of a monster may lie anywhere.
local function crown(monster: Model, seat: BasePart): number
	local top = seat.Size.Y / 2
	for _, part in monster:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Detail" then
			local cf, size = seat.CFrame:ToObjectSpace(part.CFrame), part.Size
			if V(cf.X, 0, cf.Z).Magnitude < seat.Size.X * 0.2 and cf.Y < seat.Size.Y * 1.5 then
				local up = cf:VectorToObjectSpace(V(0, 1, 0))
				top = math.max(top, cf.Y + (V(up.X * size.X, up.Y * size.Y, up.Z * size.Z) / 2).Magnitude)
			end
		end
	end
	return top
end

function Holiday.hat(monster: Model): Model?
	local folder = root
	if not folder or not config.active(workspace:GetServerTimeNow()) then
		return nil
	end
	if hats[monster] then
		return hats[monster].model
	end
	local count = 0
	for _ in hats do
		count += 1
	end
	if count >= config.maxHats then
		return nil
	end
	local seat = monster:FindFirstChild("Head") or monster.PrimaryPart
	if not seat or not seat:IsA("BasePart") then
		return nil
	end
	local w = seat.Size.Z * 0.75
	local top = crown(monster, seat)
	local hat = Instance.new("Model")
	hat.Name = "WinterHat"
	hat.PrimaryPart = ball(hat, V(1, 0.28, 0.96) * w, ice)
	ball(hat, V(0.82, 0.8, 0.8) * w, red).CFrame = at(0, 0.25 * w, 0)
	ball(hat, V(0.8, 0.36, 0.4) * w, red).CFrame = at(0.23 * w, 0.47 * w, 0) * CFrame.Angles(0, 0, -0.36)
	ball(hat, Vector3.one * 0.34 * w, ice).CFrame = at(0.58 * w, 0.3 * w, 0)
	local record: Hat = {
		model = hat,
		seat = seat,
		rest = at(0, top - 0.08 * w, 0),
		parts = {},
		offsets = {},
		last = seat.CFrame,
	}
	for _, part in hat:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(record.parts, part)
			table.insert(record.offsets, part.CFrame)
		end
	end
	follow(record)
	flush()
	hats[monster] = record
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
	local function wear()
		for monster, hat in hats do
			local shown = monster:IsDescendantOf(workspace) -- a guest waiting in the pool takes the hat along
			if not monster.Parent then
				hats[monster] = nil
				hat.model:Destroy()
			elseif shown ~= (hat.model.Parent ~= nil) then
				hat.model.Parent = if shown then folder else nil
			elseif shown then
				local now = hat.seat.CFrame
				if now ~= hat.last then -- exactly as often as the monster itself moves
					hat.last = now
					follow(hat)
				end
			end
		end
	end
	connection = RunService.Heartbeat:Connect(function(dt)
		wear()
		flush()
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
		local camera = workspace.CurrentCamera
		if camera then
			local p = camera.CFrame.Position + camera.CFrame.LookVector * 16
			local shown = Quality.scale(#snow)
			for i, flake in snow do
				if i > shown then
					if flake.Transparency ~= 1 then
						flake.Transparency = 1
					end
					continue
				end
				if flake.Transparency ~= 0 then
					flake.Transparency = 0
				end
				local x = (i * 13.7 + math.sin(elapsed + i) - p.X) % 36 - 18
				local y = (i * 7.9 - elapsed * (3 + i % 3) - p.Y) % 26 - 13
				local z = (i * 9.3 + elapsed * 0.6 - p.Z) % 36 - 18
				move(flake, at(p + V(x, y, z)))
			end
		end
	end)
end
return Holiday
