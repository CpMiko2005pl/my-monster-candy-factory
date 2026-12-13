--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local settings = require(shared.Settings)
local config = require(shared.Purchases)
local V = Vector3.new
local navy, pink, mint, cream, purple, gold =
	Color3.fromHex("2A2350"),
	Color3.fromHex("FF6FB5"),
	Color3.fromHex("5FE3B4"),
	Color3.fromHex("FFF1DC"),
	Color3.fromHex("965AEB"),
	Color3.fromHex("FFCA44")
local ball, disc = Enum.PartType.Ball, Enum.PartType.Cylinder
local Factory = {}

local function part(
	parent: Instance,
	origin: CFrame,
	name: string,
	pos: Vector3,
	size: Vector3,
	color: Color3,
	shape: Enum.PartType?,
	glow: boolean?
)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.CFrame = origin * CFrame.new(pos) * (if shape == disc then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity)
	p.Parent = parent
	return p
end
local function model(parent: Instance, name: string, origin: CFrame)
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = origin
	m.Parent = parent
	return m
end

function Factory.plot(i: number)
	local cf = CFrame.Angles(0, 2 * math.pi * (i - 1) / settings.plots, 0) * CFrame.new(0, 0, -settings.radius)
	local m = model(workspace, "Plot" .. i, cf)
	local base = part(m, cf, "Base", V(0, 0.2, 0), V(62, 0.4, 44), cream)
	base.CanCollide = true
	part(m, cf, "Inset", V(0, 0.41, -5), V(58, 0.04, 29), purple)
	for _, z in { -19, 9 } do
		part(m, cf, "Trim", V(0, 0.45, z), V(58, 0.08, 0.4), pink)
	end
	return m
end

local function machine(x: number, color: Color3)
	return function(m: Model, cf: CFrame)
		local at = cf * CFrame.new(x, 0, -6)
		part(m, at, "Foot", V(0, 1, 0), V(5, 1.3, 5), navy)
		part(m, at, "Drum", V(0, 4, 0), V(5, 4.8, 4.8), color, disc)
		part(m, at, "Collar", V(0, 6.6, 0), V(0.6, 5.3, 5.3), cream, disc)
		part(m, at, "Dome", V(0, 7, 0), V(4.6, 4.6, 4.6), color, ball)
		part(m, at, "Spout", V(0, 3.2, 2.9), V(3, 2, 2.5), cream)
		part(m, at, "Mouth", V(0, 3.2, 4.2), V(2, 1.2, 0.2), navy)
		for _, dx in { -0.9, 0.9 } do
			part(m, at, "Light", V(dx, 5, 2.2), V(0.55, 0.8, 0.55), navy, ball)
		end
	end
end
local function arch(x: number, color: Color3)
	return function(m: Model, cf: CFrame)
		for _, z in { -2.6, 2.6 } do
			part(m, cf, "Post", V(x, 3, z), V(1, 5, 0.8), color)
		end
		part(m, cf, "Glaze", V(x, 5.6, 0), V(1.7, 1, 6.6), cream)
		for z = -2, 2 do
			part(m, cf, "Drop", V(x, 5, z), V(0.8, 1.3, 0.8), color, ball, true)
		end
	end
end
local function window(z: number, color: Color3)
	return function(m: Model, cf: CFrame)
		local at = cf * CFrame.new(24, 0, z)
		part(m, at, "Counter", V(0, 1.6, 0), V(5, 2.4, 6), color)
		part(m, at, "Shelf", V(0, 3, 0), V(6, 0.5, 7), cream)
		for _, dz in { -2.7, 2.7 } do
			part(m, at, "Pillar", V(0, 5, dz), V(0.6, 5, 0.6), navy)
		end
		for i = -3, 3 do
			part(m, at, "Awning", V(0, 7.6, i), V(6, 1, 1), if i % 2 == 0 then color else cream)
		end
	end
end
local function tower(x: number, h: number, color: Color3)
	return function(m: Model, cf: CFrame)
		part(m, cf, "Tower", V(x, h / 2, -14), V(h, 5, 5), color, disc)
		for y = 3, h, 4 do
			part(m, cf, "Ring", V(x, y, -14), V(0.7, 5.4, 5.4), cream, disc)
		end
		part(m, cf, "Crown", V(x, h, -14), V(6, 6, 6), color, ball)
	end
end

local builders: { [string]: (Model, CFrame) -> () } = {
	strawberry_machine = machine(-21, pink),
	serving_window = window(0, pink),
	sugar_glazer = arch(-14, mint),
	lime_machine = machine(-15, Color3.fromHex("B7EA50")),
	striped_walls = function(m, cf)
		for x = -27, 27, 3 do
			part(m, cf, "Stripe", V(x, 5, -18), V(3, 10, 1), if x % 2 == 0 then pink else cream)
		end
	end,
	sprinkle_shaker = arch(-6, pink),
	chili_machine = machine(-9, Color3.fromHex("FF504B")),
	second_window = window(-8, mint),
	neon_roof = function(m, cf)
		part(m, cf, "Roof", V(0, 11, -11), V(58, 1.2, 16), navy)
		part(m, cf, "Neon", V(0, 11, -2.9), V(58, 0.45, 0.3), pink, nil, true)
		local sign = part(m, cf, "Sign", V(0, 13, -3), V(19, 3.5, 0.7), purple)
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Back
		surface.Parent = sign
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = cream
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = "CANDY"
		label.Parent = surface
	end,
	fizzy_machine = machine(-3, Color3.fromHex("55CDFF")),
	choco_waterfall = arch(1, Color3.fromHex("A45136")),
	mint_machine = machine(3, mint),
	upper_floor = function(m, cf)
		part(m, cf, "Loft", V(0, 14, -12), V(38, 5, 9), pink)
		for x = -16, 16, 4 do
			part(m, cf, "Pane", V(x, 14, -7.4), V(3, 3, 0.3), cream)
		end
	end,
	jelly_machine = machine(9, Color3.fromHex("FF8F46")),
	helper_monsters = function(m, cf)
		for _, x in { -26, 27 } do
			part(m, cf, "HelperStand", V(x, 1, 5), V(1, 4, 4), mint, disc)
		end
	end,
	gift_wrapper = arch(9, purple),
	thunder_machine = machine(15, gold),
	candy_garden = function(m, cf)
		for z = -13, 7, 5 do
			part(m, cf, "Stick", V(-28, 3, z), V(0.5, 6, 0.5), cream)
			part(m, cf, "Pop", V(-28, 6, z), V(3.6, 3.6, 3.6), if z % 2 == 0 then mint else pink, ball)
		end
	end,
	turbo_belts = function(m, cf)
		for _, z in { -2, 2 } do
			part(m, cf, "Strip", V(-1, 1.8, z), V(44, 0.3, 0.2), mint, nil, true)
		end
	end,
	galaxy_machine = machine(21, purple),
	rainbow_glaze = arch(17, gold),
	castle_tower = tower(-23, 21, purple),
	royal_window = window(-16, gold),
	golden_chimney = tower(16, 23, gold),
}
function Factory.open(plot: Model)
	local cf = plot:GetPivot()
	local m = model(plot, "Factory", cf)
	part(m, cf, "Pad", V(4, 0.56, 14), V(0.3, 7, 7), mint, disc)
	part(m, cf, "Pile", V(21, 0.56, 10), V(0.3, 7, 7), gold, disc)
	for i = 1, 3 do
		part(m, cf, "Coin" .. i, V(20, 1, 10), V(0.2, 1.9, 1.9), gold, disc)
	end
	return m
end
function Factory.build(m: Model, i: number)
	local cf = m:GetPivot()
	local id = config.purchases[i].id
	local item = model(m, id, cf)
	if i == 1 then
		local length = settings.beltEnd - settings.beltStart
		local mid = settings.beltStart + length / 2
		part(
			item,
			cf,
			"Belt",
			V(mid, 1, 0),
			V(length, 1.2, 4),
			if m.Parent and m.Parent:GetAttribute("VIP") then gold else navy
		)
		for x = settings.beltStart, settings.beltEnd, 3 do
			part(item, cf, "Rib", V(x, 1.62, 0), V(0.18, 0.1, 4), purple)
		end
	end
	builders[id](item, cf)
end
function Factory.offer(m: Model, count: number, price: number)
	local item = config.purchases[count + 1]
	local pad = m.Pad
	local alternate = count % 2 == 1
	pad.Position = m:GetPivot()
		* V(if not item then -10 elseif alternate then 13 else 4, 0.56, if alternate then 18 else 14)
	pad.Color = if item then mint else pink
	m:SetAttribute("Price", price)
	m:SetAttribute("Count", count)
end
function Factory.pile(m: Model, amount: number)
	m:SetAttribute("Amount", amount)
	for i = 1, 3 do
		local coin = m:FindFirstChild("Coin" .. i) :: Part
		local h = math.clamp(math.log10(1 + amount) * 0.7 - (i - 1) * 0.6, 0.15, 5)
		coin.Transparency = if amount > 0 then 0 else 1
		coin.Size = V(h, 1.9, 1.9)
		coin.Position = m:GetPivot() * V(18 + 1.6 * i, 0.72 + h / 2, if i == 2 then 9 else 10.4)
	end
end
return Factory
