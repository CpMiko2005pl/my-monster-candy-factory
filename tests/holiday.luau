--!strict
local config = require("../src/shared/HolidayConfig")
local calendar = require("../src/server/Holiday/Calendar")
local first, finish = 1797292800, 1798848000
assert(not config.active(1797120000 - 1) and config.active(1797120000))
assert(config.active(finish - 1) and not config.active(finish))
assert(#config.gifts == 18)
local empty = { claimed = 0, lastAt = 0 }
assert(calendar.claim(empty, first - 1, config) == nil)
assert(calendar.claim(empty, finish, config) == nil)
assert(calendar.claim(empty, finish + 86400, config) == nil)
local off = table.clone(config)
off.enabled = false
assert(calendar.claim(empty, first, off) == nil)
local state, coins = calendar.claim(empty, first, config)
assert(state and coins == config.gifts[1] and empty.claimed == 0)
assert(calendar.claim(state, first, config) == nil)
assert(calendar.claim(state, first + 86399, config) == nil)
assert(calendar.available(state, first + 86400, config) == 1)
local late = first + 5 * 86400
local second = calendar.claim(state, late, config)
assert(second and second.claimed == 2)
assert(calendar.available(second, late - 1, config) == 0)
assert(calendar.claim(second, late - 86400, config) == nil)
assert(calendar.available(second, late, config) == 4)
assert(calendar.available(empty, finish - 86401, config) == 17)
local current = empty
for day = 1, 18 do
	local nextState, reward = calendar.claim(current, finish - 1, config)
	assert(nextState and nextState.claimed == day and reward == config.gifts[day])
	current = nextState
end
assert(calendar.claim(current, finish - 1, config) == nil)
assert(calendar.claim({ claimed = -1, lastAt = 0 }, first, config) == nil)
