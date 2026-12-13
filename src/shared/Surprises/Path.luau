--!strict
local C = require(script.Parent.Config)
return function(kind: string, d: any, now: number): Vector3
	local t = math.max(now - d.start, 0)
	local u = math.clamp(t / C.duration, 0, 1)
	if kind == "Balloon" then
		return d.origin * Vector3.new(d.side * 18 * (1 - 2 * u), 3.5 + 0.65 * math.sin(3 * t), 0)
	elseif kind == "Gourmet" then
		return d.origin
			* Vector3.new(
				d.side * 19 * math.cos(3 * math.pi * u),
				2.4 + 0.55 * math.abs(math.sin(7 * t)),
				2 * math.sin(6 * math.pi * u)
			)
	elseif kind == "Meteor" then
		return d.origin * Vector3.new(0, 3 + 50 * (1 - math.min(1, t / C.fall) ^ 2), 0)
	end
	return d.origin.Position
end
