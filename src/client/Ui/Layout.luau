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
		rain = rect(
			76,
			if wrap then 186 else goal.y + goal.h + 6,
			if phone then 116 else 154,
			if phone then 28 else 36
		),
		pets = rect(10, if wrap then 142 else 116, 56, 56),
		quests = rect(w - 66, if wrap then 138 else 72, 56, 56),
		joystick = rect(0, h - bottom, side, bottom),
		jump = rect(w - side, h - bottom, side, bottom),
		combo = rect(x, h - (if phone then 62 else 80), comboW, if phone then 56 else 68),
		upgrade = rect(x + comboW + 16, h - (if phone then 58 else 68), 106, 50),
		center = rect(w * 0.4, h * 0.35, w * 0.2, h * 0.38),
	}
end

function Layout.overlaps(a: Rect, b: Rect): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

return Layout
