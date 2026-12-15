--!strict
local Locales = require("../src/shared/Locales")
local text = require("../src/shared/Missions/Text")
for _, kind in { "start", "tap", "level", "collect", "buy", "catch", "gourmet", "fever" } do
	for _, language in Locales.languages do
		local s = text(language, kind)
		assert(#s > 0 and (utf8.len(s) or 100) < 24)
		assert(language == "en" or s ~= text("en", kind))
	end
	assert(text("unknown", kind) == text("en", kind))
end
