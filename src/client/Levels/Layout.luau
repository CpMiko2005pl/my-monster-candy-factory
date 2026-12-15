--!strict
local Layout = {}
export type Rect = { x: number, y: number, w: number, h: number }
function Layout.free(used: { Rect }, r: Rect)
	for _, other in used do
		if math.abs(other.x - r.x) < (other.w + r.w) / 2 + 6 and math.abs(other.y - r.y) < (other.h + r.h) / 2 + 7 then
			return false
		end
	end
	return true
end
function Layout.place(used: { Rect }, r: Rect, height: number)
	local y = r.y
	for _, step in { 0, -1, 1, -2, 2 } do
		r.y = y + step * (r.h + 8)
		if r.y > r.h / 2 and r.y < height - r.h / 2 and Layout.free(used, r) then
			table.insert(used, r)
			return true
		end
	end
	return false
end
return Layout
