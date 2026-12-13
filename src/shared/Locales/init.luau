--!strict
-- Language choice and lookup for the nine supported languages. Pure logic, no Roblox services,
-- so Lune can test it. en and pl keep their main texts in Locale.luau; the files next to this
-- one add the names of purchases, album pages and monsters (en, pl) or carry everything (the rest).
local base: { [string]: { [string]: string } } = if script then require(script.Parent.Locale) else require("./Locale")
local extra: { [string]: { [string]: string } } = if script
	then {
		en = require(script.en),
		pl = require(script.pl),
		es = require(script.es),
		pt = require(script.pt),
		fr = require(script.fr),
		de = require(script.de),
		tr = require(script.tr),
		id = require(script.id),
		it = require(script.it),
	}
	else {
		en = require("./Locales/en"),
		pl = require("./Locales/pl"),
		es = require("./Locales/es"),
		pt = require("./Locales/pt"),
		fr = require("./Locales/fr"),
		de = require("./Locales/de"),
		tr = require("./Locales/tr"),
		id = require("./Locales/id"),
		it = require("./Locales/it"),
	}

local languages = table.freeze({ "en", "pl", "es", "pt", "fr", "de", "tr", "id", "it" })
local supported: { [string]: boolean } = {}
local merged: { [string]: { [string]: string } } = {}
for _, code in languages do
	supported[code] = true
	local all = table.clone(base[code] or {})
	for key, text in extra[code] do
		all[key] = text
	end
	merged[code] = table.freeze(all)
end

local Locales = {}
Locales.languages = languages
Locales.fallback = "en"

function Locales.isSupported(code: any): boolean
	return type(code) == "string" and supported[code] == true
end

-- localeId is Player.LocaleId or RobloxLocaleId ("pt-br", "es_mx", ...). manual is the language the
-- player picked in Settings: when it is a supported code it always wins. Anything unknown gives English.
function Locales.resolve(localeId: string?, manual: string?): string
	if manual ~= nil and Locales.isSupported(manual) then
		return manual
	end
	if type(localeId) ~= "string" then
		return "en"
	end
	local prefix = string.lower(localeId):match("^(%a+)")
	if prefix ~= nil and supported[prefix] then
		return prefix
	end
	return "en"
end

-- All texts of one language (unknown code gives English). Missing keys are not filled in here: use get.
function Locales.texts(language: string): { [string]: string }
	return merged[language] or merged.en
end

-- Missing key falls back to English, then to the key itself.
function Locales.get(language: string, key: string): string
	local own = merged[language]
	return (own and own[key]) or merged.en[key] or key
end

function Locales.translator(language: string): (string) -> string
	return function(key: string): string
		return Locales.get(language, key)
	end
end

return table.freeze(Locales)
