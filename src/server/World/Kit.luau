--!strict
-- Candy props made of plain parts. Every prop stands on `at`, with +Y up.
local config = require(game:GetService("ReplicatedStorage").Shared.WorldConfig)
local c = config.color
local V = Vector3.new
local upright = CFrame.Angles(0, 0, math.pi / 2)

local Kit = {}

local function make(parent: Instance, cf: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.CFrame = cf
	p.Parent = parent
	return p
end
Kit.block = make

function Kit.ball(parent: Instance, cf: CFrame, diameter: number, color: Color3): Part
	local p = make(parent, cf, Vector3.one * diameter, color)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Disc or pole: `height` runs along the Y axis of `cf`.
function Kit.disc(parent: Instance, cf: CFrame, diameter: number, height: number, color: Color3): Part
	local p = make(parent, cf * upright, V(height, diameter, diameter), color)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Kit.blob(parent: Instance, cf: CFrame, size: Vector3, color: Color3): Part
	local p = make(parent, cf, size, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

function Kit.solid(p: Part): Part
	p.CanCollide = true
	p.CanQuery = true
	return p
end

function Kit.lollipop(parent: Instance, at: CFrame, height: number, color: Color3)
	local size = height * 0.52
	local stick =
		Kit.solid(Kit.disc(parent, at * CFrame.new(0, height * 0.36, 0), height * 0.055, height * 0.76, c.cream))
	stick.CastShadow = true
	local face = at * CFrame.new(0, height * 0.75, 0) * CFrame.Angles(math.pi / 2, 0, 0)
	for i, k in { 1, 0.76, 0.5, 0.24 } do
		local ring =
			Kit.disc(parent, face, size * k, height * (0.07 + i * 0.012), if i % 2 == 1 then color else c.cream)
		ring.CastShadow = i == 1
	end
end

function Kit.cottonTree(parent: Instance, at: CFrame, height: number, color: Color3)
	local trunk = Kit.solid(Kit.disc(parent, at * CFrame.new(0, height * 0.3, 0), height * 0.09, height * 0.7, c.cream))
	trunk.CastShadow = true
	local light = color:Lerp(Color3.new(1, 1, 1), 0.35)
	local puffs: { { at: Vector3, size: Vector3, color: Color3 } } = {
		{ at = V(0, 0.72, 0), size = V(0.62, 0.5, 0.6), color = color },
		{ at = V(0.24, 0.6, 0.08), size = V(0.42, 0.36, 0.42), color = color },
		{ at = V(-0.25, 0.62, -0.06), size = V(0.42, 0.36, 0.42), color = color },
		{ at = V(0.04, 0.93, 0), size = V(0.4, 0.34, 0.4), color = light },
	}
	for i, puff in puffs do
		local blob = Kit.blob(parent, at * CFrame.new(puff.at * height), puff.size * height, puff.color)
		blob.CastShadow = i == 1
	end
end

function Kit.gumdrop(parent: Instance, at: CFrame, size: number, color: Color3)
	Kit.blob(parent, at * CFrame.new(0, size * 0.1, 0), V(size, size * 1.35, size), color).Name = "Gumdrop"
end

function Kit.gummyBear(parent: Instance, at: CFrame, size: number, color: Color3)
	local function blob(x: number, y: number, z: number, sx: number, sy: number, sz: number): Part
		local p = Kit.blob(parent, at * CFrame.new(V(x, y, z) * size), V(sx, sy, sz) * size, color)
		p.Transparency = 0.12
		p.Reflectance = 0.06
		return p
	end
	Kit.solid(blob(0, 0.36, 0, 0.56, 0.62, 0.46)).CastShadow = true
	blob(0, 0.78, -0.02, 0.5, 0.44, 0.42)
	for _, side in { -1, 1 } do
		blob(side * 0.18, 0.98, 0, 0.18, 0.18, 0.12)
		blob(side * 0.24, 0.48, -0.16, 0.18, 0.18, 0.32)
		blob(side * 0.17, 0.1, -0.16, 0.24, 0.22, 0.4)
		Kit.ball(parent, at * CFrame.new(V(side * 0.1, 0.83, -0.215) * size), size * 0.065, c.navy)
	end
	blob(0, 0.73, -0.2, 0.2, 0.15, 0.14)
end

function Kit.macarons(parent: Instance, at: CFrame, diameter: number, colors: { Color3 })
	local h = diameter * 0.34
	for i, color in colors do
		local layer = at * CFrame.new(0, h * (i - 0.5), 0) * CFrame.Angles(0, i, math.rad(if i % 2 == 0 then 3 else -2))
		local shell = Kit.blob(parent, layer, V(diameter, h * 1.45, diameter), color)
		shell.CastShadow = true
		Kit.solid(Kit.disc(parent, layer, diameter * 1.01, h * 0.26, c.cream))
	end
end

-- Candy cane street lamp, the hook points along -Z.
function Kit.lamp(parent: Instance, at: CFrame, color: Color3)
	local stem = Kit.solid(Kit.disc(parent, at * CFrame.new(0, 5, 0), 1, 10, c.cream))
	stem.CastShadow = true
	for y = 1.5, 9, 2.5 do
		Kit.disc(parent, at * CFrame.new(0, y, 0), 1.06, 1.1, color)
	end
	local radius = 1.9
	for i = 1, 4 do
		local a = math.pi * (i - 0.5) / 4
		local arc = at
			* CFrame.new(0, 10 + radius * math.sin(a), -radius + radius * math.cos(a))
			* CFrame.Angles(-a, 0, 0)
		Kit.disc(parent, arc, 1, 1.75, if i % 2 == 1 then color else c.cream)
	end
	local glow = Kit.ball(parent, at * CFrame.new(0, 8.9, -2 * radius), 2.3, Color3.fromHex("E6AA78"))
	glow.Material = Enum.Material.Neon
	local light = Instance.new("PointLight")
	light.Color = Color3.fromHex("FFC07A")
	light.Range = 22
	light.Brightness = 1.1
	light.Shadows = false
	light.Parent = glow
end

-- Soft ice cream swirl, used for everything from a hill to a mountain.
function Kit.swirl(parent: Instance, at: CFrame, width: number, height: number, color: Color3, layers: number)
	local step = height / layers
	for i = 1, layers do
		local k = 1 - (i - 1) / layers
		local shade = if i % 2 == 0 then color:Lerp(Color3.new(1, 1, 1), 0.3) else color
		Kit.blob(
			parent,
			at * CFrame.new(0, step * (i - 0.5), 0) * CFrame.Angles(0, i, math.rad(4)),
			V(width * k, step * 2.1, width * k),
			shade
		)
	end
end

return Kit
