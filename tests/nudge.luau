--!strict
local Nudge = require("../src/shared/Nudge")
local Locales = require("../src/shared/Locales")
local text = require("../src/shared/Nudge/Text")

local c = Nudge.config
local function state(over: any): any
	local s = { idle = 999, sinceLast = 999, level = false, stars = false, feeding = false, tapHint = false }
	for k, v in over do
		s[k] = v
	end
	return s
end

-- nothing before the child has been idle for a while, and never twice within the gap
assert(Nudge.decide(state({ level = true, idle = c.idle - 1 })) == nil)
assert(Nudge.decide(state({ level = true, sinceLast = c.gap - 1 })) == nil)
-- priority: a level the wallet pays for, then a star item, then feeding, then the free tap
assert(Nudge.decide(state({ level = true, stars = true, feeding = true })) == "level")
assert(Nudge.decide(state({ stars = true, feeding = true })) == "stars")
assert(Nudge.decide(state({ feeding = true })) == "feed")
assert(Nudge.decide(state({})) == "tap")
-- the first-taps hand already says it
assert(Nudge.decide(state({ tapHint = true })) == nil)
assert(Nudge.decide(state({ tapHint = true, feeding = true })) == "feed")

for _, kind in { "level", "stars", "feed", "tap" } do
	for _, language in Locales.languages do
		local s = text(language, kind)
		assert(#s > 0 and (utf8.len(s) or 100) < 48, language .. kind)
		assert(language == "en" or s ~= text("en", kind), language .. kind)
	end
	assert(text("unknown", kind) == text("en", kind))
end
print("nudge ok")
