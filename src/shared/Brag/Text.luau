--!strict
local Locales = if script then require(script.Parent.Parent.Locales) else require("../Locales")
local lines: { [string]: { [string]: string } } = {
	en = {
		galaxy = "%s has the Galaxy Machine!",
		rebirth = "%s started a new recipe!",
		album = "%s filled the whole album!",
		albumFull = "Full album",
	},
	pl = {
		galaxy = "%s ma Galaktyczną maszynę!",
		rebirth = "%s zaczyna nową recepturę!",
		album = "%s ma cały album!",
		albumFull = "Cały album",
	},
	es = {
		galaxy = "¡%s tiene la Máquina Galaxia!",
		rebirth = "¡%s empezó una receta nueva!",
		album = "¡%s completó el álbum!",
		albumFull = "Álbum completo",
	},
	pt = {
		galaxy = "%s tem a Máquina Galáxia!",
		rebirth = "%s começou uma receita nova!",
		album = "%s completou o álbum!",
		albumFull = "Álbum completo",
	},
	fr = {
		galaxy = "%s a la Machine Galaxie !",
		rebirth = "%s lance une nouvelle recette !",
		album = "%s a rempli tout l'album !",
		albumFull = "Album complet",
	},
	de = {
		galaxy = "%s hat die Galaxiemaschine!",
		rebirth = "%s startet ein neues Rezept!",
		album = "%s hat das Album voll!",
		albumFull = "Album voll",
	},
	tr = {
		galaxy = "%s Galaksi Makinesine sahip!",
		rebirth = "%s yeni tarife başladı!",
		album = "%s albümün tamamını doldurdu!",
		albumFull = "Albüm tam",
	},
	id = {
		galaxy = "%s punya Mesin Galaksi!",
		rebirth = "%s memulai resep baru!",
		album = "%s mengisi seluruh album!",
		albumFull = "Album penuh",
	},
	it = {
		galaxy = "%s ha la Macchina Galassia!",
		rebirth = "%s inizia una nuova ricetta!",
		album = "%s ha completato l'album!",
		albumFull = "Album completo",
	},
}
return function(code: string, kind: string): string
	return lines[Locales.resolve(nil, code)][kind] or ""
end
