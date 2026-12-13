--!strict
-- Frosty Land texts in the nine languages of Locales. Pure data and lookup, so Lune can test it.
-- Keys: p_<purchase>, f_<flavor>, s_<snowman>, m_<monster>, r_/ri_<recipe>, pg<page>, plus the interface keys.
-- Numbers are never in the texts: "%s" is filled in from World.json and Purchases.json by the caller.
local tables: { [string]: { [string]: string } } = if script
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
		en = require("./Texts/en"),
		pl = require("./Texts/pl"),
		es = require("./Texts/es"),
		pt = require("./Texts/pt"),
		fr = require("./Texts/fr"),
		de = require("./Texts/de"),
		tr = require("./Texts/tr"),
		id = require("./Texts/id"),
		it = require("./Texts/it"),
	}

local Texts = {}
Texts.languages = table.freeze({ "en", "pl", "es", "pt", "fr", "de", "tr", "id", "it" })

-- All texts of one language (an unknown code gives English).
function Texts.texts(language: string): { [string]: string }
	return tables[language] or tables.en
end

-- A missing key falls back to English, then to the key itself.
function Texts.get(language: string, key: string): string
	local own = tables[language]
	return (own and own[key]) or tables.en[key] or key
end

function Texts.translator(language: string): (string) -> string
	return function(key: string): string
		return Texts.get(language, key)
	end
end

return table.freeze(Texts)
