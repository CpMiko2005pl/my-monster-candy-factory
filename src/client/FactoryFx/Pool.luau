--!strict
-- Candy layers and puffs are parked high above the map instead of being destroyed or reparented.
local CandyArt = require(script.Parent.Parent.CandyArt)
local Batch = require(script.Parent.Batch)

export type Layer = { key: string, pieces: { CandyArt.Piece } }
type Puff = { part: Part, pos: Vector3, speed: Vector3, age: number, life: number, clear: number }

local Pool = {}
local parking = CFrame.new(0, 4000, 0)
local free: { [string]: { Layer } } = {}
local puffs: { Puff } = {}
local idle: { Part } = {}
local made = 0
local folder: Folder? = nil
local mobile = game:GetService("UserInputService").TouchEnabled
local puffLimit = if mobile then 24 else 48
Pool.parts = 0

local function home(): Folder
	local f = folder
	if not f then
		f = Instance.new("Folder")
		f.Name = "FactoryFx"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

function Pool.take(flavor: string, layer: string, lite: boolean): Layer
	local key = flavor .. "/" .. layer .. (if lite then "/lite" else "")
	local list = free[key]
	local found = list and table.remove(list)
	if found then
		return found
	end
	local pieces = CandyArt.layer(flavor, layer, lite)
	for _, piece in pieces do
		piece.part.CFrame = parking
		piece.part.Parent = home()
	end
	Pool.parts += #pieces
	return { key = key, pieces = pieces }
end

function Pool.give(layer: Layer)
	for _, piece in layer.pieces do
		Batch.push(piece.part, parking)
	end
	local list = free[layer.key]
	if not list then
		list = {}
		free[layer.key] = list
	end
	table.insert(list, layer)
end

-- Silently skipped when every puff is busy.
function Pool.puff(pos: Vector3, speed: Vector3, size: number, color: Color3, life: number, clear: number)
	local part = table.remove(idle)
	if not part then
		if made >= puffLimit then
			return
		end
		made += 1
		Pool.parts += 1
		part = Instance.new("Part") :: Part
		part.Name = "Puff"
		part.Shape = Enum.PartType.Ball
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.CFrame = parking
		part.Parent = home()
	end
	local p = part :: Part
	p.Size = Vector3.one * size
	p.Color = color
	p.Transparency = clear
	table.insert(puffs, { part = p, pos = pos, speed = speed, age = 0, life = life, clear = clear })
end

function Pool.step(dt: number)
	for i = #puffs, 1, -1 do
		local puff = puffs[i]
		puff.age += dt
		local u = puff.age / puff.life
		if u >= 1 then
			Batch.push(puff.part, parking)
			table.insert(idle, puff.part)
			puffs[i] = puffs[#puffs]
			puffs[#puffs] = nil
		else
			puff.pos += puff.speed * dt * (1 - 0.6 * u)
			Batch.push(puff.part, CFrame.new(puff.pos))
			local clear = math.floor((puff.clear + (1 - puff.clear) * u * u) * 10) / 10
			if math.abs(puff.part.Transparency - clear) > 0.05 then
				puff.part.Transparency = clear
			end
		end
	end
end

function Pool.clear()
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(free)
	table.clear(puffs)
	table.clear(idle)
	made = 0
	Pool.parts = 0
end

return Pool
