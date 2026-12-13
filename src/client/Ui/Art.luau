--!strict
local A = {}
local species = require(game:GetService("ReplicatedStorage").Shared.MonsterSpecies).list
local function hex(s: string)
	return Color3.fromHex(s)
end
local ink, cream, pink, mint, purple, gold, white =
	hex("2A2350"), hex("FFF1DC"), hex("FF6FB5"), hex("5FE3B4"), hex("965AEB"), hex("FFCC54"), Color3.new(1, 1, 1)
A.ink, A.cream, A.pink, A.mint, A.purple, A.gold, A.white = ink, cream, pink, mint, purple, gold, white
A.pastel = hex("EEE6FF")
A.dark = hex("584887")
A.blue = hex("88D9FF")
local function round(g: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = g
end
A.round = round
function A.stroke(g: GuiObject, color: Color3, n: number)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = n
	s.Color = color
	s.Parent = g
end
function A.paint(g: GuiObject)
	local u = Instance.new("UIGradient")
	u.Color = ColorSequence.new(white, hex("E3D8FF"))
	u.Rotation = 90
	u.Parent = g
end
function A.box(
	p: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3?,
	radius: number?
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	if radius then
		round(f, radius)
	end
	f.Parent = p
	return f
end
function A.icon(p: Instance, key: string, x: number, y: number, size: number, index: number?, hidden: boolean?)
	local root = A.box(p, "Icon", x, y, 40, 40, nil)
	local scale = Instance.new("UIScale")
	scale.Scale = size / 40
	scale.Parent = root
	local function shape(cx: number, cy: number, w: number, h: number, c: Color3, r: number?, angle: number?)
		local f = A.box(root, "Detail", cx - w / 2, cy - h / 2, w, h, c, r or 30)
		f.Rotation = angle or 0
		return f
	end
	local function coin(cx: number, cy: number)
		shape(cx, cy + 1, 32, 33, hex("B36528"))
		shape(cx, cy - 1, 32, 32, gold)
		A.stroke(shape(cx, cy - 1, 24, 24, hex("FFAA32")), cream, 2)
		shape(cx, cy - 1, 10, 12, cream, 2, 45)
		shape(cx - 9, cy - 13, 9, 3, white, 3, -32)
	end
	if key == "coins" or key == "offline" or key == "small" or key == "large" or key == "double" or key == "auto" then
		coin(20, 20)
		if key == "double" or key == "large" then
			shape(29, 29, 21, 21, ink)
			shape(29, 29, 16, 16, gold)
			shape(29, 29, 9, 3, ink)
			shape(29, 29, 3, 9, ink)
		elseif key == "auto" then
			shape(29, 28, 21, 21, ink)
			shape(26, 30, 4, 8, mint, 2, -44)
			shape(32, 28, 4, 13, mint, 2, 36)
		end
	elseif key == "boots" then
		shape(20, 16, 15, 20, purple, 3, -12)
		shape(25, 27, 26, 12, purple, 5)
		shape(25, 33, 27, 5, ink)
		shape(18, 8, 19, 6, ink, 2, -12)
		for i = 0, 2 do
			shape(7 - i, 16 + i * 5, 10, 3, pink)
		end
	elseif key == "vip" then
		shape(20, 24, 28, 12, gold, 2)
		for i = -1, 1 do
			shape(20 + i * 11, 18, 8, 19, gold, 3, i * 16)
			shape(20 + i * 13, 9, 6, 6, pink)
		end
		shape(20, 31, 29, 5, ink)
		shape(20, 22, 9, 9, purple, 2, 45)
	elseif key == "ice" then
		for i = 0, 2 do
			shape(20, 20, 5, 36, A.blue, 3, i * 60)
		end
		shape(20, 20, 12, 12, white, 3, 45)
	elseif key == "galaxy" then
		shape(20, 20, 28, 28, purple)
		shape(20, 20, 40, 5, pink, 6, -25)
		shape(15, 13, 6, 6, white)
	elseif key == "shop" then
		shape(20, 24, 30, 25, ink, 5)
		shape(20, 28, 21, 12, cream, 2)
		shape(16, 28, 4, 13, ink)
		for i = 0, 3 do
			shape(6.5 + 9 * i, 13, 9, 16, if i % 2 == 0 then pink else white, 4)
		end
	elseif key == "gift" or key == "rain" then
		for _, s in { -1, 1 } do
			A.stroke(shape(20 + s * 6, 10, 11, 8, cream, 5, s * 30), ink, 3)
		end
		shape(20, 26, 30, 22, ink, 4)
		shape(20, 18, 36, 9, purple, 3)
		shape(20, 25, 7, 24, gold, 1)
	elseif key == "settings" then
		for i = 0, 2 do
			shape(20, 9 + i * 11, 34, 5, ink)
			local knob = shape(if i == 1 then 26 else 13, 9 + i * 11, 11, 11, white)
			A.stroke(knob, ink, 2)
		end
	elseif key == "rebirth" then
		for _, s in { -1, 1 } do
			shape(20, 20 + 10 * s, 21, 5, ink, 4, 0)
			shape(20 - 12 * s, 20 + 6 * s, 5, 11, ink)
			for _, a in { -1, 1 } do
				shape(20 + 9 * s, 20 + 10 * s + a * 4, 5, 15, ink, 4, a * s * 48)
			end
		end
	elseif key == "close" or key == "next" or key == "prev" then
		for _, s in { -1, 1 } do
			shape(
				20,
				20 + (if key == "close" then 0 else s * 5),
				6,
				if key == "close" then 30 else 19,
				ink,
				3,
				s * (if key == "prev" then -45 else 45)
			)
		end
	else
		local n = index or 1
		local entry = species[n]
		local tint = if hidden then A.dark else hex(entry.bodyColor)
		local accent = if hidden then tint else hex(entry.accentColor)
		local detail = entry.detail
		for _, s in { -1, 1 } do
			shape(
				20 + s * 11,
				11,
				if detail == "ears_round" then 14 else 8,
				if detail == "ears_bunny" then 24 else 14,
				accent,
				if detail == "ears_cat" or detail == "horns" then 2 else 8,
				s * 25
			)
		end
		local wide = entry.body == "wide"
		local face = shape(
			20,
			23,
			if wide then 39 elseif entry.body == "tall" then 27 else 33,
			if wide then 25 else 30,
			tint,
			15
		)
		if not hidden then
			A.stroke(face, A.dark, 1)
		end
		local page = if detail == "sprout"
				or detail == "antennae"
				or detail == "unihorn"
			then 1
			elseif detail == "spikes" or detail == "tuft" or detail == "crest" then 2
			elseif detail == "mushroom" or detail == "dome" then 3
			else 0
		if page == 1 then
			shape(20, 9, 4, 13, tint)
			shape(20, 5, 9, 9, accent)
		elseif page == 2 then
			for i = -1, 1 do
				shape(20 + i * 8, 9, 10, 10, accent, 2, 45)
			end
		elseif page == 3 then
			shape(20, 7, 24, 7, accent)
			shape(20, 4, 14, 7, accent, 2)
		end
		if hidden then
			return
		end
		for i = 1, entry.eyes do
			local cx = 20 + (i - (entry.eyes + 1) / 2) * (if entry.eyes == 3 then 10 else 14)
			shape(cx, 20, if entry.eyes == 3 then 10 else 14, 16, white)
			shape(cx + 1, 21, 8, 11, ink)
			shape(cx + 2, 18, 3, 3, white)
		end
		shape(20, 31, 9, 5, ink)
		shape(21, 32, 5, 2, pink)
	end
end
return A
