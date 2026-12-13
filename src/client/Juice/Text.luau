--!strict
-- Short cheers in the nine languages (codes as in Locales). Unknown language or key falls back to English.
local Text = {}

Text.cheers = {
	pl = { "Ale seria!", "Fabryka rośnie!", "Nie zwalniaj!" },
	en = { "What a streak!", "The factory grows!", "Keep going!" },
	de = { "Tolle Serie!", "Die Fabrik wächst!", "Weiter so!" },
	es = { "¡Qué racha!", "¡La fábrica crece!", "¡Sigue así!" },
	fr = { "Quelle série !", "L'usine grandit !", "Continue !" },
	id = { "Beruntun!", "Pabrik makin besar!", "Terus lanjut!" },
	it = { "Che serie!", "La fabbrica cresce!", "Continua così!" },
	pt = { "Que sequência!", "A fábrica cresce!", "Continue assim!" },
	tr = { "Ne seri!", "Fabrika büyüyor!", "Böyle devam!" },
} :: { [string]: { string } }

Text.rebirth = {
	pl = "Nowa receptura!",
	en = "New recipe!",
	de = "Neues Rezept!",
	es = "¡Nueva receta!",
	fr = "Nouvelle recette !",
	id = "Resep baru!",
	it = "Nuova ricetta!",
	pt = "Nova receita!",
	tr = "Yeni tarif!",
} :: { [string]: string }

function Text.cheer(language: string, index: number): string
	local list = Text.cheers[language] or Text.cheers.en
	return list[(index - 1) % #list + 1]
end

function Text.rebirthLine(language: string): string
	return Text.rebirth[language] or Text.rebirth.en
end

return Text
