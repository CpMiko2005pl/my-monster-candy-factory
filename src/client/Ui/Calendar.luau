--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.HolidayConfig)
local short = require(shared.Format)
local A = require(script.Parent.Art)
local Calendar = {}
local titles: { [string]: string } = {
	en = "Winter gifts",
	pl = "Zimowe prezenty",
	de = "Wintergeschenke",
	es = "Regalos de invierno",
	pt = "Presentes de inverno",
	fr = "Cadeaux d’hiver",
	it = "Regali d’inverno",
	tr = "Kış hediyeleri",
	id = "Hadiah musim dingin",
}

function Calendar.title(lang: string): string
	return titles[lang] or titles.en
end

function Calendar.draw(body: Frame, w: number, h: number, state: { claimed: number, available: number }, label: any)
	local cols = if h > w then 3 else 6
	local rows = math.ceil(#config.gifts / cols)
	local cw = math.floor((w + 4) / cols)
	local ch = math.floor((h - 50) / rows)
	for i, amount in config.gifts do
		local claimed = i <= state.claimed
		local unlocked = i <= state.claimed + state.available
		local tile = A.box(
			body,
			"Day" .. i,
			((i - 1) % cols) * cw,
			math.floor((i - 1) / cols) * ch,
			cw - 4,
			ch - 4,
			if claimed then A.mint elseif unlocked then A.gold else A.pastel,
			9
		)
		local date = os.date("!%d.%m", config.firstGift + (i - 1) * config.daySeconds)
		if ch >= 35 then
			label(tile, date, 1, 1, cw - 6, math.floor(ch * 0.41), 14, A.dark)
			label(
				tile,
				if claimed then "✓" else "+" .. short(amount),
				1,
				math.floor(ch * 0.41),
				cw - 6,
				math.floor(ch * 0.55) - 4,
				18,
				A.ink
			)
		else
			label(tile, if claimed then "✓" else short(amount), 1, 0, cw - 6, ch - 4, 15, A.ink)
		end
	end
end
return Calendar
