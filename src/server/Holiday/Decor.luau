--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local world = require(shared.WorldConfig)
local settings = require(shared.Settings)
local Kit = require(script.Parent.Parent.World.Kit)
local Ground = require(script.Parent.Parent.World.Ground)
local V, at, turn = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local hex = Color3.fromHex
local ice, cherry, fir, gold = hex("F4FCFF"), hex("EB2352"), hex("087C70"), hex("FFD04E")
local sweets = { cherry, gold, hex("5EEAFF"), hex("FF76CD"), hex("99FF70") }

local function light(part: Part)
	part.Name = "Twinkle"
	part.Material = Enum.Material.Neon
end

local function tree(parent: Instance, base: CFrame)
	Kit.blob(parent, base, V(16, 2, 16), ice)
	Kit.disc(parent, base * at(0, 6, 0), 3, 12, world.color.chocolate)
	for layer = 0, 4 do
		local y, r = 11 + layer * 6, 12 - layer * 1.95
		local center = base * at(0, y, 0) * turn(0, layer * 0.53, 0)
		Kit.blob(parent, center, V(2 * r, 11, 2 * r), fir:Lerp(world.color.mint, layer / 6))
		Kit.blob(parent, center * at(0, 2.4, 0), V(1.86 * r, 7, 1.86 * r), ice)
		local count = 10 - layer
		for i = 1, count do
			local arm = center * turn(0, 2 * pi * i / count, 0)
			local tip = arm * at(0, -1, r)
			local color = sweets[(i + 2 * layer) % #sweets + 1]
			if i % 3 == 0 then
				local stick = tip * turn(-0.2, 0, 0.42)
				Kit.disc(parent, stick, 0.32, 4, ice)
				local candy = stick * at(0, 2, 0) * turn(pi / 2, 0, 0)
				for j, d in { 3.6, 2.6, 1.5 } do
					Kit.disc(parent, candy, d, 0.8 + j * 0.12, if j == 2 then ice else color)
				end
			else
				Kit.blob(parent, tip, V(2, 2.6, 2), color)
			end
			light(Kit.ball(parent, arm * turn(0, pi / count, 0) * at(0, 0.6, r), 0.92, gold))
		end
	end
	local top = base * at(0, 42, 0)
	light(Kit.ball(parent, top, 4.7, gold))
	for i = 1, 5 do
		Kit.blob(parent, top * turn(0, 0, i * 2 * pi / 5) * at(0, 2.1, 0), V(1.9, 4.5, 2), gold)
	end
	for i = 1, 4 do
		local gift = base * turn(0, i * pi / 2, 0) * at(0, 2.1, 5)
		Kit.block(parent, gift, V(3.6, 3, 3.6), sweets[i])
		Kit.block(parent, gift * at(0, 1.3, 0), V(3.9, 0.65, 3.9), sweets[i + 1])
		Kit.block(parent, gift, V(0.65, 3.4, 4), ice)
	end
end

local function house(parent: Instance, base: CFrame, trim: Color3)
	local function block(x: number, y: number, z: number, size: Vector3, color: Color3)
		return Kit.block(parent, base * at(x, y, z), size, color)
	end
	local cookie = hex("BE6536")
	block(0, 3, 0, V(11, 6, 8), cookie)
	Kit.block(parent, base * at(0, 5.5, 0) * turn(0, 0, pi / 4), V(7.7, 7.7, 7.95), cookie)
	block(3.6, 9, -1, V(1.6, 4, 1.6), cherry)
	block(3.6, 11, -1, V(2, 0.6, 2), ice)
	block(0, 2, 4, V(2.6, 4, 0.5), trim)
	Kit.ball(parent, base * at(0.75, 2, 4.3), 0.45, gold)
	Kit.ball(parent, base * at(0, 7.4, 4), 2, ice)
	light(Kit.ball(parent, base * at(0, 7.4, 4.4), 1.45, gold))
	for _, s in { -1, 1 } do
		local roof = base * at(3.1 * s, 8, 0) * turn(0, 0, -s * pi / 4)
		Kit.block(parent, roof, V(9.6, 1, 10), trim)
		Kit.block(parent, roof * at(0, 0.65, 0), V(9.8, 0.65, 10.2), ice)
		for i = -1, 1 do
			Kit.ball(parent, roof * at(i * 3, 0.45, 5), 1.7, ice)
		end
		local x = 3.4 * s
		light(block(x, 3.3, 4, V(2.6, 2.6, 0.3), gold))
		block(x, 3.3, 4.2, V(0.25, 2.7, 0.2), ice)
		block(x, 3.3, 4.2, V(2.7, 0.25, 0.2), ice)
		block(x, 1.9, 4.2, V(3, 0.4, 0.7), ice)
	end
end

local function garland(parent: Instance, base: CFrame)
	for _, s in { -1, 1 } do
		Kit.disc(parent, base * at(s * 8, 5, 0), 0.55, 10, cherry)
		Kit.ball(parent, base * at(s * 8, 10, 0), 1.5, ice)
		Kit.block(parent, base * at(s * 4, 8.5, 0) * turn(0, 0, s * math.atan(0.25)), V(8.35, 0.5, 0.5), fir)
	end
	for i = -3, 3 do
		light(Kit.ball(parent, base * at(i * 2, 7 + math.abs(i) * 0.5, 0), 1.22, sweets[(i + 3) % 5 + 1]))
	end
end

return function(parent: Folder)
	local sector = 2 * pi / settings.plots
	for i = 0, settings.plots - 1 do
		local axis = turn(0, i * sector, 0)
		local meadow = axis * turn(0, sector / 2, 0)
		if i == 0 then
			tree(parent, meadow * at(0, 0, -69))
		elseif i % 2 == 1 then
			house(parent, meadow * at(0, 0, -48), sweets[i])
		end
		garland(parent, axis * at(world.plotHalf.X + 2, 0, -settings.radius) * turn(0, pi / 2, 0))
		for j = 0, 7 do
			local spot = axis * turn(0, j * sector / 8, 0) * at(0, 0, -(world.flatRadius + world.shoreRadius) / 2)
			local h = Ground.height(spot.X, spot.Z)
			Kit.blob(parent, spot * at(0, h - 2, 0), V(28, 8, 18), ice)
		end
	end
end
