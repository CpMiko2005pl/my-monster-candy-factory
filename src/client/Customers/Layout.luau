--!strict
return function(width: number, height: number, x: number, top: number, center: number): (number, number, boolean)
	local left = math.clamp(x, 82, math.max(82, width - 82))
	local bottom = math.clamp(top, 70, math.max(70, height - 115))
	local body = center + 34 <= height - 110 or math.abs(x - width / 2) < width * 0.25
	return left, bottom, body
end
