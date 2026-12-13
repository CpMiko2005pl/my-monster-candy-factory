--!strict
-- Voxel island: flat icing under the plots, mint and chocolate hills behind them, sugar beaches between them.
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.WorldConfig)
local settings = require(shared.Settings)
local terrain = workspace.Terrain

local CELL = 4
local HALF = 232
local FLOOR, CEILING = -16, 40
-- Roblox draws the voxel surface half a cell above the filled height.
local LIFT = CELL / 2

local Ground = {}

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function Ground.height(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	if r <= config.flatRadius then
		return 0
	end
	local angle = math.atan2(-x, -z)
	local behindPlot = 0.5 + 0.5 * math.cos(angle * settings.plots)
	local shore = config.shoreRadius + 9 * math.noise(x / 46, z / 46, 3.7)
	local t = (r - config.flatRadius) / (shore - config.flatRadius)
	if t >= 1 then
		return math.max(FLOOR + 2, config.seaLevel - (r - shore) * 0.45)
	end
	local peak = 27 * behindPlot ^ 1.3 + 7 * math.noise(x / 30, z / 30, 9.1) * behindPlot
	return peak * math.sin(math.pi * t) ^ 1.3 + config.seaLevel * smooth(0.35, 1, t)
end

-- Cake hills: sugar at the foot, chocolate sponge facing the factory, mint icing dripping from the top.
local function surface(x: number, z: number, h: number): Enum.Material
	local angle, r = math.atan2(-x, -z), math.sqrt(x * x + z * z)
	if h < 1.8 then
		return Enum.Material.Sand
	elseif r < 148 and h < 12.5 + 3 * math.sin(angle * 42) then
		return Enum.Material.Mud
	end
	return Enum.Material.Snow
end

function Ground.build()
	local c = config.color
	terrain:SetMaterialColor(Enum.Material.Snow, Color3.fromHex("79DDBD"))
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromHex("FFE3B8"))
	terrain:SetMaterialColor(Enum.Material.Mud, c.chocolate)
	terrain.WaterColor = Color3.fromHex("7C3FB0")
	terrain.WaterTransparency = 0.25
	terrain.WaterReflectance = 0.2
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8

	local n, layers = 2 * HALF / CELL, (CEILING - FLOOR) / CELL
	local material = table.create(n) :: { { { Enum.Material } } }
	local solid = table.create(n) :: { { { number } } }
	local liquid = table.create(n) :: { { { number } } }
	for ix = 1, n do
		material[ix], solid[ix], liquid[ix] = table.create(layers), table.create(layers), table.create(layers)
		for iy = 1, layers do
			material[ix][iy], solid[ix][iy], liquid[ix][iy] = table.create(n), table.create(n), table.create(n)
		end
		local x = -HALF + (ix - 0.5) * CELL
		for iz = 1, n do
			local z = -HALF + (iz - 0.5) * CELL
			local h = Ground.height(x, z)
			-- The icing disc covers the middle, keep the sugar below it.
			local top = h - LIFT - (if x * x + z * z < (config.flatRadius + 3) ^ 2 then 2 else -0.3)
			for iy = 1, layers do
				local bottom = FLOOR + (iy - 1) * CELL
				local fill = math.clamp((top - bottom) / CELL, 0, 1)
				material[ix][iy][iz] = if fill > 0 then surface(x, z, h) else Enum.Material.Air
				solid[ix][iy][iz] = fill
				liquid[ix][iy][iz] = if fill < 1 then math.clamp((config.seaLevel - LIFT - bottom) / CELL, 0, 1) else 0
			end
		end
	end
	terrain:WriteVoxelChannels(
		Region3.new(Vector3.new(-HALF, FLOOR, -HALF), Vector3.new(HALF, CEILING, HALF)),
		CELL,
		{ SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid }
	)
	local far, depth = 900, 8
	for _, side in { -1, 1 } do
		local at, width = side * (far + HALF) / 2, far - HALF
		local y = config.seaLevel - LIFT - depth / 2
		terrain:FillBlock(CFrame.new(at, y, 0), Vector3.new(width, depth, 2 * far), Enum.Material.Water)
		terrain:FillBlock(CFrame.new(0, y, at), Vector3.new(2 * HALF, depth, width), Enum.Material.Water)
	end
end

return Ground
