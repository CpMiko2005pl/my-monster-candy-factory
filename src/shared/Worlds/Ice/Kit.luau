--!strict
-- Plain parts for the ice world. A pen draws in the frame it was given, so a prop is written once and placed anywhere.
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local hex = Color3.fromHex
local quarter = math.pi / 2
local axes = { x = CFrame.identity, y = A(0, 0, quarter), z = A(0, quarter, 0) }
export type Pen = {
	at: (frame: CFrame) -> Pen,
	block: (name: string, pos: Vector3, size: Vector3, color: Color3, turn: CFrame?) -> Part,
	ball: (name: string, pos: Vector3, diameter: number, color: Color3) -> Part,
	blob: (name: string, pos: Vector3, size: Vector3, color: Color3, turn: CFrame?) -> Part,
	disc: (
		name: string,
		pos: Vector3,
		height: number,
		diameter: number,
		color: Color3,
		axis: string?,
		turn: CFrame?
	) -> Part,
}
local Kit = {}

Kit.color = table.freeze({
	snow = hex("F4FBFF"),
	shade = hex("CFE9FA"),
	ice = hex("8FE3FF"),
	deep = hex("4C9BE8"),
	night = hex("22306B"),
	coral = hex("FF6B5E"),
	amber = hex("FFC560"),
	berry = hex("F0508C"),
	orange = hex("FF9A3D"),
	wood = hex("B0703F"),
	bark = hex("7A4A30"),
	cocoa = hex("7B4430"),
	pine = hex("2FA58E"),
	mint = hex("5CF2B0"),
	lilac = hex("A98BFF"),
	gold = hex("FFCA44"),
})
local c = Kit.color

local function make(parent: Instance, name: string, cf: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.CFrame = cf
	p.Parent = parent
	return p
end

function Kit.pen(parent: Instance, origin: CFrame): Pen
	local pen = {} :: any
	function pen.at(frame: CFrame): Pen
		return Kit.pen(parent, origin * frame)
	end
	function pen.block(name: string, pos: Vector3, size: Vector3, color: Color3, turn: CFrame?): Part
		return make(parent, name, origin * CF(pos) * (turn or CFrame.identity), size, color)
	end
	function pen.ball(name: string, pos: Vector3, diameter: number, color: Color3): Part
		local p = make(parent, name, origin * CF(pos), V(diameter, diameter, diameter), color)
		p.Shape = Enum.PartType.Ball
		return p
	end
	function pen.blob(name: string, pos: Vector3, size: Vector3, color: Color3, turn: CFrame?): Part
		local p = make(parent, name, origin * CF(pos) * (turn or CFrame.identity), size, color)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	function pen.disc(
		name: string,
		pos: Vector3,
		height: number,
		diameter: number,
		color: Color3,
		axis: string?,
		turn: CFrame?
	): Part
		local cf = origin * CF(pos) * (turn or CFrame.identity) * axes[axis or "y"]
		local p = make(parent, name, cf, V(height, diameter, diameter), color)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	return pen
end

function Kit.glow(p: Part): Part
	p.Material = Enum.Material.Neon
	return p
end

function Kit.clear(p: Part, transparency: number): Part
	p.Transparency = transparency
	return p
end

function Kit.solid(p: Part): Part
	p.CanCollide = true
	p.CanQuery = true
	return p
end

function Kit.shadow(p: Part): Part
	p.CastShadow = true
	return p
end

function Kit.motion(p: Part, kind: string): Part
	p:SetAttribute("FactoryMotion", kind)
	return p
end

-- Two eyes with pupils looking along +Z. `gap` is the distance between them.
function Kit.eyes(pen: Pen, pos: Vector3, gap: number, size: number, dark: Color3?)
	for _, side in { -1, 1 } do
		pen.ball("Eye", pos + V(side * gap / 2, 0, 0), size, c.snow)
		pen.ball("Pupil", pos + V(side * gap / 2, 0, size * 0.3), size * 0.58, dark or c.night)
	end
end

-- Cupcake pine: three wide layers, snow on every second one. 5 parts.
function Kit.pine(pen: Pen, height: number, color: Color3)
	Kit.shadow(pen.disc("Trunk", V(0, height * 0.1, 0), height * 0.22, height * 0.11, c.bark))
	for i, width in { 0.62, 0.48, 0.32 } do
		local y = height * (0.12 + i * 0.22)
		Kit.shadow(pen.blob("Needles", V(0, y, 0), V(width, 0.42, width) * height, color))
	end
	pen.blob("Cap", V(0, height * 0.93, 0), V(0.22, 0.22, 0.22) * height, c.snow)
end

-- Leaning ice crystals, the tall one in the middle. `count` parts.
function Kit.crystals(pen: Pen, height: number, count: number, color: Color3)
	for i = 1, count do
		local a = i * 2.4
		local tall = if i == 1 then height else height * (0.72 - 0.1 * (i % 3))
		local lean = if i == 1 then A(0.06, 0, 0.05) else A(math.cos(a) * 0.45, 0, -math.sin(a) * 0.45)
		local far = if i == 1 then 0 else height * 0.2
		local p = pen.block(
			"Crystal",
			V(math.sin(a) * far, tall * 0.36, math.cos(a) * far),
			V(height * 0.17, tall, height * 0.17),
			if i % 2 == 1 then color else color:Lerp(c.snow, 0.5),
			lean * A(0, i, 0)
		)
		p.Reflectance = 0.12
	end
end

-- A giant ice lolly stuck in the snow. 4 parts.
function Kit.popsicle(pen: Pen, height: number, color: Color3, bite: Color3)
	local w = height * 0.42
	pen.block("Stick", V(0, height * 0.14, 0), V(w * 0.26, height * 0.34, w * 0.18), c.amber:Lerp(c.wood, 0.4))
	Kit.shadow(pen.block("Lolly", V(0, height * 0.52, 0), V(w, height * 0.5, w * 0.42), color))
	pen.disc("Round", V(0, height * 0.77, 0), w * 0.42, w, color, "z")
	pen.block("Dip", V(0, height * 0.42, 0), V(w * 1.04, height * 0.13, w * 0.46), bite)
end

-- Snow hut with a warm door towards +Z. 5 parts.
function Kit.igloo(pen: Pen, width: number)
	Kit.shadow(pen.blob("Dome", V(0, 0, 0), V(width, width * 1.05, width), c.snow))
	pen.disc("Seam", V(0, width * 0.2, 0), width * 0.03, width * 0.945, c.shade)
	pen.disc("Tunnel", V(0, width * 0.09, width * 0.44), width * 0.3, width * 0.46, c.shade, "z")
	Kit.glow(pen.disc("Door", V(0, width * 0.09, width * 0.6), width * 0.02, width * 0.32, c.amber, "z"))
	pen.blob("Cap", V(0, width * 0.51, 0), V(0.4, 0.1, 0.4) * width, c.ice)
end

-- Fat little penguin looking along +Z. 7 parts.
function Kit.penguin(pen: Pen, height: number, coat: Color3)
	local h = height
	Kit.shadow(pen.blob("Coat", V(0, 0.45, 0) * h, V(0.72, 0.95, 0.66) * h, coat))
	pen.blob("Belly", V(0, 0.45, 0.1) * h, V(0.58, 0.82, 0.54) * h, c.snow)
	pen.blob("Beak", V(0, 0.58, 0.38) * h, V(0.2, 0.1, 0.22) * h, c.orange)
	for _, side in { -1, 1 } do
		pen.ball("Pupil", V(side * 0.12, 0.7, 0.27) * h, 0.12 * h, c.night)
		pen.blob("Foot", V(side * 0.18, 0.02, 0.16) * h, V(0.24, 0.1, 0.34) * h, c.orange)
	end
end

-- Northern lights: a soft ribbon between two points, always turned to the camera. 2 tiny parts and 2 beams.
function Kit.aurora(
	pen: Pen,
	from: Vector3,
	to: Vector3,
	height: number,
	bend: number,
	first: Color3,
	last: Color3,
	faint: number?
)
	local ends = {}
	for i, pos in { from, to } do
		local knot = Kit.clear(pen.block("Knot", pos, V(0.2, 0.2, 0.2), first), 1)
		for layer = 1, 2 do
			local a = Instance.new("Attachment")
			a.Position = V(0, (layer - 1) * height * 0.55, 0)
			a.Parent = knot
			ends[(layer - 1) * 2 + i] = a
		end
	end
	local side = CF(V(), to - from)
	for layer = 1, 2 do
		local a, b = ends[layer * 2 - 1], ends[layer * 2]
		-- The curve leaves one end towards the other and swings up or down on the way.
		a.CFrame = CF(a.Position) * side.Rotation * A(bend, quarter, 0)
		b.CFrame = CF(b.Position) * side.Rotation * A(bend, quarter, 0)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.CurveSize0 = (to - from).Magnitude * 0.4
		beam.CurveSize1 = beam.CurveSize0
		beam.FaceCamera = true
		beam.Segments = 24
		beam.LightEmission = 0.9
		beam.LightInfluence = 0
		beam.Width0 = height * (if layer == 1 then 0.5 else 0.8)
		beam.Width1 = beam.Width0 * 0.8
		beam.Color = ColorSequence.new(first, last)
		local low = (if layer == 1 then 0.35 else 0.72) + (faint or 0)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, low),
			NumberSequenceKeypoint.new(0.5, low + 0.12),
			NumberSequenceKeypoint.new(0.8, low),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = a.Parent
	end
end

-- Lantern frozen in a block of ice. 4 parts and one light.
function Kit.lantern(pen: Pen, height: number, color: Color3)
	pen.blob("Drift", V(0, 0.1, 0) * height, V(0.8, 0.36, 0.8) * height, c.snow)
	Kit.shadow(pen.block("Post", V(0, 0.4, 0) * height, V(0.14, 0.8, 0.14) * height, c.night))
	local lamp = Kit.glow(pen.ball("Lamp", V(0, 0.9, 0) * height, 0.34 * height, color))
	pen.blob("Cap", V(0, 1.09, 0) * height, V(0.42, 0.2, 0.42) * height, c.snow)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = height * 2.6
	light.Brightness = 0.7
	light.Parent = lamp
end

return Kit
