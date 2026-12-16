--!strict
local Layout = {}

export type Rect = { x: number, y: number, w: number, h: number }

local function rect(x: number, y: number, w: number, h: number): Rect
	return { x = math.floor(x), y = math.floor(y), w = math.floor(w), h = math.floor(h) }
end

-- Coordinates relative to CoreUISafeInsets. Recompute only when AbsoluteSize changes.
function Layout.compute(width: number, height: number)
	local w, h = math.max(1, width), math.max(1, height)
	local phone = h < 460 or w < 760
	local wide = not phone and w >= 1080
	local wrap = w < 530
	local button = if phone then 44 elseif wide then 72 else 56
	local gap = if phone then 6 else 8
	local mw = 5 * button + 4 * gap
	local mh = if phone then 44 else 56
	local menu = rect(if wrap then (w - mw) / 2 else w - mw - 10, if wrap then 96 else 8, mw, mh)
	local scale = if phone then 0.8 else 1
	local wallet = rect(10, 8, math.round(174 * scale), math.round(56 * scale))
	local goal = rect(10, wallet.y + wallet.h + 7, wallet.w, math.round(36 * scale))
	local left = wallet.x + wallet.w + 10
	local right = if wrap then w - 8 else menu.x - 10
	local missionW = math.clamp(right - left, 1, if phone then 248 else 328)
	local mission = rect((left + right - missionW) / 2, 8, missionW, mh)
	local bannerW = math.min(if phone then 186 else 288, w * 0.29)
	local banner = rect(w - 76 - bannerW, menu.y + mh + 8, bannerW, if phone then 32 else 40)
	local eventW = math.clamp(banner.x - left - 10, 1, if phone then 224 else 320)
	local event = rect(math.max(left, math.min((w - eventW) / 2, banner.x - eventW - 10)), banner.y, eventW, banner.h)
	local side = math.floor(math.min(w * 0.23, if phone then 155 else 224))
	local bottom = math.min(h * 0.38, if phone then 116 else 200)
	local comboW = math.clamp(w - 2 * side - 146, 1, if phone then 232 else 364)
	local x = (w - comboW - 122) / 2
	local rain =
		rect(76, if wrap then 186 else goal.y + goal.h + 6, if phone then 116 else 154, if phone then 28 else 36)
	local pets = rect(10, if wrap then 142 else 116, 56, 56)
	-- Left row to the right of the pets button, under the event pill: stars, then neighbors (home and heart take the
	-- neighbors slot while visiting). One place for each, so nothing lands on the other.
	local rowY = math.max(pets.y + 6, rain.y + rain.h + 4)
	local stars = rect(pets.x + pets.w + 10, rowY, if phone then 56 else 66, 46)
	local socialX = stars.x + stars.w + 6
	-- On a phone the neighbors button is just a heart (44 px), so floating tabs next to the machines keep their room;
	-- while visiting, the wide "back home" pill and the heart take its place (`socialWide`, `socialHeart`).
	local social = rect(socialX, rowY, if phone then 44 else 132, if phone then 44 else 48)
	local socialWide = rect(socialX, rowY, if phone then 92 else 132, social.h)
	local socialHeart = rect(socialWide.x + socialWide.w + 6, rowY, if phone then 44 else 52, social.h)
	-- Glutton feeding: the shared belly bar below the event row, the big button above the combo bar.
	local feedW = math.min(if phone then 248 else 320, math.max(1, w - 2 * (stars.x + 4)))
	local feed = rect((w - feedW) / 2, event.y + event.h + 6, feedW, if phone then 56 else 64)
	-- On a phone the button stands on the right of the middle band and the gift card on its left; on a larger
	-- screen it is centred above the combo bar.
	local feedButton = if phone
		then rect(w - side - 6 - 190, h - 62 - 6 - 52, 190, 52)
		else rect(x + (comboW - 220) / 2, h - 82 - 46 - 10 - 60, 220, 60) -- above the Juice banner
	return {
		phone = phone,
		scale = scale,
		button = button,
		gap = gap,
		wallet = wallet,
		goal = goal,
		menu = menu,
		mission = mission,
		banner = banner,
		event = event,
		rain = rain,
		pets = pets,
		stars = stars,
		social = social,
		socialWide = socialWide,
		socialHeart = socialHeart,
		feed = feed,
		feedButton = feedButton,
		quests = rect(w - 66, if wrap then 138 else 72, 56, 56),
		joystick = rect(0, h - bottom, side, bottom),
		jump = rect(w - side, h - bottom, side, bottom),
		combo = rect(x, h - (if phone then 62 else 80), comboW, if phone then 56 else 68),
		upgrade = rect(x + comboW + 16, h - (if phone then 58 else 68), 106, 50),
		center = rect(w * 0.4, h * 0.35, w * 0.2, h * 0.38),
	}
end

type Map = typeof(Layout.compute(0, 0))

-- Rectangles that modules show only now and then (the feeding bar, the visiting pills). Offers keep out of them.
Layout.reserved = {} :: { [string]: Rect }
Layout.version = 0 -- changes whenever a reservation changes, so users can cache what they derive from it
function Layout.reserve(key: string, zone: Rect?)
	local old = Layout.reserved[key]
	if
		old ~= zone
		and not (old and zone and old.x == zone.x and old.y == zone.y and old.w == zone.w and old.h == zone.h)
	then
		Layout.version += 1
	end
	Layout.reserved[key] = zone
end

-- Fixed HUD rectangles that floating labels must not cover.
function Layout.fixed(map: Map): { Rect }
	return { map.wallet, map.goal, map.menu, map.mission, map.pets, map.stars, map.social, map.rain, map.quests }
end

-- Slide a floating box sideways until it leaves the fixed HUD (to the right when it sits in the left half).
function Layout.slide(map: Map, box: Rect, width: number, own: string?): Rect
	local out = box
	for _ = 1, 4 do
		local moved = false
		local zones = Layout.fixed(map)
		for key, zone in Layout.reserved do
			if key ~= own then
				table.insert(zones, zone)
			end
		end
		for _, zone in zones do
			if Layout.overlaps(out, zone) then
				local x = if zone.x + zone.w / 2 < width / 2 then zone.x + zone.w + 6 else zone.x - out.w - 6
				out = { x = math.clamp(x, 0, math.max(0, width - out.w)), y = out.y, w = out.w, h = out.h }
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	return out
end

function Layout.overlaps(a: Rect, b: Rect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- Project a single offer into the gap below the HUD. The wallet retains the offer
-- if the pad leaves the screen or there is no space beside the avatar.
function Layout.offer(map: Map, x: number, y: number): Rect?
	local width = map.jump.x + map.jump.w
	local height = map.combo.y + map.combo.h + 6
	local w, h = if map.phone then 118 else 184, if map.phone then 42 else 62
	if x < 0 or x > width or y < -h or y > height or width < w + 12 then
		return nil
	end
	local left = math.clamp(x - w / 2, 6, width - w - 6)
	local top = math.max(y - h / 2 + (if map.phone then 22 else 0), map.event.y + map.event.h + 6)
	local center = map.center
	if top + h + 6 > center.y and top < center.y + center.h + 6 then
		if x < width / 2 then
			left = math.min(left, center.x - w - 6)
		else
			left = math.max(left, center.x + center.w + 6)
		end
	end
	local function below(zone: Rect)
		if left < zone.x + zone.w + 6 and left + w + 6 > zone.x then
			top = math.max(top, zone.y + zone.h + 6)
		end
	end
	below(map.goal)
	below(map.rain)
	below(map.pets)
	below(map.stars)
	below(map.social)
	below(map.quests)
	for _, zone in Layout.reserved do
		below(zone)
	end
	if left < 6 or left + w + 6 > width or top + h + 6 > map.combo.y then
		return nil
	end
	if (left < map.joystick.w + 6 or left + w + 6 > map.jump.x) and top + h + 6 > map.jump.y then
		return nil
	end
	local placed = rect(left, top, w, h)
	if Layout.overlaps(placed, center) then
		return nil
	end
	return placed
end

return Layout
