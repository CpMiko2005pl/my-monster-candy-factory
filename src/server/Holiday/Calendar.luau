--!strict
local Calendar = {}
export type State = { claimed: number, lastAt: number }
type Config = {
	enabled: boolean,
	startsAt: number,
	endsAt: number,
	firstGift: number,
	daySeconds: number,
	gifts: { number },
}

function Calendar.available(state: State, now: number, config: Config): number
	if
		not config.enabled
		or now < config.startsAt
		or now < config.firstGift
		or now >= config.endsAt
		or now < state.lastAt
		or state.claimed < 0
		or state.claimed % 1 ~= 0
	then
		return 0
	end
	local unlocked = 1 + math.floor((now - config.firstGift) / config.daySeconds)
	return math.max(0, math.min(unlocked, #config.gifts) - state.claimed)
end

function Calendar.claim(state: State, now: number, config: Config): (State?, number?)
	if Calendar.available(state, now, config) <= 0 then
		return nil, nil
	end
	local day = state.claimed + 1
	return { claimed = day, lastAt = now }, config.gifts[day]
end
return Calendar
