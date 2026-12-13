--!strict
-- Pure data: which solids make up every candy. Units are studs, y = 0 is the belt surface, +Z faces the customers.
export type Solid = {
	shape: "egg" | "ball" | "block" | "disc", -- a disc is a cylinder whose axis is X
	size: { number },
	at: { number },
	turn: { number }?, -- degrees
	color: string,
	neon: boolean?,
	detail: boolean?, -- skipped on distant factories
}
type Fit = { cap: { number }, dip: { number } } -- {x, y, width, height, depth} of the icing and of the chocolate

local Recipes = {}
Recipes.flavors = { "strawberry", "lime", "chili", "fizzy", "mint", "jelly", "thunder", "galaxy" }
Recipes.upgrades = { "glaze", "sprinkles", "chocolate", "gift", "rainbow" }
-- Accepts ids from Purchases.json as well.
Recipes.aliases = {
	sugar_glazer = "glaze",
	sprinkle_shaker = "sprinkles",
	choco_waterfall = "chocolate",
	gift_wrapper = "gift",
	rainbow_glaze = "rainbow",
}

local front, upright = { 0, 90, 0 }, { 0, 0, 90 }
local cream, gold, leaf = "FFF1DC", "FFCA44", "3FB552"

local bases: { [string]: { Solid } } = {
	strawberry = {
		{ shape = "egg", size = { 1.65, 1.2, 1.4 }, at = { 0, 1.02, 0 }, color = "FF2F68" },
		{ shape = "egg", size = { 1.15, 1.2, 1 }, at = { 0, 0.6, 0 }, color = "FF2F68" },
		{ shape = "block", size = { 1.2, 0.13, 0.36 }, at = { 0, 1.68, 0 }, turn = { 0, 45, 0 }, color = leaf },
		{ shape = "block", size = { 1.2, 0.13, 0.36 }, at = { 0, 1.7, 0 }, turn = { 0, -45, 0 }, color = leaf },
	},
	lime = {
		{ shape = "disc", size = { 0.72, 1.65, 1.65 }, at = { 0, 0.83, 0 }, turn = front, color = "4FB83A" },
		{ shape = "disc", size = { 0.8, 1.4, 1.4 }, at = { 0, 0.83, 0 }, turn = front, color = cream },
		{ shape = "disc", size = { 0.88, 1.2, 1.2 }, at = { 0, 0.83, 0 }, turn = front, color = "B7EA50" },
		{ shape = "block", size = { 0.13, 1.25, 0.94 }, at = { 0, 0.83, 0 }, turn = { 0, 0, 35 }, color = cream },
	},
	chili = {
		{ shape = "egg", size = { 1.35, 0.95, 0.95 }, at = { -0.2, 0.78, 0 }, turn = { 0, 0, -28 }, color = "FF3B2F" },
		{ shape = "egg", size = { 1.15, 0.55, 0.6 }, at = { 0.5, 0.42, 0 }, turn = { 0, 0, 8 }, color = "FF3B2F" },
		{ shape = "egg", size = { 0.5, 0.8, 0.8 }, at = { -0.68, 1.05, 0 }, turn = { 0, 0, -28 }, color = leaf },
		{ shape = "disc", size = { 0.6, 0.22, 0.22 }, at = { -0.98, 1.3, 0 }, turn = { 0, 0, -50 }, color = leaf },
	},
	fizzy = {
		{ shape = "disc", size = { 1.35, 1.15, 1.15 }, at = { 0, 0.68, 0 }, turn = upright, color = "35B6FF" },
		{ shape = "disc", size = { 0.42, 1.21, 1.21 }, at = { 0, 0.72, 0 }, turn = upright, color = cream },
		{ shape = "egg", size = { 1.15, 0.5, 1.15 }, at = { 0, 1.4, 0 }, color = "D9F4FF" },
		{ shape = "disc", size = { 0.85, 0.2, 0.2 }, at = { 0.27, 1.75, 0 }, turn = { 0, 0, 70 }, color = "FF6FB5" },
	},
	mint = {
		{ shape = "ball", size = { 1.3, 1.3, 1.3 }, at = { 0, 0.72, 0 }, color = "3FDDA6" },
		{ shape = "disc", size = { 0.36, 1.36, 1.36 }, at = { 0, 0.72, 0 }, turn = { 0, 0, 20 }, color = "F4FFFB" },
		{
			shape = "block",
			size = { 0.42, 0.62, 0.62 },
			at = { -0.82, 0.72, 0 },
			turn = { 45, 0, 0 },
			color = "B9FFE6",
		},
		{ shape = "block", size = { 0.42, 0.62, 0.62 }, at = { 0.82, 0.72, 0 }, turn = { 45, 0, 0 }, color = "B9FFE6" },
	},
	jelly = {
		{ shape = "egg", size = { 1.35, 1.05, 1.1 }, at = { 0, 0.5, 0 }, color = "FF8F2E" },
		{ shape = "ball", size = { 1, 1, 1 }, at = { 0, 1.2, 0.08 }, color = "FF9F45" },
		{ shape = "ball", size = { 0.46, 0.46, 0.46 }, at = { -0.42, 1.62, 0 }, color = "FF8F2E" },
		{ shape = "ball", size = { 0.46, 0.46, 0.46 }, at = { 0.42, 1.62, 0 }, color = "FF8F2E" },
	},
	thunder = {
		{ shape = "egg", size = { 1.6, 0.75, 1.1 }, at = { 0, 0.38, 0 }, color = "6A5BC9" },
		{ shape = "block", size = { 0.46, 0.95, 0.5 }, at = { 0.22, 1.42, 0 }, turn = { 0, 0, -28 }, color = gold },
		{ shape = "block", size = { 1, 0.3, 0.5 }, at = { 0, 1, 0 }, turn = { 0, 0, 14 }, color = gold },
		{ shape = "block", size = { 0.4, 0.95, 0.5 }, at = { -0.16, 0.6, 0.3 }, turn = { 0, 0, -28 }, color = gold },
	},
	galaxy = {
		{ shape = "ball", size = { 1.25, 1.25, 1.25 }, at = { 0, 0.8, 0 }, color = "7A3FE0" },
		{
			shape = "disc",
			size = { 0.12, 2, 2 },
			at = { 0, 0.8, 0 },
			turn = { 24, 0, 106 },
			color = "FF8AD8",
			neon = true,
		},
		{ shape = "disc", size = { 0.2, 1.5, 1.5 }, at = { 0, 0.8, 0 }, turn = { 24, 0, 106 }, color = "4A1FA0" },
		{ shape = "ball", size = { 0.4, 0.4, 0.4 }, at = { 0.72, 1.5, 0.1 }, color = cream },
	},
}
local fits: { [string]: Fit } = {
	strawberry = { cap = { 0, 1.42, 1.42, 0.52, 1.24 }, dip = { 0, 0.5, 1.36, 0.95, 1.2 } },
	lime = { cap = { 0, 1.5, 1.3, 0.55, 1.05 }, dip = { 0, 0.4, 1.6, 0.8, 1.06 } },
	chili = { cap = { -0.24, 1.14, 1.05, 0.45, 0.95 }, dip = { 0.55, 0.42, 1.12, 0.68, 0.74 } },
	fizzy = { cap = { 0, 1.5, 1.28, 0.5, 1.28 }, dip = { 0, 0.32, 1.45, 0.75, 1.45 } },
	mint = { cap = { 0, 1.25, 1.15, 0.45, 1.15 }, dip = { 0, 0.4, 1.36, 0.85, 1.36 } },
	jelly = { cap = { 0, 1.62, 0.8, 0.3, 0.9 }, dip = { 0, 0.4, 1.46, 0.85, 1.2 } },
	thunder = { cap = { 0.4, 1.84, 0.72, 0.36, 0.72 }, dip = { 0, 0.3, 1.72, 0.62, 1.2 } },
	galaxy = { cap = { 0, 1.34, 1.05, 0.42, 1.05 }, dip = { 0, 0.42, 1.2, 0.8, 1.2 } },
}

local layers: { [string]: (Fit) -> { Solid } } = {
	glaze = function(fit)
		local x, y, w, h, d = table.unpack(fit.cap)
		return {
			{ shape = "egg", size = { w, h, d }, at = { x, y, 0 }, color = "FFF6EA" },
			{
				shape = "egg",
				size = { w * 0.24, h * 1.3, 0.22 },
				at = { x + w * 0.2, y - h * 0.5, d * 0.47 },
				color = "FFF6EA",
				detail = true,
			},
		}
	end,
	sprinkles = function(fit)
		local x, y, w, h, d = table.unpack(fit.cap)
		local out: { Solid } = {}
		for i, color in { "FF4FA3", "35C8FF", "FFB800" } do
			local side = i - 2
			out[i] = {
				shape = "disc",
				size = { 0.4, 0.17, 0.17 },
				at = { x + side * w * 0.3, y + h * (0.42 - 0.12 * math.abs(side)), d * (0.3 - 0.1 * side * side) },
				turn = { 35, side * 40 + 20, side * 35 },
				color = color,
				detail = i ~= 2,
			}
		end
		return out
	end,
	chocolate = function(fit)
		local x, y, w, h, d = table.unpack(fit.dip)
		return { { shape = "egg", size = { w, h, d }, at = { x, y, 0 }, color = "6B331F" } }
	end,
	gift = function()
		local out: { Solid } = {
			{ shape = "block", size = { 1.85, 0.52, 1.6 }, at = { 0, 0.27, 0 }, color = "A66BFF" },
			{ shape = "block", size = { 0.34, 0.58, 1.68 }, at = { 0, 0.27, 0 }, color = gold },
		}
		for _, side in { -1, 1 } do
			table.insert(out, {
				shape = "egg",
				size = { 0.56, 0.34, 0.24 },
				at = { side * 0.26, 0.5, 0.9 },
				turn = { 0, 0, side * 28 },
				color = gold,
				detail = true,
			})
		end
		return out
	end,
	rainbow = function()
		local out: { Solid } = {}
		for i, color in { "FF4D6D", "FFD23F", "3FB6FF" } do
			out[i] = {
				shape = "disc",
				size = { 0.06 + i * 0.08, 3.05 - i * 0.4, 3.05 - i * 0.4 },
				at = { 0, 0.95, -0.1 },
				turn = front,
				color = color,
				neon = true,
			}
		end
		return out
	end,
}

function Recipes.flavor(id: string): string?
	local short = string.gsub(id, "_machine$", "")
	return if bases[short] then short else nil
end

function Recipes.upgrade(id: string): string?
	local short = Recipes.aliases[id] or id
	return if layers[short] then short else nil
end

-- layer is "base" or an upgrade. lite leaves out details nobody sees from a neighbouring plot.
function Recipes.layer(flavor: string, layer: string, lite: boolean?): { Solid }
	local all: { Solid } = if layer == "base" then bases[flavor] else layers[layer](fits[flavor])
	if not lite then
		return all
	end
	local out = {}
	for _, solid in all do
		if not solid.detail then
			table.insert(out, solid)
		end
	end
	return out
end

return Recipes
