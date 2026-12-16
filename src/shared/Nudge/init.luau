--!strict
-- Gentle help for a child who is stuck (docs/DZIECI.md, "Utknięcie"). Pure rules shared by the client and the kid bots.
-- Stuck = nothing bought for `idle` seconds (a pad, a machine level, a star-shop item). One hint at a time, never
-- twice within `gap` seconds, and it never asks for money: only what the wallet already pays for, or free actions.
local Nudge = {}

Nudge.config = {
	idle = 50, -- seconds without a purchase before the first hint
	gap = 60, -- minimum seconds between two hints
	hold = 25, -- a hint that was not acted on fades after this many seconds
}

export type Kind = "level" | "stars" | "feed" | "tap"

export type State = {
	idle: number, -- seconds since the last purchase (or since joining)
	sinceLast: number, -- seconds since the previous hint appeared
	level: boolean, -- the wallet pays for at least one machine level
	stars: boolean, -- the star balance pays for an item of the star shop that is not owned yet
	feeding: boolean, -- the Great Glutton is being fed right now
	tapHint: boolean, -- the first-taps hand is already on screen
}

function Nudge.decide(s: State): Kind?
	if s.idle < Nudge.config.idle or s.sinceLast < Nudge.config.gap then
		return nil
	end
	if s.level then
		return "level"
	elseif s.stars then
		return "stars"
	elseif s.feeding then
		return "feed"
	elseif not s.tapHint then
		return "tap"
	end
	return nil
end

return Nudge
