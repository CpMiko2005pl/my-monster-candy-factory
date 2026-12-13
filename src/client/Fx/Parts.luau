--!strict
-- Pools of small client-only parts. Nothing is created after a pool is full: callers get nil and skip the detail.
local Parts = {}

export type Kind = "block" | "disc" | "ball"
local shapes: { [Kind]: Enum.PartType } =
	{ block = Enum.PartType.Block, disc = Enum.PartType.Cylinder, ball = Enum.PartType.Ball }
local free: { [Kind]: { BasePart } } = { block = {}, disc = {}, ball = {} }
local total: { [Kind]: number } = { block = 0, disc = 0, ball = 0 }
local caps: { [Kind]: number } = { block = 0, disc = 0, ball = 0 }
local folder: Folder? = nil

function Parts.folder(): Folder
	local f = folder
	if not f or not f.Parent then
		f = Instance.new("Folder")
		f.Name = "FxClient"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

function Parts.setCaps(block: number, disc: number, ball: number)
	caps.block, caps.disc, caps.ball = block, disc, ball
end

function Parts.acquire(kind: Kind): Part?
	local list = free[kind]
	local part = table.remove(list) :: Part?
	if not part then
		if total[kind] >= caps[kind] then
			return nil
		end
		part = Instance.new("Part")
		local p = part :: Part
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Massless = true
		p.Locked = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Shape = shapes[kind]
		total[kind] += 1
	end
	local p = part :: Part
	p.Transparency = 0
	p.Material = Enum.Material.Neon
	p.Parent = Parts.folder()
	return p
end

function Parts.release(kind: Kind, part: Part)
	part.Parent = nil
	if total[kind] > caps[kind] then
		total[kind] -= 1
		part:Destroy()
	else
		table.insert(free[kind], part)
	end
end

function Parts.count(): (number, number)
	local pooled = 0
	for _, list in free do
		pooled += #list
	end
	return pooled, total.block + total.disc + total.ball
end

function Parts.destroyAll()
	for kind, list in free do
		for _, part in list do
			part:Destroy()
		end
		table.clear(list)
		total[kind] = 0
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Parts
