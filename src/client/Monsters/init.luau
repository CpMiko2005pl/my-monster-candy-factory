--!strict
-- Client-side monsters built from balls and blocks. One shared loop animates all of them;
-- effects come from pools. See docs/POTWORY.md.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Species = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MonsterSpecies"))
local Flavors = require(script.Flavors)
local Shapes = require(script.Shapes)
local Fx = require(script.Fx)
local Reactions = require(script.Reactions)
local Quality = require(script.Parent.Quality)

type Piece = Fx.Piece
type Pose = Reactions.Pose
type Ctx = Reactions.Ctx
type Deco = Shapes.Deco
type SpeciesData = Species.Species

export type Handle = {
	model: Model,
	species: string,
	walkTo: (...any) -> number,
	eat: (...any) -> number,
	idle: (...any) -> (),
	destroy: (...any) -> (),
}

type Eye = {
	white: Piece,
	pupil: Piece,
	glint: Piece,
	d: number,
	dir: Vector3,
	rot: CFrame,
	side: number,
	mount: number,
	at: CFrame,
	closed: boolean,
	love: boolean,
}

type DecoRig = { spec: Deco, piece: Piece, cf: CFrame, tail: CFrame }
type Tinted = { piece: Piece, base: Color3 }
type Action = { flavor: string, t: number, dur: number, candy: Color3 }
type Walk = { to: Vector3, yaw: number, phase: number }

type Monster = {
	sp: SpeciesData,
	model: Model,
	handle: Handle,
	R: Vector3,
	H: Vector3,
	stacked: boolean,
	foot: number,
	top: number,
	body: Piece,
	head: Piece?,
	belly: Piece,
	bellyDir: Vector3,
	bellyRot: CFrame,
	bellyIn: number,
	eyes: { Eye },
	mouth: Piece,
	mouthDir: Vector3,
	mouthRot: CFrame,
	M: Vector3,
	tongue: Piece,
	fangs: { Piece },
	cheeks: { Piece },
	cheekDirs: { Vector3 },
	cheekRot: { CFrame },
	arms: { Piece },
	armLen: number,
	feet: { Piece },
	legs: { Piece },
	tentacles: boolean,
	decos: { DecoRig },
	tinted: { Tinted },
	clear: { Piece },
	glow: { Piece },
	bodyColor: Color3,
	borrowed: { [string]: { Piece } },
	light: Fx.Light?,
	pos: Vector3,
	yaw: number,
	t: number,
	seed: number,
	rng: Random,
	P: Pose,
	Q: Pose,
	action: Action?,
	walk: Walk?,
	ctx: Ctx,
	jig: number,
	jigV: number,
	prevLift: number,
	prevBodyY: number,
	prevX: number,
	sway: number,
	swayV: number,
	swayR: number,
	swayRV: number,
	blinkAt: number,
	blinkT: number,
	lookAt: number,
	lookCam: boolean,
	lookX: number,
	lookY: number,
	lookTX: number,
	lookTY: number,
	fidget: string,
	fidgetAt: number,
	fidgetNext: number,
	fidgetSide: number,
	tintAmt: number,
	tintColor: Color3,
	alpha: number,
	neon: boolean,
	wait: number,
	alive: boolean,
}

local EYE_WHITE = Color3.fromHex("FFFDF8")
local INK = Color3.fromHex("2A2350")
local MOUTH = Color3.fromHex("4A1F45")
local TONGUE = Color3.fromHex("FF7FAE")
local TOOTH = Color3.fromHex("FFFFFF")
local LOVE = Color3.fromHex("FF3F8E")
local BLUSH = Color3.fromHex("FF8FC0")
local BOLT = Color3.fromHex("FFF3A0")
local ICE = Color3.fromHex("BFEFFF")
local WALK_SPEED = 7.5
local AWAY = 0.5 -- seconds between updates off screen: walking goes on, nothing is drawn
local TAU = math.pi * 2
local V = Vector3.new

local unit, normal, alignY = Shapes.unit, Shapes.normal, Shapes.alignY

local speciesById: { [string]: SpeciesData } = {}
for _, s in Species.list do
	speciesById[s.id] = s
end

local monsters: { Monster } = {}
local parts: { BasePart } = {}
local cfs: { CFrame } = {}
-- FireNone where the engine has it (the linter's and test mocks' Enum copies lag behind).
local okMode, fireNone = pcall(function(): any
	return (Enum.BulkMoveMode :: any).FireNone
end)
local bulkMode: Enum.BulkMoveMode = if okMode and fireNone then fireNone else Enum.BulkMoveMode.FireCFrameChanged
local timeScale = 1
local connection: RBXScriptConnection? = nil
local costSum, costFrames, lastCost = 0, 0, 0
local fxSum, moveSum = 0, 0

local FUR_DIRS: { Vector3 } = {}
for i = 1, 10 do
	local y = 1 - (i - 1) / 9 * 0.85
	local r = math.sqrt(1 - y * y)
	local a = i * 2.4
	table.insert(FUR_DIRS, V(math.cos(a) * r, y, math.sin(a) * r))
end

local STAR_DIRS: { Vector3 } = {}
for i = 1, 10 do
	local y = 0.85 - (i - 1) / 9 * 1.5
	local r = math.sqrt(math.max(0, 1 - y * y))
	local a = i * 2.4 + 0.5
	table.insert(STAR_DIRS, V(math.cos(a) * r, y, math.sin(a) * r))
end

local RING = 6
local ARM_DIRS = { unit(-0.97, -0.2, -0.15), unit(0.97, -0.2, -0.15) }

local BOLT_POINTS = { V(0.2, 7, 0), V(-0.8, 5.2, 0), V(0.7, 3.6, 0), V(-0.5, 2.0, 0), V(0, 0.4, 0) }

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local function surface(dir: Vector3, ext: Vector3): Vector3
	return V(dir.X * ext.X, dir.Y * ext.Y, dir.Z * ext.Z)
end

local function yawOf(cf: CFrame): number
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

local function angle(a: number): number
	return (a + math.pi) % TAU - math.pi
end

local function push(part: BasePart, cf: CFrame)
	local n = #parts + 1
	parts[n] = part
	cfs[n] = cf
end

local function scaleTo(p: Piece, v: Vector3)
	local d = v - p.scale
	if math.abs(d.X) + math.abs(d.Y) + math.abs(d.Z) > 0.004 then
		p.scale = v
		p.mesh.Scale = v
	end
end

local function newPiece(
	model: Model,
	name: string,
	shape: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	shadow: boolean?
): Piece
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = shadow == true
	p.Locked = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = V(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = if shape == "block" then Enum.MeshType.Brick else Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = model
	return { part = p, mesh = mesh, scale = Vector3.one }
end

local function eyeRot(dir: Vector3, H: Vector3): CFrame
	local n = (normal(dir, H) + V(0, 0, -1)).Unit
	return CFrame.lookAt(Vector3.zero, n)
end

local function build(sp: SpeciesData): Monster
	local shape = Shapes.shapes[sp.body]
	local R = shape.body
	local H = shape.head or R
	local stacked = shape.head ~= nil
	local bodyColor, bellyColor, accent = hex(sp.bodyColor), hex(sp.bellyColor), hex(sp.accentColor)
	local k = math.clamp(R.X / 1.9, 0.8, 1.1)
	local foot = if sp.detail == "legs" then 1.55 else shape.foot

	local model = Instance.new("Model")
	model.Name = "Monster_" .. sp.id
	model:SetAttribute("Species", sp.id)

	local tinted: { Tinted } = {}
	local clear: { Piece } = {}
	local glow: { Piece } = {}
	local function skin(p: Piece, base: Color3)
		table.insert(tinted, { piece = p, base = base })
	end

	local body = newPiece(model, "Body", "ball", R * 2, bodyColor, nil, true)
	body.part.CanQuery = true
	model.PrimaryPart = body.part
	skin(body, bodyColor)
	table.insert(clear, body)
	table.insert(glow, body)
	local head: Piece? = nil
	if stacked then
		local h = newPiece(model, "Head", "ball", H * 2, bodyColor, nil, true)
		skin(h, bodyColor)
		table.insert(clear, h)
		table.insert(glow, h)
		head = h
	end

	local bellyDir = unit(0, -0.5, -0.87)
	local bellySize = V(R.X * 1.05, R.Y * 0.9, 0.7)
	local belly = newPiece(model, "Belly", "ball", bellySize, bellyColor)
	skin(belly, bellyColor)
	table.insert(clear, belly)

	-- Details first: eye stalks carry eyes.
	local decos: { DecoRig } = {}
	for _, spec in Shapes.details[sp.detail](H, R) do
		local color = if spec.color == "body"
			then bodyColor
			elseif spec.color == "belly" then bellyColor
			elseif spec.color == "accent" then accent
			else hex(spec.color)
		local material = if spec.material == "neon"
			then Enum.Material.Neon
			elseif spec.material == "glass" then Enum.Material.Glass
			else Enum.Material.SmoothPlastic
		local p = newPiece(model, "Detail", spec.shape, spec.size, color, material, spec.follow)
		p.part.Transparency = spec.alpha
		if spec.color == "body" then
			skin(p, bodyColor)
		end
		table.insert(
			decos,
			{ spec = spec, piece = p, cf = CFrame.identity, tail = spec.rot * CFrame.new(spec.off) * spec.post }
		)
	end

	local eyes: { Eye } = {}
	local function addEye(dir: Vector3, d: number, side: number, mount: number?)
		local white = newPiece(model, "Eye", "ball", V(d, d * 1.08, d * 0.75), EYE_WHITE)
		local pupil = newPiece(model, "Pupil", "ball", V(d * 0.5, d * 0.55, d * 0.22), INK)
		local glint = newPiece(model, "Glint", "ball", V(d * 0.17, d * 0.17, d * 0.1), TOOTH, Enum.Material.Neon)
		table.insert(eyes, {
			white = white,
			pupil = pupil,
			glint = glint,
			d = d,
			dir = dir,
			rot = eyeRot(dir, H),
			side = side,
			mount = mount or 0,
			at = CFrame.new(0, 0.62, -0.05),
			closed = false,
			love = false,
		})
	end
	local D = shape.eye
	if sp.detail == "eyestalks" then
		addEye(V(0, 0, -1), D * 0.95, -1, 1)
		addEye(V(0, 0, -1), D * 0.95, 1, 2)
	elseif sp.eyes == 1 then
		addEye(unit(0, shape.eyeY + 0.12, -1), D * 1.4, 0)
	elseif sp.eyes == 2 then
		for _, side in { -1, 1 } do
			addEye(unit(side * shape.spread, shape.eyeY, -1), D, side)
		end
	else
		for _, side in { -1, 1 } do
			addEye(unit(side * shape.spread * 1.15, shape.eyeY - 0.1, -1), D * 0.8, side)
		end
		addEye(unit(0, shape.eyeY + 0.36, -1), D * 0.85, 0)
	end

	local mouthY = shape.mouthY - (if sp.eyes == 1 then 0.12 elseif sp.eyes == 3 then 0.08 else 0)
	local mouthDir = unit(0, mouthY, -1)
	local M = V(H.X * 0.6, H.X * 0.32, 0.45)
	local mouth = newPiece(model, "Mouth", "ball", M, MOUTH)
	local tongue = newPiece(model, "Tongue", "ball", V(M.X * 0.55, M.Y * 0.45, 0.3), TONGUE)
	local fangs = {}
	for _ = 1, 2 do
		table.insert(fangs, newPiece(model, "Fang", "ball", V(M.X * 0.13, M.Y * 0.34, 0.16), TOOTH))
	end
	local cheeks, cheekDirs, cheekRot = {}, {}, {}
	for _, side in { -1, 1 } do
		local dir = unit(side * 0.62, mouthY + 0.1, -0.8)
		table.insert(cheeks, newPiece(model, "Cheek", "ball", V(0.62, 0.38, 0.2) * (H.X / 1.9), BLUSH))
		table.insert(cheekDirs, dir)
		table.insert(cheekRot, CFrame.lookAt(Vector3.zero, normal(dir, H)))
	end

	local arms = {}
	for _ = 1, 2 do
		local a = newPiece(model, "Arm", "ball", V(0.55, 1.05, 0.55) * k, bodyColor)
		skin(a, bodyColor)
		table.insert(clear, a)
		table.insert(arms, a)
	end

	local feet, legs = {}, {}
	local tentacles = sp.detail == "tentacles"
	local footColor = if sp.detail == "legs" then accent else bodyColor:Lerp(INK, 0.12)
	for _ = 1, if tentacles then 4 else 2 do
		if tentacles then
			table.insert(feet, newPiece(model, "Tentacle", "ball", V(0.6, 0.48, 1.35) * k, accent))
		else
			local f = newPiece(model, "Foot", "ball", V(0.85, 0.42, 1.0) * k, footColor)
			table.insert(feet, f)
		end
	end
	if sp.detail == "legs" then
		for _ = 1, 2 do
			table.insert(legs, newPiece(model, "Leg", "ball", V(0.34, 1, 0.34), accent))
		end
	end

	local headLift = if stacked then R.Y * 0.62 + H.Y * 0.78 else 0
	local top = foot + R.Y + headLift + H.Y

	local m: Monster = {
		sp = sp,
		model = model,
		handle = nil :: any,
		R = R,
		H = H,
		stacked = stacked,
		foot = foot,
		top = top,
		body = body,
		head = head,
		belly = belly,
		bellyDir = bellyDir,
		bellyRot = CFrame.lookAt(Vector3.zero, normal(bellyDir, R)),
		bellyIn = bellySize.Z * 0.35,
		eyes = eyes,
		mouth = mouth,
		mouthDir = mouthDir,
		mouthRot = CFrame.lookAt(Vector3.zero, normal(mouthDir, H)),
		M = M,
		tongue = tongue,
		fangs = fangs,
		cheeks = cheeks,
		cheekDirs = cheekDirs,
		cheekRot = cheekRot,
		arms = arms,
		armLen = 1.05 * k,
		feet = feet,
		legs = legs,
		tentacles = tentacles,
		decos = decos,
		tinted = tinted,
		clear = clear,
		glow = glow,
		bodyColor = bodyColor,
		borrowed = {},
		light = nil,
		pos = Vector3.zero,
		yaw = 0,
		t = 0,
		seed = 0,
		rng = Random.new(),
		P = Reactions.newPose(),
		Q = Reactions.newPose(),
		action = nil,
		walk = nil,
		ctx = {
			r = 0,
			prev = 0,
			mouth = CFrame.identity,
			top = Vector3.zero,
			center = CFrame.identity,
			ground = Vector3.zero,
			front = V(0, 0, -1),
			right = V(1, 0, 0),
			ext = R,
			color = bodyColor,
		},
		jig = 0,
		jigV = 0,
		prevLift = 0,
		prevBodyY = 0,
		prevX = 0,
		sway = 0,
		swayV = 0,
		swayR = 0,
		swayRV = 0,
		blinkAt = 0,
		blinkT = -1,
		lookAt = 0,
		lookCam = true,
		lookX = 0,
		lookY = 0,
		lookTX = 0,
		lookTY = 0,
		fidget = "",
		fidgetAt = 0,
		fidgetNext = 0,
		fidgetSide = 1,
		tintAmt = 0,
		tintColor = Color3.new(1, 1, 1),
		alpha = 0,
		neon = false,
		wait = 0,
		alive = true,
	}
	m.seed = m.rng:NextNumber() * 100
	m.blinkAt = m.rng:NextNumber() * 3
	m.fidgetNext = 2 + m.rng:NextNumber() * 6
	return m
end

-- Borrowed pool parts -------------------------------------------------------

local function borrow(m: Monster, kind: string, color: Color3?)
	local list: { Piece } = {}
	if kind == "light" then
		m.light = Fx.takeLight(color or Color3.new(1, 1, 1))
		return
	elseif kind == "candy" then
		local c = color or Color3.new(1, 1, 1)
		local core = Fx.take("ball")
		core.part.Color = c
		core.part.Reflectance = 0.15
		table.insert(list, core)
		for _ = 1, 2 do
			local wrap = Fx.take("ball")
			wrap.part.Color = c:Lerp(Color3.new(1, 1, 1), 0.55)
			table.insert(list, wrap)
		end
	elseif kind == "fur" then
		for _ = 1, #FUR_DIRS do
			local p = Fx.take("ball")
			p.part.Color = m.bodyColor
			table.insert(list, p)
		end
	elseif kind == "stars" then
		for _ = 1, #STAR_DIRS + RING do
			local p = Fx.take("ball")
			p.part.Material = Enum.Material.Neon
			p.part.Color = if #list % 2 == 0 then Color3.new(1, 1, 1) else Color3.fromHex("FFE98A")
			table.insert(list, p)
		end
	elseif kind == "ice" then
		local p = Fx.take("block")
		p.part.Material = Enum.Material.Ice
		p.part.Color = ICE
		p.part.Transparency = 0.35
		p.part.Reflectance = 0.2
		table.insert(list, p)
	elseif kind == "bolt" then
		for _ = 1, #BOLT_POINTS - 1 do
			local p = Fx.take("block")
			p.part.Material = Enum.Material.Neon
			p.part.Color = BOLT
			table.insert(list, p)
		end
	end
	for _, p in list do
		p.scale = Vector3.zero
		p.mesh.Scale = Vector3.zero
	end
	m.borrowed[kind] = list
end

local function giveBack(m: Monster, kind: string)
	local list = m.borrowed[kind]
	if list then
		for _, p in list do
			Fx.give(p)
		end
		m.borrowed[kind] = nil
	end
end

local function endAction(m: Monster)
	for kind in m.borrowed do
		giveBack(m, kind)
	end
	if m.light then
		Fx.giveLight(m.light)
		m.light = nil
	end
	m.action = nil
end

-- Layers of motion ------------------------------------------------------------

local function smooth(a: number, b: number, x: number): number
	local k = math.clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

local function env(x: number, a: number, b: number, c: number, d: number): number
	return smooth(a, b, x) * (1 - smooth(c, d, x))
end

local function idleLayer(m: Monster, P: Pose, t: number)
	local s = m.seed
	P.sy = 1 + 0.03 * math.sin(t * 2.4 + s)
	P.roll = 0.035 * math.sin(t * 1.3 + s)
	P.armL = 0.06 + 0.05 * math.sin(t * 2.4 + s + 0.6)
	P.armR = 0.06 + 0.05 * math.sin(t * 2.4 + s + 0.9)
	if m.fidget == "" then
		if t >= m.fidgetNext and not m.walk then
			local kinds = { "hop", "wave", "wiggle", "look" }
			m.fidget = kinds[m.rng:NextInteger(1, #kinds)]
			m.fidgetAt = t
			m.fidgetSide = if m.rng:NextNumber() < 0.5 then -1 else 1
		end
		return
	end
	local f = t - m.fidgetAt
	if m.fidget == "hop" then
		P.lift = if f > 0.08 and f < 0.48 then 4 * 0.7 * ((f - 0.08) / 0.4) * (1 - (f - 0.08) / 0.4) else 0
		P.sy += -0.18 * env(f, 0, 0.05, 0.06, 0.1) + 0.1 * env(f, 0.1, 0.15, 0.35, 0.45)
		P.armL += 0.4 * env(f, 0.05, 0.12, 0.4, 0.5)
		P.armR += 0.4 * env(f, 0.05, 0.12, 0.4, 0.5)
	elseif m.fidget == "wave" then
		local w = env(f, 0, 0.15, 0.95, 1.15)
		if m.fidgetSide > 0 then
			P.armR, P.waveR = 0.85 * w, 0.5 * w
		else
			P.armL, P.waveL = 0.85 * w, 0.5 * w
		end
	elseif m.fidget == "wiggle" then
		P.roll += 0.14 * math.sin(f * 14) * env(f, 0, 0.1, 0.6, 0.8)
		P.sy += 0.04 * math.sin(f * 28) * env(f, 0, 0.1, 0.6, 0.8)
	else
		P.yaw = 0.45 * env(f, 0, 0.25, 1.0, 1.3) * m.fidgetSide
	end
	if f > 1.4 then
		m.fidget = ""
		m.fidgetNext = t + 3.5 + m.rng:NextNumber() * 5
	end
end

local function walkLayer(m: Monster, P: Pose, dt: number)
	local w = m.walk
	if not w then
		return
	end
	local flat = V(w.to.X - m.pos.X, 0, w.to.Z - m.pos.Z)
	local dist = flat.Magnitude
	if dist > 0.05 then
		local step = math.min(dist, WALK_SPEED * dt)
		m.pos = m.pos:Lerp(w.to, step / dist)
		local want = math.atan2(-flat.X, -flat.Z)
		m.yaw += angle(want - m.yaw) * math.min(1, dt * 10)
		w.phase += dt * TAU * 2.6
		local ph = w.phase
		local c = math.abs(math.sin(ph))
		P.lift = 0.45 * c
		P.sy = 0.9 + 0.16 * c
		P.roll = 0.12 * math.sin(ph)
		P.pitch = -0.08
		P.swingL, P.swingR = 0.6 * math.sin(ph), -0.6 * math.sin(ph)
		P.stepL, P.stepR = 0.25 * math.sin(ph), -0.25 * math.sin(ph)
		P.armL, P.armR = 0.15, 0.15
	else
		m.pos = w.to
		local diff = angle(w.yaw - m.yaw)
		m.yaw += diff * math.min(1, dt * 12)
		if math.abs(diff) < 0.03 then
			m.yaw = w.yaw
			m.walk = nil
			m.jigV -= 1.2
		end
	end
end

local function springs(m: Monster, P: Pose, dt: number)
	if P.frozen then
		m.jig, m.jigV, m.sway, m.swayV, m.swayR, m.swayRV = 0, 0, 0, 0, 0, 0
		m.prevLift = P.lift
		return
	end
	local fall = (m.prevLift - P.lift) / math.max(dt, 1e-3)
	if m.prevLift > 0.06 and P.lift <= 0.06 and fall > 2 then
		m.jigV -= math.min(fall * 0.12, 3.5)
	end
	m.prevLift = P.lift
	local bodyY = P.lift + m.R.Y * P.sy * P.inflate
	local vy = (bodyY - m.prevBodyY) / math.max(dt, 1e-3)
	local vx = (P.x - m.prevX) / math.max(dt, 1e-3)
	m.prevBodyY, m.prevX = bodyY, P.x
	local swayTarget = math.clamp(vy * 0.05, -0.6, 0.6)
	local rollTarget = math.clamp(vx * 0.05 + P.roll * 1.5, -0.6, 0.6)
	local steps = math.max(1, math.ceil(dt / (1 / 60)))
	local h = dt / steps
	for _ = 1, steps do
		m.jigV += (-320 * m.jig - 9 * m.jigV) * h
		m.jig += m.jigV * h
		m.swayV += (-140 * (m.sway - swayTarget) - 7 * m.swayV) * h
		m.sway += m.swayV * h
		m.swayRV += (-140 * (m.swayR - rollTarget) - 7 * m.swayRV) * h
		m.swayR += m.swayRV * h
	end
	P.sy += m.jig
	P.wide -= m.jig * 0.3
end

local function blinkAndLook(m: Monster, P: Pose, t: number, dt: number, camPos: Vector3)
	if P.blink and not P.frozen then
		if t >= m.blinkAt then
			m.blinkT = t
			m.blinkAt = t + (if m.rng:NextNumber() < 0.2 then 0.3 else 1.8 + m.rng:NextNumber() * 3)
		end
		local b = t - m.blinkT
		if b >= 0 and b < 0.15 then
			P.eyeOpen *= 1 - math.sin(b / 0.15 * math.pi)
		end
	end
	if P.lookLock then
		m.lookX, m.lookY = P.lookX, P.lookY
		return
	end
	if t >= m.lookAt then
		m.lookAt = t + 0.8 + m.rng:NextNumber() * 2
		m.lookCam = m.rng:NextNumber() < 0.65
		m.lookTX, m.lookTY = m.rng:NextNumber() * 1.6 - 0.8, m.rng:NextNumber() - 0.5
	end
	local tx, ty = m.lookTX, m.lookTY
	if m.lookCam then
		local rel = m.ctx.center:PointToObjectSpace(camPos)
		if rel.Z < -1 then
			tx = math.clamp(rel.X / -rel.Z * 1.8, -1, 1)
			ty = math.clamp((rel.Y - m.R.Y * 0.3) / -rel.Z * 1.8, -1, 1)
		else
			tx, ty = 0, 0
		end
	end
	local k = math.min(1, dt * 14)
	m.lookX += (tx - m.lookX) * k
	m.lookY += (ty - m.lookY) * k
	P.lookX, P.lookY = m.lookX, m.lookY
end

-- Pose to parts ------------------------------------------------------------------

local function setLooks(m: Monster, P: Pose)
	local amt = math.floor(P.tintAmt * 25 + 0.5) / 25
	if amt ~= m.tintAmt or P.tint ~= m.tintColor then
		m.tintAmt, m.tintColor = amt, P.tint
		for _, e in m.tinted do
			e.piece.part.Color = if amt > 0.003 then e.base:Lerp(P.tint, math.min(amt, 1)) else e.base
		end
		local fur = m.borrowed.fur
		if fur then
			local c = m.body.part.Color
			for _, p in fur do
				p.part.Color = c
			end
		end
	end
	if P.alpha ~= m.alpha then
		m.alpha = P.alpha
		for _, p in m.clear do
			p.part.Transparency = P.alpha
		end
	end
	if P.neon ~= m.neon then
		m.neon = P.neon
		for _, p in m.glow do
			p.part.Material = if P.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
	end
end

-- Far away (lite) only the silhouette moves: pupils, glints, cheeks, fangs and the tongue
-- are a few pixels there, so they are scaled away instead of pushed every update.
local function apply(m: Monster, P: Pose, t: number, lite: boolean)
	local R, H = m.R, m.H
	local s = math.clamp(P.sy, 0.45, 1.8)
	local g = P.inflate
	local sx = math.max(P.wide, 0.3) / math.sqrt(s)
	local factor = V(sx * g, s * g, sx * g)
	local bodyExt = V(R.X * factor.X, R.Y * factor.Y, R.Z * factor.Z)
	local root = CFrame.new(m.pos) * CFrame.Angles(0, m.yaw, 0)
	local base = root * CFrame.new(P.x, P.lift, P.z) * CFrame.Angles(0, P.yaw, 0)
	local bodyCF = base * CFrame.Angles(P.pitch, 0, P.roll) * CFrame.new(0, m.foot + bodyExt.Y, 0)
	local headCF, headExt = bodyCF, bodyExt
	scaleTo(m.body, factor)
	push(m.body.part, bodyCF)
	local head = m.head
	if head then
		headExt = V(H.X * factor.X, H.Y * factor.Y, H.Z * factor.Z)
		headCF = bodyCF * CFrame.new(0, bodyExt.Y * 0.62 + headExt.Y * 0.78, 0)
		scaleTo(head, factor)
		push(head.part, headCF)
	end

	local bellyN = m.bellyRot
	scaleTo(m.belly, factor)
	push(m.belly.part, bodyCF * CFrame.new(surface(m.bellyDir, bodyExt)) * bellyN * CFrame.new(0, 0, m.bellyIn))

	-- details
	local swayP, swayR = m.sway, m.swayR
	for i, d in m.decos do
		local spec = d.spec
		local cf: CFrame
		if spec.frame == "chain" then
			cf = m.decos[spec.parent].cf * spec.at
		elseif spec.frame == "orbit" then
			local a = spec.dir.X + t * 1.6
			cf = headCF
				* CFrame.new(
					math.cos(a) * headExt.X * spec.dir.Z,
					headExt.Y * spec.dir.Y + 0.25 * math.sin(t * 2 + spec.dir.X),
					math.sin(a) * headExt.Z * spec.dir.Z
				)
		else
			local frame, ext = headCF, headExt
			if spec.frame == "body" then
				frame, ext = bodyCF, bodyExt
			end
			if lite or (spec.sway == 0 and spec.flap == 0) then
				cf = frame * CFrame.new(surface(spec.dir, ext)) * d.tail
			else
				local idle = 0.05 * math.sin(t * 1.8 + i)
				local sw = CFrame.Angles((swayP + idle) * spec.sway, 0, swayR * spec.sway * 0.6)
				if spec.flap > 0 then
					sw *= CFrame.Angles(0, spec.side * 0.35 * math.sin(t * spec.flap + m.seed), 0)
				end
				cf = frame * CFrame.new(surface(spec.dir, ext)) * spec.rot * sw * CFrame.new(spec.off) * spec.post
			end
		end
		d.cf = cf
		if spec.follow then
			scaleTo(d.piece, V(sx * g, s * g, sx * g))
		elseif spec.flicker > 0 and not lite then
			local f = 1 + spec.flicker * math.sin(t * 13 + i * 1.7)
			scaleTo(d.piece, V(2 - f, f, 2 - f))
		end
		push(d.piece.part, cf)
	end

	-- face
	local pk = P.pucker
	local face = V(0, m.mouthDir.Y * 0.5 + 0.15, -1).Unit
	local open = math.max(P.eyeOpen, 0)
	local closed = open < 0.2
	local ex = 1 + math.max(0, open - 1) * 0.5
	local ey = if closed then 0.14 else math.min(open, 1.5)
	local eyeScale = V(ex, ey, 1)
	local lidY = math.min(ey, 1)
	local squeeze = closed and P.eyeTilt > 0.05
	local love = P.love > 0.5
	for _, e in m.eyes do
		local cf: CFrame
		if e.mount > 0 then
			cf = m.decos[e.mount].cf * e.at
		else
			local dir = if pk > 0 then e.dir:Lerp(face, math.min(pk, 1.2) * 0.1) else e.dir
			cf = headCF * CFrame.new(surface(dir, headExt) * (1 - 0.1 * pk)) * e.rot * CFrame.new(0, 0, e.d * 0.12)
		end
		if closed ~= e.closed then
			e.closed = closed
			e.white.part.Color = if closed then INK else EYE_WHITE
		end
		if love ~= e.love then
			e.love = love
			e.pupil.part.Color = if love then LOVE else INK
		end
		if squeeze and not lite and e.side ~= 0 then
			-- Squeezed shut: the white and the pupil become the two strokes of ">" or "<".
			local a, sd = math.min(P.eyeTilt, 0.8), e.side
			local h = e.d * 0.3 * math.sin(a)
			scaleTo(e.white, V(0.6, 0.15, 0.6))
			push(e.white.part, cf * CFrame.new(0, h, 0) * CFrame.Angles(0, 0, sd * a))
			scaleTo(e.pupil, V(1.2, 0.29, 1.4))
			push(e.pupil.part, cf * CFrame.new(0, -h, -e.d * 0.2) * CFrame.Angles(0, 0, -sd * a))
			scaleTo(e.glint, Vector3.zero)
		elseif closed or lite then
			scaleTo(e.white, eyeScale)
			push(e.white.part, cf)
			scaleTo(e.pupil, Vector3.zero)
			scaleTo(e.glint, Vector3.zero)
		else
			scaleTo(e.white, eyeScale)
			push(e.white.part, cf)
			local ps = P.pupil
			local lx = P.lookX - e.side * P.cross * 0.8 + P.dizzy * 0.7 * math.cos(t * 12 + e.side * 1.6)
			local ly = P.lookY + P.dizzy * 0.7 * math.sin(t * 12 + e.side * 1.6)
			local len = math.sqrt(lx * lx + ly * ly)
			if len > 1 then
				lx, ly = lx / len, ly / len
			end
			local reach = e.d * 0.2 * math.max(0.4, 1.4 - ps * 0.6)
			local off = V(lx * reach, ly * reach * lidY, -e.d * 0.36)
			scaleTo(e.pupil, V(ps, ps * math.min(1, ey * 1.05), 1))
			push(e.pupil.part, cf * CFrame.new(off))
			local gs = 1 + P.sparkle * 0.6
			scaleTo(e.glint, V(gs, gs * lidY, 1))
			push(e.glint.part, cf * CFrame.new(off + V(e.d * 0.11 * ps, e.d * 0.12 * ps * lidY, -e.d * 0.07)))
		end
	end

	local M = m.M
	local mdir = if pk > 0 then m.mouthDir:Lerp(face, math.min(pk, 1.2) * 0.35) else m.mouthDir
	local mouthCF = headCF * CFrame.new(surface(mdir, headExt) * (1 - 0.12 * pk)) * m.mouthRot
	local inset = M.Z * 0.3
	local mys = math.clamp(0.12 + P.mouth * 0.88, 0.1, 1.6)
	local mxs = math.max(P.mouthW, 0.2)
	scaleTo(m.mouth, V(mxs, mys, 1))
	push(m.mouth.part, mouthCF * CFrame.new(0, 0, inset))
	local tongueOn = not lite and (mys > 0.35 or P.tongue > 0.05)
	if tongueOn then
		local ty = -M.Y * mys * 0.25 - P.tongue * M.Y * 0.95
		scaleTo(m.tongue, V(math.min(1, mxs * 1.1), (0.7 + P.tongue * 1.5) * math.min(1, mys), 1))
		push(m.tongue.part, mouthCF * CFrame.new(0, ty, inset - M.Z * 0.3 - P.tongue * 0.12))
	else
		scaleTo(m.tongue, Vector3.zero)
	end
	local fangOn = not lite and mys > 0.28
	for i, f in m.fangs do
		local side = if i == 1 then -1 else 1
		local fy = M.Y * mys * 0.5 - M.Y * 0.12
		scaleTo(f, if fangOn then V(1, math.min(1, mys * 1.4), 1) else Vector3.zero)
		if fangOn then
			push(f.part, mouthCF * CFrame.new(side * M.X * 0.22 * mxs, fy, -inset * 0.2))
		end
	end
	for i, c in m.cheeks do
		local b = if lite then 0 else math.clamp(P.blush, 0, 1.4)
		scaleTo(c, V(b, b, b))
		if b <= 0.01 then
			continue
		end
		push(c.part, headCF * CFrame.new(surface(m.cheekDirs[i], headExt)) * m.cheekRot[i] * CFrame.new(0, 0, 0.02))
	end

	-- arms
	for i, a in m.arms do
		local side = if i == 1 then -1 else 1
		local raise = if side < 0 then P.armL else P.armR
		local wave = if side < 0 then P.waveL else P.waveR
		local swing = if side < 0 then P.swingL else P.swingR
		local ang = 0.42 + raise * 2.25 + wave * math.sin(t * 16 + side)
		local anchor = surface(ARM_DIRS[i], bodyExt) * 0.92
		push(
			a.part,
			bodyCF
				* CFrame.new(anchor)
				* CFrame.Angles(0, 0, side * ang)
				* CFrame.Angles(swing, 0, 0)
				* CFrame.new(0, -m.armLen * 0.38, 0)
		)
	end

	-- feet stay level with the ground
	local ground = root * CFrame.new(P.x, 0, P.z) * CFrame.Angles(0, P.yaw, 0)
	if m.tentacles then
		for i, f in m.feet do
			local a = math.pi / 4 + (i - 1) * math.pi / 2
			local wig = 0.25 * math.sin(t * 4 + i * 1.3) - 0.15
			push(
				f.part,
				ground
					* CFrame.Angles(0, a, 0)
					* CFrame.new(0, P.lift + 0.26, -R.Z * 0.72 * sx * g)
					* CFrame.Angles(wig, 0, 0)
			)
		end
	else
		for i, f in m.feet do
			local side = if i == 1 then -1 else 1
			local step = if side < 0 then P.stepL else P.stepR
			local lift = if side < 0 then P.footL else P.footR
			local x = side * R.X * 0.48 * sx * g
			local fy = P.lift + 0.21 + lift
			push(f.part, ground * CFrame.new(x, fy, -R.Z * 0.12 + step) * CFrame.Angles(-step * 0.6, 0, 0))
			local leg = m.legs[i]
			if leg then
				local topY = P.lift + m.foot + 0.3
				local len = topY - fy
				scaleTo(leg, V(1, len, 1))
				push(leg.part, ground * CFrame.new(x * 0.8, (topY + fy) / 2, -R.Z * 0.08 + step * 0.5))
			end
		end
	end

	-- borrowed effect parts
	local fur = m.borrowed.fur
	if fur then
		for i, p in fur do
			local dir = FUR_DIRS[i]
			local len = 1.25 * P.fur * (1 + 0.15 * math.sin(t * 40 + i))
			scaleTo(p, V(0.3 * math.min(P.fur, 1), len, 0.3 * math.min(P.fur, 1)))
			push(
				p.part,
				headCF * CFrame.new(surface(dir, headExt) * 0.95) * alignY(normal(dir, H)) * CFrame.new(0, len * 0.4, 0)
			)
		end
	end
	local stars = m.borrowed.stars
	if stars then
		local n = #STAR_DIRS
		for i, p in stars do
			local tw = P.stars * (0.55 + 0.45 * math.sin(t * 9 + i * 1.7))
			if i <= n then
				scaleTo(p, V(0.5, 0.5, 0.5) * tw)
				push(p.part, bodyCF * CFrame.new(surface(STAR_DIRS[i], bodyExt) * 1.02))
			else
				local a = t * 2.4 + (i - n) * TAU / RING
				local ring =
					CFrame.new(math.cos(a) * bodyExt.X * 1.6, math.sin(a * 2) * 0.3, math.sin(a) * bodyExt.Z * 1.6)
				scaleTo(p, V(0.42, 0.42, 0.42) * P.stars)
				push(p.part, bodyCF * CFrame.Angles(0.35, 0, 0.2) * ring)
			end
		end
	end
	local ice = m.borrowed.ice
	if ice then
		local w = math.max(R.X, H.X) * 2 + 1.1
		local size = V(w, m.top + 0.6, math.max(R.Z, H.Z) * 2 + 1.1)
		local shake = P.iceShake * 0.09 * math.sin(t * 80)
		scaleTo(ice[1], size * P.ice)
		push(ice[1].part, root * CFrame.new(shake, (m.top + 0.6) / 2, 0) * CFrame.Angles(0, 0, shake * 0.3))
	end
	local bolt = m.borrowed.bolt
	if bolt then
		local on = P.bolt > 0.5 and math.sin(t * 90) > -0.4
		for i, p in bolt do
			local a = BOLT_POINTS[i] + V(0, m.top, 0)
			local b = BOLT_POINTS[i + 1] + V(0, m.top, 0)
			local len = (b - a).Magnitude
			scaleTo(p, if on then V(0.32, 0.32, len + 0.2) else Vector3.zero)
			push(p.part, root * CFrame.lookAt((a + b) / 2, b))
		end
	end
	local light = m.light
	if light then
		if math.abs(light.light.Brightness - P.light) > 0.05 then
			light.light.Brightness = P.light
		end
		push(light.part, bodyCF)
	end

	local ctx = m.ctx
	ctx.mouth = mouthCF
	ctx.top = (headCF * CFrame.new(0, headExt.Y + 0.2, 0)).Position
	ctx.center = bodyCF
	ctx.ground = root.Position
	ctx.front = base.LookVector
	ctx.right = base.RightVector
	ctx.ext = bodyExt
	ctx.color = m.body.part.Color
end

local function candyStep(m: Monster, P: Pose, t: number)
	local candy = m.borrowed.candy
	if not candy then
		return
	end
	local a = m.action
	if not a or a.t >= Reactions.CHOMP then
		giveBack(m, "candy")
		return
	end
	local mouthPos = m.ctx.mouth.Position
	local root = CFrame.new(m.pos) * CFrame.Angles(0, m.yaw, 0)
	local start = (root * CFrame.new(0.4, m.top + 0.6, -3.2)).Position
	local k = P.candyK
	local ease = 1 - (1 - k) * (1 - k)
	local pos = start:Lerp(mouthPos, ease) + V(0, math.sin(k * math.pi) * 0.9, 0)
	local cf = CFrame.new(pos) * CFrame.Angles(0, m.yaw, t * 9)
	local sc = P.candy
	scaleTo(candy[1], V(0.8, 0.8, 0.8) * sc)
	push(candy[1].part, cf)
	for i = 2, 3 do
		local side = if i == 2 then -1 else 1
		scaleTo(candy[i], V(0.32, 0.55, 0.55) * sc)
		push(candy[i].part, cf * CFrame.new(side * 0.52 * sc, 0, 0) * CFrame.Angles(0, 0, side * 0.3))
	end
end

-- Off screen (draw = false) the monster still walks and finishes its action, but nothing is pushed.
local function update(m: Monster, dt: number, camPos: Vector3, draw: boolean, lite: boolean)
	m.t += dt
	local t = m.t
	local Q = m.Q
	Reactions.reset(Q)
	idleLayer(m, Q, t)
	walkLayer(m, Q, dt)
	local P = Q
	local a = m.action
	if a then
		P = m.P
		Reactions.copy(P, Q)
		local ctx = m.ctx
		local prevT = a.t
		a.t += dt
		local at = a.t
		if at < Reactions.CHEW then
			Reactions.prefix(at, P)
			ctx.prev, ctx.r = 0, 0
		else
			ctx.prev = math.max(0, prevT - Reactions.CHEW)
			ctx.r = at - Reactions.CHEW
			Reactions.play[a.flavor](ctx, ctx.r, P)
		end
		P.blink = false
		Reactions.blend(P, Q, math.max(1 - at / 0.12, smooth(a.dur - 0.3, a.dur, at)))
		if at >= a.dur then
			endAction(m)
		end
	end
	springs(m, P, dt)
	if not draw then
		return
	end
	blinkAndLook(m, P, t, dt, camPos)
	setLooks(m, P)
	apply(m, P, t, lite)
	candyStep(m, P, t)
end

-- Loop -----------------------------------------------------------------------------

local function advance(d: number)
	local started = os.clock()
	table.clear(parts)
	table.clear(cfs)
	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.zero
	for _, m in monsters do
		if not m.model:IsDescendantOf(game) then
			continue -- resting in a pool
		end
		local every = 0.03 -- previews in the interface
		local draw, lite = true, false
		if cam and m.model:IsDescendantOf(workspace) then
			local seen = Quality.interval(cam, m.pos, 6)
			draw = seen ~= nil
			every = seen or AWAY
			local dist = (m.pos - camPos).Magnitude
			lite = dist > 80
			if draw and (m.action or m.walk) then
				every = math.min(every, 0.06) -- a walking or eating monster must not step in jumps
			end
			local calm = not m.action and not m.walk and m.fidget == ""
			if calm and every < 0.03 and dist > 25 then
				every = 0.03
			elseif every == 0 and dist > 15 then
				every = 0.02 -- beyond arm's reach, animating every other frame reads the same
			end
		end
		m.wait += d
		if m.wait >= every then
			update(m, m.wait, camPos, draw, lite)
			m.wait = 0
		end
	end
	local fxStart = os.clock()
	Fx.step(d, parts, cfs)
	local moveStart = os.clock()
	if #parts > 0 then
		-- Nobody listens to CFrame changes of these anchored, client-only parts.
		workspace:BulkMoveTo(parts, cfs, bulkMode)
	end
	local done = os.clock()
	fxSum += (moveStart - fxStart) * 1000
	moveSum += (done - moveStart) * 1000
	lastCost = (done - started) * 1000
	costSum += lastCost
	costFrames += 1
end

local function frame(dt: number)
	local d = math.min(dt, 0.1) * timeScale
	if d > 0 then
		advance(d)
	end
end

local function ensureLoop()
	if not connection then
		connection = RunService.PreRender:Connect(frame)
	end
end

-- Public API -------------------------------------------------------------------------

local Monsters = {}

Monsters.species = Species.list
Monsters.flavors = Flavors.list

function Monsters.create(speciesId: string, parent: Instance?, cframe: CFrame?): Handle
	local sp = speciesById[speciesId]
	assert(sp, "Unknown monster species: " .. tostring(speciesId))
	local m = build(sp)
	local cf = cframe or CFrame.identity
	m.pos = cf.Position
	m.yaw = yawOf(cf)
	table.clear(parts)
	table.clear(cfs)
	update(m, 0, cf.Position + cf.LookVector * 20, true, false)
	for i, p in parts do
		p.CFrame = cfs[i]
	end
	table.clear(parts)
	table.clear(cfs)
	m.model.Parent = parent or workspace

	local handle = {} :: any
	local function arg(a: any, b: any): any
		if a == handle then
			return b
		end
		return a
	end
	handle.model = m.model
	handle.species = sp.id
	function handle.walkTo(a: any, b: any): number
		local target: CFrame = arg(a, b)
		if not m.alive then
			return 0
		end
		endAction(m)
		m.fidget = ""
		local to = target.Position
		m.walk = { to = to, yaw = yawOf(target), phase = 0 }
		local flat = V(to.X - m.pos.X, 0, to.Z - m.pos.Z)
		return flat.Magnitude / WALK_SPEED + 0.3
	end
	function handle.eat(a: any, b: any): number
		local flavorId: string = arg(a, b)
		local f = Flavors.byId[flavorId]
		if not m.alive then
			return 0
		elseif not f then
			warn("[Monsters] unknown flavor: " .. tostring(flavorId))
			return 0
		end
		endAction(m)
		m.walk = nil
		m.fidget = ""
		m.action = { flavor = f.id, t = 0, dur = f.duration, candy = hex(f.candy) }
		borrow(m, "candy", hex(f.candy))
		for _, kind in Reactions.needs[f.id] do
			borrow(m, kind, Reactions.lights[f.id])
		end
		return f.duration
	end
	function handle.idle()
		endAction(m)
		m.walk = nil
	end
	function handle.destroy()
		if not m.alive then
			return
		end
		m.alive = false
		endAction(m)
		local i = table.find(monsters, m)
		if i then
			table.remove(monsters, i)
		end
		m.model:Destroy()
	end
	m.handle = handle
	m.wait = #monsters % 2 * 0.015 -- half of them in odd frames
	table.insert(monsters, m)
	ensureLoop()
	return handle :: Handle
end

-- A monster jumps once for joy (the idle "hop"). Does nothing while it walks or eats.
function Monsters.hop(model: Instance)
	for _, m in monsters do
		if m.model == model and m.alive and not m.walk and not m.action then
			m.fidget = "hop"
			m.fidgetAt = m.t
			m.fidgetSide = 1
			return
		end
	end
end

-- 0 freezes every monster and effect (handy for previews), 1 is normal speed.
function Monsters.setTimeScale(s: number)
	timeScale = math.max(0, s)
	Fx.setTimeScale(timeScale)
end

-- Advances every monster and effect by dt seconds, even while frozen. For previews and tests.
function Monsters.step(dt: number)
	advance(math.clamp(dt, 0, 0.1))
end

function Monsters.stats(): { [string]: number }
	local count = 0
	for _, m in monsters do
		for _, d in m.model:GetChildren() do
			if d:IsA("BasePart") then
				count += 1
			end
		end
	end
	local n = math.max(costFrames, 1)
	local result = {
		monsters = #monsters,
		parts = count,
		effects = Fx.count(),
		lastMs = lastCost,
		avgMs = costSum / n,
		fxMs = fxSum / n,
		moveMs = moveSum / n,
		frames = costFrames,
	}
	costSum, costFrames, fxSum, moveSum = 0, 0, 0, 0
	return result
end

return Monsters
