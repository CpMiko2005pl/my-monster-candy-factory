--!strict
-- Body proportions and the silhouette detail of every species, built only from balls and blocks.
-- Directions point from an ellipsoid centre (head or body) and are scaled by its radii; front is -Z.

local V = Vector3.new
local A = CFrame.Angles

export type Shape = {
	body: Vector3,
	head: Vector3?,
	foot: number,
	eye: number,
	spread: number,
	eyeY: number,
	mouthY: number,
}

export type Deco = {
	frame: string, -- "head" | "body" | "chain" | "orbit"
	dir: Vector3,
	size: Vector3,
	color: string, -- "body" | "belly" | "accent" | "#RRGGBB"
	shape: string, -- "ball" | "block"
	material: string, -- "plastic" | "neon" | "glass"
	alpha: number,
	rot: CFrame,
	off: Vector3,
	post: CFrame,
	parent: number,
	at: CFrame,
	sway: number,
	side: number,
	flap: number,
	flicker: number,
	follow: boolean,
}

local shapes: { [string]: Shape } = {
	round = { body = V(1.9, 1.75, 1.8), foot = 0.32, eye = 1.3, spread = 0.36, eyeY = 0.3, mouthY = -0.2 },
	tall = { body = V(1.5, 2.3, 1.5), foot = 0.32, eye = 1.15, spread = 0.42, eyeY = 0.3, mouthY = -0.1 },
	wide = { body = V(2.45, 1.5, 2.0), foot = 0.3, eye = 1.25, spread = 0.36, eyeY = 0.4, mouthY = -0.18 },
	small = { body = V(1.45, 1.35, 1.4), foot = 0.3, eye = 1.12, spread = 0.42, eyeY = 0.32, mouthY = -0.26 },
	stack = {
		body = V(1.85, 1.25, 1.7),
		head = V(1.5, 1.3, 1.45),
		foot = 0.32,
		eye = 1.08,
		spread = 0.4,
		eyeY = 0.26,
		mouthY = -0.26,
	},
}

local function unit(x: number, y: number, z: number): Vector3
	return V(x, y, z).Unit
end

local function deco(frame: string, dir: Vector3, size: Vector3, color: string, rot: CFrame?, off: Vector3?): Deco
	return {
		frame = frame,
		dir = dir,
		size = size,
		color = color,
		shape = "ball",
		material = "plastic",
		alpha = 0,
		rot = rot or CFrame.identity,
		off = off or Vector3.zero,
		post = CFrame.identity,
		parent = 0,
		at = CFrame.identity,
		sway = 0,
		side = 0,
		flap = 0,
		flicker = 0,
		follow = false,
	}
end

local function chain(parent: number, at: CFrame, size: Vector3, color: string): Deco
	local d = deco("chain", Vector3.zero, size, color)
	d.parent = parent
	d.at = at
	return d
end

-- Rotation whose +Y axis is n.
local function alignY(n: Vector3): CFrame
	local right = n:Cross(Vector3.zAxis)
	if right.Magnitude < 0.01 then
		right = Vector3.xAxis
	end
	right = right.Unit
	return CFrame.fromMatrix(Vector3.zero, right, n)
end

local function normal(dir: Vector3, r: Vector3): Vector3
	return V(dir.X / r.X, dir.Y / r.Y, dir.Z / r.Z).Unit
end

local cornerUp = A(0, 0, math.atan(math.sqrt(2))) * A(0, math.pi / 4, 0)

type Builder = (head: Vector3, body: Vector3) -> { Deco }

local details: { [string]: Builder } = {}

function details.tuft(): { Deco }
	local a = deco("head", V(0, 1, 0), V(0.8, 0.8, 0.8), "accent", A(0, 0, -0.25), V(0, 0.22, 0))
	a.sway = 0.7
	return {
		a,
		chain(1, CFrame.new(0.24, 0.42, 0.05), V(0.6, 0.6, 0.6), "accent"),
		chain(2, CFrame.new(0.26, 0.28, 0), V(0.42, 0.42, 0.42), "accent"),
	}
end

local function pairedEars(
	dir: Vector3,
	size: Vector3,
	inner: Vector3,
	tilt: number,
	off: number,
	sway: number
): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local outer =
			deco("head", unit(side * dir.X, dir.Y, dir.Z), size, "body", A(0.08, 0, -side * tilt), V(0, off, 0))
		outer.sway = sway
		outer.side = side
		table.insert(list, outer)
		table.insert(list, chain(#list, CFrame.new(0, 0.04, -size.Z * 0.4), inner, "accent"))
	end
	return list
end

function details.ears_round(): { Deco }
	return pairedEars(V(0.62, 0.78, 0), V(1.15, 1.15, 0.32), V(0.75, 0.75, 0.2), 0.35, 0.42, 0.5)
end

function details.ears_bunny(): { Deco }
	return pairedEars(V(0.33, 0.94, 0.05), V(0.62, 2.0, 0.36), V(0.34, 1.45, 0.16), 0.18, 0.9, 1.3)
end

function details.ears_cat(head: Vector3): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local dir = unit(side * 0.55, 0.82, 0.02)
		local outer = deco("head", dir, V(1.1, 1.1, 1.1), "body", alignY(normal(dir, head)), V(0, -0.18, 0))
		outer.shape = "block"
		outer.post = cornerUp
		outer.sway = 0.4
		table.insert(list, outer)
		local front = unit(side * 0.5, 0.74, -0.42)
		local inner = deco("head", front, V(0.55, 0.55, 0.55), "accent", alignY(normal(front, head)), V(0, -0.02, 0))
		inner.shape = "block"
		inner.post = cornerUp
		table.insert(list, inner)
	end
	return list
end

function details.sprout(): { Deco }
	local stem = deco("head", V(0, 1, 0), V(0.18, 0.9, 0.18), "accent", nil, V(0, 0.42, 0))
	stem.sway = 1.2
	return {
		stem,
		chain(1, CFrame.new(-0.36, 0.4, 0) * A(0, 0, -0.5), V(0.85, 0.2, 0.45), "accent"),
		chain(1, CFrame.new(0.36, 0.4, 0) * A(0, 0, 0.5), V(0.85, 0.2, 0.45), "accent"),
	}
end

function details.fluffy(): { Deco }
	local list = {}
	local puffs = {
		{ unit(-0.95, 0.05, 0.15), 1.55 },
		{ unit(0.95, 0.05, 0.15), 1.55 },
		{ unit(-0.6, 0.72, 0.3), 1.35 },
		{ unit(0.6, 0.72, 0.3), 1.35 },
		{ unit(0, 0.85, 0.5), 1.45 },
	}
	for _, p in puffs do
		local d = deco("body", p[1], V(p[2], p[2], p[2]), "accent", nil, V(0, -0.1, 0))
		d.follow = true
		table.insert(list, d)
	end
	return list
end

function details.bow(): { Deco }
	return {
		deco("head", unit(0.5, 0.86, -0.1), V(0.5, 0.5, 0.5), "accent", A(0, 0, -0.5), V(0, 0.2, 0)),
		chain(1, CFrame.new(-0.5, 0.08, 0) * A(0, 0, 0.35), V(0.95, 0.62, 0.32), "accent"),
		chain(1, CFrame.new(0.5, 0.08, 0) * A(0, 0, -0.35), V(0.95, 0.62, 0.32), "accent"),
	}
end

function details.eyestalks(): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local d =
			deco("head", unit(side * 0.42, 0.9, -0.2), V(0.44, 1.1, 0.44), "body", A(0, 0, -side * 0.15), V(0, 0.42, 0))
		d.sway = 0.5
		d.side = side
		table.insert(list, d)
	end
	return list
end

function details.crest(): { Deco }
	local list = {}
	for _, a in { -0.5, 0, 0.5 } do
		local d = deco("head", unit(0, 1, 0.12), V(0.4, 1.4, 0.22), "accent", A(0, 0, a), V(0, 0.6, 0))
		d.sway = 0.8
		table.insert(list, d)
	end
	return list
end

function details.mushroom(head: Vector3): { Deco }
	local cap = deco("head", V(0, 1, 0), V(head.X * 2.75, 1.15, head.Z * 2.75), "accent", nil, V(0, 0.45, 0))
	cap.follow = true
	local spot = V(0.62, 0.2, 0.62)
	return {
		cap,
		chain(1, CFrame.new(0.8, 0.4, -1.1) * A(-0.28, 0, -0.2), spot, "#FFFFFF"),
		chain(1, CFrame.new(-0.95, 0.38, -0.85) * A(-0.22, 0, 0.3), spot * 0.85, "#FFFFFF"),
		chain(1, CFrame.new(-0.1, 0.55, 0.2), spot * 1.15, "#FFFFFF"),
	}
end

function details.antennae(): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local stalk =
			deco("head", unit(side * 0.3, 0.95, 0.05), V(0.14, 1.4, 0.14), "body", A(0, 0, -side * 0.32), V(0, 0.65, 0))
		stalk.sway = 1.6
		stalk.side = side
		table.insert(list, stalk)
		local bulb = chain(#list, CFrame.new(0, 0.72, 0), V(0.52, 0.52, 0.52), "accent")
		bulb.material = "neon"
		table.insert(list, bulb)
	end
	return list
end

function details.fins(): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local fin = deco(
			"head",
			unit(side, 0.3, 0.2),
			V(1.15, 0.8, 0.2),
			"accent",
			A(0, side * 0.35, side * 0.25),
			V(side * 0.45, 0, 0)
		)
		fin.sway = 0.7
		fin.side = side
		fin.flap = 5
		table.insert(list, fin)
	end
	local dorsal = deco("head", unit(0, 1, 0.3), V(0.22, 1.15, 1.2), "accent", A(-0.3, 0, 0), V(0, 0.4, 0))
	dorsal.sway = 0.5
	table.insert(list, dorsal)
	return list
end

function details.flame(): { Deco }
	local center = deco("head", V(0, 1, 0), V(0.75, 1.6, 0.75), "accent", nil, V(0, 0.6, 0))
	center.material = "neon"
	center.flicker = 0.18
	center.sway = 0.6
	local list = { center }
	for _, side in { -1, 1 } do
		local d = deco(
			"head",
			unit(side * 0.4, 0.92, 0.05),
			V(0.52, 1.1, 0.52),
			"#FF8F46",
			A(0, 0, -side * 0.4),
			V(0, 0.4, 0)
		)
		d.material = "neon"
		d.flicker = 0.22
		d.sway = 0.6
		table.insert(list, d)
	end
	return list
end

function details.tusks(): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		table.insert(
			list,
			deco(
				"head",
				unit(side * 0.36, -0.32, -0.92),
				V(0.36, 0.95, 0.36),
				"accent",
				A(-0.3, 0, -side * 0.22),
				V(0, 0.28, -0.05)
			)
		)
	end
	return list
end

function details.spikes(head: Vector3): { Deco }
	local list = {}
	local spikes = {
		{ unit(0, 1, -0.1), 1.05 },
		{ unit(-0.62, 0.75, 0.15), 0.85 },
		{ unit(0.62, 0.75, 0.15), 0.85 },
		{ unit(0, 0.6, 0.8), 0.9 },
	}
	for _, s in spikes do
		local d = deco("head", s[1], V(s[2], s[2], s[2]), "accent", alignY(normal(s[1], head)), V(0, -0.12, 0))
		d.shape = "block"
		d.post = cornerUp
		table.insert(list, d)
	end
	return list
end

function details.horns(): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local base =
			deco("head", unit(side * 0.55, 0.83, 0), V(0.62, 1.0, 0.62), "accent", A(0, 0, -side * 0.6), V(0, 0.42, 0))
		base.sway = 0.2
		table.insert(list, base)
		table.insert(
			list,
			chain(
				#list,
				CFrame.new(0, 0.42, 0) * A(0, 0, side * 0.75) * CFrame.new(0, 0.38, 0),
				V(0.4, 0.9, 0.4),
				"accent"
			)
		)
	end
	return list
end

function details.wings(): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local big = deco(
			"body",
			unit(side * 0.8, 0.5, 0.35),
			V(2.0, 1.25, 0.16),
			"accent",
			A(0, -side * 0.25, -side * 0.45),
			V(side * 0.95, 0.2, 0)
		)
		big.flap = 9
		big.side = side
		big.sway = 0.3
		table.insert(list, big)
		table.insert(
			list,
			chain(#list, CFrame.new(side * 0.6, -0.45, 0.02) * A(0, 0, side * 0.35), V(1.35, 0.85, 0.14), "accent")
		)
	end
	return list
end

function details.dome(head: Vector3): { Deco }
	local glass = deco("head", V(0, 0.3, 0), V(head.X * 2.5, head.Y * 2.25, head.Z * 2.5), "accent")
	glass.material = "glass"
	glass.alpha = 0.6
	glass.follow = true
	local stalk = deco("head", V(0, 1, 0), V(0.14, 0.9, 0.14), "#C7A2FF", nil, V(0, head.Y * 0.42 + 0.4, 0))
	stalk.sway = 1.4
	local bulb = chain(2, CFrame.new(0, 0.5, 0), V(0.5, 0.5, 0.5), "#FF6FB5")
	bulb.material = "neon"
	return { glass, stalk, bulb }
end

function details.orbit(): { Deco }
	local list = {}
	for i = 0, 2 do
		local d = deco("orbit", V(i * math.pi * 2 / 3, 0.55, 1.45), V(0.6, 0.6, 0.6), "accent")
		d.material = "neon"
		table.insert(list, d)
	end
	return list
end

function details.unihorn(): { Deco }
	local base = deco("head", unit(0, 0.8, -0.6), V(0.55, 1.05, 0.55), "accent", A(-0.45, 0, 0), V(0, 0.45, 0))
	local tip = chain(1, CFrame.new(0, 0.5, 0) * A(-0.1, 0, 0) * CFrame.new(0, 0.32, 0), V(0.34, 0.75, 0.34), "#FFF6C2")
	tip.material = "neon"
	return { base, tip }
end

function details.tail(): { Deco }
	local root = deco("body", unit(0, -0.4, 1), V(0.6, 0.6, 1.3), "body", A(-0.5, 0, 0), V(0, 0, 0.55))
	root.sway = 1
	root.flap = 4
	root.side = 1
	local tip = chain(2, CFrame.new(0, 0, 0.55), V(0.8, 0.8, 0.8), "accent")
	tip.material = "neon"
	return {
		root,
		chain(1, CFrame.new(0, 0, 0.55) * A(-0.7, 0, 0) * CFrame.new(0, 0, 0.45), V(0.45, 0.45, 1.0), "body"),
		tip,
	}
end

function details.antlers(): { Deco }
	local list = {}
	for _, side in { -1, 1 } do
		local stalk =
			deco("head", unit(side * 0.38, 0.92, 0), V(0.24, 1.3, 0.24), "accent", A(0, 0, -side * 0.38), V(0, 0.6, 0))
		stalk.sway = 0.3
		table.insert(list, stalk)
		table.insert(
			list,
			chain(
				#list,
				CFrame.new(0, 0.05, 0) * A(0, 0, -side * 0.75) * CFrame.new(0, 0.38, 0),
				V(0.2, 0.8, 0.2),
				"accent"
			)
		)
	end
	return list
end

-- Feet are drawn by the rig; these keep the album list complete.
function details.tentacles(): { Deco }
	return {}
end

function details.legs(): { Deco }
	return {}
end

return {
	shapes = shapes,
	details = details,
	alignY = alignY,
	normal = normal,
	unit = unit,
}
