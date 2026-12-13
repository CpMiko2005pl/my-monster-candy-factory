--!strict
-- The Great Glutton: builds the giant from simple blobs and poses it. No game logic here.
local config = require(game:GetService("ReplicatedStorage").Shared.WorldConfig)
local c, candies, S = config.color, config.candies, config.gluttonScale
local V, A = Vector3.new, CFrame.Angles
local rad, sin = math.rad, math.sin
local one = Vector3.one

type Piece = { part: Part, offset: CFrame, size: Vector3 }
type Joint = { pieces: { Piece }, scale: Vector3 }
export type Pose = {
	yaw: number, -- radians
	level: number, -- belly fill, 0..1
	mouth: number, -- 0 closed, 1 wide open
	puff: number, -- 0..1, holding a burp in
	lids: number, -- 0 eyes open, 1 closed
	lean: number, -- radians, head tilted back
	look: Vector3?, -- world point the pupils follow
	time: number,
}

local Glutton = {}
Glutton.__index = Glutton

local skin, skinDark, skinLight = c.purple, Color3.fromHex("7B43CF"), Color3.fromHex("B58BFF")
local bellyAt, bellyFront = V(0, 14.6, -8), V(16.4, 13.2, 13.4)
local neck = V(0, 27, 0)
local mouthAt = V(0, 4.2, -8)
local eyes = { { at = V(-6.3, 12.6, -10), size = 10.6 }, { at = V(6.2, 13, -10), size = 8.6 } }

local function joint(): Joint
	return { pieces = {}, scale = one }
end

local function build(self: any)
	local model = Instance.new("Model")
	model.Name = "Glutton"
	self.model = model

	local function add(to: Joint, offset: CFrame, size: Vector3, color: Color3, shape: ("Ball" | "Cylinder")?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = size * S
		if shape then
			p.Shape = (Enum.PartType :: any)[shape]
		else
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = model
		table.insert(to.pieces, { part = p, offset = offset, size = size })
		return p
	end
	local function ball(to: Joint, x: number, y: number, z: number, d: number, color: Color3): Part
		return add(to, CFrame.new(x, y, z), one * d, color, "Ball")
	end
	local function blob(
		to: Joint,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		color: Color3,
		turn: CFrame?
	): Part
		return add(to, CFrame.new(x, y, z) * (turn or CFrame.identity), V(sx, sy, sz), color)
	end
	local function disc(to: Joint, at: CFrame, d: number, h: number, color: Color3): Part
		return add(to, at * A(0, 0, math.pi / 2), V(h, d, d), color, "Cylinder")
	end

	local body = joint()
	self.body = body
	blob(body, 0, 15, 0, 37, 33, 32, skin).CastShadow = true
	for _, spot in { { -14, 22, 8, 7 }, { 13, 24, 8, 8 }, { 6, 25, 11, 6 }, { -5, 18, 15, 8 }, { 12, 12, 11, 6 } } do
		blob(body, spot[1], spot[2], spot[3], spot[4], spot[4], spot[4], skinDark)
	end
	blob(body, 0, 4, 16, 9, 8, 14, skinDark, A(rad(-25), 0, 0))
	for _, side in { -1, 1 } do
		blob(body, side * 17, 5.5, -11, 11, 11, 19, skin, A(0, rad(-side * 14), 0)).CastShadow = true
		local foot = CFrame.new(side * 19.5, 6.8, -20) * A(0, rad(-side * 14), 0)
		add(body, foot, V(11, 13, 5.5), skin)
		add(body, foot * CFrame.new(0, -1.4, -2.1), V(6, 5.6, 2.2), c.pink)
		for toe = -1, 1 do
			add(body, foot * CFrame.new(toe * 3, 3.7 - math.abs(toe) * 1.1, -2), V(2.4, 2.6, 2), c.pink)
		end
	end

	-- Belly: a gumball machine. Dark back wall, candies on it, glass in front, biscuit rim.
	local belly = joint()
	self.belly = belly
	local wall = bellyFront - one * 3.4
	blob(belly, 0, 0, 0, wall.X * 2, wall.Y * 2, wall.Z * 2, c.navy)
	local glass = blob(belly, 0, 0, 0, bellyFront.X * 2, bellyFront.Y * 2, bellyFront.Z * 2, Color3.fromHex("E9DBFF"))
	glass.Transparency = 0.8
	glass.Reflectance = 0.08
	blob(belly, -7, 7.4, -10.6, 5.5, 2.4, 1, Color3.new(1, 1, 1), A(rad(35), rad(28), rad(28))).Transparency = 0.35
	local function insideBody(p: Vector3): boolean
		local q = (p + bellyAt - V(0, 15, 0)) / V(18.5, 16.5, 16)
		return q.Magnitude < 1
	end
	local function onGlass(u: number, t: number, k: number): Vector3
		return V(sin(u) * math.cos(t), sin(u) * sin(t), -math.cos(u)) * bellyFront * k
	end
	for i = 1, 26 do
		local t, u = i * 2 * math.pi / 26, 0.5
		while u < 1.6 and not insideBody(onGlass(u, t, 1)) do
			u += 0.04
		end
		local p = onGlass(u, t, 1)
		add(belly, CFrame.new(p) * A(0, 0, t), V(2.2, 4.3, 2.6), if i % 2 == 0 then c.cream else c.gold)
	end

	local spots: { Vector3 } = {}
	local golden = math.pi * (3 - math.sqrt(5))
	for i = 0, 219 do
		local u = math.acos(1 - 2 * (i + 0.5) / 220)
		local p = onGlass(u, i * golden, 0.875)
		if u < 1.35 and not insideBody(p * 1.04) then
			table.insert(spots, p)
		end
	end
	table.sort(spots, function(a, b)
		return a.Y < b.Y
	end)
	self.candies = {}
	local rng = Random.new(7)
	for i, p in spots do
		local sweet = joint()
		local part = ball(sweet, 0, 0, 0, 3.5 + (i * 7 % 5) * 0.16, candies[rng:NextInteger(1, #candies)])
		part.Transparency = 1
		table.insert(self.candies, { joint = sweet, at = CFrame.new(p), grown = 0 })
	end

	local head = joint()
	self.head = head
	blob(head, 0, 10, -1, 31, 24, 25, skin).CastShadow = true
	blob(head, 0, 15.5, 8, 8, 8, 8, skinDark)
	for _, side in { -1, 1 } do
		blob(head, side * 14.5, 18.5, 0, 7, 11, 5, skin, A(0, 0, rad(-side * 32)))
		blob(head, side * 14.6, 18.4, -1.6, 4, 7.5, 3, c.pink, A(0, 0, rad(-side * 32)))
	end
	-- Upside-down ice cream for a hat.
	local hat = CFrame.new(2.5, 20.5, 0) * A(0, 0, rad(-13))
	add(head, hat * CFrame.new(0, 1.2, 0), V(16, 9, 15), c.mint).CastShadow = true
	for i = 1, 9 do
		local t, long = i * 0.7, 4 + (i * 3 % 4)
		add(head, hat * CFrame.new(7 * sin(t), 0.4 - long / 2, 6.6 * math.cos(t)), V(3.4, long + 2, 3), c.mint)
	end
	for i = 0, 6 do
		local shade = if i % 2 == 0 then c.cookie else c.waffle
		disc(head, hat * CFrame.new(0, 5.6 + i * 1.75, 0), 11 - i * 1.5, 1.8, shade)
	end

	self.cheeks = joint()
	for _, side in { -1, 1 } do
		blob(self.cheeks, side * 11.2, 5, -7.4, 6.5, 4.6, 4.4, Color3.fromHex("D97BEA"))
	end

	self.mouth = joint()
	blob(self.mouth, 0, 0, 0, 17, 9, 12, c.navy)
	blob(self.mouth, 0.8, -2, -1.9, 9, 4.4, 8.6, c.pink)
	self.lip = joint()
	blob(self.lip, 0, 2.5, 0, 16, 5, 13.6, skin)
	self.teeth = joint()
	for _, side in { -1, 1 } do
		blob(self.teeth, side * 2.4, 0, 0, 2.8, 3, 1.6, c.cream)
	end

	self.eyes = {}
	for i, eye in eyes do
		local e = { at = eye.at, size = eye.size, white = joint(), lid = joint(), pupil = joint(), brow = joint() }
		ball(e.lid, 0, 0, 0, eye.size * 0.98, skinLight)
		blob(e.white, 0, 0, 0, eye.size, eye.size, eye.size, Color3.new(1, 1, 1))
		blob(e.pupil, 0, 0, 0, eye.size * 0.56, eye.size * 0.56, eye.size * 0.2, c.navy)
		local shine = blob(
			e.pupil,
			-eye.size * 0.1,
			eye.size * 0.12,
			-eye.size * 0.09,
			eye.size * 0.2,
			eye.size * 0.2,
			0.5,
			Color3.new(1, 1, 1)
		)
		shine.Material = Enum.Material.Neon
		blob(e.brow, 0, 0, 0, eye.size * 0.8, 1.7, 1.8, c.navy)
		self.eyes[i] = e
	end

	self.arms = {}
	for _, side in { -1, 1 } do
		local arm = joint()
		blob(arm, 0, -5.5, 0, 8, 17, 8, skin)
		ball(arm, 0, -13.5, -0.5, 8.6, skinLight)
		self.arms[side] = arm
	end
	-- The right hand holds a lollipop like a sceptre.
	local grip = CFrame.new(0, -14, -2) * A(rad(-90), 0, 0)
	disc(self.arms[1], grip * CFrame.new(0, 5, 0), 1.3, 21, c.cream)
	local face = grip * CFrame.new(0, 18, 0) * A(math.pi / 2, 0, 0)
	for i, d in { 13, 9.8, 6.4, 3 } do
		disc(self.arms[1], face, d, 1.7 + i * 0.25, if i % 2 == 1 then c.pink else c.cream)
	end
end

function Glutton.new(parent: Instance)
	local self = setmetatable({ parts = {} :: { BasePart }, frames = {} :: { CFrame } } :: any, Glutton)
	build(self)
	self:pose({ yaw = 0, level = 0, mouth = 0, puff = 0, lids = 0, lean = 0, look = nil, time = 0 })
	self.model.Parent = parent
	return self
end

function Glutton.place(self: any, j: Joint, at: CFrame, scale: Vector3?)
	local k = scale or j.scale
	local resize = not k:FuzzyEq(j.scale, 1e-3)
	for _, piece in j.pieces do
		if resize then
			-- Discs lie on their side, only blobs stretch per axis.
			piece.part.Size = piece.size * k * S
		end
		self.count += 1
		self.parts[self.count] = piece.part
		self.frames[self.count] = at * CFrame.new(piece.offset.Position * k * S) * piece.offset.Rotation
	end
	if resize then
		j.scale = k
	end
end

local function at(p: Vector3): CFrame
	return CFrame.new(p * S)
end

function Glutton.pose(self: any, pose: Pose)
	self.count = 0
	local level, t = pose.level, pose.time
	local breath = sin(t * 1.5)
	local root = CFrame.new(0, config.seatHeight + 0.3, 0) * A(0, pose.yaw, 0)

	local swell = 1 + 0.012 * breath + 0.04 * pose.puff
	self:place(self.body, root, V(swell, 1 + 0.008 * breath, swell))

	local big = 0.9 + 0.2 * level + 0.016 * breath + 0.1 * pose.puff
	local belly = root * at(bellyAt + V(0, 2 * (big - 1), -0.3 * breath - 3 * (big - 0.9)))
	self:place(self.belly, belly, one * big)
	local n = #self.candies
	for i, sweet in self.candies do
		local grown = math.clamp((level * (n + 6) - i) / 6, 0, 1)
		if grown ~= sweet.grown then
			sweet.grown = grown
			sweet.joint.pieces[1].part.Transparency = if grown > 0 then 0 else 1
		end
		if grown > 0 then
			local wobble = V(0, 0.12 * sin(t * 2 + i), 0)
			self:place(sweet.joint, belly * at(sweet.at.Position * big + wobble), one * math.max(grown, 0.05) * big)
		end
	end

	local shake = if pose.mouth > 1 or pose.puff > 0 then sin(t * 55) * 0.25 else 0
	local head = root * at(neck + V(shake, 0.5 * breath + 1.6 * level, 0)) * A(pose.lean, 0, 0.035 * sin(t * 0.7))
	self:place(self.head, head)
	self:place(self.cheeks, head * at(V(0, 0, -pose.puff)), one * (1 + 0.75 * pose.puff + 0.12 * level))
	local open = pose.mouth
	local mouth = head * at(mouthAt)
	self:place(self.mouth, mouth, V(0.72 + 0.28 * math.min(open, 1), 0.2 + 0.8 * open, 1))
	local half = 4.5 * (0.2 + 0.8 * open)
	self:place(self.lip, mouth * at(V(0, half * 0.3, 0)))
	self:place(self.teeth, mouth * at(V(0, half * 0.3 - 0.2, -5.9)), V(1, math.min(0.4 + 0.5 * open, 1), 1))

	local shut = math.max(1 - pose.lids, 0.04)
	for i, e in self.eyes do
		local side = if i == 1 then -1 else 1
		local center = head * at(e.at)
		self:place(e.lid, center)
		self:place(e.white, center, V(1, shut, 1))
		local aim = V(0, 0, -1)
		if pose.look then
			aim = (center:PointToObjectSpace(pose.look)).Unit
			aim = V(math.clamp(aim.X, -0.42, 0.42), math.clamp(aim.Y, -0.45, 0.35), -1).Unit
		end
		local radius = e.size * 0.44
		self:place(
			e.pupil,
			center * at(V(aim.X, aim.Y * shut, aim.Z) * radius) * CFrame.lookAt(Vector3.zero, aim),
			V(1, shut, 1)
		)
		-- Hungry: sad brows. Full: raised and happy.
		local tilt = math.rad(22 - 20 * level) * side
		self:place(e.brow, center * at(V(0, e.size * 0.5 + 0.2 + level, -1.8)) * A(0, 0, -tilt))
	end

	local rub = 1.2 * sin(t * 1.1)
	self:place(
		self.arms[-1],
		root * at(V(-16, 26, -5)) * A(rad(52 + 3 * rub + 5 * level), rad(-30 - 2 * rub), rad(-18))
	)
	self:place(self.arms[1], root * at(V(17, 26, -3)) * A(rad(68 + 4 * breath), rad(-12), rad(30 + 3 * sin(t * 0.8))))

	for i = self.count + 1, #self.parts do
		self.parts[i], self.frames[i] = nil, nil
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	self.mouthFrame = mouth * at(V(0, 0, -7))
end

return Glutton
