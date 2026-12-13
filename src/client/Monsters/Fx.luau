--!strict
-- Pooled effects shared by every monster: flying blobs, billboard hearts, particle emitters and borrowed parts.

local Fx = {}

export type Piece = { part: Part, mesh: SpecialMesh, scale: Vector3 }
export type Light = { part: Part, light: PointLight }

type Blob = {
	piece: Piece,
	pos: Vector3,
	vel: Vector3,
	grav: number,
	drag: number,
	age: number,
	life: number,
	s0: number,
	s1: number,
	a0: number,
	a1: number,
	c0: Color3,
	c1: Color3,
	shape: Vector3,
	spin: Vector3,
	rot: CFrame,
	streak: boolean,
}

type Heart = {
	part: Part,
	gui: BillboardGui,
	pos: Vector3,
	vel: Vector3,
	age: number,
	life: number,
	size: number,
	wob: number,
}

local HIDE = CFrame.new(0, 10000, 0)
local MAX_BLOBS = 260
local rng = Random.new()

local folder: Folder? = nil
local free: { [string]: { Piece } } = { ball = {}, block = {} }
local blobs: { Blob } = {}
local hearts: { Heart } = {}
local freeHearts: { Heart } = {}
local freeLights: { Light } = {}
local emitters: { [string]: ParticleEmitter } = {}
local timeScale = 1

local function root(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local made = Instance.new("Folder")
	made.Name = "MonsterFx"
	made.Parent = workspace
	folder = made
	return made
end

local function bare(size: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Locked = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = HIDE
	return p
end

function Fx.take(shape: string): Piece
	local list = free[shape]
	local piece = table.remove(list)
	if piece then
		piece.part.Transparency = 0
		return piece
	end
	local p = bare(Vector3.one)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = if shape == "block" then Enum.MeshType.Brick else Enum.MeshType.Sphere
	mesh.Parent = p
	p:SetAttribute("Shape", shape)
	p.Parent = root()
	return { part = p, mesh = mesh, scale = Vector3.one }
end

function Fx.give(piece: Piece)
	local p = piece.part
	p.CFrame = HIDE
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.Reflectance = 0
	local shape = if piece.mesh.MeshType == Enum.MeshType.Brick then "block" else "ball"
	table.insert(free[shape], piece)
end

function Fx.takeLight(color: Color3): Light
	local l = table.remove(freeLights)
	if not l then
		local p = bare(Vector3.new(0.2, 0.2, 0.2))
		p.Transparency = 1
		local light = Instance.new("PointLight")
		light.Range = 12
		light.Shadows = false
		light.Brightness = 0
		light.Parent = p
		p.Parent = root()
		l = { part = p, light = light }
	end
	assert(l, "light pool")
	l.light.Color = color
	l.light.Brightness = 0
	return l
end

function Fx.giveLight(l: Light)
	l.light.Brightness = 0
	l.part.CFrame = HIDE
	table.insert(freeLights, l)
end

local function seq(...: any): any
	local args = { ... }
	local points = {}
	for i = 1, #args, 2 do
		table.insert(points, { args[i], args[i + 1] })
	end
	return points
end

local function colors(points: { { any } }): ColorSequence
	local keys = {}
	for _, p in points do
		table.insert(keys, ColorSequenceKeypoint.new(p[1], Color3.fromHex(p[2])))
	end
	return ColorSequence.new(keys)
end

local function numbers(points: { { any } }): NumberSequence
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(keys)
end

type EmitterSpec = {
	color: { { any } },
	size: { { any } },
	alpha: { { any } },
	life: NumberRange,
	speed: NumberRange,
	spread: number,
	drag: number,
	accel: Vector3,
	glow: number,
}

local emitterSpecs: { [string]: EmitterSpec } = {
	sparks = {
		color = seq(0, "FFFBD0", 1, "FFD34D"),
		size = seq(0, 0.45, 1, 0),
		alpha = seq(0, 0, 1, 0.2),
		life = NumberRange.new(0.2, 0.4),
		speed = NumberRange.new(12, 22),
		spread = 180,
		drag = 4,
		accel = Vector3.new(0, -12, 0),
		glow = 1,
	},
	stars = {
		color = seq(0, "FFFFFF", 0.5, "FFE98A", 1, "C7A2FF"),
		size = seq(0, 0, 0.2, 0.6, 1, 0),
		alpha = seq(0, 0, 1, 0.3),
		life = NumberRange.new(0.8, 1.3),
		speed = NumberRange.new(1, 3.5),
		spread = 180,
		drag = 1,
		accel = Vector3.zero,
		glow = 1,
	},
	glitter = {
		color = seq(0, "FFFFFF", 1, "FF6FB5"),
		size = seq(0, 0.5, 1, 0),
		alpha = seq(0, 0, 1, 0.2),
		life = NumberRange.new(0.5, 0.9),
		speed = NumberRange.new(4, 8),
		spread = 180,
		drag = 3,
		accel = Vector3.new(0, -4, 0),
		glow = 0.8,
	},
	frost = {
		color = seq(0, "FFFFFF", 1, "9FE8FF"),
		size = seq(0, 0.55, 1, 0),
		alpha = seq(0, 0, 1, 0.3),
		life = NumberRange.new(0.5, 0.9),
		speed = NumberRange.new(5, 10),
		spread = 180,
		drag = 3,
		accel = Vector3.new(0, -6, 0),
		glow = 0.7,
	},
	fire = {
		color = seq(0, "FFF3A0", 0.3, "FFA02A", 0.7, "FF3B2F", 1, "5A2A3A"),
		size = seq(0, 0.6, 0.5, 1.8, 1, 2.6),
		alpha = seq(0, 0.05, 0.7, 0.35, 1, 1),
		life = NumberRange.new(0.3, 0.45),
		speed = NumberRange.new(20, 27),
		spread = 12,
		drag = 2,
		accel = Vector3.new(0, 6, 0),
		glow = 1,
	},
}

local function emitter(kind: string): ParticleEmitter
	local e = emitters[kind]
	if e and e.Parent then
		return e
	end
	local spec = emitterSpecs[kind]
	local p = bare(Vector3.new(0.2, 0.2, 0.2))
	p.Transparency = 1
	p.Name = "Emitter_" .. kind
	local made = Instance.new("ParticleEmitter")
	made.Enabled = false
	made.Color = colors(spec.color)
	made.Size = numbers(spec.size)
	made.Transparency = numbers(spec.alpha)
	made.Lifetime = spec.life
	made.Speed = spec.speed
	made.SpreadAngle = Vector2.new(spec.spread, spec.spread)
	made.Drag = spec.drag
	made.Acceleration = spec.accel
	made.LightEmission = spec.glow
	made.LightInfluence = 0
	made.Rotation = NumberRange.new(0, 360)
	made.RotSpeed = NumberRange.new(-200, 200)
	made.EmissionDirection = Enum.NormalId.Front
	made.TimeScale = timeScale
	made.Parent = p
	p.Parent = root()
	emitters[kind] = made
	return made
end

-- Particles appear where the emitter part is at the moment of the call, so one emitter serves every monster.
function Fx.emit(kind: string, cf: CFrame, count: number)
	local e = emitter(kind)
	local p = e.Parent :: Part
	p.CFrame = cf
	e:Emit(count)
end

type BlobSpec = {
	shape: string,
	material: Enum.Material,
	c0: string,
	c1: string,
	size: { number },
	alpha: { number },
	life: number,
	grav: number,
	drag: number,
	look: Vector3,
	spin: number,
	streak: boolean,
}

local function spec(
	shape: string,
	material: Enum.Material,
	c0: string,
	c1: string,
	size: { number },
	alpha: { number },
	life: number,
	grav: number,
	drag: number
): BlobSpec
	return {
		shape = shape,
		material = material,
		c0 = c0,
		c1 = c1,
		size = size,
		alpha = alpha,
		life = life,
		grav = grav,
		drag = drag,
		look = Vector3.one,
		spin = 0,
		streak = false,
	}
end

local plastic, neon, glass, ice =
	Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Ice

local kinds: { [string]: BlobSpec } = {
	steam = spec("ball", plastic, "FFFFFF", "F4EEFF", { 0.45, 1.4 }, { 0.15, 1 }, 0.65, -3, 1.5),
	smoke = spec("ball", plastic, "6E6680", "9A93AA", { 0.6, 1.9 }, { 0.1, 1 }, 0.9, -2, 2),
	bubble = spec("ball", glass, "CFF6FF", "E8FCFF", { 0.25, 0.55 }, { 0.35, 0.6 }, 1.1, -3, 1),
	shard = spec("block", ice, "CFF3FF", "E8FCFF", { 0.6, 0.35 }, { 0.2, 0.6 }, 0.8, 38, 0.3),
	drop = spec("ball", plastic, "FFFFFF", "FFFFFF", { 0.5, 0.2 }, { 0.25, 0.5 }, 0.6, 32, 0.2),
	sweat = spec("ball", glass, "8FE3FF", "BFF1FF", { 0.32, 0.2 }, { 0.15, 0.4 }, 0.55, 26, 0.2),
	fireball = spec("ball", neon, "FFF3A0", "FF3B2F", { 0.5, 2.3 }, { 0, 0.85 }, 0.42, -4, 1.4),
	spark = spec("block", neon, "FFFBD0", "FFD34D", { 0.25, 0.08 }, { 0, 0.2 }, 0.35, 14, 1),
	puff = spec("ball", plastic, "FFFFFF", "E3F6FF", { 0.45, 1.25 }, { 0.2, 1 }, 0.45, -1, 3),
	star = spec("ball", neon, "FFFFFF", "FFE98A", { 0.35, 0.05 }, { 0, 0.1 }, 1.0, -1, 1.5),
}
kinds.shard.spin = 14
kinds.spark.streak = true
kinds.spark.look = Vector3.new(0.6, 0.6, 3)

local function blobColor(k: BlobSpec, tint: Color3?, which: string): Color3
	if tint then
		return tint
	end
	return Color3.fromHex(if which == "c0" then k.c0 else k.c1)
end

-- Spawns one flying blob. vel is in studs per second.
function Fx.blob(kind: string, pos: Vector3, vel: Vector3, tint: Color3?, scale: number?)
	if #blobs >= MAX_BLOBS then
		return
	end
	local k = kinds[kind]
	local piece = Fx.take(k.shape)
	local part = piece.part
	part.Material = k.material
	part.Reflectance = if k.material == glass then 0.3 else 0
	local c0 = blobColor(k, tint, "c0")
	part.Color = c0
	part.Transparency = k.alpha[1]
	local m = scale or 1
	table.insert(blobs, {
		piece = piece,
		pos = pos,
		vel = vel,
		grav = k.grav,
		drag = k.drag,
		age = 0,
		life = k.life * (0.85 + rng:NextNumber() * 0.3),
		s0 = k.size[1] * m,
		s1 = k.size[2] * m,
		a0 = k.alpha[1],
		a1 = k.alpha[2],
		c0 = c0,
		c1 = blobColor(k, tint, "c1"),
		shape = k.look,
		spin = if k.spin > 0 then rng:NextUnitVector() * k.spin else Vector3.zero,
		rot = CFrame.Angles(rng:NextNumber() * 6, rng:NextNumber() * 6, 0),
		streak = k.streak,
	})
end

function Fx.burst(kind: string, pos: Vector3, count: number, speed: number, up: number, tint: Color3?, scale: number?)
	for _ = 1, count do
		local d = rng:NextUnitVector()
		Fx.blob(kind, pos, Vector3.new(d.X * speed, math.abs(d.Y) * speed * 0.5 + up, d.Z * speed), tint, scale)
	end
end

function Fx.random(): Random
	return rng
end

local function heartGui(part: Part): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(1, 1)
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Adornee = part
	local shape = { { 0.5, 0.58, 0.48, 45 }, { 0.33, 0.41, 0.48, 0 }, { 0.67, 0.41, 0.48, 0 } }
	for i, s in shape do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(s[1], s[2])
		f.Size = UDim2.fromScale(s[3], s[3])
		f.Rotation = s[4]
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.fromHex("FF4F9A")
		if i > 1 then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = f
		end
		f.Parent = gui
	end
	local shine = Instance.new("Frame")
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(0.3, 0.36)
	shine.Size = UDim2.fromScale(0.14, 0.14)
	shine.BorderSizePixel = 0
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = shine
	shine.Parent = gui
	gui.Parent = part
	return gui
end

function Fx.heart(pos: Vector3, vel: Vector3, size: number)
	local h = table.remove(freeHearts)
	if not h then
		local p = bare(Vector3.new(0.2, 0.2, 0.2))
		p.Transparency = 1
		p.Parent = root()
		h = { part = p, gui = heartGui(p), pos = pos, vel = vel, age = 0, life = 1, size = size, wob = 0 }
	end
	assert(h, "heart pool")
	h.pos, h.vel, h.age, h.size = pos, vel, 0, size
	h.life = 1.0 + rng:NextNumber() * 0.4
	h.wob = rng:NextNumber() * 6
	h.gui.Size = UDim2.fromScale(0, 0)
	h.gui.Enabled = true
	table.insert(hearts, h)
end

function Fx.setTimeScale(s: number)
	timeScale = s
	for _, e in emitters do
		e.TimeScale = s
	end
end

function Fx.count(): number
	return #blobs + #hearts
end

local function ease(k: number): number
	return 1 - (1 - k) * (1 - k)
end

-- Moves every live effect; parts and CFrames are appended for one BulkMoveTo.
function Fx.step(dt: number, parts: { BasePart }, cfs: { CFrame })
	for i = #blobs, 1, -1 do
		local b = blobs[i]
		b.age += dt
		if b.age >= b.life then
			Fx.give(b.piece)
			blobs[i] = blobs[#blobs]
			blobs[#blobs] = nil
		else
			local k = b.age / b.life
			b.vel = (b.vel + Vector3.new(0, -b.grav * dt, 0)) * math.max(0, 1 - b.drag * dt)
			b.pos += b.vel * dt
			local s = b.s0 + (b.s1 - b.s0) * ease(k)
			local scale = b.shape * s
			b.piece.mesh.Scale = scale
			local part = b.piece.part
			part.Transparency = b.a0 + (b.a1 - b.a0) * k * k
			if b.c0 ~= b.c1 then
				part.Color = b.c0:Lerp(b.c1, k)
			end
			local cf
			if b.streak and b.vel.Magnitude > 0.1 then
				cf = CFrame.lookAt(b.pos, b.pos + b.vel)
			else
				b.rot = b.rot * CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
				cf = CFrame.new(b.pos) * b.rot
			end
			table.insert(parts, part)
			table.insert(cfs, cf)
		end
	end
	for i = #hearts, 1, -1 do
		local h = hearts[i]
		h.age += dt
		if h.age >= h.life then
			h.gui.Enabled = false
			h.part.CFrame = HIDE
			table.insert(freeHearts, h)
			hearts[i] = hearts[#hearts]
			hearts[#hearts] = nil
		else
			local k = h.age / h.life
			h.vel *= math.max(0, 1 - 2.2 * dt)
			h.pos += (h.vel + Vector3.new(math.sin(h.age * 7 + h.wob) * 1.2, 2.2, 0)) * dt
			local pop = if k < 0.15
				then 1.25 * math.sin(k / 0.15 * math.pi / 2)
				else 1.25 - 0.25 * math.min(1, (k - 0.15) / 0.1)
			local shrink = if k > 0.75 then 1 - (k - 0.75) / 0.25 else 1
			local s = h.size * pop * shrink
			h.gui.Size = UDim2.fromScale(s, s)
			table.insert(parts, h.part)
			table.insert(cfs, CFrame.new(h.pos))
		end
	end
end

return Fx
