--!strict
-- The one thing every pet wears. Full-size monster space: feet at the origin, front is -Z.

export type Extra = {
	shape: string, -- "ball" | "block" | "cylinder" (its axis is X)
	size: Vector3,
	color: string,
	cf: CFrame,
	neon: boolean,
	pivot: Vector3?, -- the point it swings around
	swing: number,
	rigid: boolean?, -- never squashed with the body (cheaper)
}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PINK, MINT, PURPLE, GOLD, CREAM, WHITE, INK, CANDY =
	"#FF6FB5", "#5FE3B4", "#965AEB", "#FFCC54", "#FFF1DC", "#FFFFFF", "#2A2350", "#FF504B"
local UP = A(0, 0, math.pi / 2)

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

local function scarf(): { Extra }
	local list = hang({
		piece("block", V(0.42, 1.05, 0.16), PINK, C(-0.95, 0.62, -1.28) * A(0.12, 0.5, -0.1)),
		piece("block", V(0.43, 0.2, 0.18), CREAM, C(-0.96, 0.3, -1.33) * A(0.12, 0.5, -0.1)),
		piece("block", V(0.38, 0.8, 0.16), PINK, C(-0.55, 0.72, -1.45) * A(0.12, 0.3, 0.22)),
	}, V(-0.75, 1.1, -1.25), 0.5)
	table.insert(list, piece("ball", V(3.02, 1.25, 2.92), PINK, C(0, 0.92, 0)))
	table.insert(list, piece("ball", V(0.62, 0.56, 0.5), PINK, C(-0.75, 1.1, -1.3)))
	return list
end

local function lollipop(): { Extra }
	local root = C(0.9, 2.2, 1.85) * A(0, 0, -0.42)
	local list = {
		piece("cylinder", V(3.6, 0.2, 0.2), WHITE, root * C(0, 0.6, 0) * UP),
		piece("cylinder", V(0.42, 2.3, 2.3), PINK, root * C(0, 2.9, 0) * A(0, math.pi / 2, 0)),
		piece("cylinder", V(0.48, 1.75, 1.75), WHITE, root * C(0, 2.9, 0) * A(0, math.pi / 2, 0)),
		piece("cylinder", V(0.54, 1.2, 1.2), PINK, root * C(0, 2.9, 0) * A(0, math.pi / 2, 0)),
		piece("cylinder", V(0.6, 0.6, 0.6), WHITE, root * C(0, 2.9, 0) * A(0, math.pi / 2, 0)),
	}
	return hang(list, V(0.9, 2.2, 1.85), 0.18)
end

local function chef(): { Extra }
	local root = C(0, 3.65, 0.1) * A(0.06, 0, -0.14)
	local list = {
		piece("cylinder", V(0.75, 1.75, 1.75), PINK, root * C(0, 0.3, 0) * UP),
		piece("ball", V(1.7, 1.4, 1.7), WHITE, root * C(0, 1.35, 0)),
	}
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		table.insert(
			list,
			piece("ball", V(1.25, 1.1, 1.25), WHITE, root * C(math.cos(a) * 0.62, 1.02, math.sin(a) * 0.62))
		)
	end
	return hang(list, V(0, 3.65, 0.1), 0.2)
end

local function balloon(): { Extra }
	local hand = V(2.55, 1.1, -0.2)
	local top = V(3.15, 5.4, 0.3)
	return hang({
		piece("block", V(0.07, 0.07, (top - hand).Magnitude), WHITE, CFrame.lookAt((hand + top) / 2, top)),
		piece("ball", V(2.1, 2.45, 2.1), PINK, C(top + V(0, 1.2, 0))),
		piece("ball", V(0.4, 0.32, 0.4), PINK, C(top)),
		piece("ball", V(0.32, 0.6, 0.2), WHITE, C(top + V(-0.55, 1.7, -0.75)) * A(0, 0.5, -0.4)),
	}, hand, 0.32)
end

local function cape(): { Extra }
	local root = C(0, 3.0, 1.45) * A(-0.36, 0, 0)
	local list = hang({
		piece("block", V(2.7, 2.7, 0.16), PURPLE, root * C(0, -1.4, 0)),
		piece("block", V(2.8, 0.22, 0.2), GOLD, root * C(0, -2.75, 0)),
		piece("block", V(0.85, 0.85, 0.2), GOLD, root * C(0, -1.45, 0.02) * A(0, 0, math.pi / 4)),
		piece("block", V(0.85, 0.85, 0.22), GOLD, root * C(0, -1.45, 0.02)),
	}, V(0, 3.0, 1.45), 0.6)
	table.insert(list, piece("ball", V(3.0, 0.75, 1.5), PURPLE, C(0, 2.9, 1.0) * A(0.3, 0, 0)))
	return list
end

local function tophat(): { Extra }
	local root = C(0.25, 3.6, 0.05) * A(0.05, 0, -0.2)
	return hang({
		piece("cylinder", V(0.2, 2.7, 2.7), INK, root * C(0, 0.1, 0) * UP),
		piece("cylinder", V(1.5, 1.7, 1.7), INK, root * C(0, 0.85, 0) * UP),
		piece("cylinder", V(0.4, 1.78, 1.78), GOLD, root * C(0, 0.4, 0) * UP),
	}, V(0.25, 3.6, 0.05), 0.12)
end

local function jetpack(): { Extra }
	local list = { piece("block", V(1.3, 0.9, 0.5), CREAM, C(0, 2.1, 2.25)) }
	for _, side in { -1, 1 } do
		table.insert(list, piece("ball", V(1.1, 2.3, 1.1), PINK, C(side * 0.72, 2.0, 2.65)))
		table.insert(list, piece("ball", V(0.72, 0.9, 0.72), WHITE, C(side * 0.72, 2.95, 2.65)))
		local flame = piece("ball", V(0.62, 1.2, 0.62), GOLD, C(side * 0.72, 0.65, 2.65))
		flame.neon = true
		flame.pivot = V(side * 0.72, 1.1, 2.65)
		flame.swing = 0.5
		table.insert(list, flame)
	end
	return list
end

local function crown(): { Extra }
	local root = C(0, 2.8, 0.5) * A(0.2, 0, 0)
	local list = { piece("cylinder", V(0.45, 1.6, 1.6), GOLD, root * C(0, 0.22, 0) * UP) }
	local gems = { CANDY, MINT, PINK, PURPLE, MINT }
	for i, gem in gems do
		local a = -math.pi / 2 + (i - 1) * math.pi * 2 / #gems
		local x, z = math.cos(a) * 0.67, math.sin(a) * 0.67
		table.insert(list, piece("ball", V(0.42, 1.05, 0.42), GOLD, root * C(x, 0.6, z)))
		table.insert(list, piece("ball", V(0.3, 0.3, 0.3), gem, root * C(x * 1.04, 1.14, z * 1.04)))
	end
	return hang(list, V(0, 2.8, 0.5), 0.1)
end

local build: { [string]: () -> { Extra } } = {
	scarf = scarf,
	lollipop = lollipop,
	chef = chef,
	balloon = balloon,
	cape = cape,
	tophat = tophat,
	jetpack = jetpack,
	crown = crown,
}

return build
