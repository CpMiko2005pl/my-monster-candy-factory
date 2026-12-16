--!strict
-- Hints for a stuck child in the nine languages (codes as in Locales). Short, friendly, never about money.
local lines: { [string]: { [string]: string } } = {
	pl = {
		level = "Ulepsz maszynę!",
		stars = "Kup coś w Gwiazdkowym sklepie!",
		feed = "Idź nakarmić Głodomora!",
		tap = "Klikaj taśmę, żeby szybciej zarobić!",
	},
	en = {
		level = "Upgrade a machine!",
		stars = "Get something in the Star Shop!",
		feed = "Go feed the Glutton!",
		tap = "Tap the belt to earn faster!",
	},
	de = {
		level = "Verbessere eine Maschine!",
		stars = "Hol dir etwas im Sternenladen!",
		feed = "Füttere den Vielfraß!",
		tap = "Tippe das Band, um schneller zu verdienen!",
	},
	es = {
		level = "¡Mejora una máquina!",
		stars = "¡Consigue algo en la Tienda de estrellas!",
		feed = "¡Ve a alimentar al Glotón!",
		tap = "¡Toca la cinta para ganar más rápido!",
	},
	fr = {
		level = "Améliore une machine !",
		stars = "Prends quelque chose à la Boutique étoilée !",
		feed = "Va nourrir le Glouton !",
		tap = "Touche le tapis pour gagner plus vite !",
	},
	id = {
		level = "Tingkatkan sebuah mesin!",
		stars = "Ambil sesuatu di Toko bintang!",
		feed = "Ayo beri makan Si Rakus!",
		tap = "Ketuk ban berjalan agar lebih cepat untung!",
	},
	it = {
		level = "Potenzia una macchina!",
		stars = "Prendi qualcosa al Negozio delle stelle!",
		feed = "Vai a sfamare il Golosone!",
		tap = "Tocca il nastro per guadagnare più in fretta!",
	},
	pt = {
		level = "Melhore uma máquina!",
		stars = "Pegue algo na Loja de estrelas!",
		feed = "Vá alimentar o Guloso!",
		tap = "Toque na esteira para ganhar mais rápido!",
	},
	tr = {
		level = "Bir makineyi geliştir!",
		stars = "Yıldız dükkânından bir şey al!",
		feed = "Git Obur'u doyur!",
		tap = "Daha hızlı kazanmak için banda dokun!",
	},
}

return function(language: string, kind: string): string
	local set = lines[language] or lines.en
	return set[kind] or lines.en[kind] or ""
end
