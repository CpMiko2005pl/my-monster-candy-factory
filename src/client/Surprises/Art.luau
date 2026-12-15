--!strict
local V = CFrame.new
local R = CFrame.Angles
local size = Vector3.new
local hex = Color3.fromHex
local navy, cream, pink, mint, gold, purple =
	hex("2A2350"), hex("FFF1DC"), hex("FF4697"), hex("43F1CA"), hex("FFBD28"), hex("9852EE")
local colors = { mint, pink, gold, purple, cream }
local Art = {}

local function make(parent: Instance, cf: CFrame, dim: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = dim
	if shape then
		p.Shape = shape
	elseif dim.X == dim.Y and dim.Y == dim.Z then
		p.Shape = Enum.PartType.Ball
	else
		-- Ball parts force equal axes and shrink the icing and eyes to dots.
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Color = color
	p.CFrame = cf
	p.Parent = parent
	return p
end
local block = Enum.PartType.Block
local disc = Enum.PartType.Cylinder
local signs = { -1, 1 }

function Art.build(kind: string)
	local m = Instance.new("Model")
	m.Name = "Surprise" .. kind
	m.WorldPivot = CFrame.identity
	local function add(cf: CFrame, dim: Vector3, c: Color3, shape: Enum.PartType?)
		return make(m, cf, dim, c, shape)
	end
	local function eyes(base: CFrame, k: number)
		for _, i in signs do
			local eye = base * V(i * k * 0.52, 0, 0)
			add(eye, size(0.76, 1, 0.48) * k, cream)
			add(eye * V(0.04 * k, -0.05 * k, -0.18 * k), size(0.47, 0.67, 0.23) * k, navy)
			add(eye * V(-0.04 * k, 0.1 * k, -0.29 * k), size(0.16, 0.19, 0.09) * k, Color3.new(1, 1, 1))
		end
	end
	local height = 4
	if kind == "Balloon" then
		height = 8.6
		add(V(0, 5.6, 0), size(4.4, 5.1, 4.4), pink)
		add(V(-1.05, 6.85, -1.48) * R(0, 0, -0.52), size(0.53, 1.08, 0.44), cream)
		eyes(V(0, 5.6, -2.06), 1.1)
		add(V(0, 4.86, -1.97), size(0.56, 0.46, 0.24), navy)
		add(V(0, 3.08, 0), size(0.62, 0.54, 0.62), gold)
		add(V(0, 2.1, 0), size(0.1, 2.15, 0.1), cream, block)
		add(V(), size(2.6, 2.2, 2.4), purple, block)
		add(V(0, 0.92, 0), size(2.82, 0.54, 2.6), mint, block)
		add(V(), size(0.46, 2.42, 2.66), gold, block)
		add(V(), size(2.86, 2.42, 0.42), gold, block)
		for _, i in signs do
			add(V(i * 0.42, 1.43, 0) * R(0, 0, i * 0.5), size(1.02, 0.52, 0.57), gold)
		end
	elseif kind == "Gourmet" then
		add(V(), size(4.3, 4, 3.85), gold)
		eyes(V(0, 0.36, -1.79), 1.16)
		add(V(0, -0.65, -1.75), size(1.75, 0.95, 0.43), navy)
		add(V(0.22, -1.02, -1.98) * R(0.45, 0, 0.25), size(0.86, 0.81, 0.34), pink)
		for _, i in signs do
			add(V(i * 1.25, -0.36, -1.5), size(0.62, 0.29, 0.26), pink)
			add(V(i * 2, 0, 0) * R(0, 0, -i * 0.73), size(0.8, 1.88, 0.84), gold)
			add(V(i * 0.94, -1.73, -0.18), size(1.25, 0.78, 1.46), hex("E87520"))
		end
		add(V(0, 1.86, 0) * R(0, 0, math.pi / 2), size(0.5, 2.1, 2.1), purple, disc)
		for i = -1, 1 do
			local cf = V(i * 0.72, 2.36 - math.abs(i) * 0.15, 0) * R(0, 0, -i * 0.28)
			add(cf, size(0.58, 0.58, 0.68), gold, block)
			add(cf * V(0, 0.36, 0), size(0.43, 0.43, 0.43), mint)
		end
	elseif kind == "Meteor" then
		add(V(), size(5.5, 5.5, 5.5), hex("773857"))
		for j = 0, 7 do
			local a = j * math.pi / 4
			local cf = R(0, 0, a) * V(0, 2.18, -0.34) * R(0.15, 0.16, 0.12)
			add(cf, size(1.87, 1.4, 2.4), if j % 2 == 0 then hex("AF5573") else hex("90415C"), block)
			add(cf * V(0, 0.32, -1.19) * R(0, 0, 0.4), size(1.12, 0.33, 0.41), colors[j % 5 + 1], block).Material =
				Enum.Material.Neon
		end
		add(V(0, 0, -2.45), size(3.75, 3.75, 0.82), pink)
		add(V(0, 0, -2.71), size(3.18, 3.18, 0.54), cream)
		for j = 0, 4 do
			add(
				V(0, 0, -2.99) * R(0, 0, j * math.pi * 0.4) * V(0, 0.61, 0) * R(0, 0, 0.42),
				size(0.63, 1.74, 0.22),
				pink
			)
		end
		add(V(0, 0, -3.04), size(0.88, 0.88, 0.25), gold)
	else
		height = 8
		for j = 0, 4 do
			add(V(0, j * 0.72 - 1, 0), size(6.6 - j * 0.33, 0.85, 4 - j * 0.16), colors[j + 1], block)
		end
		for _, i in signs do
			for _, k in signs do
				add(V(i * 2.15, -1.95, k * 1.18), size(1.23, 1.7, 1.13), gold, block)
				add(V(i * 2.15, -2.52, k * 1.18), size(1.34, 0.66, 1.25), purple, block)
			end
			add(V(i * 1.02, 5.91, -0.44) * R(0, 0, -i * 0.28), size(0.98, 2.4, 1.04), mint, block)
			add(V(i * 1.02, 5.91, -1) * R(0, 0, -i * 0.28), size(0.53, 1.56, 0.18), pink, block)
		end
		add(V(0, 3.63, -0.43), size(4.65, 3.5, 3.8), pink, block)
		add(V(0, 2.65, -2.69), size(3.54, 1.45, 1.66), cream, block)
		eyes(V(0, 4.18, -2.4), 1.64)
		for _, i in signs do
			add(V(i * 0.7, 2.78, -3.52), size(0.34, 0.38, 0.16), navy)
			for j = 0, 2 do
				add(
					V(i * (2.5 + j * 0.54), 1.65 - j * 0.59, 0) * R(0, 0, -i * 0.48),
					size(0.63, 2.15 - j * 0.25, 1.04),
					colors[j + 1],
					block
				)
			end
		end
		add(V(0, 5.32, -1.77) * R(0, 0, 0.21), size(1.72, 1.28, 1.96), gold)
	end
	m.Parent = workspace
	return m, height
end

function Art.sweet(j: number)
	local sweet = Instance.new("Model")
	sweet.Name = "PartyCandy"
	sweet.WorldPivot = CFrame.identity
	local color = colors[j % 5 + 1]
	make(sweet, V(), size(1.07, 0.89, 0.89), color)
	for _, i in signs do
		make(sweet, V(i * 0.69, 0, 0) * R(math.pi / 4, 0, 0), size(0.35, 0.52, 0.52), color, block)
	end
	return sweet
end
return Art
