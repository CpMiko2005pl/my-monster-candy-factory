--!strict
local themes = require("../src/shared/ThemeConfig")
local names = {}
for _, id in { "default", "haunted", "ice", "galaxy" } do
	local theme = assert(themes[id], id)
	for _, field in { "en", "pl", "motif", "effect" } do
		local value = theme[field]
		assert(type(value) == "string" and string.find(value, "%S") and not names[value], id .. "." .. field)
		names[value] = true
	end
	local colors = {}
	for _, key in { "ink", "shell", "stripe", "light", "glow", "trim" } do
		local hex = theme.colors[key]
		assert(type(hex) == "string" and #hex == 6 and string.match(hex, "^%x+$") and not colors[hex], id .. "." .. key)
		colors[hex] = true
	end
end
