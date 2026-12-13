--!strict
-- Eight ice candies in the exact format of CandyArt/Recipes.luau: solids of the body plus where icing and chocolate sit.
-- To plug in: merge `bases` and `fits` there, list `flavors` and `aliases` next to the old ones.
export type Solid = {
	shape: "egg" | "ball" | "block" | "disc",
	size: { number },
	at: { number },
	turn: { number }?,
	color: string,
	neon: boolean?,
	detail: boolean?,
}
local Candy = {}
Candy.flavors = { "snowcone", "cocoa", "pepper", "icicle", "penguin", "caramel", "aurora", "truffle" }
-- The five ice gates give the same five upgrades as the old ones.
Candy.aliases = {
	snow_duster = "glaze",
	star_sprinkler = "sprinkles",
	cocoa_dip = "chocolate",
	woolly_wrapper = "gift",
	aurora_arch = "rainbow",
}
local front, upright = { 0, 90, 0 }, { 0, 0, 90 }
local snow, night = "F4FBFF", "22306B"

Candy.bases = {
	snowcone = {
		{ shape = "egg", size = { 0.95, 1.5, 0.95 }, at = { 0, 0.62, 0 }, color = "FFC560" },
		{ shape = "ball", size = { 1.35, 1.35, 1.35 }, at = { 0, 1.25, 0 }, color = "FF5C8A" },
		{ shape = "egg", size = { 0.95, 0.5, 0.95 }, at = { 0, 1.75, 0 }, color = snow },
	},
	cocoa = {
		{ shape = "disc", size = { 1.15, 1.35, 1.35 }, at = { -0.1, 0.58, 0 }, turn = upright, color = "FF6B5E" },
		{ shape = "disc", size = { 0.26, 0.85, 0.85 }, at = { 0.65, 0.6, 0 }, turn = front, color = "FF6B5E" },
		{ shape = "disc", size = { 0.1, 1.15, 1.15 }, at = { -0.1, 1.16, 0 }, turn = upright, color = "6B3424" },
		{ shape = "block", size = { 0.5, 0.42, 0.5 }, at = { -0.2, 1.32, 0.1 }, turn = { 15, 30, 10 }, color = snow },
	},
	pepper = {
		{ shape = "block", size = { 0.36, 1.75, 0.5 }, at = { 0, 0.92, 0 }, color = "F2B632" },
		{ shape = "block", size = { 0.36, 1.75, 0.5 }, at = { 0, 0.92, 0 }, turn = { 0, 0, 60 }, color = "F2B632" },
		{ shape = "block", size = { 0.36, 1.75, 0.5 }, at = { 0, 0.92, 0 }, turn = { 0, 0, 120 }, color = "F2B632" },
		{ shape = "disc", size = { 0.62, 0.8, 0.8 }, at = { 0, 0.92, 0 }, turn = front, color = night },
	},
	icicle = {
		{ shape = "egg", size = { 1.7, 0.62, 1.1 }, at = { 0, 0.3, 0 }, color = snow },
		{ shape = "egg", size = { 0.66, 1.75, 0.66 }, at = { 0, 1.05, 0 }, color = "8FE3FF" },
		{ shape = "egg", size = { 0.5, 1.2, 0.5 }, at = { -0.45, 0.82, 0.05 }, turn = { 0, 0, 20 }, color = "4FB8FF" },
		{ shape = "egg", size = { 0.5, 1.2, 0.5 }, at = { 0.45, 0.82, 0.05 }, turn = { 0, 0, -20 }, color = "4FB8FF" },
	},
	penguin = {
		{ shape = "egg", size = { 1.2, 1.7, 1.05 }, at = { 0, 0.86, 0 }, color = "3C4A7A" },
		{ shape = "egg", size = { 0.95, 1.4, 0.9 }, at = { 0, 0.82, 0.14 }, color = snow },
		{ shape = "egg", size = { 0.4, 0.22, 0.5 }, at = { 0, 1.12, 0.6 }, color = "FF9A3D" },
		{ shape = "egg", size = { 1.1, 0.2, 0.7 }, at = { 0, 0.1, 0.3 }, color = "FF9A3D" },
	},
	caramel = {
		{ shape = "ball", size = { 1.45, 1.45, 1.45 }, at = { 0, 0.75, 0 }, color = "F08A3C" },
		{ shape = "disc", size = { 0.26, 1.52, 1.52 }, at = { 0, 0.75, 0 }, turn = { 25, 0, 55 }, color = "FFE0B0" },
		{ shape = "disc", size = { 0.2, 1.54, 1.54 }, at = { 0, 0.75, 0 }, turn = { -35, 0, 110 }, color = "7B4430" },
	},
	aurora = {
		{ shape = "disc", size = { 0.9, 0.22, 0.22 }, at = { 0, 0.35, 0 }, turn = upright, color = snow },
		{ shape = "disc", size = { 0.5, 1.45, 1.45 }, at = { 0, 1.15, 0 }, turn = front, color = "3FE0A8" },
		{ shape = "disc", size = { 0.58, 1, 1 }, at = { 0, 1.15, 0 }, turn = front, color = "A98BFF" },
		{ shape = "disc", size = { 0.66, 0.5, 0.5 }, at = { 0, 1.15, 0 }, turn = front, color = "8FE3FF", neon = true },
	},
	truffle = {
		{ shape = "egg", size = { 1.55, 1.35, 1.35 }, at = { 0, 0.72, 0 }, color = snow },
		{ shape = "egg", size = { 1.05, 0.8, 0.8 }, at = { 0, 0.72, 0.36 }, color = "8A6BE8" },
		{ shape = "egg", size = { 0.3, 0.75, 0.3 }, at = { -0.55, 1.42, 0 }, turn = { 0, 0, 28 }, color = "FFC560" },
		{ shape = "egg", size = { 0.3, 0.75, 0.3 }, at = { 0.55, 1.42, 0 }, turn = { 0, 0, -28 }, color = "FFC560" },
	},
} :: { [string]: { Solid } }

-- {x, y, width, height, depth} of the icing and of the chocolate.
Candy.fits = {
	snowcone = { cap = { 0, 1.72, 1.1, 0.5, 1.1 }, dip = { 0, 0.5, 1.15, 0.9, 1.15 } },
	cocoa = { cap = { -0.1, 1.32, 1.25, 0.42, 1.25 }, dip = { -0.1, 0.32, 1.5, 0.72, 1.5 } },
	pepper = { cap = { 0, 1.62, 0.95, 0.42, 0.75 }, dip = { 0, 0.34, 1.4, 0.75, 0.85 } },
	icicle = { cap = { 0, 1.72, 0.7, 0.42, 0.7 }, dip = { 0, 0.34, 1.78, 0.72, 1.2 } },
	penguin = { cap = { 0, 1.62, 0.95, 0.42, 0.9 }, dip = { 0, 0.36, 1.25, 0.75, 1.14 } },
	caramel = { cap = { 0, 1.36, 1.15, 0.45, 1.15 }, dip = { 0, 0.4, 1.48, 0.85, 1.48 } },
	aurora = { cap = { 0, 1.78, 1.05, 0.42, 0.75 }, dip = { 0, 0.7, 1.3, 0.75, 0.72 } },
	truffle = { cap = { 0, 1.32, 0.95, 0.4, 1 }, dip = { 0, 0.32, 1.6, 0.72, 1.4 } },
} :: { [string]: { cap: { number }, dip: { number } } }

return Candy
