--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local settings = require(shared.Settings)
local config = require(shared.Purchases)
local FactoryArt = require(script.Parent.FactoryArt)
local themes = require(shared.ThemeConfig)
local V = Vector3.new
local navy, pink, mint, cream, purple, gold =
	Color3.fromHex("2A2350"),
	Color3.fromHex("FF6FB5"),
	Color3.fromHex("5FE3B4"),
	Color3.fromHex("FFF1DC"),
	Color3.fromHex("965AEB"),
	Color3.fromHex("FFCA44")
local disc = Enum.PartType.Cylinder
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

function Factory.style(plot: Model, rebirths: number)
	local colors = themes[plot:GetAttribute("Theme") or "default"].colors
	local tier = 0
	for i, needed in settings.styleMilestones do
		if rebirths >= needed then
			tier = i
		end
	end
	plot.Base.Color = Color3.fromHex(colors.light)
	plot.Inset.Color = Color3.fromHex(if tier >= 2 then colors.ink else colors.shell)
	for _, trim in plot:GetChildren() do
		if trim.Name == "Trim" and trim:IsA("BasePart") then
			trim.Color =
				Color3.fromHex(if tier >= 3 then colors.glow elseif tier >= 1 then colors.trim else colors.stripe)
			trim.Material = if tier >= 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end
function Factory.open(plot: Model)
	local cf = plot:GetPivot()
	local m = model(plot, "Factory", cf)
	m:SetAttribute("Theme", plot:GetAttribute("Theme"))
	m:SetAttribute("VIP", plot:GetAttribute("VIP"))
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
	FactoryArt.build(id, item, cf, m:GetAttribute("Theme"))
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
		local hidden = if amount > 0 then 0 else 1
		if coin.Transparency == hidden and math.abs(coin.Size.X - h) < 0.1 then
			continue -- too small to see, so do not send it to every player
		end
		coin.Transparency = hidden
		coin.Size = V(h, 1.9, 1.9)
		coin.Position = m:GetPivot() * V(18 + 1.6 * i, 0.72 + h / 2, if i == 2 then 9 else 10.4)
	end
end
function Factory.restore(plot: Model, p: any): Model
	Factory.style(plot, p.rebirths)
	local m = Factory.open(plot)
	for i = 1, #config.purchases do
		if i <= p.count or (p.ahead and p.ahead[config.purchases[i].id]) then
			Factory.build(m, i)
		end
	end
	return m
end
return Factory
