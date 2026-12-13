--!strict
-- The snowball of one player. Pure: the server feeds it with where the player stands, the client only draws the size.
-- Coordinates are local to the plot, the same frame as the purchase pads.
export type Rules = {
	start: number,
	full: number,
	smallest: number,
	regrow: number,
	topSpeed: number,
	reach: number,
	yard: { x: number, z: number, halfX: number, halfZ: number },
	oven: { x: number, z: number, radius: number },
}
export type State = { size: number, fresh: number, x: number?, z: number? }
local Snow = {}

-- `fresh` is the snow left in the yard: 1 is exactly one full ball.
function Snow.new(): State
	return { size = 0, fresh = 1 }
end

local function away(x: number, z: number, p: { x: number, z: number }): number
	return math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
end

function Snow.inYard(r: Rules, x: number, z: number): boolean
	return math.abs(x - r.yard.x) <= r.yard.halfX and math.abs(z - r.yard.z) <= r.yard.halfZ
end

-- One server tick. x, z: nil when the player has no living character. Returns the size of a ball eaten by the oven, or 0.
function Snow.step(r: Rules, s: State, dt: number, x: number?, z: number?, grow: number?, regrow: number?): number
	dt = math.clamp(dt, 0, 1)
	s.fresh = math.min(1, s.fresh + dt / (r.regrow * (regrow or 1)))
	if not x or not z or x ~= x or z ~= z or away(x, z, r.yard) > r.reach then
		s.size, s.x, s.z = 0, nil, nil
		return 0
	end
	local lastX, lastZ = s.x, s.z
	s.x, s.z = x, z
	if lastX and lastZ and Snow.inYard(r, x, z) then
		-- A teleport or a speed hack rolls no more than the fastest honest runner.
		local moved = math.min(math.sqrt((x - lastX) ^ 2 + (z - lastZ) ^ 2), r.topSpeed * dt)
		local more = math.min(moved / r.full * (grow or 1), s.fresh, 1 - s.size)
		if more > 0 then
			s.fresh -= more
			s.size = if s.size == 0 then math.min(1, r.start + more) else s.size + more
		end
	end
	if s.size >= r.smallest and away(x, z, r.oven) <= r.oven.radius then
		local size = s.size
		s.size = 0
		return size
	end
	return 0
end

-- Studs, for whoever draws the ball.
function Snow.diameter(size: number): number
	return if size <= 0 then 0 else 1.6 + 5.4 * math.min(size, 1)
end

return Snow
