--!strict
-- Words of the level up buttons in the nine languages (codes as in Locales). Falls back to English.
-- One word a child understands: "Upgrade", and the panel says what the bigger buttons do.
local Text = {}

Text.lines = {
	pl = { up = "Ulepsz", once = "Ulepsz 1 raz", ten = "Ulepsz 10 razy", max = "Ulepsz ile się da", level = "Poziom" },
	en = { up = "Upgrade", once = "Upgrade once", ten = "Upgrade 10 times", max = "Upgrade all I can", level = "Level" },
	de = {
		up = "Verbessern",
		once = "1 Mal verbessern",
		ten = "10 Mal verbessern",
		max = "So viel wie geht",
		level = "Stufe",
	},
	es = {
		up = "Mejorar",
		once = "Mejorar 1 vez",
		ten = "Mejorar 10 veces",
		max = "Mejorar todo lo posible",
		level = "Nivel",
	},
	fr = {
		up = "Améliorer",
		once = "Améliorer 1 fois",
		ten = "Améliorer 10 fois",
		max = "Améliorer au maximum",
		level = "Niveau",
	},
	id = {
		up = "Tingkatkan",
		once = "Tingkatkan 1 kali",
		ten = "Tingkatkan 10 kali",
		max = "Tingkatkan sebisanya",
		level = "Level",
	},
	it = {
		up = "Potenzia",
		once = "Potenzia 1 volta",
		ten = "Potenzia 10 volte",
		max = "Potenzia il più possibile",
		level = "Livello",
	},
	pt = {
		up = "Melhorar",
		once = "Melhorar 1 vez",
		ten = "Melhorar 10 vezes",
		max = "Melhorar o máximo",
		level = "Nível",
	},
	tr = {
		up = "Geliştir",
		once = "1 kez geliştir",
		ten = "10 kez geliştir",
		max = "Yettiğince geliştir",
		level = "Seviye",
	},
} :: { [string]: { [string]: string } }

function Text.get(language: string, key: string): string
	local lines = Text.lines[language] or Text.lines.en
	return lines[key] or Text.lines.en[key]
end

return Text
