--!strict
-- Pure rules of the toys: the slide path, ripe bushes, the lever charge and the coins a request pays.
-- No Roblox types, so the server, the client and the Lune tests share them.
local Logic = {}

export type Point = { x: number, y: number, z: number }

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Catmull-Rom through `points` (end points repeated), t from 0 at the first point to 1 at the last.
function Logic.curve(points: { Point }, t: number): Point
	local n = #points
	local u = math.clamp(t, 0, 1) * (n - 1)
	local i = math.min(math.floor(u), n - 2)
	local f = u - i
	local p0 = points[math.max(i, 1)]
	local p1 = points[i + 1]
	local p2 = points[i + 2]
	local p3 = points[math.min(i + 3, n)]
	local function axis(key: string): number
		local a, b, c, d = (p0 :: any)[key], (p1 :: any)[key], (p2 :: any)[key], (p3 :: any)[key]
		return 0.5
			* ((2 * b) + (-a + c) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (-a + 3 * b - 3 * c + d) * f * f * f)
	end
	return { x = axis("x"), y = axis("y"), z = axis("z") }
end

-- `count` + 1 points along the curve, evenly spaced in t.
function Logic.sample(points: { Point }, count: number): { Point }
	local out = {}
	for k = 0, count do
		table.insert(out, Logic.curve(points, k / count))
	end
	return out
end

-- The jump from the trampoline: a straight line from `a` to `b` lifted by a parabola of height `apex`.
function Logic.arc(a: Point, b: Point, apex: number, t: number): Point
	local s = math.clamp(t, 0, 1)
	return { x = lerp(a.x, b.x, s), y = lerp(a.y, b.y, s) + apex * 4 * s * (1 - s), z = lerp(a.z, b.z, s) }
end

-- Position along the chute after `t` of the ride (0..1): starts slow and speeds up like a real slide.
function Logic.glide(t: number): number
	local s = math.clamp(t, 0, 1)
	return 0.45 * s + 0.55 * s * s
end

function Logic.flat(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

-- Seconds until a bush picked at `pickedAt` is ripe again (0 when ripe). A bush never picked is ripe.
function Logic.left(pickedAt: number?, regrow: number, now: number): number
	if pickedAt == nil then
		return 0
	end
	return math.max(0, pickedAt + regrow - now)
end

-- How grown a bush or how charged the lever is, 0..1.
function Logic.grown(pickedAt: number?, regrow: number, now: number): number
	if pickedAt == nil or regrow <= 0 then
		return 1
	end
	return math.clamp((now - pickedAt) / regrow, 0, 1)
end

-- Coins for `seconds` of `income`: whole coins, at least 1 when there is any income, never above `max`.
function Logic.coins(income: number, seconds: number, max: number): number
	if type(income) ~= "number" or income ~= income or income <= 0 or seconds <= 0 then
		return 0
	end
	return math.clamp(math.floor(income * seconds), 1, max)
end

-- Toy kind unlocked by a purchase id, or nil.
function Logic.kindOf(config: any, purchaseId: string): string?
	for _, kind in config.kinds do
		if config[kind].unlock == purchaseId then
			return kind
		end
	end
	return nil
end

return Logic
