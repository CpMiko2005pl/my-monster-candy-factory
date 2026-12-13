--!strict
-- Small pictograms for the upgrades, built from rounded boxes like src/client/Ui/Art.
local A = require(script.Parent.Parent.Ui.Art)
local Icons = {}
local gold, ink, white, pink, mint, purple, cream = A.gold, A.ink, A.white, A.pink, A.mint, A.purple, A.cream

function Icons.star(p: Instance, x: number, y: number, size: number)
	local root = A.box(p, "Star", x, y, 40, 40, nil)
	local scale = Instance.new("UIScale")
	scale.Scale = size / 40
	scale.Parent = root
	for _, angle in { 0, 45 } do
		local f = A.box(root, "Ray", 4, 4, 32, 32, gold, 6)
		f.Rotation = angle
	end
	local core = A.box(root, "Core", 12, 12, 16, 16, cream, 16)
	A.stroke(core, ink, 2)
	return root
end

-- id is an upgrade id; falls back to a coin for unknown ones.
function Icons.draw(p: Instance, id: string, x: number, y: number, size: number)
	local root = A.box(p, "Icon", x, y, 40, 40, nil)
	local scale = Instance.new("UIScale")
	scale.Scale = size / 40
	scale.Parent = root
	local function shape(cx: number, cy: number, w: number, h: number, c: Color3, r: number?, angle: number?)
		local f = A.box(root, "Detail", cx - w / 2, cy - h / 2, w, h, c, r or 30)
		f.Rotation = angle or 0
		return f
	end
	if id == "start" then
		shape(20, 26, 32, 18, ink, 4)
		shape(20, 26, 26, 12, mint, 3)
		shape(12, 12, 7, 12, ink, 2)
		shape(27, 14, 12, 8, purple, 3)
		shape(14, 4, 6, 6, white)
	elseif id == "discount" then
		shape(20, 20, 26, 26, gold, 4, 45)
		shape(20, 20, 20, 20, pink, 3, 45)
		shape(13, 13, 6, 6, ink)
		shape(20, 21, 4, 17, white, 2, 45)
	elseif id == "runner" then
		A.icon(root, "boots", 0, 0, 40)
	elseif id == "belt" then
		shape(20, 24, 38, 14, ink, 7)
		shape(20, 24, 31, 8, A.dark, 4)
		for i = -1, 1 do
			shape(20 + i * 12, 24, 6, 8, cream, 3)
		end
		shape(10, 12, 12, 12, pink)
		shape(28, 12, 12, 12, mint)
	elseif id == "window" then
		A.icon(root, "shop", 0, 0, 40)
	elseif id == "gobbler" then
		A.icon(root, "monster", 0, 0, 40, 7)
	elseif id == "rain" then
		shape(20, 10, 34, 12, A.blue, 8)
		for i = -1, 1 do
			shape(20 + i * 11, 26 + (i % 2) * 5, 8, 10, if i == 0 then pink else gold, 4, 0)
		end
	elseif id == "offline" then
		shape(20, 20, 30, 30, gold)
		shape(26, 15, 26, 26, cream)
		shape(10, 31, 6, 6, white, 3, 45)
	else
		A.icon(root, "coins", 0, 0, 40)
	end
	return root
end
return Icons
