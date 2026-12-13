--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.WorldConfig)
local settings = require(shared.Settings)
local Kit = require(script.Parent.Kit)
local Ground = require(script.Parent.Ground)
local c, candies = config.color, config.candies
local V = Vector3.new
local rad = math.rad
local rng = Random.new(2026)

local Scenery = {}

-- Frame at `degrees` around the island and `r` studs from the middle, facing the middle.
local function polar(degrees: number, r: number, spin: number?): CFrame
	local out = CFrame.Angles(0, rad(degrees), 0) * CFrame.new(0, 0, -r)
	local p = out.Position
	return CFrame.new(0, Ground.height(p.X, p.Z), 0) * out * CFrame.Angles(0, math.pi + rad(spin or 0), 0)
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function clear(x: number, z: number, margin: number): boolean
	if x * x + z * z < (config.plazaRadius + margin) ^ 2 then
		return false
	end
	for i = 1, settings.plots do
		local frame = CFrame.Angles(0, 2 * math.pi * (i - 1) / settings.plots, 0)
		local p = frame:PointToObjectSpace(V(x, 0, z))
		local half = config.plotHalf + Vector3.one * margin
		if math.abs(p.X) < half.X and math.abs(p.Z + settings.radius) < half.Z then
			return false
		elseif math.abs(p.X) < config.pathWidth / 2 + margin and p.Z < 0 and -p.Z < settings.radius then
			return false
		end
	end
	return true
end

local function plaza(parent: Instance)
	local r = config.plazaRadius
	local icing = Kit.solid(Kit.disc(parent, CFrame.new(0, -1, 0), 2 * config.flatRadius, 2, Color3.fromHex("F09CC6")))
	icing.Name = "Icing"
	Kit.solid(Kit.disc(parent, CFrame.new(0, -1.15, 0), 2 * config.flatRadius + 9, 2, c.chocolate)).Name = "Chocolate"
	Kit.disc(parent, CFrame.new(0, -0.95, 0), 140, 2, Color3.fromHex("F6AFD2"))
	Kit.disc(parent, CFrame.new(0, -0.92, 0), 2 * r + 14, 2, Color3.fromHex("FBC6DF"))
	local cookie = Kit.solid(Kit.disc(parent, CFrame.new(0, -0.35, 0), 2 * r, 1, c.cookie))
	cookie.Name = "Cookie"
	Kit.disc(parent, CFrame.new(0, -0.33, 0), 2 * r - 5, 1, c.cookie:Lerp(c.cream, 0.28))
	for i = 1, 22 do
		local at = polar(i * 137.5, rng:NextNumber(config.seatRadius + 3, r - 4))
		local size = rng:NextNumber(1.8, 3)
		Kit.blob(parent, at * CFrame.new(0, 0.2, 0), V(size, 0.6, size * 0.8), c.chocolate)
	end
	for i = 0, 53 do
		local degrees = i * 360 / 54
		local off = (degrees + 30) % 60 - 30
		if math.abs(off) > 12 then
			Kit.blob(
				parent,
				polar(degrees, r) * CFrame.new(0, 0.3, 0),
				V(4.4, 2.2, 3.2),
				if i % 2 == 0 then c.cream else c.rose
			)
		end
	end

	local seat, top = config.seatRadius, config.seatHeight
	local cake = Kit.solid(Kit.disc(parent, CFrame.new(0, top / 2 - 0.2, 0), 2 * seat, top + 0.2, c.pink))
	cake.CastShadow = true
	Kit.disc(parent, CFrame.new(0, 0.5, 0), 2 * seat + 1.4, 1, c.chocolate)
	Kit.solid(Kit.disc(parent, CFrame.new(0, top, 0), 2 * seat + 0.8, 0.7, c.cream))
	for i = 1, 26 do
		local drip = rng:NextNumber(1.4, 2.8)
		Kit.blob(
			parent,
			polar(i * 360 / 26, seat + 0.15) * CFrame.new(0, top - drip / 2 + 0.2, 0),
			V(2.8, drip, 1.1),
			c.cream
		)
	end
	-- Round and taller than a jump, so the giant can turn around without pushing anybody.
	for i = 0, 2 do
		local guard = Kit.solid(
			Kit.block(parent, CFrame.Angles(0, rad(i * 60), 0) * CFrame.new(0, 24, 0), V(22, 42, 38), c.cream)
		)
		guard.Name = "GluttonGuard"
		guard.Transparency = 1
		guard.CanQuery = false
	end
end

local function path(parent: Instance, degrees: number, k: number)
	local near, far = config.plazaRadius - 1.5, settings.radius - config.plotHalf.Z
	local length = far - near
	local mid = polar(degrees, near + length / 2)
	Kit.solid(Kit.block(parent, mid * CFrame.new(0, -0.35, 0), V(config.pathWidth, 1, length), c.cream)).Name = "Path"
	for i = 0, 4 do
		local z = -length / 2 + (i + 0.5) * length / 5
		Kit.block(parent, mid * CFrame.new(0, 0.16, z), V(config.pathWidth - 3, 0.06, length / 5 - 1.4), c.rose)
	end
	for _, side in { -1, 1 } do
		for i = 0, 5 do
			local at = mid * CFrame.new(side * config.pathWidth / 2, 0, -length / 2 + 4 + i * 5.6)
			Kit.gumdrop(parent, at, 1.9, candies[(i + k) % #candies + 1])
		end
		local lamp = mid
			* CFrame.new(side * (config.pathWidth / 2 + 5), 0, -5)
			* CFrame.Angles(0, side * math.pi / 2, 0)
		Kit.lamp(parent, lamp, if k % 2 == 0 then c.pink else c.mint)
	end
end

local function meadow(parent: Instance, degrees: number, k: number)
	local cotton = { c.rose, c.lilac, Color3.fromHex("A8F0D8") }
	local function color(i: number): Color3
		return candies[(k * 3 + i) % #candies + 1]
	end
	local between = degrees + 30
	Kit.gummyBear(parent, polar(between, 57), 8.5, color(0))
	Kit.gumdrop(parent, polar(between + 8, 62), 4, color(1))
	Kit.gumdrop(parent, polar(between - 7, 64), 3, color(2))
	Kit.lollipop(parent, polar(between + 1, 80, 12), 21, color(3))
	Kit.lollipop(parent, polar(between - 5, 84, -14), 14, color(5))
	Kit.cottonTree(parent, polar(between + 6, 96, 40), 17, cotton[k % 3 + 1])
	Kit.macarons(parent, polar(between - 6, 101), 7, { color(4), color(6), color(1) })
	Kit.cottonTree(parent, polar(between - 9, 118, 90), 21, cotton[(k + 1) % 3 + 1])
	Kit.lollipop(parent, polar(between + 10, 121, -8), 18, color(6))
	Kit.gumdrop(parent, polar(between + 2, 112), 5, color(7))
	Kit.gummyBear(parent, polar(between + 3, 142, 160), 7, color(2))

	-- Skyline right behind the factory: the first thing a new player sees.
	for i, spot in { { -17, 138, 22 }, { -9, 146, 25 }, { 2, 141, 23 }, { 12, 147, 26 } } do
		Kit.cottonTree(
			parent,
			polar(degrees + spot[1], spot[2], i * 70) * CFrame.new(0, -1, 0),
			spot[3],
			cotton[(k + i) % 3 + 1]
		)
	end
	for i, spot in { { -13, 133, 24 }, { -4, 148, 32 }, { 7, 135, 27 }, { 18, 140, 20 } } do
		Kit.lollipop(
			parent,
			polar(degrees + spot[1], spot[2], (i - 2) * 9) * CFrame.new(0, -1, 0),
			spot[3],
			color(i * 2)
		)
	end
end

local function sprinkles(parent: Instance)
	local left, tries = 150, 0
	while left > 0 and tries < 4000 do
		tries += 1
		local at = polar(rng:NextNumber(0, 360), math.sqrt(rng:NextNumber(40 ^ 2, 123 ^ 2)), rng:NextNumber(0, 360))
		if clear(at.X, at.Z, 2) then
			left -= 1
			Kit.disc(
				parent,
				at * CFrame.new(0, 0.15, 0) * CFrame.Angles(math.pi / 2, 0, 0),
				0.75,
				2.4,
				candies[left % #candies + 1]
			)
		end
	end
end

local function horizon(parent: Instance)
	local tones =
		{ Color3.fromHex("D58BEA"), Color3.fromHex("FF9CCB"), Color3.fromHex("8FE0CF"), Color3.fromHex("FFC79B") }
	for i = 1, 13 do
		local at = CFrame.Angles(0, rad(i * 360 / 13 + rng:NextNumber(-8, 8)), 0)
			* CFrame.new(0, config.seaLevel - 12, -rng:NextNumber(330, 430))
		local width = rng:NextNumber(105, 165)
		Kit.swirl(parent, at, width, width * rng:NextNumber(0.6, 0.95), tones[i % 4 + 1], 5)
		Kit.blob(
			parent,
			at * CFrame.new(width * 0.6, 0, 30),
			V(width * 0.8, width * 0.45, width * 0.6),
			tones[(i + 1) % 4 + 1]
		)
	end
	for i = 1, 11 do
		local at = CFrame.Angles(0, rad(i * 360 / 11), 0)
			* CFrame.new(0, rng:NextNumber(95, 150), -rng:NextNumber(260, 380))
		local size = rng:NextNumber(30, 48)
		for j, puff in { V(0, 0, 0), V(0.7, -0.1, 0), V(-0.65, -0.12, 0.1), V(0.15, 0.25, 0) } do
			local blob = Kit.blob(
				parent,
				at * CFrame.new(puff * size),
				V(1.25, 0.6, 0.8) * size * (if j == 1 then 1 else 0.75),
				c.rose
			)
			blob.Transparency = 0.08
		end
	end
end

-- Invisible ring in the shallow water: you can swim to it, never past it.
local function barrier(parent: Instance)
	local count, r = 28, config.barrierRadius
	local width = 2 * r * math.tan(math.pi / count) + 2
	for i = 1, count do
		local wall = Kit.block(
			parent,
			CFrame.Angles(0, 2 * math.pi * i / count, 0) * CFrame.new(0, 60, -r),
			V(width, 160, 4),
			c.cream
		)
		wall.Name = "Barrier"
		wall.CanCollide = true
		wall.Transparency = 1
	end
end

function Scenery.build(parent: Instance)
	plaza(folder(parent, "Plaza"))
	for k = 1, settings.plots do
		local degrees = 360 * (k - 1) / settings.plots
		path(folder(parent, "Path" .. k), degrees, k)
		meadow(folder(parent, "Meadow" .. k), degrees, k)
	end
	sprinkles(folder(parent, "Sprinkles"))
	horizon(folder(parent, "Horizon"))
	barrier(folder(parent, "Barrier"))
end

return Scenery
