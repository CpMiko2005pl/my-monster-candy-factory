--!strict
-- The twenty snowmen, in the order of World.json. Each stands on the origin of the pen, looks along +Z, is about 8 studs tall
-- and has at most 17 parts.
local Kit = require(script.Parent.Kit)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local c = Kit.color
local hex = Color3.fromHex
local glow, clear, shadow = Kit.glow, Kit.clear, Kit.shadow
type Pen = Kit.Pen
local HEAD = 6.35 -- height of the middle of a normal head

local function balls(pen: Pen, color: Color3, second: Color3?, count: number?)
	for i, ball in { { 1.6, 3.7 }, { 4.2, 2.9 }, { HEAD, 2.3 } } do
		if i <= (count or 3) then
			shadow(pen.ball("Snow", V(0, ball[1], 0), ball[2], if i == 2 and second then second else color))
		end
	end
end

local function face(pen: Pen, pos: Vector3, nose: Color3?)
	for _, side in { -1, 1 } do
		pen.ball("Coal", pos + V(side * 0.42, 0.25, 1), 0.36, c.night)
	end
	pen.blob("Nose", pos + V(0, -0.05, 1.35), V(0.4, 0.4, 1.3), nose or c.orange)
end

local function scarf(pen: Pen, color: Color3)
	pen.disc("Scarf", V(0, 5.35, 0), 0.6, 2.4, color)
	pen.block("Scarf", V(0.7, 4.65, 1.25), V(0.6, 1.5, 0.3), color, A(-0.15, 0.3, 0.15))
end

local function arms(pen: Pen, color: Color3, lift: number)
	for _, side in { -1, 1 } do
		pen.disc("Arm", V(side * 2, 4.5 + lift, 0), 2.1, 0.28, color, "x", A(0, 0, side * lift))
	end
end

local makers: { [string]: (Pen) -> () } = {}

function makers.carrot(pen)
	balls(pen, c.snow)
	for _, side in { -1, 1 } do
		pen.ball("Coal", V(side * 0.45, HEAD + 0.35, 0.95), 0.4, c.night)
		pen.blob("Leaf", V(side * 0.4, HEAD + 1.5, 0), V(0.6, 1.7, 0.6), c.pine, A(0, 0, -side * 0.45))
	end
	pen.blob("Carrot", V(0, HEAD - 0.1, 2.1), V(0.9, 0.9, 3.2), c.orange)
	scarf(pen, c.coral)
	arms(pen, c.bark, 0.3)
end

function makers.flipped(pen)
	for i, ball in { { 1.15, 2.3 }, { 3.2, 2.9 }, { 5.9, 3.7 } } do
		shadow(pen.ball("Snow", V(0, ball[1], 0), ball[2], if i == 2 then c.shade else c.snow))
	end
	for _, side in { -1, 1 } do
		pen.ball("Coal", V(side * 0.42, 0.95, 1), 0.36, c.night)
		pen.disc("Leg", V(side * 0.8, 8.2, 0), 1.8, 0.4, c.bark)
		pen.blob("Boot", V(side * 0.8, 9.1, 0.35), V(0.9, 0.8, 1.6), c.coral)
	end
	pen.blob("Nose", V(0, 1.2, 1.35), V(0.4, 0.4, 1.3), c.orange)
	pen.disc("Hat", V(0, 0.15, 0), 0.3, 3, c.night)
	arms(pen.at(CF(0, -1.2, 0)), c.bark, -0.5)
end

function makers.chef(pen)
	balls(pen, c.snow)
	face(pen, V(0, HEAD, 0))
	pen.disc("Toque", V(0, HEAD + 1.4, 0), 1.2, 1.7, c.snow)
	pen.blob("Toque", V(0, HEAD + 2.3, 0), V(2.7, 1.4, 2.7), c.snow)
	pen.disc("Band", V(0, HEAD + 1.05, 0), 0.4, 1.95, c.coral)
	for _, side in { -1, 1 } do
		pen.blob("Moustache", V(side * 0.45, HEAD - 0.5, 1.05), V(1, 0.35, 0.4), c.bark, A(0, 0, side * 0.35))
	end
	pen.blob("Apron", V(0, 3.9, 0.45), V(2.3, 2.6, 2.5), c.coral)
	arms(pen, c.bark, 0.2)
	pen.blob("Ladle", V(3.1, 5, 0), V(0.9, 0.9, 0.5), c.amber)
end

function makers.pirate(pen)
	balls(pen, c.snow)
	face(pen, V(0, HEAD, 0))
	pen.blob("Hat", V(0, HEAD + 1.15, 0), V(3.8, 1.1, 1.6), c.night)
	pen.blob("Hat", V(0, HEAD + 1.6, 0), V(2, 1.8, 1.5), c.night)
	pen.ball("Badge", V(0, HEAD + 1.7, 0.7), 0.6, c.gold)
	pen.disc("Patch", V(0.42, HEAD + 0.25, 1.1), 0.2, 0.8, c.night, "z")
	pen.disc("Belt", V(0, 3.2, 0), 0.5, 3.2, c.berry)
	arms(pen, c.bark, 0.1)
	pen.disc("Hook", V(3.2, 4.6, 0), 0.25, 1, c.gold, "z")
end

function makers.double(pen)
	for i, ball in { { 1.6, 3.7 }, { 4.2, 3.1 } } do
		shadow(pen.ball("Snow", V(0, ball[1], 0), ball[2], if i == 1 then c.snow else c.shade))
	end
	for i, side in { -1, 1 } do
		shadow(pen.ball("Snow", V(side * 1.25, HEAD, 0), 2.1, c.snow))
		face(pen.at(CF(side * 1.25, HEAD, 0) * A(0, side * 0.35, 0)), V(0, 0, -0.1))
		pen.blob("Hat", V(side * 1.35, HEAD + 1, 0), V(1.9, 1, 1.9), if i == 1 then c.coral else c.deep)
	end
	arms(pen, c.bark, 0.4)
end

function makers.melty(pen)
	pen.disc("Puddle", V(0, 0.12, 0), 0.2, 7, c.ice).Reflectance = 0.2
	shadow(pen.blob("Snow", V(0, 0.9, 0), V(5.4, 2.6, 5), c.snow))
	pen.blob("Snow", V(0.3, 2.5, 0.2), V(3.6, 1.9, 3.4), c.shade)
	pen.blob("Snow", V(0.1, 3.9, 0.4), V(2.5, 1.9, 2.3), c.snow)
	for _, side in { -1, 1 } do
		pen.ball("Coal", V(0.1 + side * 0.45, 4 - side * 0.2, 1.45), 0.4, c.night)
		pen.disc("Arm", V(side * 2.7, 1.6, 0.4), 2.4, 0.26, c.bark, "x", A(0, 0, -side * 0.5))
	end
	pen.blob("Nose", V(0.2, 3.3, 1.7), V(0.4, 0.4, 1.2), c.orange, A(0.7, 0, 0))
	pen.disc("Brim", V(-0.3, 4.8, 0.2), 0.2, 2.5, c.night, "y", A(0, 0, 0.35))
	pen.disc("Hat", V(-0.6, 5.4, 0.2), 1.2, 1.6, c.night, "y", A(0, 0, 0.35))
end

function makers.diver(pen)
	balls(pen, c.snow, c.deep)
	pen.disc("Strap", V(0, HEAD + 0.25, 0), 0.5, 2.38, c.night)
	for _, side in { -1, 1 } do
		pen.disc("Goggle", V(side * 0.55, HEAD + 0.25, 1.05), 0.4, 1.05, c.night, "z")
		glow(pen.disc("Glass", V(side * 0.55, HEAD + 0.25, 1.2), 0.2, 0.75, c.ice, "z"))
		pen.blob("Flipper", V(side * 1.1, 0.25, 1.9), V(1.5, 0.35, 2.6), c.orange, A(0, side * 0.3, 0))
	end
	pen.blob("Nose", V(0, HEAD - 0.4, 1.35), V(0.4, 0.4, 1.1), c.orange)
	pen.disc("Snorkel", V(1.3, HEAD + 1, 0.2), 2.8, 0.36, c.coral)
	pen.ball("Tip", V(1.3, HEAD + 2.4, 0.2), 0.6, c.gold)
	arms(pen, c.bark, -0.3)
end

function makers.cactus(pen)
	local green = c.pine:Lerp(c.mint, 0.35)
	shadow(pen.blob("Cactus", V(0, 4, 0), V(3, 8, 3), green))
	for _, side in { -1, 1 } do
		pen.blob("Elbow", V(side * 1.8, 3.2 + side * 0.6, 0), V(2.2, 1.1, 1.1), green)
		pen.blob("Arm", V(side * 2.5, 4.4 + side * 0.6, 0), V(1.1, 2.9, 1.1), green)
		pen.blob("Snow", V(side * 2.5, 5.8 + side * 0.6, 0), V(1, 0.5, 1), c.snow)
	end
	face(pen, V(0, 5.2, 0.35), c.berry)
	pen.blob("Snow", V(0, 7.8, 0), V(1.9, 0.8, 1.9), c.snow)
	pen.ball("Flower", V(0.4, 8.4, 0.2), 0.9, c.berry)
	pen.disc("Pot", V(0, 0.7, 0), 1.4, 3.4, c.coral)
end

function makers.disco(pen)
	for i, ball in { { 1.6, 3.7 }, { 4.2, 2.9 }, { HEAD, 2.3 } } do
		local p = shadow(pen.ball("Mirror", V(0, ball[1], 0), ball[2], c.shade))
		p.Reflectance = 0.35
		glow(pen.disc("Light", V(0, ball[1], 0), 0.35, ball[2] + 0.08, ({ c.berry, c.mint, c.lilac })[i]))
	end
	pen.block("Shades", V(0, HEAD + 0.5, 0.95), V(2, 0.6, 0.5), c.night)
	pen.blob("Nose", V(0, HEAD - 0.1, 1.35), V(0.4, 0.4, 1.1), c.orange)
	pen.blob("Hair", V(0, HEAD + 1.2, -0.2), V(3.2, 1.9, 2.8), c.lilac)
	arms(pen, c.night, 0.6)
end

function makers.ninja(pen)
	balls(pen, c.night)
	pen.blob("Face", V(0, HEAD + 0.2, 0.35), V(2, 0.8, 1.9), c.snow)
	for _, side in { -1, 1 } do
		pen.ball("Coal", V(side * 0.42, HEAD + 0.25, 1.25), 0.34, c.night)
	end
	pen.disc("Band", V(0, HEAD + 0.75, 0), 0.4, 2.2, c.coral)
	pen.block("Knot", V(-0.4, HEAD + 0.5, -1.5), V(0.5, 0.3, 1.5), c.coral, A(0.4, 0.3, 0))
	pen.disc("Belt", V(0, 3.1, 0), 0.5, 3.1, c.coral)
	pen.block("Blade", V(0.3, 5.2, -1.6), V(0.35, 5.6, 0.2), c.shade, A(0, 0, 0.7))
	pen.disc("Guard", V(-1.2, 6.98, -1.6), 0.25, 1, c.gold, "y", A(0, 0, 0.7))
	arms(pen, c.night, 0.15)
end

function makers.astronaut(pen)
	balls(pen, c.snow, c.shade)
	face(pen, V(0, HEAD, -0.2))
	clear(pen.ball("Helmet", V(0, HEAD + 0.1, 0.1), 3.4, c.ice), 0.65)
	pen.disc("Collar", V(0, 5.3, 0), 0.5, 2.8, c.orange)
	pen.block("Pack", V(0, 4.2, -1.7), V(2.2, 2.8, 1.2), c.deep)
	pen.block("Panel", V(0, 4.1, 1.35), V(1.3, 0.9, 0.4), c.night)
	glow(pen.ball("Button", V(-0.3, 4.1, 1.6), 0.36, c.mint))
	glow(pen.ball("Button", V(0.3, 4.1, 1.6), 0.36, c.coral))
	pen.disc("Pole", V(2.4, 3.5, 0.5), 7, 0.22, c.night)
	pen.block("Flag", V(3.4, 6.2, 0.5), V(1.8, 1.2, 0.14), c.berry)
end

function makers.robot(pen)
	local steel = hex("9FB4D8")
	shadow(pen.block("Box", V(0, 1.5, 0), V(3.4, 2.8, 3), steel))
	shadow(pen.block("Box", V(0, 4.1, 0), V(2.7, 2.2, 2.4), c.snow))
	shadow(pen.block("Box", V(0, 6.2, 0), V(2.3, 1.8, 2), steel))
	for _, side in { -1, 1 } do
		glow(pen.block("Eye", V(side * 0.5, 6.4, 1), V(0.5, 0.5, 0.2), c.mint))
		pen.disc("Bolt", V(side * 1.3, 6.2, 0), 0.4, 0.8, c.coral, "x")
		pen.disc("Arm", V(side * 2, 4.4, 0), 1.6, 0.5, steel, "x", A(0, 0, side * 0.4))
	end
	pen.blob("Nose", V(0, 5.9, 1.3), V(0.4, 0.4, 1), c.orange)
	glow(pen.disc("Dial", V(0, 4.1, 1.2), 0.2, 1.3, c.amber, "z"))
	pen.disc("Antenna", V(0, 7.6, 0), 1.2, 0.2, c.night)
	glow(pen.ball("Tip", V(0, 8.3, 0), 0.6, c.coral))
end

function makers.tower(pen)
	local y = 0.1
	for i = 1, 8 do
		local size = 2.7 - i * 0.17
		y += size * 0.42
		shadow(pen.ball("Snow", V(math.sin(i * 1.3) * 0.35, y, 0), size, if i % 2 == 0 then c.shade else c.snow))
		y += size * 0.42
	end
	face(pen, V(math.sin(10.4) * 0.35, y - 0.65, -0.45))
	pen.disc("Brim", V(-0.25, y - 0.05, 0), 0.16, 1.7, c.night)
	pen.disc("Hat", V(-0.25, y + 0.5, 0), 1, 1.1, c.night)
	arms(pen.at(CF(0.2, 4.6, 0)), c.bark, 0.5)
end

function makers.count(pen)
	balls(pen, c.snow, c.night)
	face(pen, V(0, HEAD, 0))
	shadow(pen.blob("Cape", V(0, 3.6, -1.1), V(4.6, 7, 1.9), c.night))
	pen.blob("Lining", V(0, 3.5, -0.75), V(4, 6.4, 1.6), c.berry)
	pen.blob("Hair", V(0, HEAD + 0.75, -0.25), V(2.4, 1.4, 2.3), c.night)
	for _, side in { -1, 1 } do
		pen.block("Fang", V(side * 0.3, HEAD - 0.6, 1), V(0.22, 0.5, 0.2), c.snow)
		pen.blob("Bow", V(side * 0.5, 5.25, 1.3), V(0.9, 0.6, 0.4), c.coral, A(0, 0, side * 0.3))
		pen.blob("Collar", V(side * 1.4, HEAD - 0.5, -0.5), V(0.9, 1.9, 0.5), c.night, A(0, 0, -side * 0.5))
	end
end

function makers.rocker(pen)
	balls(pen, c.snow, c.night)
	pen.block("Shades", V(0, HEAD + 0.25, 1), V(1.9, 0.55, 0.4), c.night)
	pen.blob("Nose", V(0, HEAD - 0.2, 1.4), V(0.4, 0.4, 1.2), c.orange)
	for i = -1, 2 do
		pen.blob(
			"Mohawk",
			V(0, HEAD + 1.4 - math.abs(i) * 0.12, -i * 0.6),
			V(0.5, 1.7, 0.75),
			c.berry,
			A(-i * 0.35, 0, 0)
		)
	end
	pen.disc("Guitar", V(-0.5, 3.5, 1.7), 0.5, 2, c.coral, "z")
	pen.disc("Guitar", V(0.4, 4, 1.7), 0.5, 1.5, c.coral, "z")
	pen.block("Neck", V(2, 4.9, 1.75), V(3.2, 0.4, 0.3), c.bark, A(0, 0, 0.5))
	pen.disc("Hole", V(0, 3.75, 1.9), 0.2, 0.7, c.night, "z")
	arms(pen, c.night, 0.3)
end

function makers.snail(pen)
	shadow(pen.blob("Body", V(0, 0.9, 0.6), V(2.6, 1.9, 7), c.snow))
	shadow(pen.blob("Neck", V(0, 2.6, 3), V(1.9, 3.8, 1.9), c.snow))
	for i, hue in { c.coral, c.amber, c.coral, c.amber } do
		pen.disc("Shell", V(0, 3.2, -0.9), 1.6 + i * 0.3, 5.2 - i * 1.15, hue, "x")
	end
	for _, side in { -1, 1 } do
		pen.disc("Stalk", V(side * 0.5, 5, 3.2), 1.6, 0.22, c.shade, "y", A(0, 0, -side * 0.25))
		pen.ball("Eye", V(side * 0.7, 5.8, 3.2), 0.8, c.snow)
		pen.ball("Coal", V(side * 0.7, 5.85, 3.5), 0.42, c.night)
	end
	pen.blob("Nose", V(0, 3.3, 4.2), V(0.4, 0.4, 1.2), c.orange)
	pen.disc("Scarf", V(0, 2.2, 2.9), 0.6, 2.2, c.deep)
end

function makers.bee(pen)
	balls(pen, c.gold)
	face(pen, V(0, HEAD, 0))
	for i, y in { 1.6, 4.2 } do
		pen.disc("Stripe", V(0, y, 0), 0.8, if i == 1 then 3.75 else 2.95, c.night)
	end
	for _, side in { -1, 1 } do
		clear(pen.blob("Wing", V(side * 2, 5.3, -1.2), V(3, 2, 0.4), c.ice, A(0, side * 0.4, side * 0.5)), 0.3)
		pen.disc("Feeler", V(side * 0.6, HEAD + 1.5, 0), 1.2, 0.18, c.night, "y", A(0, 0, -side * 0.4))
		pen.ball("Tip", V(side * 0.85, HEAD + 2.1, 0), 0.5, c.berry)
	end
	pen.blob("Sting", V(0, 1.4, -2.1), V(0.6, 0.6, 1.5), c.night)
end

function makers.king(pen)
	balls(pen, c.snow)
	face(pen, V(0, HEAD, 0))
	pen.disc("Crown", V(0, HEAD + 1.15, 0), 0.8, 2, c.gold)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		pen.ball(
			"Point",
			V(math.sin(a) * 0.8, HEAD + 1.75, math.cos(a) * 0.8),
			0.75,
			if i == 0 then c.berry else c.gold
		)
	end
	shadow(pen.blob("Robe", V(0, 3.3, -0.8), V(4.4, 6.4, 2.6), c.berry))
	pen.disc("Fur", V(0, 5.35, 0), 0.8, 2.9, c.shade)
	pen.disc("Staff", V(2.5, 4, 0.6), 6.4, 0.3, c.gold)
	glow(pen.ball("Gem", V(2.5, 7.5, 0.6), 1, c.mint))
	arms(pen, c.bark, 0.1)
end

function makers.yeti(pen)
	shadow(pen.blob("Fur", V(0, 3, 0), V(5, 6, 4), c.snow))
	shadow(pen.blob("Fur", V(0, 6.2, 0), V(3.8, 3.4, 3.2), c.snow))
	pen.blob("Face", V(0, 6.1, 0.8), V(2.5, 2, 2), c.ice)
	for _, side in { -1, 1 } do
		pen.blob("Horn", V(side * 1.5, 7.9, 0), V(0.6, 1.6, 0.6), c.amber, A(0, 0, -side * 0.5))
		pen.blob("Arm", V(side * 2.7, 3.2, 0.4), V(1.5, 3.8, 1.5), c.shade, A(0, 0, side * 0.3))
		pen.disc("Glasses", V(side * 0.62, 6.5, 1.7), 0.2, 1.05, c.night, "z")
		pen.disc("Glass", V(side * 0.62, 6.5, 1.78), 0.2, 0.78, c.snow, "z")
		pen.ball("Coal", V(side * 0.5, 6.5, 1.85), 0.36, c.night)
	end
	pen.blob("Carrot", V(0, 5.9, 2.3), V(0.5, 0.5, 1.6), c.orange)
	pen.disc("Hat", V(0, 8.2, 0), 1.2, 1.3, c.night)
	pen.disc("Brim", V(0, 7.7, 0), 0.2, 2.1, c.night)
end

function makers.golden(pen)
	for _, ball in { { 2.1, 3.7 }, { 4.7, 2.9 }, { HEAD + 0.5, 2.3 } } do
		shadow(pen.ball("Gold", V(0, ball[1], 0), ball[2], c.gold)).Reflectance = 0.2
	end
	face(pen, V(0, HEAD + 0.5, 0), c.coral)
	pen.disc("Plinth", V(0, 0.25, 0), 0.5, 5, c.night)
	glow(pen.disc("Plinth", V(0, 0.55, 0), 0.2, 4.4, c.amber))
	for i = 0, 4 do
		local a = i * math.pi * 0.4
		pen.blob("Star", V(math.sin(a) * 0.75, HEAD + 3 + math.cos(a) * 0.75, 0), V(0.8, 1.7, 0.6), c.gold, A(0, 0, -a))
	end
	arms(pen.at(CF(0, 0.5, 0)), c.amber, 0.7)
end

local Snowmen = {}

-- `id` from World.json. Unknown ids fail loudly.
function Snowmen.build(parent: Instance, cframe: CFrame, id: string)
	local maker = makers[id]
	assert(maker, "Unknown snowman: " .. id)
	maker(Kit.pen(parent, cframe))
end

-- Work in progress: `done` from 0 to 1. Big ball, then the middle one, then a head with eyes but no costume.
function Snowmen.unfinished(parent: Instance, cframe: CFrame, done: number)
	local pen = Kit.pen(parent, cframe)
	local count = math.clamp(math.ceil(done * 3), 0, 3)
	balls(pen, c.snow, c.shade, count)
	pen.disc("Spot", V(0, 0.08, 0), 0.16, 5.2, c.deep)
	if count == 3 then
		face(pen, V(0, HEAD, 0))
	end
end

return Snowmen
