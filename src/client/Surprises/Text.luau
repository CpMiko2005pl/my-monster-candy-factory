--!strict
local Language = require(script.Parent.Parent.Language)
local words: { [string]: { string } } = {
	en = { "Gift balloon", "Golden gourmet", "Candy meteor", "Plaza piñata" },
	pl = { "Balon z prezentem", "Złoty smakosz", "Meteoryt", "Piniata na placu" },
	de = { "Geschenkballon", "Goldener Genießer", "Bonbonmeteor", "Platz-Piñata" },
	es = { "Globo con regalo", "Gourmet dorado", "Meteoro dulce", "Piñata en la plaza" },
	pt = { "Balão de presente", "Gourmet dourado", "Meteoro doce", "Pinhata na praça" },
	fr = { "Ballon cadeau", "Gourmet doré", "Météore sucré", "Piñata sur la place" },
	tr = { "Hediye balonu", "Altın gurme", "Şeker meteoru", "Meydanda pinyata" },
	id = { "Balon hadiah", "Pencicip emas", "Meteor permen", "Piñata di alun-alun" },
	it = { "Pallone regalo", "Gourmet dorato", "Meteora dolce", "Pignatta in piazza" },
}
local index: { [string]: number } = { Balloon = 1, Gourmet = 2, Meteor = 3, Pinata = 4 }
return function(kind: string)
	return (words[Language.get()] or words.en)[index[kind]]
end
