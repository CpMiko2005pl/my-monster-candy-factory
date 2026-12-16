--!strict
-- Texts of the road to the Great Glutton (arrows, big sign over him) in the nine languages. Falls back to English.
local Text = {}

Text.lines = {
	pl = {
		title = "GŁODOMÓR",
		feed = "Jest głodny! Podejdź i klikaj!",
		catch = "Deszcz cukierków! Łap je!",
		fill = "Tu jest plac Głodomora",
		go = "Idź za strzałkami do Głodomora!",
		first = "Idź do Głodomora na placu!",
	},
	en = {
		title = "GLUTTON",
		feed = "He is hungry! Go and tap!",
		catch = "Candy rain! Catch it!",
		fill = "The Glutton's plaza",
		go = "Follow the arrows to the Glutton!",
		first = "Go to the Glutton on the plaza!",
	},
	de = {
		title = "VIELFRASS",
		feed = "Er hat Hunger! Geh hin und tippe!",
		catch = "Bonbonregen! Fang sie!",
		fill = "Der Platz des Vielfraßes",
		go = "Folge den Pfeilen zum Vielfraß!",
		first = "Geh zum Vielfraß auf dem Platz!",
	},
	es = {
		title = "GLOTÓN",
		feed = "¡Tiene hambre! ¡Ve y toca!",
		catch = "¡Lluvia de dulces! ¡Atrápalos!",
		fill = "La plaza del Glotón",
		go = "¡Sigue las flechas hasta el Glotón!",
		first = "¡Ve con el Glotón a la plaza!",
	},
	fr = {
		title = "GLOUTON",
		feed = "Il a faim ! Va taper !",
		catch = "Pluie de bonbons ! Attrape-les !",
		fill = "La place du Glouton",
		go = "Suis les flèches jusqu'au Glouton !",
		first = "Va voir le Glouton sur la place !",
	},
	id = {
		title = "SI RAKUS",
		feed = "Dia lapar! Datang dan ketuk!",
		catch = "Hujan permen! Tangkap!",
		fill = "Alun-alun si Rakus",
		go = "Ikuti panah ke si Rakus!",
		first = "Pergi ke si Rakus di alun-alun!",
	},
	it = {
		title = "GOLOSONE",
		feed = "Ha fame! Vai e tocca!",
		catch = "Pioggia di caramelle! Prendile!",
		fill = "La piazza del Golosone",
		go = "Segui le frecce fino al Golosone!",
		first = "Vai dal Golosone in piazza!",
	},
	pt = {
		title = "GULOSO",
		feed = "Ele está com fome! Vá e toque!",
		catch = "Chuva de doces! Pegue!",
		fill = "A praça do Guloso",
		go = "Siga as setas até o Guloso!",
		first = "Vá até o Guloso na praça!",
	},
	tr = {
		title = "OBUR",
		feed = "Acıktı! Git ve dokun!",
		catch = "Şeker yağmuru! Yakala!",
		fill = "Obur'un meydanı",
		go = "Oklarla Obur'a git!",
		first = "Meydandaki Obur'a git!",
	},
} :: { [string]: { [string]: string } }

function Text.get(language: string, key: string): string
	local lines = Text.lines[language] or Text.lines.en
	return lines[key] or Text.lines.en[key]
end

return Text
