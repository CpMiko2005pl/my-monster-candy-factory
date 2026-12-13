--!strict
local hex = Color3.fromHex

return table.freeze({
	flatRadius = 124,
	shoreRadius = 170,
	barrierRadius = 184,
	seaLevel = -4,
	plotHalf = Vector3.new(31, 0, 22),

	plazaRadius = 37,
	pathWidth = 14,
	seatRadius = 21,
	seatHeight = 3,

	gluttonScale = 0.86,
	burpSeconds = 4,
	rainSeconds = 9,

	color = table.freeze({
		purple = hex("965AEB"),
		pink = hex("FF6FB5"),
		mint = hex("5FE3B4"),
		cream = hex("FFF1DC"),
		navy = hex("2A2350"),
		lilac = hex("C7A2FF"),
		rose = hex("FFB3D6"),
		gold = hex("FFCA44"),
		chocolate = hex("6B3A2A"),
		cookie = hex("D99A5B"),
		waffle = hex("B8723A"),
	}),
	candies = table.freeze({
		hex("FF6FB5"),
		hex("B7EA50"),
		hex("FF504B"),
		hex("55CDFF"),
		hex("5FE3B4"),
		hex("FF8F46"),
		hex("FFCA44"),
		hex("965AEB"),
	}),
})
