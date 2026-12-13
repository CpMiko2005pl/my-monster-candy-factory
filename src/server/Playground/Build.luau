--!strict
-- Candy models of the playground. Only the surfaces players stand on collide.
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.PlaygroundConfig)
local world = require(shared.WorldConfig)
local Kit = require(script.Parent.Parent.World.Kit)
local c = world.color
local V, at, turn = Vector3.new, CFrame.new, CFrame.Angles
local rad, pi = math.rad, math.pi
local red, sky, lime = Color3.fromHex("FF504B"), Color3.fromHex("55CDFF"), Color3.fromHex("B7EA50")

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Frames standing on the ground, -Z points away from the Glutton.
local function spot(yard: number, p: { u: number, r: number }): CFrame
	return turn(0, rad(yard), 0) * at(p.u, 0, -p.r)
end

-- Frame on the ring around the gummy bear: +Z points out of the ring, +X along growing phi.
local function around(yard: number, phi: number, radius: number): CFrame
	return turn(0, rad(yard), 0) * at(0, 0, -config.centre) * turn(0, rad(phi), 0) * at(0, 0, radius)
end

-- Soft glossy dome the client squashes: its SpecialMesh is scaled, the part never moves.
local function jelly(parent: Instance, base: CFrame, size: Vector3, color: Color3): Part
	local dome = Kit.blob(parent, base, size, color)
	dome.Name = "Jelly"
	dome.Transparency = 0.12
	dome.Reflectance = 0.08
	return dome
end

local function trampolines(parent: Instance)
	local j = config.jelly
	for i, p in j.spots do
		local m = folder(parent, "Trampoline" .. i)
		local base = spot(j.yard, p)
		local color = ({ c.pink, c.mint, sky })[i]
		local plate = Kit.solid(Kit.disc(m, base * at(0, j.top / 2, 0), 2 * j.radius, j.top, color))
		plate.Name = "Pad"
		Kit.solid(Kit.disc(m, base * at(0, 0.3, 0), 2 * j.radius + 2, 0.6, c.cream)).CastShadow = true
		jelly(m, base * at(0, j.top - 0.1, 0), V(2 * j.radius - 0.4, 1.9, 2 * j.radius - 0.4), color)
		for k = 1, 8 do
			local drop = base * turn(0, k * pi / 4, 0) * at(0, 0, j.radius + 0.35)
			Kit.gumdrop(m, drop * at(0, 0.5, 0), 1.3, if k % 2 == 0 then c.purple else c.gold)
		end
	end
end

local function cannon(parent: Instance)
	local g = config.cannon
	local m = folder(parent, "Cannon")
	local base = spot(g.yard, g.pad)
	local target = spot(g.landingYard, g.landing).Position
	local heading = CFrame.lookAt(base.Position, target)
	Kit.solid(Kit.disc(m, heading * at(0, 0.2, 0), 2 * g.padRadius + 2.4, 0.4, c.navy))
	local pad = Kit.solid(Kit.disc(m, heading * at(0, g.top / 2, 0), 2 * g.padRadius, g.top, c.gold))
	pad.Name = "Pad"
	Kit.disc(m, heading * at(0, g.top / 2 + 0.04, 0), g.padRadius, g.top, c.cream)

	-- The barrel lies on the flight line, so the player leaves through the muzzle.
	local seconds, lift = config.arc(workspace.Gravity, g.apex, g.landingTop - g.top)
	local distance = (target - base.Position).Magnitude
	local barrel = heading * at(0, g.top + 3, 0) * turn(math.atan2(lift, distance / seconds), 0, 0)
	local radius, length, staves = 3.2, 8, 10
	for i = 1, staves do
		local side = barrel * turn(0, 0, 2 * pi * i / staves)
		local stave = Kit.block(
			m,
			side * at(0, radius, -4 - length / 2),
			V(2 * radius * math.tan(pi / staves) + 0.35, 0.7, length),
			if i % 2 == 0 then c.pink else c.cream
		)
		stave.CastShadow = i % 2 == 0
		stave.Name = "Barrel"
		Kit.ball(m, side * at(0, radius + 0.2, -4 - length), 2, if i % 2 == 0 then c.gold else c.purple).Name = "Barrel"
	end
	for _, side in { -1, 1 } do
		local wheel = heading * at(side * 4.5, 2.9, -2.2) * turn(0, 0, pi / 2)
		Kit.disc(m, wheel, 5.8, 1.1, c.cookie).CastShadow = true
		Kit.disc(m, wheel, 4.4, 1.3, c.chocolate)
		Kit.disc(m, wheel, 1.7, 1.7, c.pink)
		Kit.block(m, heading * at(side * 3.7, 4.2, -2.8) * turn(rad(-25), 0, 0), V(0.7, 5, 1.8), c.purple)
	end

	local n = folder(parent, "Landing")
	local soft = spot(g.landingYard, g.landing)
	local d = 2 * g.landingRadius
	Kit.solid(Kit.disc(n, soft * at(0, g.landingTop / 2, 0), d, g.landingTop, c.pink)).Name = "Pad"
	jelly(n, soft * at(0, g.landingTop - 0.1, 0), V(d - 0.6, 1.6, d - 0.6), c.cream).Transparency = 0
	for i, k in { 0.62, 0.36, 0.14 } do
		Kit.disc(n, soft * at(0, g.landingTop + 0.42 + i * 0.1, 0), d * k, 0.4, ({ red, c.cream, red })[i])
	end
	for i = 1, 10 do
		local puff = soft * turn(0, i * pi / 5, 0) * at(0, 0.7, g.landingRadius)
		Kit.blob(n, puff, V(4.2, 2.6, 2.6), if i % 2 == 0 then c.cream else c.rose)
	end
end

local function slide(parent: Instance)
	local s = config.slide
	local m = folder(parent, "Slide")
	local count = 20
	local last: Vector3? = nil
	for i = 0, count do
		local point = Vector3.new(config.slidePoint(i / count))
		if last then
			local middle = CFrame.lookAt((last + point) / 2, point)
			local length = (point - last).Magnitude
			local floor = Kit.solid(
				Kit.block(
					m,
					middle * at(0, -0.4, 0),
					V(s.width, 0.8, length + 0.9),
					if i % 2 == 0 then c.cream else c.rose
				)
			)
			floor.Name = "Chute"
			floor.CastShadow = true
			floor.Reflectance = 0.06
			for _, side in { -1, 1 } do
				-- The ride turns right: the left wall is the outer, longer one.
				local long = length * (1 - side * s.width / 2 / s.radius) + 0.35
				Kit.solid(
					Kit.block(
						m,
						middle * at(side * s.width / 2, 0.5, 0),
						V(0.8, 1.9, long + 0.25),
						if side > 0 then c.pink else c.purple
					)
				).Name =
					"Wall"
			end
		end
		last = point
	end
	for i = 1, 5 do
		local k = (i - 0.4) / 6
		local x, y, z = config.slidePoint(k)
		Kit.disc(m, at(x, (y - 0.8) / 2, z), 1.3, y - 0.8, if i % 2 == 0 then c.mint else c.cream)
	end

	local deck = around(s.yard, s.deck.phi, s.deck.radius)
	Kit.solid(Kit.disc(m, deck * at(0, s.deck.top - 0.6, 0), s.deck.size, 1.2, c.mint)).CastShadow = true
	Kit.disc(m, deck * at(0, s.deck.top - 0.9, 0), s.deck.size + 0.8, 1, c.cream)
	Kit.disc(m, deck * at(0, (s.deck.top - 1) / 2, 0), 2, s.deck.top - 1, c.cream)
	for i = 0, 2 do
		Kit.disc(m, deck * at(0, 2 + i * 3.6, 0), 2.1, 1.5, c.pink)
	end

	local lift = around(s.yard, s.lift.phi, s.lift.radius)
	Kit.solid(Kit.disc(m, lift * at(0, 0.25, 0), s.lift.size + 1.4, 0.5, c.cream))
	local pad = Kit.solid(Kit.disc(m, lift * at(0, s.lift.top / 2, 0), s.lift.size, s.lift.top, lime))
	pad.Name = "Pad"
	jelly(m, lift * at(0, s.lift.top, 0), V(s.lift.size - 0.3, 1.5, s.lift.size - 0.3), lime)
end

local function track(parent: Instance)
	local t = config.track
	local m = folder(parent, "Track")
	local start = around(t.yard, t.start.phi, t.start.radius)
	Kit.solid(Kit.disc(m, start * at(0, t.start.top / 2, 0), t.start.size, t.start.top, c.mint)).Name = "Start"
	Kit.disc(m, start * at(0, t.start.top / 2 + 0.04, 0), t.start.size - 1.6, t.start.top, c.cream)

	for i, p in t.steps do
		local frame = around(t.yard, p.phi, p.radius)
		local goal = i == #t.steps
		local color = world.candies[(i - 1) % #world.candies + 1]
		local thick = if i % 2 == 0 then 1.1 else 1.9
		local top = Kit.solid(
			Kit.disc(m, frame * at(0, p.top - thick / 2, 0), p.size, thick, if i % 2 == 0 then color else c.cream)
		)
		top.Name = "Step" .. i
		top.CastShadow = true
		if goal then
			top.Color = c.gold
			for k = 1, 7 do
				Kit.blob(
					m,
					frame * turn(0, 2 * pi * k / 7, 0) * at(0, p.top - 1.5, p.size * 0.4),
					V(4.4, 2.6, 3.4),
					if k % 2 == 0 then c.cream else c.rose
				)
			end
		else
			-- Lollipop ring on even steps, a ribbon around the marshmallow on odd ones.
			if i % 2 == 0 then
				Kit.disc(m, frame * at(0, p.top - 0.52, 0), p.size * 0.55, 1.1, c.cream)
			else
				Kit.disc(m, frame * at(0, p.top - 1.1, 0), p.size + 0.15, 0.5, color)
			end
			Kit.disc(m, frame * at(0, (p.top - thick) / 2, 0), 0.8, p.top - thick, c.cream)
		end
	end

	-- The board looks at the plaza, where runs begin.
	local board = spot(t.yard, t.board) * turn(0, pi + rad(-14), 0)
	for _, side in { -1, 1 } do
		Kit.disc(m, board * at(side * 2.9, 1.5, 0.2), 0.7, 3, c.cream)
		Kit.ball(m, board * at(side * 3.5, 7.7, 0.2), 1.5, c.gold)
	end
	Kit.block(m, board * at(0, 5.2, 0.25), V(8, 5.6, 0.6), c.pink).CastShadow = true
	local face = Kit.block(m, board * at(0, 5.2, 0), V(7.2, 4.8, 0.4), c.navy)
	face.Name = "Board"
end

return function(): Model
	local m = Instance.new("Model")
	m.Name = "Playground"
	-- Few parts, and a cannonball must always have ground to land on.
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	trampolines(m)
	cannon(m)
	slide(m)
	track(m)
	m.Parent = workspace
	return m
end
