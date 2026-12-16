--!strict
-- Star-shop ornaments (bow, crown) as real pieces of the pet: they are posed with it, tilt with it and swing a little.
-- Monster space like Extras: feet at the origin, front is -Z. Sizes are for a body about 3.6 wide, scaled per pet.
local Extras = require(script.Parent.Extras)

export type Fit = { at: Vector3, scale: number, tilt: number?, yaw: number? }
export type Spot = { crown: Fit, bow: Fit }

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PINK, PURPLE, GOLD, MINT, CANDY, PEACH = "#FF6FB5", "#965AEB", "#FFCC54", "#5FE3B4", "#FF504B", "#FFD3E6"
local UP = A(0, 0, math.pi / 2)

local function sway(list: { Extras.Extra }, pivot: Vector3, swing: number): { Extras.Extra }
	for _, e in list do
		e.pivot = pivot
		e.swing = swing
	end
	return list
end

local function piece(shape: string, size: Vector3, color: string, cf: CFrame, neon: boolean?): Extras.Extra
	return { shape = shape, size = size, color = color, cf = cf, neon = neon == true, swing = 0 }
end

-- Bow: two loops, a knot and two tails. Faces -Z, `roll` tips it sideways.
local function bow(fit: Fit): { Extras.Extra }
	local s = fit.scale
	local root = C(fit.at) * A(fit.tilt or 0, fit.yaw or 0, 0)
	local list = {
		piece("ball", V(1.15, 0.95, 0.5) * s, PINK, root * C(-0.62 * s, 0.05 * s, 0) * A(0, 0, 0.3)),
		piece("ball", V(1.15, 0.95, 0.5) * s, PINK, root * C(0.62 * s, 0.05 * s, 0) * A(0, 0, -0.3)),
		piece("ball", V(0.62, 0.5, 0.3) * s, PEACH, root * C(-0.64 * s, 0.07 * s, -0.17 * s) * A(0, 0, 0.3)),
		piece("ball", V(0.62, 0.5, 0.3) * s, PEACH, root * C(0.64 * s, 0.07 * s, -0.17 * s) * A(0, 0, -0.3)),
		piece("block", V(0.3, 0.95, 0.14) * s, PURPLE, root * C(-0.28 * s, -0.6 * s, 0.04 * s) * A(0, 0, 0.35)),
		piece("block", V(0.3, 0.95, 0.14) * s, PURPLE, root * C(0.28 * s, -0.6 * s, 0.04 * s) * A(0, 0, -0.35)),
		piece("ball", V(0.52, 0.52, 0.5) * s, GOLD, root * C(0, 0, -0.04 * s)),
	}
	return sway(list, fit.at, 0.3)
end

-- Crown: gold band, five points with coloured gems.
local function crown(fit: Fit): { Extras.Extra }
	local s = fit.scale
	local root = C(fit.at) * A(fit.tilt or 0, 0, 0)
	local list = { piece("cylinder", V(0.45, 1.6, 1.6) * s, GOLD, root * C(0, 0.22 * s, 0) * UP) }
	local gems = { CANDY, MINT, PINK, PURPLE, MINT }
	for i, gem in gems do
		local a = -math.pi / 2 + (i - 1) * math.pi * 2 / #gems
		local x, z = math.cos(a) * 0.67 * s, math.sin(a) * 0.67 * s
		table.insert(list, piece("ball", V(0.42, 1.05, 0.42) * s, GOLD, root * C(x, 0.6 * s, z)))
		table.insert(list, piece("ball", V(0.3, 0.3, 0.3) * s, gem, root * C(x * 1.04, 1.14 * s, z * 1.04)))
	end
	return sway(list, fit.at, 0.12)
end

local Decor = {}

-- Where the crown goes when the automatic place is wrong. Monster space, tuned by eye per pet (docs/TOWARZYSZE.md).
-- The top hat covers Batty's head, so the crown sits on the hat.
local crowns: { [string]: Fit } = {
	batty = { at = V(0.25, 4.5, 0.05), scale = 0.6, tilt = 0.05 },
}

-- Default fit from the body ellipsoid: crown on top, bow on the upper front side.
function Decor.auto(center: Vector3, half: Vector3): Spot
	local w = math.min(half.X, half.Z)
	local s = math.clamp(w * 0.62, 0.55, 1.15)
	local dir = V(0.66, 0.62, -0.42).Unit
	return {
		crown = { at = center + V(0, half.Y * 0.86, -half.Z * 0.1), scale = s * 0.95, tilt = 0.15 },
		bow = {
			at = center + dir * half * 1.02,
			scale = s * 1.05,
			tilt = -0.25,
			yaw = math.atan2(-dir.X, -dir.Z) * 0.55,
		},
	}
end

function Decor.spot(id: string, center: Vector3, half: Vector3): Spot
	local spot = Decor.auto(center, half)
	spot.crown = crowns[id] or spot.crown
	return spot
end

function Decor.put(spot: Spot, bowOn: boolean, crownOn: boolean): { Extras.Extra }
	local list: { Extras.Extra } = {}
	if bowOn then
		for _, e in bow(spot.bow) do
			table.insert(list, e)
		end
	end
	if crownOn then
		for _, e in crown(spot.crown) do
			table.insert(list, e)
		end
	end
	return list
end

return Decor
