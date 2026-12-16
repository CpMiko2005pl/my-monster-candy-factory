--!strict
local UiLayout = if script then require(script.Parent.Parent.Ui.Layout) else require("../Ui/Layout")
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
function Layout.reserve(hud: any, x: number, y: number): { Rect }
	local used = {}
	local width = hud.jump.x + hud.jump.w
	table.insert(used, { x = x + width / 2, y = y / 2, w = width, h = y })
	for _, key in
		{
			"wallet",
			"goal",
			"menu",
			"mission",
			"pets",
			"stars",
			"social",
			"quests",
			"center",
			"joystick",
			"jump",
			"combo",
			"upgrade",
		}
	do
		local zone = hud[key]
		-- On a phone the small left row (stars, neighbors) lies in the band where the tabs beside the machines go.
		-- Tabs there stay under the buttons (lower display order), so they keep their room.
		if hud.phone and (key == "stars" or key == "social") then
			continue
		end
		table.insert(used, { x = x + zone.x + zone.w / 2, y = y + zone.y + zone.h / 2, w = zone.w, h = zone.h })
	end
	-- what other modules show right now (feeding bar, plaza sign, tap hint, visiting pills)
	for key, zone in UiLayout.reserved do
		if key == "hint" or key == "sign" then
			continue -- floating hints give way to the tabs, never the other way round
		end
		table.insert(used, { x = x + zone.x + zone.w / 2, y = y + zone.y + zone.h / 2, w = zone.w, h = zone.h })
	end
	return used
end

-- Slide along obstacle edges to keep the tether short and the avatar visible.
function Layout.place(used: { Rect }, r: Rect, height: number, width: number?, reach: number?)
	local x, y = r.x, r.y
	local limit = reach or 0
	local best = math.huge
	local bx, by = x, y
	local function probe(cx: number, cy: number)
		local cost = (cx - x) ^ 2 + (cy - y) ^ 2
		if cost >= best or math.abs(cx - x) > limit or cy < r.h / 2 + 4 or cy > height - r.h / 2 - 4 then
			return
		end
		if width and (cx < r.w / 2 + 4 or cx > width - r.w / 2 - 4) then
			return
		end
		r.x, r.y = cx, cy
		if Layout.free(used, r) then
			bx, by, best = cx, cy, cost
		end
	end
	probe(x, y)
	if best > 0 then
		for _, o in used do
			local dx, dy = (r.w + o.w) / 2 + 7, (r.h + o.h) / 2 + 8
			if math.abs(o.x - x) > dx + limit then
				continue
			end
			probe(x, o.y - dy)
			probe(x, o.y + dy)
			if limit > 0 then
				for _, cx in { o.x - dx, o.x + dx } do
					probe(cx, y)
					probe(cx, o.y - dy)
					probe(cx, o.y + dy)
				end
			end
		end
	end
	-- A narrow phone can leave a gap between the goal and joystick beside the avatar.
	if best == math.huge and limit > 0 then
		for _, zone in used do
			local cy = zone.y + (zone.h + r.h) / 2 + 8
			if cy + r.h / 2 > height then
				continue
			end
			for _, side in used do
				local dx = (side.w + r.w) / 2 + 7
				probe(side.x - dx, cy)
				probe(side.x + dx, cy)
			end
			if best < math.huge then
				break
			end
		end
	end
	r.x, r.y = bx, by
	if best == math.huge then
		return false
	end
	table.insert(used, r)
	return true
end
return Layout
