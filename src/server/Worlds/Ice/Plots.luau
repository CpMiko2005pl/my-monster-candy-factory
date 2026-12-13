--!strict
-- Ground, six plots and the factory of whoever is here. Mirrors src/server/Factory.luau, so Runtime can use either of them.
local shared = game:GetService("ReplicatedStorage").Shared
local Kit = require(shared.Worlds.Ice.Kit)
local world = require(shared.Worlds.Ice.World) :: any
local config = require(shared.Worlds.Ice.Purchases) :: any
local settings = require(shared.Settings)
local themes = require(shared.ThemeConfig)
local Art = require(script.Parent.Art)
local Door = require(script.Parent.Door)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local c = Kit.color
local origin = CF(world.origin[1], world.origin[2], world.origin[3])
local Plots = { origin = origin }

-- A look bought for Robux works here too. Without one the factory wears the colours of this world.
function Plots.colors(theme: string?): Art.Colors
	local source = if theme and theme ~= "default" and themes[theme] then themes[theme].colors else world.colors
	local out: any = {}
	for key, value in source do
		out[key] = Color3.fromHex(value)
	end
	return out
end

-- The talking oven, its mouth looks at the snow yard.
local function oven(pen: Kit.Pen)
	Kit.shadow(pen.block("Body", V(0, 4.2, 0), V(5, 7.6, 5), c.coral))
	for _, x in { -2.5, 2.5 } do
		pen.disc("Side", V(x, 4.2, 0), 7.6, 5, c.coral)
	end
	pen.block("Foot", V(0, 0.5, 0), V(9, 1, 5.8), c.night)
	pen.disc("Lips", V(0, 3, 2.5), 0.5, 4.7, c.snow, "z")
	pen.disc("Mouth", V(0, 3, 2.62), 0.5, 4, c.night, "z")
	for i, tall in { 1.9, 2.9, 1.6 } do
		local hue = if i == 2 then c.amber else c.orange
		Kit.glow(pen.blob("Flame", V((i - 2) * 1.05, 1.3 + tall / 2, 2.8), V(1.2, tall, 0.5), hue))
	end
	pen.blob("Snow", V(0, 8.2, 0), V(9.4, 1.9, 6), c.snow)
	for _, side in { -1, 1 } do
		pen.ball("Eye", V(side * 1.15, 6.6, 2.1), 1.7, c.snow)
		pen.ball("Pupil", V(side * 1.05, 6.5, 2.7), 0.95, c.night)
		pen.ball("Cheek", V(side * 2.9, 5.2, 1.9), 1.2, c.berry)
	end
	pen.disc("Pipe", V(2.2, 10, -0.8), 4, 1.6, c.night)
	pen.disc("Pipe", V(2.2, 12, -0.8), 0.7, 2.4, c.night)
	Kit.motion(pen.ball("Smoke", V(2.2, 13.8, -0.8), 1.8, c.snow), "Bubble")
end

-- Deep fresh snow in front of the factory: this is where balls are rolled.
local function yard(pen: Kit.Pen)
	local y = world.snow.yard
	local at = pen.at(CF(y.x, 0, y.z))
	at.block("Yard", V(0, 0.15, 0), V(2 * y.halfX, 0.3, 2 * y.halfZ), c.snow)
	for i = -2, 2 do
		at.blob("Heap", V(i * 7, 0.2, (i % 3 - 1) * 8), V(6, 0.8, 4.6), c.snow)
	end
	for _, side in { -1, 1 } do
		at.blob("Bank", V(side * y.halfX, 0.2, 0), V(3, 1.5, 2 * y.halfZ + 2), c.snow)
		at.disc("Flag", V(side * y.halfX, 2.4, y.halfZ), 4.8, 0.3, c.coral)
		at.block("Flag", V(side * (y.halfX - 1.1), 4.1, y.halfZ), V(2.2, 1.3, 0.14), c.amber)
	end
end

function Plots.plot(i: number): Model
	local cf = origin * A(0, 2 * math.pi * (i - 1) / settings.plots, 0) * CF(0, 0, -settings.radius)
	local m = Instance.new("Model")
	m.Name = "IcePlot" .. i
	m.WorldPivot = cf
	local pen = Kit.pen(m, cf)
	Kit.solid(pen.block("Base", V(0, 0.2, 0), V(62, 0.4, 44), c.ice:Lerp(c.lilac, 0.3):Lerp(c.snow, 0.35)))
	pen.block("Inset", V(0, 0.41, -5), V(58, 0.04, 29), c.deep)
	for _, z in { -19, 9 } do
		pen.block("Trim", V(0, 0.45, z), V(58, 0.08, 0.4), c.amber)
	end
	yard(pen)
	local stove = Instance.new("Model")
	stove.Name = "Oven"
	stove.Parent = m
	local spot = world.snow.oven
	oven(Kit.pen(stove, cf * CF(spot.x, 0.4, spot.z)))
	m.Parent = workspace
	return m
end

-- Looks after the 1st, 3rd and 5th winter recipe: glowing edges, northern lights over the roof, crystal corners.
function Plots.style(plot: Model, rebirths: number, theme: string?)
	local colors = Plots.colors(theme)
	local tier = 0
	for i, needed in world.looks do
		if rebirths >= needed then
			tier = i
		end
	end
	for _, p in plot:GetChildren() do
		if p.Name == "Trim" and p:IsA("BasePart") then
			p.Color = if tier >= 1 then colors.glow else colors.stripe
			p.Material = if tier >= 1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		elseif p.Name == "Inset" and p:IsA("BasePart") then
			p.Color = if tier >= 3 then colors.ink else colors.shell
		end
	end
	local old = plot:FindFirstChild("Look")
	if old then
		old:Destroy()
	end
	if tier < 2 then
		return
	end
	local look = Instance.new("Model")
	look.Name = "Look"
	local pen = Kit.pen(look, plot.WorldPivot)
	for _, side in { -1, 1 } do
		local from, to = V(side * 2 - 26, 27, -24), V(side * 2 + 26, 27, -24)
		Kit.aurora(pen, from, to, 11, side * 0.3, if side < 0 then c.mint else c.lilac, c.deep, 0.14)
	end
	if tier >= 3 then
		for _, side in { -1, 1 } do
			Kit.crystals(pen.at(CF(side * 29.5, 0.2, 20.5)), 7, 3, colors.trim)
		end
	end
	look.Parent = plot
end

function Plots.open(plot: Model): Model
	local cf = plot.WorldPivot
	local m = Instance.new("Model")
	m.Name = "Factory"
	m.WorldPivot = cf
	m:SetAttribute("World", world.id)
	m:SetAttribute("Theme", plot:GetAttribute("Theme"))
	local pen = Kit.pen(m, cf)
	pen.disc("Pad", V(4, 0.56, 14), 0.3, 7, c.mint)
	pen.disc("Pile", V(21, 0.56, 10), 0.3, 7, c.ice)
	for i = 1, 3 do
		pen.disc("Coin" .. i, V(20, 1, 10), 0.2, 1.9, c.ice)
	end
	m.Parent = plot
	return m
end

function Plots.build(m: Model, i: number)
	local item = Instance.new("Model")
	item.Name = config.purchases[i].id
	item.WorldPivot = m.WorldPivot
	local colors = Plots.colors(m:GetAttribute("Theme") :: string?)
	if i == 1 then
		local pen = Kit.pen(item, m.WorldPivot)
		local length = settings.beltEnd - settings.beltStart
		pen.block("Belt", V(settings.beltStart + length / 2, 1, 0), V(length, 1.2, 4), colors.ink)
		for x = settings.beltStart, settings.beltEnd, 3 do
			pen.block("Rib", V(x, 1.62, 0), V(0.18, 0.1, 4), colors.trim)
		end
	end
	Art.build(item.Name, item, m.WorldPivot, colors)
	item.Parent = m
end

function Plots.offer(m: Model, count: number, price: number)
	local item = config.purchases[count + 1]
	local pad = m:FindFirstChild("Pad") :: Part
	local alternate = count % 2 == 1
	pad.Position = m.WorldPivot
		* V(if not item then -10 elseif alternate then 13 else 4, 0.56, if alternate then 18 else 14)
	pad.Color = if item then c.mint else c.berry
	m:SetAttribute("Price", price)
	m:SetAttribute("Count", count)
end

function Plots.pile(m: Model, amount: number)
	m:SetAttribute("Amount", amount)
	for i = 1, 3 do
		local coin = m:FindFirstChild("Coin" .. i) :: Part
		local h = math.clamp(math.log10(1 + amount) * 0.7 - (i - 1) * 0.6, 0.15, 5)
		coin.Transparency = if amount > 0 then 0 else 1
		coin.Size = V(h, 1.9, 1.9)
		coin.Position = m.WorldPivot * V(18 + 1.6 * i, 0.72 + h / 2, if i == 2 then 9 else 10.4)
	end
end

-- `s` is p.worlds.ice. The client draws snowmen and balls from the attributes.
function Plots.restore(plot: Model, s: any): Model
	Plots.style(plot, s.rebirths, plot:GetAttribute("Theme") :: string?)
	plot:SetAttribute("Snowmen", s.snowmen)
	plot:SetAttribute("Balls", s.balls)
	local m = Plots.open(plot)
	for i = 1, s.count do
		Plots.build(m, i)
	end
	return m
end

-- Call once. Everything else on the island is scenery built by each client that comes here.
function Plots.start(): ({ Model }, Model)
	local ground = Instance.new("Folder")
	ground.Name = "IceGround"
	local pen = Kit.pen(ground, origin)
	Kit.solid(pen.disc("Floor", V(0, -2, 0), 4, 268, c.shade))
	local count, radius = 14, 131
	for i = 1, count do
		local wall = pen.at(A(0, 2 * math.pi * i / count, 0))
			.block("Barrier", V(0, 30, -radius), V(2 * radius * math.tan(math.pi / count) + 2, 70, 4), c.snow)
		wall.CanCollide = true
		wall.Transparency = 1
	end
	ground.Parent = workspace
	local plots = {}
	for i = 1, settings.plots do
		plots[i] = Plots.plot(i)
	end
	local back = Door.build(ground, origin * CF(0, 0, 0) * A(0, math.rad(world.door), 0) * CF(0, 0, -44), "oven")
	return plots, back
end

return Plots
