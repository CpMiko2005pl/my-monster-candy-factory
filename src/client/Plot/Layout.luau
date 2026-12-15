--!strict
-- Pure plot dressing layout: piece list, helper patrols and the first-machine candy trail.
-- No Roblox objects here, so Lune tests can check the part budget and that nothing walks through a machine.
-- Local plot space: base is 62x44 studs, +Z faces the map centre, the belt runs along X at Z=0.

export type Piece = {
	name: string,
	shape: string, -- "block" | "ball" | "disc" (flat cylinder on the ground)
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: string,
	glow: boolean?,
}

export type Point = { x: number, z: number, dwell: number? }

local Layout = {}

Layout.budget = 150
Layout.helperParts = 8
Layout.ghostParts = 8

local NAVY, PINK, MINT, CREAM, PURPLE, GOLD = "2A2350", "FF6FB5", "5FE3B4", "FFF1DC", "965AEB", "FFCA44"
local LEAF = "50C85D"

-- Ground footprints of everything a full factory can build (FactoryArt, pads, pile, customer spots).
-- Dressing sits outside these rectangles and helper routes never cross them, even after 24 purchases.
Layout.keepOut = {
	{ x1 = -24, x2 = 24, z1 = -8.6, z2 = 2.2 }, -- machines row and belt
	{ x1 = 21, x2 = 27, z1 = -19, z2 = 3 }, -- serving windows on the east wall
	{ x1 = -29, x2 = 29, z1 = -18.6, z2 = -16.8 }, -- striped back wall
	{ x1 = -25.7, x2 = -20.3, z1 = -16.7, z2 = -11.3 }, -- castle tower
	{ x1 = 13.3, x2 = 18.7, z1 = -16.7, z2 = -11.3 }, -- golden chimney
	{ x1 = -29.5, x2 = -26.5, z1 = -14, z2 = 8 }, -- candy garden sticks
	{ x1 = -28.2, x2 = -23.8, z1 = 2.8, z2 = 7.2 }, -- helper statue, west
	{ x1 = 24.8, x2 = 29.2, z1 = 2.8, z2 = 7.2 }, -- helper statue, east
	{ x1 = 17.5, x2 = 24.5, z1 = 6.5, z2 = 13.5 }, -- coin pile
	{ x1 = 26, x2 = 31, z1 = 7.5, z2 = 12.5 }, -- gourmet spot
	{ x1 = -0.4, x2 = 8.4, z1 = 9.6, z2 = 18.4 }, -- buy pad, first spot (guide skirt included)
	{ x1 = 8.6, x2 = 17.4, z1 = 13.6, z2 = 22 }, -- buy pad, second spot
}

function Layout.isClear(x: number, z: number, margin: number?): boolean
	local m = margin or 0
	for _, r in Layout.keepOut do
		if x > r.x1 - m and x < r.x2 + m and z > r.z1 - m and z < r.z2 + m then
			return false
		end
	end
	return true
end

function Layout.helperCount(level: number): number
	return if level >= 2 then 3 else 2
end

function Layout.trailCount(level: number): number
	return if level >= 2 then 8 else 5
end

local function piece(
	list: { Piece },
	name: string,
	shape: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: string,
	glow: boolean?
)
	table.insert(list, {
		name = name,
		shape = shape,
		x = x,
		y = y,
		z = z,
		sx = sx,
		sy = sy,
		sz = sz,
		color = color,
		glow = glow,
	})
end

-- The gate a spawning player walks through: the spawn stands at local (-2, 31), so the gap is at x=-2.
-- The east side stays open: customers walk to the serving windows there and must not cross a fence.
Layout.gate = { x = -2, halfWidth = 3.4, z = 21.4 }
Layout.sign = { x = -13, z = 20.4 }

local function fence(list: { Piece })
	local halfX, halfZ = 30.4, Layout.gate.z
	local gateLeft = Layout.gate.x - Layout.gate.halfWidth
	local gateRight = Layout.gate.x + Layout.gate.halfWidth
	for side = -1, 1, 2 do -- front and back rows; the front gate gets its own two posts
		local z = halfZ * side
		for i = 0, 8 do
			local x = -halfX + i * (2 * halfX / 8)
			if side > 0 and math.abs(x - Layout.gate.x) < Layout.gate.halfWidth then
				continue
			end
			piece(list, "FencePost", "block", x, 1.15, z, 0.55, 1.9, 0.55, CREAM)
		end
	end
	piece(list, "FencePost", "block", gateLeft, 1.15, halfZ, 0.55, 1.9, 0.55, CREAM)
	piece(list, "FencePost", "block", gateRight, 1.15, halfZ, 0.55, 1.9, 0.55, CREAM)
	for i = 1, 5 do -- west side; the east side is the open shopfront
		local z = -halfZ + i * (2 * halfZ / 6)
		piece(list, "FencePost", "block", -halfX, 1.15, z, 0.55, 1.9, 0.55, CREAM)
	end
	local function rail(x: number, z: number, sx: number, sz: number)
		piece(list, "FenceRail", "block", x, 1.75, z, sx, 0.38, sz, PINK)
		piece(list, "FenceRail", "block", x, 0.85, z, sx, 0.3, sz, PURPLE)
	end
	rail((gateLeft - halfX) / 2, halfZ, gateLeft + halfX, 0.32)
	rail((gateRight + halfX) / 2, halfZ, halfX - gateRight, 0.32)
	rail(0, -halfZ, 2 * halfX, 0.32)
	rail(-halfX, 0, 0.32, 2 * halfZ)
	for _, at in
		{ -- candy caps at the corners and both sides of the gate
			{ -halfX, halfZ },
			{ halfX, halfZ },
			{ -halfX, -halfZ },
			{ halfX, -halfZ },
			{ gateLeft, halfZ },
			{ gateRight, halfZ },
		}
	do
		piece(list, "FenceCap", "ball", at[1], 2.35, at[2], 1.05, 1.05, 1.05, MINT, true)
	end
end

local function path(list: { Piece })
	-- stepping discs from the gate to the buy pad, then along the front of the belt both ways
	local spots = {
		{ -2, 19.3 },
		{ -1.2, 16.6 },
		{ -1.5, 12.5 },
		{ 0, 8.6 },
		{ 6, 7.2 },
		{ 11, 7.4 },
		{ 16, 8 },
		{ -8, 6 },
		{ -13, 6 },
		{ -18, 6.5 },
		{ -23, 7 },
		{ -26.5, 10.5 },
	}
	for i, at in spots do
		piece(list, "Path", "disc", at[1], 0.46, at[2], 0.14, 2.6, 2.6, if i % 2 == 0 then CREAM else GOLD)
	end
end

local function lantern(list: { Piece }, x: number, z: number, color: string)
	piece(list, "LanternPole", "block", x, 1.5, z, 0.4, 2.6, 0.4, NAVY)
	piece(list, "LanternGlobe", "ball", x, 3.15, z, 1.25, 1.25, 1.25, color, true)
	piece(list, "LanternCap", "disc", x, 3.95, z, 0.22, 1.5, 1.5, PINK)
end

local function bush(list: { Piece }, x: number, z: number, body: string, candy: string)
	piece(list, "Bush", "ball", x, 1.1, z, 2.6, 2.2, 2.6, body)
	piece(list, "BushCandy", "ball", x - 0.7, 1.9, z + 0.6, 0.65, 0.65, 0.65, candy, true)
	piece(list, "BushCandy", "ball", x + 0.75, 1.55, z - 0.5, 0.55, 0.55, 0.55, CREAM)
	piece(list, "BushCandy", "ball", x + 0.15, 2.3, z + 0.15, 0.5, 0.5, 0.5, candy)
end

-- Static dressing only; helpers, the candy trail and the ghost machine are counted separately.
function Layout.pieces(): { Piece }
	local list: { Piece } = {}
	fence(list)
	path(list)
	lantern(list, Layout.gate.x - 5.5, 20.9, GOLD)
	lantern(list, Layout.gate.x + 5.5, 20.9, GOLD)
	lantern(list, -20, 20.2, PINK)
	lantern(list, -29, -20, MINT)
	bush(list, -24, 16, LEAF, PINK)
	bush(list, -12, 17.5, MINT, GOLD)
	bush(list, 24, 18.5, LEAF, PINK)
	bush(list, 28, -20.2, PURPLE, GOLD)
	-- name sign beside the gate (west), face towards the spawn: over the gate it would cover
	-- the buy pad label in the first view, on a phone completely
	for _, dx in { -3.2, 3.2 } do
		piece(list, "SignPost", "block", Layout.sign.x + dx, 2.2, Layout.sign.z, 0.55, 4.4, 0.55, PINK)
	end
	piece(list, "SignBoard", "block", Layout.sign.x, 4.4, Layout.sign.z, 8.5, 1.9, 0.45, NAVY)
	piece(list, "SignCandy", "ball", Layout.sign.x, 5.75, Layout.sign.z, 1.3, 1.3, 1.3, GOLD, true)
	return list
end

-- Every extra part this module may put on one plot, helpers and previews included.
function Layout.partCount(level: number): number
	return #Layout.pieces()
		+ Layout.helperCount(level) * Layout.helperParts
		+ Layout.trailCount(level)
		+ Layout.ghostParts
end

-- Helper routes: a closed loop of waypoints with a pause at each stop, where the helper "does" something.
Layout.routes = {
	{ -- carrier: first machine -> along the belt front -> coin pile -> back by the middle lane
		{ x = -21, z = 4.5, dwell = 1.4 },
		{ x = -8, z = 5.5 },
		{ x = 6, z = 5.5 },
		{ x = 18, z = 5.2, dwell = 1.2 },
		{ x = 12, z = 8 },
		{ x = -4, z = 8 },
		{ x = -16, z = 6 },
	},
	{ -- gardener: front bushes and the garden corner; the east stop is reached through the gap
		-- between the second pad spot and the coin pile, and the way back reuses the same gap
		{ x = -22.5, z = 14.5, dwell = 1.6 },
		{ x = -25, z = 10.5, dwell = 1.4 },
		{ x = -10, z = 8.2 },
		{ x = 10, z = 8.4 },
		{ x = 17.45, z = 13.55 },
		{ x = 22.8, z = 16.8, dwell = 1.6 },
		{ x = 17.45, z = 13.55 },
		{ x = 10, z = 8.4 },
		{ x = -8, z = 8.2 },
		{ x = -18, z = 11 },
	},
	{ -- greeter: back and forth in front of the gate, where a new player walks in
		{ x = -2, z = 19, dwell = 1.2 },
		{ x = 6, z = 19, dwell = 1.4 },
		{ x = -8, z = 19, dwell = 1.2 },
	},
}

Layout.walkSpeed = 5.5

function Layout.routeLength(route: { Point }): number
	local total = 0
	for i, a in route do
		local b = route[i % #route + 1]
		total += math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
	end
	return total
end

function Layout.routeSeconds(route: { Point }): number
	local dwell = 0
	for _, p in route do
		dwell += p.dwell or 0
	end
	return Layout.routeLength(route) / Layout.walkSpeed + dwell
end

-- Where a helper stands at time t (seconds, looped). `busy` is true during a waypoint pause.
function Layout.onRoute(route: { Point }, t: number): (number, number, number, boolean)
	local period = Layout.routeSeconds(route)
	local time = t % period
	for i, a in route do
		local dwell = a.dwell or 0
		local b = route[i % #route + 1]
		if time < dwell then
			return a.x, a.z, math.atan2(-(b.x - a.x), -(b.z - a.z)), true
		end
		time -= dwell
		local dx, dz = b.x - a.x, b.z - a.z
		local leg = math.sqrt(dx * dx + dz * dz) / Layout.walkSpeed
		if time < leg then
			local k = if leg > 0 then time / leg else 0
			return a.x + dx * k, a.z + dz * k, math.atan2(-dx, -dz), false
		end
		time -= leg
	end
	local first = route[1]
	return first.x, first.z, 0, true
end

-- The first machine's candy path, shown as moving preview orbs until the second purchase:
-- machine mouth -> belt landing -> along the belt -> hop to the coin pile.
Layout.trail = {
	{ x = -21, y = 2.9, z = -2 },
	{ x = -20, y = 2.0, z = 0 },
	{ x = 20.5, y = 2.0, z = 0 },
	{ x = 21.5, y = 1.6, z = 6 },
	{ x = 20.5, y = 1.2, z = 10 },
}

function Layout.trailLength(): number
	local total = 0
	for i = 1, #Layout.trail - 1 do
		local a, b = Layout.trail[i], Layout.trail[i + 1]
		total += math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 + (b.z - a.z) ^ 2)
	end
	return total
end

-- Point at fraction k of the trail (0 at the machine, 1 at the pile), plus a hop height on the first leg.
function Layout.onTrail(k: number): (number, number, number)
	local want = math.clamp(k, 0, 1) * Layout.trailLength()
	for i = 1, #Layout.trail - 1 do
		local a, b = Layout.trail[i], Layout.trail[i + 1]
		local leg = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 + (b.z - a.z) ^ 2)
		if want <= leg or i == #Layout.trail - 1 then
			local t = if leg > 0 then math.clamp(want / leg, 0, 1) else 0
			local hop = if i == 1 then math.sin(t * math.pi) * 1.1 else 0
			return a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t + hop, a.z + (b.z - a.z) * t
		end
		want -= leg
	end
	local last = Layout.trail[#Layout.trail]
	return last.x, last.y, last.z
end

-- Preview orbs ride the trail at the belt's own speed, so the timing matches the real candies.
Layout.trailSpeed = 10

function Layout.trailAt(orb: number, orbs: number, t: number): number
	local period = Layout.trailLength() / Layout.trailSpeed
	return ((t / period) + (orb - 1) / orbs) % 1
end

-- Helper bob: walking bounce, or a deeper dip while busy at a waypoint. Never above 3 Hz.
function Layout.bob(t: number, busy: boolean): number
	if busy then
		return -0.16 * (0.5 + 0.5 * math.sin(t * 3.2))
	end
	return 0.14 * math.abs(math.sin(t * 4.4))
end

function Layout.signText(name: string?): string
	local text = if name then string.gsub(name, "%s+", " ") else ""
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if text == "" then
		return "Candy Factory"
	end
	if #text > 20 then
		text = string.sub(text, 1, 20)
	end
	return text
end

-- The ghost preview of the free first machine stands where FactoryArt will build the real one.
Layout.ghost = { x = -21, z = -6 }

return Layout
