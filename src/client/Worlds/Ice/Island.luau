--!strict
-- Scenery of the ice world. Only the client that is there builds it, so the first world pays nothing for it.
local shared = game:GetService("ReplicatedStorage").Shared
local Kit = require(shared.Worlds.Ice.Kit)
local world = require(shared.Worlds.Ice.World) :: any
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local c = Kit.color
local candies = { c.berry, c.mint, c.amber, c.lilac, c.coral, c.deep }
local PLOTS = 6
local Island = {}
export type Handle = { model: Model, setHunger: (number) -> (), destroy: () -> () }

-- `degrees` around the middle, `r` studs away, looking at the middle.
local function polar(degrees: number, r: number, spin: number?): CFrame
	return A(0, rad(degrees), 0) * CF(0, 0, -r) * A(0, rad(spin or 0), 0)
end

local function pond(pen: Kit.Pen)
	pen.disc("Sea", V(0, -6, 0), 2, 1900, c.ice:Lerp(c.deep, 0.25):Lerp(c.snow, 0.25))
	pen.disc("Shore", V(0, -3.4, 0), 3, 284, c.snow)
	pen.disc("Meadow", V(0, 0.02, 0), 0.1, 256, c.shade:Lerp(c.ice, 0.18))
	pen.disc("Rim", V(0, 0.1, 0), 0.2, 80, c.snow)
	local ice = pen.disc("Pond", V(0, 0.2, 0), 0.2, 74, c.ice)
	ice.Reflectance = 0.2
	pen.disc("Deep", V(0, 0.24, 0), 0.2, 58, c.ice:Lerp(c.deep, 0.45)).Reflectance = 0.2
	for i = 1, 9 do
		-- Skate marks: short bright strokes that follow a circle.
		local at = pen.at(polar(i * 137, 24 + (i % 3) * 4.6))
		at.block("Skate", V(0, 0.34, 0), V(9, 0.05, 0.35), c.snow, A(0, (i % 3 - 1) * 0.25, 0))
	end
	for i = 0, 35 do
		local degrees = i * 10
		if math.abs((degrees + 30) % 60 - 30) > 8 then
			local size = 4 + (i * 7 % 5) * 0.5
			pen.at(polar(degrees, 38.5)).blob("Bank", V(0, 0.3, 0), V(6.6, size * 0.5, size), c.snow)
		end
	end
end

local function path(pen: Kit.Pen, degrees: number)
	local at = pen.at(polar(degrees, 0))
	for _, side in { -1, 1 } do
		Kit.lantern(at.at(CF(side * 10.5, 0, -41)), 6.5, c.amber)
	end
end

local function meadow(pen: Kit.Pen, degrees: number, k: number)
	local function at(turn: number, r: number, spin: number?): Kit.Pen
		return pen.at(polar(degrees + turn, r, spin))
	end
	Kit.igloo(at(2, 104, 12), 17)
	Kit.popsicle(at(-5, 87, 18), 15, candies[k], candies[k % 6 + 1])
	Kit.popsicle(at(6, 84, -14), 11, candies[(k + 2) % 6 + 1], c.snow)
	Kit.crystals(at(-9, 100), 12, 4, c.ice)
	Kit.crystals(at(12, 108), 9, 3, if k % 2 == 0 then c.lilac else c.mint)
	Kit.penguin(at(2, 79, 10), 4.6, c.night)
	Kit.penguin(at(-3, 76, -20), 3.2, c.deep)
	for i, spot in { { -11, 112, 15 }, { 10, 119, 19 }, { -4, 121, 22 }, { 16, 121, 14 } } do
		Kit.pine(at(spot[1], spot[2]), spot[3], if (i + k) % 2 == 0 then c.pine else c.pine:Lerp(c.ice, 0.5))
	end
	for i, spot in { { 6, 94, 12 }, { -8, 92, 9 }, { 1, 113, 16 } } do
		at(spot[1], spot[2], i * 40).blob("Drift", V(0, 0, 0), V(spot[3], spot[3] * 0.26, spot[3] * 0.7), c.snow)
	end
end

-- Big pines right behind the factory, then peaks outside the barrier.
local function horizon(pen: Kit.Pen, degrees: number, k: number)
	for i, spot in { { -14, 127, 25 }, { -5, 129, 31 }, { 6, 128, 27 }, { 15, 126, 23 } } do
		Kit.pine(
			pen.at(polar(degrees + spot[1], spot[2])),
			spot[3],
			if i % 2 == 0 then c.pine else c.pine:Lerp(c.deep, 0.35)
		)
	end
	for i, spot in { { -22, 168, 62, 64 }, { 2, 188, 84, 98 }, { 24, 164, 54, 50 } } do
		local at = pen.at(polar(degrees + spot[1], spot[2], i * 25))
		local width, height = spot[3], spot[4]
		at.blob("Peak", V(0, -4, 0), V(width, height * 1.1, width), c.deep:Lerp(c.shade, 0.5))
		at.blob("Peak", V(width * 0.04, height * 0.27, 0), V(width * 0.66, height * 0.72, width * 0.66), c.snow)
		at.blob("Foot", V(width * 0.3, -3, width * 0.3), V(width * 0.8, height * 0.35, width * 0.6), c.shade)
	end
	local floe = pen.at(polar(degrees + 11 * k, 300 + 18 * k))
	floe.disc("Floe", V(0, -4.4, 0), 2, 60, c.snow)
	Kit.crystals(floe.at(CF(0, -4, 0)), 70, 3, c.ice)
end

-- Three curtains of northern lights.
local function aurora(pen: Kit.Pen)
	for band, hue in { c.mint, c.ice, c.lilac } do
		for i = 0, 2 do
			local start = band * 120 + i * 34
			local from = polar(start, 300 + 25 * (i % 2)).Position + V(0, 130 + band * 12, 0)
			local to = polar(start + 38, 325 - 25 * (i % 2)).Position + V(0, 130 + band * 12, 0)
			Kit.aurora(pen, from, to, 70, if i % 2 == 0 then 0.35 else -0.35, hue, if i == 2 then c.lilac else c.mint)
		end
	end
end

-- The Great Snowman swells together with the Gobbler's belly of the whole server.
local function giant(pen: Kit.Pen)
	Kit.shadow(pen.blob("Body", V(0, 8, 0), V(25, 19, 25), c.snow))
	Kit.shadow(pen.blob("Body", V(0, 21, 0), V(18, 15, 17.5), c.snow))
	Kit.shadow(pen.blob("Head", V(0, 32.5, 0), V(14.5, 13, 14), c.snow))
	pen.disc("Scarf", V(0, 27.2, 0), 2.6, 13.2, c.coral)
	pen.disc("Scarf", V(0, 27.2, 0), 0.9, 13.5, c.amber)
	pen.block("Scarf", V(4, 22.6, 7.6), V(3, 8.4, 1.2), c.coral, A(-0.2, 0.35, 0.16))
	for _, side in { -1, 1 } do
		pen.ball("Eye", V(side * 2.9, 34.4, 5.4), 3.9, c.snow)
		pen.ball("Pupil", V(side * 2.75, 34.3, 6.75), 2.2, c.night)
		pen.ball("Gleam", V(side * 2.75 + 0.45, 35, 7.6), 0.65, c.snow)
		pen.ball("Cheek", V(side * 4.9, 31, 4.1), 2.6, c.berry:Lerp(c.snow, 0.35))
		pen.disc("Muff", V(side * 7.2, 33, 0), 2.4, 6.2, c.deep, "x")
		pen.disc("Muff", V(side * 8.3, 33, 0), 0.6, 4.2, c.amber, "x")
		pen.disc("Arm", V(side * 11.4, 22.5, 2), 8.4, 1.1, c.bark, "x", A(0, -side * 0.3, side * 0.55))
		pen.blob("Mitten", V(side * 15.4, 25.4, 3.2), V(4, 4.8, 3.6), c.coral)
		pen.blob("Foot", V(side * 6.4, 1.6, 10.6), V(7, 4, 7.6), c.deep)
	end
	for i = -2, 2 do
		pen.disc("Band", V(0, 39 + 1.1 - i * i * 0.35, 0) + V(i * 2.6, 0, 0), 3.1, 1.6, c.deep, "x", A(0, 0, -i * 0.28))
	end
	pen.blob("Nose", V(0, 32.3, 9.3), V(2.6, 2.6, 8.4), c.orange)
	for i = -2, 2 do
		pen.ball("Smile", V(i * 1.35, 29 + i * i * 0.32, 6.6 - i * i * 0.14), 0.9, c.night)
	end
	for i, y in { 24, 19.5, 11.5 } do
		pen.ball(
			"Button",
			V(0, y, if i == 1 then 7.9 elseif i == 2 then 8.6 else 11.8),
			1.9,
			({ c.berry, c.mint, c.lilac })[i]
		)
	end
end

-- facing: number of the plot this player owns, so that the giant looks at home.
function Island.build(parent: Instance, facing: number): Handle
	local model = Instance.new("Model")
	model.Name = "IceIsland"
	local origin = CF(world.origin[1], world.origin[2], world.origin[3])
	local pen = Kit.pen(model, origin)
	pond(pen)
	for k = 1, PLOTS do
		local degrees = 360 * (k - 1) / PLOTS
		path(pen, degrees)
		meadow(pen, degrees + 30, k)
		horizon(pen, degrees, k)
	end
	aurora(pen)
	local stand = pen.disc("Stand", V(0, 0.9, 0), 1.4, 34, c.snow)
	Kit.solid(stand)
	local guard = Kit.solid(pen.disc("Guard", V(0, 14, 0), 28, 26, c.snow))
	guard.Transparency = 1
	guard.CanQuery = false

	local body = Instance.new("Model")
	body.Name = "Giant"
	local base = origin * A(0, 2 * math.pi * (facing - 1) / PLOTS + math.pi, 0) * CF(0, 1.4, 0)
	giant(Kit.pen(body, base))
	local homes = {}
	for _, p in body:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(homes, { part = p, at = base:ToObjectSpace(p.CFrame), size = p.Size })
		end
	end
	body.Parent = model
	model.Parent = parent

	local shown = -1
	local function setHunger(hunger: number)
		-- Twenty steps between one full belly and the next are enough to see him grow.
		local step = math.floor(math.clamp(hunger, 0, 1) * 20 + 0.5)
		if step == shown then
			return
		end
		shown = step
		local k = 0.8 + 0.0125 * step
		for _, h in homes do
			h.part.Size = h.size * k
			h.part.CFrame = base * CF(h.at.Position * k) * h.at.Rotation
		end
	end
	setHunger(0)
	return {
		model = model,
		setHunger = setHunger,
		destroy = function()
			model:Destroy()
		end,
	}
end

return Island
