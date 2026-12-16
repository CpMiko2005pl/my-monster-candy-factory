--!strict
-- A pet is a still copy of a full-size monster, shrunk, dressed and posed by Motion.
-- The monster module draws the look once per species; every pet then shares that blueprint.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(shared:WaitForChild("PetConfig"))
local Motion = require(script.Parent.Motion)
local Extras = require(script.Parent.Extras)
local Decor = require(script.Parent.Decor)

export type Provider = { create: (string, Instance?, CFrame?) -> any }
type Spec = {
	name: string,
	size: Vector3,
	mesh: Enum.MeshType,
	color: Color3,
	material: Enum.Material,
	alpha: number,
	cf: CFrame,
	axes: Vector3, -- how much of each local axis points up, squared
	side: number,
	pivot: Vector3?,
	swing: number,
	rigid: boolean?,
}
type Piece = { spec: Spec, part: Part, mesh: SpecialMesh, scale: Vector3 }
type Blueprint = { specs: { Spec }, foot: number, top: number, center: Vector3, half: Vector3 }
export type Worn = { bow: boolean, crown: boolean }
export type Rig = {
	model: Model,
	pieces: { Piece },
	foot: number,
	top: number,
	scale: number,
	closed: boolean,
	worn: string, -- which star ornaments it wears, "" for none
}

local Rig = {}
local V = Vector3.new
local INK = Color3.fromHex("2A2350")
local meshes = { ball = Enum.MeshType.Sphere, block = Enum.MeshType.Brick, cylinder = Enum.MeshType.Cylinder }
local blueprints: { [string]: Blueprint } = {}
local floor = { Foot = true, Leg = true, Tentacle = true }
local pupil = { Pupil = true, Glint = true }

local function spec(name: string, size: Vector3, mesh: Enum.MeshType, color: Color3, cf: CFrame): Spec
	local x, y, z = cf.XVector.Y, cf.YVector.Y, cf.ZVector.Y
	return {
		name = name,
		size = size,
		mesh = mesh,
		color = color,
		material = Enum.Material.SmoothPlastic,
		alpha = 0,
		cf = cf,
		axes = V(x * x, y * y, z * z),
		side = if cf.X < 0 then -1 else 1,
		swing = 0,
	}
end

local function addSpec(specs: { Spec }, e: Extras.Extra)
	local s = spec("Extra", e.size, meshes[e.shape], Color3.fromHex(e.color), e.cf)
	if e.neon then
		s.material = Enum.Material.Neon
	end
	s.pivot = e.pivot
	s.swing = e.swing
	s.rigid = e.rigid
	table.insert(specs, s)
end

local function blueprint(id: string, monsters: Provider): Blueprint
	local known = blueprints[id]
	if known then
		return known
	end
	local specs: { Spec } = {}
	local foot, top = 0.3, 0
	local center, half = V(0, 1.5, 0), V(1.5, 1.5, 1.5)
	local stage = Instance.new("Folder")
	local source = monsters.create(id, stage, CFrame.identity)
	for _, part in source.model:GetChildren() do
		local mesh = part:FindFirstChildOfClass("SpecialMesh")
		if not part:IsA("BasePart") or not mesh or mesh.Scale.Magnitude < 0.01 or part.Transparency >= 1 then
			continue
		end
		local s = spec(part.Name, part.Size * mesh.Scale, mesh.MeshType, part.Color, part.CFrame)
		s.material = part.Material
		s.alpha = part.Transparency
		table.insert(specs, s)
		if part.Name == "Body" then
			foot = part.CFrame.Y - s.size.Y / 2
			center, half = part.CFrame.Position, s.size / 2
		end
		if part.Name == "Body" or part.Name == "Head" then
			top = math.max(top, part.CFrame.Y + s.size.Y / 2)
		end
	end
	source.destroy()
	stage:Destroy()
	for _, e in Extras[C.byId[id].extra]() do
		addSpec(specs, e)
		top = math.max(top, e.cf.Y + 0.5)
	end
	local made = { specs = specs, foot = foot, top = top, center = center, half = half }
	blueprints[id] = made
	return made
end

function Rig.new(id: string, monsters: Provider, worn: Worn?): Rig
	local plan = blueprint(id, monsters)
	local specs = plan.specs
	local top = plan.top
	local key = ""
	if worn and (worn.bow or worn.crown) then
		specs = table.clone(specs)
		for _, e in Decor.put(Decor.spot(id, plan.center, plan.half), worn.bow, worn.crown) do
			addSpec(specs, e)
			top = math.max(top, e.cf.Y + 0.5)
		end
		key = (if worn.bow then "b" else "") .. (if worn.crown then "c" else "")
	end
	local k = C.byId[id].scale
	local model = Instance.new("Model")
	model.Name = "Pet_" .. id
	local pieces: { Piece } = {}
	for _, s in specs do
		local p = Instance.new("Part")
		p.Name = s.name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = s.name == "Body"
		p.Locked = true
		p.Material = s.material
		p.Color = s.color
		p.Transparency = s.alpha
		local size = s.size * k
		p.Size = V(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = s.mesh
		mesh.Parent = p
		p.Parent = model
		if s.name == "Body" then
			model.PrimaryPart = p
		end
		table.insert(pieces, { spec = s, part = p, mesh = mesh, scale = Vector3.one })
	end
	return { model = model, pieces = pieces, foot = plan.foot, top = top * k, scale = k, closed = false, worn = key }
end

-- Writes the pose into parts/cfs for one shared BulkMoveTo.
function Rig.pose(rig: Rig, ground: CFrame, p: Motion.Pose, time: number, parts: { BasePart }, cfs: { CFrame })
	local k, foot = rig.scale, rig.foot
	local sy = p.sy * (1 - 0.08 * p.sit)
	local sx = 1 / math.sqrt(sy)
	local grow = sy * sy - sx * sx
	local lift = p.lift / k
	local root = ground * CFrame.Angles(0, p.spin, 0)
	local lean = CFrame.Angles(p.pitch + 0.1 * p.sit, 0, p.roll)
	local body = root * CFrame.new(0, (lift + foot * (1 - 0.85 * p.sit)) * k, 0) * lean
	local closed = p.blink > 0.75
	local swungPivot: Vector3?, swungBy, swungCf = nil, 0, CFrame.identity
	for _, piece in rig.pieces do
		local s = piece.spec
		local cf = s.cf
		local n = #parts + 1
		parts[n] = piece.part
		if floor[s.name] then
			local at = V(cf.X * 1.1, cf.Y + lift + 0.16 * p.sit, cf.Z - 1.05 * p.sit + 0.5 * p.step * s.side)
			cfs[n] = root * CFrame.new(at * k) * CFrame.Angles(0.95 * p.sit - 0.4 * p.step * s.side, 0, 0) * cf.Rotation
			continue
		end
		if s.name == "Arm" then
			local swing = s.side * (p.joy * 2.1 + 0.12 * math.sin(time * 2.4))
			local shoulder = cf * CFrame.new(0, s.size.Y * 0.38, 0)
			local turn = CFrame.Angles(p.step * s.side * 0.7, 0, swing)
			cf = CFrame.new(shoulder.Position) * turn * shoulder.Rotation * CFrame.new(0, -s.size.Y * 0.38, 0)
		elseif s.pivot then
			-- One swing matrix per ornament, its pieces share the pivot.
			if s.pivot ~= swungPivot or s.swing ~= swungBy then
				swungPivot, swungBy = s.pivot, s.swing
				local drag = math.clamp(-p.pitch * 3, 0, 0.6)
					+ 0.12 * math.sin(time * 2.1)
					+ p.joy * 0.3 * math.sin(time * 15)
				local turn = CFrame.Angles(-drag * s.swing, 0, (p.roll + 0.1 * math.sin(time * 1.6)) * s.swing)
				local pivot = CFrame.new(s.pivot)
				swungCf = pivot * turn * pivot:Inverse()
			end
			cf = swungCf * cf
		end
		cfs[n] = body * CFrame.new(V(cf.X * sx, (cf.Y - foot) * sy, cf.Z * sx) * k) * cf.Rotation
		if s.rigid then
			continue
		end

		local a = s.axes
		local scale =
			V(math.sqrt(sx * sx + grow * a.X), math.sqrt(sx * sx + grow * a.Y), math.sqrt(sx * sx + grow * a.Z))
		if s.name == "Eye" then
			scale *= V(1, math.max(0.14, 1 - p.blink), 1)
		elseif pupil[s.name] then
			scale = if closed then Vector3.zero else scale * V(1, 1 - 0.8 * p.blink, 1)
		elseif s.name == "Mouth" then
			scale *= V(1 + 0.15 * p.joy, 1 + 1.7 * p.joy, 1)
			cfs[n] *= CFrame.new(0, 0, -0.22 * p.joy * k)
		end
		if (scale - piece.scale).Magnitude > 0.012 then
			piece.scale = scale
			piece.mesh.Scale = scale
		end
	end
	if closed ~= rig.closed then
		rig.closed = closed
		for _, piece in rig.pieces do
			if piece.spec.name == "Eye" then
				piece.part.Color = if closed then INK else piece.spec.color
			end
		end
	end
end

-- Height above the middle of the body to the top of the pet, in studs.
function Rig.headroom(rig: Rig): number
	local center = 0
	for _, piece in rig.pieces do
		if piece.spec.name == "Body" then
			center = piece.spec.cf.Y * rig.scale
		end
	end
	return rig.top - center
end

-- What the owner has achieved, over other players' pets.
function Rig.tag(rig: Rig): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(130, 36)
	gui.StudsOffsetWorldSpace = V(0, Rig.headroom(rig) + 0.1, 0)
	gui.SizeOffset = Vector2.new(0, 0.5)
	gui.MaxDistance = 32
	gui.LightInfluence = 0
	gui.AutoLocalize = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.BuilderSansBold
	label.TextSize = 15
	label.TextColor3 = Color3.fromHex("FFF1DC")
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("2A2350")
	stroke.Thickness = 2
	stroke.Parent = label
	if rig.model.PrimaryPart then
		gui.Adornee = rig.model.PrimaryPart
	end
	gui.Parent = rig.model
	return gui
end

-- For portraits: poses at once, without the shared loop.
function Rig.place(rig: Rig, ground: CFrame, p: Motion.Pose)
	local parts, cfs = {}, {}
	Rig.pose(rig, ground, p, 0, parts, cfs)
	for i, part in parts do
		part.CFrame = cfs[i]
	end
end

return Rig
