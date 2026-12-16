--!strict
local text = require("../src/shared/Stars/Text")
local config = require("../src/shared/Stars/Config")
for _, lang in { "en", "pl", "de", "fr", "es", "pt", "it", "tr", "id" } do
	for id in config.items do
		assert(#text(lang, id) > 0)
	end
	for _, key in { "shop", "hint", "board", "trade", "permanent", "sugar", "spend", "afford" } do
		assert(#text(lang, key) > 0)
	end
end
