--!strict
-- The 12 ice monsters and 4 ice pets: body proportions, silhouette details and pet extras, in the same
-- format as Monsters/Shapes.luau and Pets/Extras.luau. Nothing here is loaded by the game yet.
-- To plug in (one line, after `speciesById` is filled in Monsters/init.luau):
--   require(script.Parent.Worlds.Ice.Creatures).register(speciesById)
-- and, before `return build` in Pets/Extras.luau: `require(script.Parent.Parent.Worlds.Ice.Creatures).extras(build)`.
local data = require(game:GetService("ReplicatedStorage").Shared.Worlds.Ice.Monsters) :: any
local Shapes = require(script.Parent.Parent.Parent.Monsters.Shapes)

type Deco = Shapes.Deco
type Species = {
	id: string,
	name: string,
	page: number,
	slot: number,
	body: string,
	eyes: number,
	detail: string,
	bodyColor: string,
	bellyColor: string,
	accentColor: string,
}

local V, A, C = Vector3.new, CFrame.Angles, CFrame.new
local unit = Shapes.unit

local Creatures = {}

-- Species ------------------------------------------------------------------------------------------------------

local album: { Species } = {}
local names: { [string]: { en: string, pl: string } } = {}
for _, s in data.species do
	table.insert(
		album,
		table.freeze({
			id = s.id,
			name = s.name.en,
			page = s.page,
			slot = s.slot,
			body = s.body,
			eyes = s.eyes,
			detail = s.detail,
			bodyColor = s.bodyColor,
			bellyColor = s.bellyColor,
			accentColor = s.accentColor,
		})
	)
	names[s.id] = s.name
end
Creatures.list = table.freeze(album)
Creatures.names = table.freeze(names)
Creatures.pets = data.pets :: { { id: string, extra: string } }

-- Body proportions: radii of the body ellipsoid, like Shapes.shapes ----------------------------------------------

local bodies: { [string]: Shapes.Shape } = {
	egg = { body = V(1.7, 2.0, 1.55), foot = 0.3, eye = 1.2, spread = 0.4, eyeY = 0.36, mouthY = -0.22 },
	lean = { body = V(1.55, 1.75, 1.5), foot = 0.3, eye = 1.15, spread = 0.4, eyeY = 0.3, mouthY = -0.2 },
	owl = { body = V(2.05, 1.85, 1.75), foot = 0.32, eye = 1.45, spread = 0.4, eyeY = 0.3, mouthY = -0.42 },
	hulk = { body = V(1.95, 2.25, 1.7), foot = 0.34, eye = 1.2, spread = 0.36, eyeY = 0.38, mouthY = -0.2 },
}

-- Details ---------------------------------------------------------------------------------------------------------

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

-- A piece hung on another one: `parent` is its index in the list that the builder returns.
local function chain(parent: number, at: CFrame, size: Vector3, color: string): Deco
	local d = deco("chain", Vector3.zero, size, color)
	d.parent = parent
	d.at = at
	return d
end

local function add(list: { Deco }, d: Deco): number
	table.insert(list, d)
	return #list
end

local details: { [string]: (head: Vector3, body: Vector3) -> { Deco } } = {}

-- Waddles: dark penguin with an orange beak, paddle flippers and two yellow plumes that fly sideways.
function details.rockhopper(): { Deco }
	local out = {}
	for _, side in { -1, 1 } do
		local flipper = deco(
			"body",
			unit(side * 0.95, 0, 0.3),
			V(0.34, 1.6, 0.95),
			"body",
			A(0, 0, side * 0.32),
			V(side * 0.05, -0.55, 0)
		)
		flipper.sway, flipper.flap, flipper.side = 0.6, 4.5, side
		add(out, flipper)
		local plume = deco(
			"head",
			unit(side * 0.55, 0.6, -0.55),
			V(0.24, 1.3, 0.24),
			"#FFD84D",
			A(0.15, 0, -side * 1.05),
			V(0, 0.5, 0)
		)
		plume.sway, plume.side = 0.9, side
		add(out, plume)
	end
	add(out, deco("head", unit(0, 0.02, -1), V(0.72, 0.4, 0.78), "accent", nil, V(0, 0, -0.1)))
	return out
end

-- Tuskie: walrus, huge cream muzzle pads and two long tusks that hang below the chin.
function details.walrus(): { Deco }
	local out = {}
	for _, side in { -1, 1 } do
		add(out, deco("head", unit(side * 0.42, -0.5, -0.76), V(1.35, 1.0, 0.95), "belly"))
		local tusk = deco(
			"head",
			unit(side * 0.4, -0.62, -0.68),
			V(0.34, 1.7, 0.34),
			"accent",
			A(0.08, 0, -side * 0.1),
			V(0, -0.72, -0.05)
		)
		tusk.sway = 0.25
		add(out, tusk)
	end
	return out
end

-- Flurry: a snowy puff in a red stocking cap whose long tip flops over, plus two fluffy cheeks.
function details.stocking_cap(): { Deco }
	local out = {}
	local dome = deco("head", unit(0, 0.86, 0.3), V(2.15, 1.15, 2.05), "accent", A(-0.3, 0, 0), V(0, 0.08, 0))
	dome.sway = 0.9
	local base = add(out, dome)
	add(out, deco("head", unit(0, 0.66, 0.22), V(2.4, 0.4, 2.25), "#FFFFFF", A(-0.3, 0, 0)))
	local a = add(out, chain(base, C(0.35, 0.5, 0.35) * A(0, 0, -0.5), V(0.8, 1.1, 0.8), "accent"))
	local b = add(out, chain(a, C(0.2, 0.5, 0) * A(0, 0, -1.0) * C(0, 0.3, 0), V(0.58, 0.9, 0.58), "accent"))
	add(out, chain(b, C(0, 0.55, 0), V(0.9, 0.9, 0.9), "#FFFFFF"))
	for _, side in { -1, 1 } do
		add(out, deco("head", unit(side * 0.96, -0.15, -0.2), V(0.85, 0.85, 0.85), "#BFE9FF"))
	end
	return out
end

-- Icey: ice-blue crystals sprout from the shoulders and the head.
function details.crystals(): { Deco }
	local out = {}
	local function crystal(frame: string, dir: Vector3, size: Vector3, tilt: number, lift: number)
		local d = deco(frame, dir, size, "accent", A(0, 0, tilt), V(0, lift, 0))
		d.shape, d.material, d.alpha, d.color = "block", "glass", 0.18, "#8FE3FF"
		d.post = A(0, math.pi / 4, 0)
		add(out, d)
	end
	for _, side in { -1, 1 } do
		crystal("body", unit(side * 0.78, 0.6, 0.1), V(0.62, 1.9, 0.62), -side * 0.75, 0.8)
		crystal("head", unit(side * 0.3, 0.92, 0.05), V(0.5, 1.4, 0.5), -side * 0.38, 0.62)
	end
	crystal("head", unit(0, 1, 0), V(0.66, 2.1, 0.66), 0, 0.9)
	return out
end

-- Mittens: arctic fox with pointed ears, white cheek ruffs and one huge plume of a tail with a white tip.
function details.fox_tail(): { Deco }
	local out = {}
	for _, side in { -1, 1 } do
		local ear =
			deco("head", unit(side * 0.6, 0.78, 0.02), V(1.0, 1.7, 0.45), "body", A(0, 0, -side * 0.45), V(0, 0.55, 0))
		ear.sway, ear.side = 0.4, side
		add(out, ear)
		add(out, deco("head", unit(side * 0.9, -0.3, -0.45), V(0.95, 0.75, 0.55), "accent", A(0, side * 0.5, 0)))
	end
	local tail = deco("body", unit(0.3, -0.4, 0.9), V(1.7, 2.7, 1.5), "body", A(0, 0, -0.5), V(0, 1.2, 0))
	tail.sway = 1.1
	local t = add(out, tail)
	add(out, chain(t, C(0, 1.2, 0), V(1.35, 1.2, 1.2), "accent"))
	return out
end

-- Brrt: a small snow cloud floats over its head and drips icicles.
function details.snow_cloud(): { Deco }
	local out = {}
	local mid = deco("head", unit(0, 1, 0.05), V(2.5, 1.2, 2.0), "#C5D3EA", nil, V(0, 1.3, 0))
	mid.sway = 0.7
	local m = add(out, mid)
	for _, side in { -1, 1 } do
		add(out, chain(m, C(side * 1.25, -0.12, 0), V(1.6, 1.0, 1.5), "#C5D3EA"))
	end
	for i, x in { -0.8, 0.1, 0.95 } do
		add(out, chain(m, C(x, -0.95 - 0.15 * (i % 2), 0.1), V(0.3, 0.85, 0.3), "#FFFFFF"))
	end
	return out
end

-- Jingle: reindeer with candy-cane antlers (red stem, white hook) and a glowing nose.
function details.cane_antlers(): { Deco }
	local out = {}
	for _, side in { -1, 1 } do
		local stem =
			deco("head", unit(side * 0.4, 0.9, 0), V(0.3, 1.45, 0.3), "accent", A(0, 0, -side * 0.3), V(0, 0.65, 0))
		stem.sway = 0.3
		local s = add(out, stem)
		add(out, chain(s, C(0, 0.68, 0) * A(0, 0, -side * 1.9) * C(0, 0.5, 0), V(0.32, 1.1, 0.32), "#FFFFFF"))
	end
	local nose = deco("head", unit(0, 0.04, -1), V(0.8, 0.8, 0.7), "#FF3B4E", nil, V(0, 0, -0.12))
	nose.material = "neon"
	add(out, nose)
	return out
end

-- Glimmer: three neon aurora ribbons wave over its head and two sparkles circle it.
function details.aurora_ribbons(): { Deco }
	local out = {}
	local colors = { "#2FF2B0", "#B78BFF", "#5BC8FF" }
	for i, dx in { -0.5, 0, 0.5 } do
		local bend = (i - 2) * 0.75
		local root = deco("head", unit(dx, 0.92, 0.05), V(0.6, 1.6, 0.14), colors[i], A(0, 0, -bend), V(0, 0.65, 0))
		root.material, root.alpha, root.sway = "neon", 0, 1.3
		local r = add(out, root)
		local tip =
			chain(r, C(0, 0.65, 0) * A(0, 0, bend * 1.3 + 0.35 * (i - 2)) * C(0, 0.55, 0), V(0.5, 1.3, 0.12), colors[i])
		tip.material, tip.alpha = "neon", 0.05
		add(out, tip)
	end
	for i = 0, 1 do
		local spark = deco("orbit", V(i * math.pi, 0.3, 1.6), V(0.45, 0.45, 0.45), "#FFFFFF")
		spark.material = "neon"
		add(out, spark)
	end
	return out
end

-- Owlet: big pale face discs behind the eyes, two ear tufts and a small beak.
function details.owl_face(): { Deco }
	local out = {}
	for _, side in { -1, 1 } do
		add(out, deco("head", unit(side * 0.4, 0.3, -0.92), V(1.85, 1.85, 0.5), "belly", nil, V(0, 0, 0.12)))
		local tuft = deco(
			"head",
			unit(side * 0.6, 0.82, -0.05),
			V(0.62, 1.25, 0.4),
			"accent",
			A(0, 0, -side * 0.5),
			V(0, 0.5, 0)
		)
		tuft.sway, tuft.side = 0.4, side
		add(out, tuft)
	end
	add(out, deco("head", unit(0, -0.12, -1), V(0.5, 0.55, 0.5), "#FFB347", nil, V(0, 0, -0.1)))
	return out
end

-- Skater: a wide flat tutu around the hips and a hair bun with a bow.
function details.tutu(_: Vector3, body: Vector3): { Deco }
	local out = {}
	local skirt = deco("body", unit(0, -0.2, 0), V(body.X * 2.4, 1.1, body.Z * 2.35), "accent", nil, V(0, -0.2, 0))
	skirt.sway = 0.25
	local s = add(out, skirt)
	add(out, chain(s, C(0, 0.3, 0), V(body.X * 2.1, 0.7, body.Z * 2.05), "#FFD3EA"))
	local bun = deco("head", unit(0, 0.97, 0.3), V(0.95, 0.95, 0.95), "accent", nil, V(0, 0.28, 0))
	bun.sway = 0.6
	local b = add(out, bun)
	add(out, chain(b, C(0.05, -0.38, -0.35), V(0.9, 0.38, 0.28), "#FFFFFF"))
	return out
end

-- Yetiti: a heavy brow, big locks of shaggy fur sticking out of both sides and a messy tuft on top.
function details.shaggy(): { Deco }
	local out = {}
	add(out, deco("head", unit(0, 0.6, -0.84), V(2.5, 0.6, 0.8), "accent"))
	for _, side in { -1, 1 } do
		for k, dir in { unit(side * 1.0, 0.3, 0.1), unit(side * 0.96, -0.3, 0.2) } do
			local lock = deco("body", dir, V(1.1, 2.1, 0.9), "accent", A(0, 0, side * (0.2 + 0.25 * k)), V(0, -0.8, 0))
			lock.sway, lock.side = 0.35, side
			add(out, lock)
		end
	end
	local tuft = deco("head", unit(0.1, 1, 0), V(0.6, 1.1, 0.6), "accent", A(0, 0, -0.5), V(0, 0.45, 0))
	tuft.sway = 0.9
	add(out, tuft)
	return out
end

-- Polaris: a four-pointed neon star on a stalk and two small stars circling it.
function details.north_star(): { Deco }
	local out = {}
	local stalk = deco("head", unit(0, 1, 0), V(0.2, 1.1, 0.2), "accent", nil, V(0, 0.5, 0))
	stalk.sway = 1.1
	local s = add(out, stalk)
	local function ray(size: Vector3, tilt: number)
		local d = chain(s, C(0, 1.25, 0) * A(0, 0, tilt), size, "accent")
		d.material = "neon"
		add(out, d)
	end
	ray(V(0.55, 3.2, 0.26), 0)
	ray(V(0.55, 3.2, 0.26), math.pi / 2)
	ray(V(0.4, 2.0, 0.24), math.pi / 4)
	ray(V(0.4, 2.0, 0.24), -math.pi / 4)
	local core = chain(s, C(0, 1.25, -0.02), V(1.0, 1.0, 0.5), "#FFFFFF")
	core.material = "neon"
	add(out, core)
	for i = 0, 1 do
		local dot = deco("orbit", V(i * math.pi + 1, 1.5, 1.4), V(0.3, 0.3, 0.3), "accent")
		dot.material = "neon"
		add(out, dot)
	end
	return out
end

-- Pet extras: full-size monster space, feet at the origin, front is -Z (see Pets/Extras.luau) ---------------------

type Extra = {
	shape: string,
	size: Vector3,
	color: string,
	cf: CFrame,
	neon: boolean,
	pivot: Vector3?,
	swing: number,
}

local function piece(shape: string, size: Vector3, color: string, cf: CFrame): Extra
	return { shape = shape, size = size, color = color, cf = cf, neon = false, swing = 0 }
end

local function hang(list: { Extra }, pivot: Vector3, swing: number): { Extra }
	for _, e in list do
		e.pivot = pivot
		e.swing = swing
	end
	return list
end

local UP = A(0, 0, math.pi / 2)

-- Waddles holds up a fish by the tail.
local function fish(): { Extra }
	local hand = V(1.95, 1.2, -0.45)
	local at = C(hand) * A(0, 0, -0.5)
	return hang({
		piece("ball", V(0.7, 1.7, 0.5), "#8CC4FF", at * C(0, 1.05, 0)),
		piece("block", V(0.62, 0.62, 0.12), "#4F8FE0", at * C(0, 0.1, 0) * A(0, 0, math.pi / 4)),
		piece("ball", V(0.22, 0.22, 0.12), "#FFFFFF", at * C(0.14, 1.55, -0.2)),
		piece("ball", V(0.36, 0.9, 0.1), "#4F8FE0", at * C(0, 1.0, 0.24)),
	}, hand + V(0, 0.2, 0), 0.4)
end

-- Flurry holds a mug of hot cocoa that steams (it should not be this close to the cocoa).
local function cocoa(): { Extra }
	local hand = V(1.75, 1.05, -0.5)
	local list = {
		piece("cylinder", V(0.8, 0.95, 0.95), "#E8E0F5", C(hand + V(0.1, 0.35, 0)) * UP),
		piece("cylinder", V(0.1, 0.78, 0.78), "#7A4529", C(hand + V(0.1, 0.78, 0)) * UP),
		piece("block", V(0.14, 0.45, 0.3), "#E8E0F5", C(hand + V(0.62, 0.38, 0))),
		piece("ball", V(0.34, 0.4, 0.34), "#FFFFFF", C(hand + V(0.05, 1.25, 0))),
		piece("ball", V(0.26, 0.34, 0.26), "#FFFFFF", C(hand + V(0.22, 1.7, 0.05))),
	}
	return hang(list, hand + V(0, 0.6, 0), 0.2)
end

-- Yetiti wears pink earmuffs.
local function earmuffs(): { Extra }
	local list = {}
	local pts = { V(-2.2, 3.5, 0), V(-1.2, 5.1, 0), V(1.2, 5.1, 0), V(2.2, 3.5, 0) }
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		table.insert(
			list,
			piece("block", V(0.2, 0.2, (b - a).Magnitude + 0.1), "#2A2350", CFrame.lookAt((a + b) / 2, b))
		)
	end
	for _, side in { -1, 1 } do
		table.insert(list, piece("ball", V(1.1, 1.6, 1.5), "#FF8FC8", C(side * 2.25, 3.2, 0)))
	end
	return hang(list, V(0, 4.5, 0), 0.08)
end

-- Jingle's candy-cane antler holds up a glowing lantern.
local function lantern(): { Extra }
	local top = V(1.7, 5.55, 0)
	local list = {
		piece("block", V(0.09, 0.6, 0.09), "#2A2350", C(top + V(0, -0.25, 0))),
		piece("block", V(0.62, 0.2, 0.62), "#2A2350", C(top + V(0, -0.65, 0))),
		piece("ball", V(0.75, 1.0, 0.75), "#FFD34D", C(top + V(0, -1.3, 0))),
		piece("block", V(0.55, 0.18, 0.55), "#2A2350", C(top + V(0, -1.95, 0))),
	}
	list[3].neon = true
	return hang(list, top, 0.3)
end

-- Registration: both functions only add entries, so calling them twice is harmless -----------------------------------

-- Teaches the monster module the ice bodies, details and species. `speciesById` is the table that Monsters.create reads.
function Creatures.register(speciesById: { [string]: any })
	for name, shape in bodies do
		Shapes.shapes[name] = shape
	end
	for name, build in details do
		Shapes.details[name] = build
	end
	for _, s in album do
		speciesById[s.id] = s
	end
end

-- Adds the four ice extras to Pets/Extras. They are only used by the ice pets.
function Creatures.extras(build: { [string]: () -> { any } })
	build.fish, build.cocoa, build.earmuffs, build.lantern = fish, cocoa, earmuffs, lantern
end

Creatures.details = details
Creatures.bodies = bodies

return Creatures
