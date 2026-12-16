--!strict
-- Texts of the click bar and the hint in the nine languages (codes as in Locales). Falls back to English.
local Text = {}

Text.lines = {
	pl = { combo = "Kombo", fever = "Cukrowy Szał!", rest = "Szał za %ds", tap = "Klikaj taśmę i maszyny!" },
	en = { combo = "Combo", fever = "Sugar Frenzy!", rest = "Frenzy in %ds", tap = "Tap the belt and the machines!" },
	de = { combo = "Combo", fever = "Zuckerrausch!", rest = "Rausch in %ds", tap = "Tippe Band und Maschinen an!" },
	es = {
		combo = "Combo",
		fever = "¡Frenesí dulce!",
		rest = "Frenesí en %ds",
		tap = "¡Toca la cinta y las máquinas!",
	},
	fr = {
		combo = "Combo",
		fever = "Folie sucrée !",
		rest = "Folie dans %ds",
		tap = "Touche le tapis et les machines !",
	},
	id = { combo = "Kombo", fever = "Pesta Gula!", rest = "Pesta dalam %ds", tap = "Ketuk ban berjalan dan mesinnya!" },
	it = { combo = "Combo", fever = "Delirio dolce!", rest = "Delirio fra %ds", tap = "Tocca il nastro e le macchine!" },
	pt = {
		combo = "Combo",
		fever = "Loucura doce!",
		rest = "Loucura em %ds",
		tap = "Toque na esteira e nas máquinas!",
	},
	tr = {
		combo = "Kombo",
		fever = "Şeker Çılgınlığı!",
		rest = "Çılgınlık %ds sonra",
		tap = "Banda ve makinelere dokun!",
	},
} :: { [string]: { [string]: string } }

function Text.get(language: string, key: string): string
	local lines = Text.lines[language] or Text.lines.en
	return lines[key] or Text.lines.en[key]
end

-- "Frenzy in 12s" style line, `seconds` rounded up and never negative.
function Text.rest(language: string, seconds: number): string
	return string.format(Text.get(language, "rest"), math.max(0, math.ceil(seconds)))
end

return Text
