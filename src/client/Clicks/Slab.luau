--!strict
-- Ray against a box in the box's own space (centre at the origin, half sizes h*). Returns the distance along the
-- ray, or nil on a miss. Pure numbers, so it can be tested without Roblox. Used for the belt, whose parts are not
-- hit by Raycast (CanQuery is off for the moving rig) and whose long box is partly behind the camera.
local Slab = {}

function Slab.hit(
	ox: number,
	oy: number,
	oz: number,
	dx: number,
	dy: number,
	dz: number,
	hx: number,
	hy: number,
	hz: number
): number?
	local near, far = 0, math.huge
	local o = { ox, oy, oz }
	local d = { dx, dy, dz }
	local h = { hx, hy, hz }
	for i = 1, 3 do
		if math.abs(d[i]) < 1e-9 then
			if math.abs(o[i]) > h[i] then
				return nil
			end
		else
			local a, b = (-h[i] - o[i]) / d[i], (h[i] - o[i]) / d[i]
			if a > b then
				a, b = b, a
			end
			near, far = math.max(near, a), math.min(far, b)
			if near > far then
				return nil
			end
		end
	end
	return near
end

return Slab
