--!strict
local Layout = {}

-- Leave the two lower corners free even at the largest spring overshoot.
function Layout.banner(w: number, h: number, length: number, touch: boolean): (number, number, number)
	local compact = touch or h < 480
	local height = if compact then 34 else 46
	local width = math.clamp(length * (if compact then 15 else 19) + 50, 150, 420)
	return math.min(width, math.floor(w * (if compact then 0.48 else 0.75))),
		height,
		math.clamp(h * 0.1, height / 2 + 18, 82)
end

function Layout.label(w: number, h: number, x: number, y: number, touch: boolean): (number, number)
	if not touch then
		return x, y
	end
	local margin = math.min(w * 0.25, 115)
	return math.clamp(x, margin, w - margin), math.clamp(y, math.min(206, h * 0.61), h * 0.78)
end

function Layout.arc(startY: number, targetY: number, lift: number, touchHeight: number?): number
	-- On short screens the upper arc would be hidden by the shop and quest buttons.
	if touchHeight then
		return math.min(touchHeight * 0.86, math.max(startY, touchHeight * 0.55) + lift * 0.38)
	end
	return math.max(12, (startY + targetY) * 0.5 - lift)
end

return Layout
