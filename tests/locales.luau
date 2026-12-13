--!strict
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local locale = require("../src/shared/Locale")
local species = require("../src/shared/MonsterSpecies")
local Locales = require("../src/shared/Locales")

-- Reference (English) keys: Locale.luau plus the names of purchases, album pages and monsters.
local reference: { [string]: string } = {}
for key, text in locale.en do
	reference[key] = text
end
for key, text in require("../src/shared/Locales/en") do
	reference[key] = text
end
local purchases = serde.decode("json", fs.readFile("src/shared/Purchases.json")).purchases
for _, purchase in purchases do
	reference["p_" .. purchase.id] = purchase.name
end
for index, name in species.pages do
	reference["pg" .. index] = name
end
for _, entry in species.list do
	reference["m_" .. entry.id] = entry.name
end

local function count(text: string): number
	return select(2, text:gsub("%%s", ""))
end
local function length(text: string): number
	return utf8.len(text) or #text
end
-- 20% longer, but short labels get 5 extra characters: 20% of "Shop" is not even one letter.
local function limit(english: string): number
	local n = length(english)
	return math.max(math.ceil(n * 1.2), n + 5)
end

assert(#Locales.languages == 9, "expected 9 languages")
local problems: { string } = {}
for _, code in Locales.languages do
	local texts = Locales.texts(code)
	for key, english in reference do
		local text = texts[key]
		if text == nil or text == "" then
			table.insert(problems, `{code}.{key}: missing`)
		else
			if count(text) ~= count(english) then
				table.insert(problems, `{code}.{key}: placeholder count differs`)
			end
			if
				code ~= "en"
				and key ~= "lang"
				and not (code == "pl" and locale.pl[key])
				and length(text) > limit(english)
			then
				table.insert(problems, `{code}.{key}: {length(text)} chars, limit {limit(english)} ("{text}")`)
			end
			if select(2, text:gsub("%%[^s]", "")) ~= select(2, english:gsub("%%[^s]", "")) then
				table.insert(problems, `{code}.{key}: stray % sequence`)
			end
		end
	end
	for key in texts do
		if reference[key] == nil then
			table.insert(problems, `{code}.{key}: key not in English`)
		end
	end
end
if #problems > 0 then
	error(`{#problems} locale problems:\n` .. table.concat(problems, "\n"))
end

-- Language choice
local resolve = Locales.resolve
assert(resolve("pt-BR", nil) == "pt" and resolve("pt_br", nil) == "pt" and resolve("pt-pt", nil) == "pt")
assert(resolve("es-mx", nil) == "es" and resolve("es_es", nil) == "es")
assert(resolve("fr-fr", nil) == "fr" and resolve("de-de", nil) == "de" and resolve("tr-tr", nil) == "tr")
assert(resolve("id-id", nil) == "id" and resolve("it-it", nil) == "it" and resolve("pl-pl", nil) == "pl")
assert(resolve("en-us", nil) == "en" and resolve("ja-jp", nil) == "en" and resolve("", nil) == "en")
assert(resolve("de-de", "pl") == "pl", "manual choice wins")
assert(resolve("pl-pl", "en") == "en", "manual English wins too")
assert(resolve("de-de", "xx") == "de", "unknown manual value is ignored")
assert(resolve("de-de", "") == "de" and resolve(nil, nil) == "en" and resolve(nil, "tr") == "tr")
assert(Locales.isSupported("it") and not Locales.isSupported("ja") and not Locales.isSupported(5))

-- Lookup falls back to English, then to the key
assert(Locales.get("de", "shop") == "Laden")
assert(Locales.get("ja", "shop") == "Shop", "unknown language gives English")
assert(Locales.get("de", "noSuchKey") == "noSuchKey")
assert(Locales.get("pl", "p_chili_machine") == "Maszyna chili")
assert(Locales.translator("fr")("shop") == "Boutique")
print(`locales: {#Locales.languages} languages x {(function()
	local n = 0
	for _ in reference do
		n += 1
	end
	return n
end)()} keys ok`)

-- Client files read the language from one shared place (src/client/Language.luau), never from RobloxLocaleId.
-- Files that still read it, waiting for their owners (see TASKS.md). Remove a path from this list when fixed.
local pending: { [string]: boolean } = {
	["src/client/Ui/init.luau"] = true,
	["src/client/QuestUi/init.luau"] = true,
	["src/client/RecipeUi/init.luau"] = true,
	["src/client/Social/init.luau"] = true,
}
local offenders: { string } = {}
local function scan(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			scan(path)
		elseif path:match("%.luau$") and path ~= "src/client/Language.luau" and not pending[path] then
			local source = fs.readFile(path)
			if source:find("RobloxLocaleId", 1, true) or source:find(".LocaleId", 1, true) then
				table.insert(offenders, path)
			end
		end
	end
end
scan("src/client")
if #offenders > 0 then
	error("RobloxLocaleId outside Language.luau:\n" .. table.concat(offenders, "\n"))
end
