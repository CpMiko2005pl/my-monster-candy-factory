--!strict
-- Texts of the step-by-step HUD and of the next-flavor teaser (docs/ODSLONA.md).
-- more: "<flavor> in N buys", one form per plural class of the language.
local Locales = if script
	then require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Locales"))
	else require("../../shared/Locales")

local lines: { [string]: { newTag: string, nextFlavor: string, more: { [string]: string } } } = {
	en = {
		newTag = "New!",
		nextFlavor = "Next flavor!",
		more = {
			one = "%s in %d buy",
			other = "%s in %d buys",
		},
	},
	pl = {
		newTag = "Nowe!",
		nextFlavor = "Następny smak!",
		more = {
			one = "%s za %d zakup",
			few = "%s za %d zakupy",
			many = "%s za %d zakupów",
			other = "%s za %d zakupu",
		},
	},
	es = {
		newTag = "¡Nuevo!",
		nextFlavor = "¡Próximo sabor!",
		more = {
			one = "%s en %d compra",
			other = "%s en %d compras",
		},
	},
	pt = {
		newTag = "Novo!",
		nextFlavor = "Próximo sabor!",
		more = {
			one = "%s em %d compra",
			other = "%s em %d compras",
		},
	},
	fr = {
		newTag = "Nouveau !",
		nextFlavor = "Prochain goût !",
		more = {
			one = "%s dans %d achat",
			other = "%s dans %d achats",
		},
	},
	de = {
		newTag = "Neu!",
		nextFlavor = "Nächste Sorte!",
		more = {
			one = "%s nach %d Kauf",
			other = "%s nach %d Käufen",
		},
	},
	tr = {
		newTag = "Yeni!",
		nextFlavor = "Sıradaki lezzet!",
		more = {
			one = "%s: %d alım sonra",
			other = "%s: %d alım sonra",
		},
	},
	id = {
		newTag = "Baru!",
		nextFlavor = "Rasa berikutnya!",
		more = {
			one = "%s: %d beli lagi",
			other = "%s: %d beli lagi",
		},
	},
	it = {
		newTag = "Nuovo!",
		nextFlavor = "Prossimo gusto!",
		more = {
			one = "%s tra %d acquisto",
			other = "%s tra %d acquisti",
		},
	},
}

local Text = {}

-- Plural class: Polish has one, few and many; French counts 0 as one; the rest only one and other.
function Text.plural(code: string, n: number): string
	if code == "pl" then
		if n == 1 then
			return "one"
		end
		local last, tens = n % 10, n % 100
		return if last >= 2 and last <= 4 and (tens < 12 or tens > 14) then "few" else "many"
	elseif code == "tr" or code == "id" then
		return "other"
	end
	return if n == 1 or (code == "fr" and n == 0) then "one" else "other"
end

function Text.get(code: string, key: "newTag" | "nextFlavor"): string
	return lines[Locales.resolve(nil, code)][key]
end

function Text.more(code: string, flavor: string, n: number): string
	local language = Locales.resolve(nil, code)
	local forms = lines[language].more
	return string.format(forms[Text.plural(language, n)] or forms.other, flavor, n)
end

return Text
