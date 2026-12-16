--!strict
-- The rebirth party as a plain timetable plus the numbers it shows. Pure logic (no Roblox services), so Lune tests it.
-- Rule from docs/AKCJA.md: nothing flashes the whole screen and nothing happens more than 3 times a second.
local Plan = {}

export type Step = { at: number, kind: string, n: number? }

Plan.duration = 6.4 -- seconds until the party is over and the Recipes panel may open
Plan.counterStart = 1.3
Plan.counterEnd = 6.2

-- Kinds that draw something bright; any one-second window holds at most `Plan.burstLimit` of them.
Plan.burstLimit = 3
Plan.bright = table.freeze({
	banner = true,
	burst = true,
	ring = true,
	counter = true,
	caption = true,
	fountain = true,
	cheer = true,
})

function Plan.steps(withLook: boolean): { Step }
	-- Five confetti waves (0.7, 1.6, 1.9, 5.6 and 6.0 s) on top of the first throw of Fx.rebirth and the fountain.
	-- "hop" (the monsters jump) is body motion, not a light, so it is not in Plan.bright.
	local steps: { Step } = {
		{ at = 0, kind = "banner" },
		{ at = 0, kind = "shake", n = 1 },
		{ at = 0, kind = "cheer" },
		{ at = 0, kind = "hop" },
		{ at = 0.7, kind = "burst", n = 1 },
		{ at = Plan.counterStart, kind = "counter" },
		{ at = 1.6, kind = "burst", n = 2 },
		{ at = 1.9, kind = "burst", n = 3 },
		{ at = 2.5, kind = "cheer" },
		{ at = 2.5, kind = "hop" },
		{ at = 2.5, kind = "shake", n = 0.6 },
	}
	if withLook then
		table.insert(steps, { at = 3.0, kind = "caption" })
	end
	for i = 0, 4 do
		table.insert(steps, { at = 3.3 + i * 0.5, kind = "fountain", n = i + 1 })
	end
	table.insert(steps, { at = 4.4, kind = "cheer" })
	table.insert(steps, { at = 4.4, kind = "hop" })
	table.insert(steps, { at = 5.6, kind = "burst", n = 4 })
	table.insert(steps, { at = 6.0, kind = "burst", n = 5 })
	table.sort(steps, function(a, b)
		return a.at < b.at
	end)
	return steps
end

-- The permanent income factor after `rebirths` rebirths (the server stops raising it at the cap).
function Plan.multiplier(rebirths: number, incomeBonus: number, cap: number?): number
	return 1 + incomeBonus * math.min(math.max(rebirths, 0), cap or math.huge)
end

-- A new factory look arrives at the style milestones (Settings.styleMilestones: 1, 3, 5).
function Plan.hasNewLook(rebirths: number, milestones: { number }): boolean
	return table.find(milestones, rebirths) ~= nil
end

local COMMA = { pl = true, es = true, pt = true, fr = true, de = true, tr = true, id = true, it = true }

-- Two decimals, a decimal comma where the language uses one.
function Plan.format(value: number, language: string): string
	local text = string.format("%.2f", value)
	if COMMA[language] then
		text = string.gsub(text, "%.", ",")
	end
	return text
end

-- The number on the counter `u` (0..1) of the way from the old factor to the new one, easing out.
function Plan.counted(from: number, to: number, u: number): number
	local k = math.clamp(u, 0, 1)
	k = 1 - (1 - k) ^ 3
	return from + (to - from) * k
end

return Plan
