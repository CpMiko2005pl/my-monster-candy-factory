--!strict
-- Candy rain from a fixed pool: nothing is created after start.
local config = require(game:GetService("ReplicatedStorage").Shared.WorldConfig)
local Quality = require(script.Parent.Parent.Quality)
local V = Vector3.new
local POOL, PUFFS = 84, 10
local GRAVITY = 62
local rng = Random.new()

type Drop = {
	part: Part,
	pos: Vector3,
	vel: Vector3,
	spin: Vector3,
	turn: number,
	size: Vector3,
	ground: number,
	bounced: boolean,
	live: boolean,
}
type Puff = { part: Part, from: Vector3, vel: Vector3, age: number, size: number }

local Rain = {}
Rain.__index = Rain

function Rain.new(parent: Instance)
	local self = { parent = parent, drops = {} :: { Drop }, puffs = {} :: { Puff }, left = 0, wait = 0 }
	for i = 1, POOL do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = config.candies[i % #config.candies + 1]
		p.Shape = if i % 3 == 0 then Enum.PartType.Cylinder else Enum.PartType.Ball
		local size = if i % 3 == 0 then V(1, 2.1, 2.1) else Vector3.one * (1.3 + i % 4 * 0.2)
		self.drops[i] = {
			part = p,
			size = size,
			pos = Vector3.zero,
			vel = Vector3.zero,
			spin = rng:NextUnitVector(),
			turn = 0,
			ground = 0,
			bounced = false,
			live = false,
		}
	end
	for i = 1, PUFFS do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Shape = Enum.PartType.Ball
		p.Color = if i % 2 == 0 then config.color.rose else Color3.fromHex("C9F59A")
		self.puffs[i] = { part = p, from = Vector3.zero, vel = Vector3.zero, age = 9, size = 0 }
	end
	return setmetatable(self :: any, Rain)
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include

local function groundAt(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	if r < config.seatRadius then
		return config.seatHeight + 1
	elseif r <= config.flatRadius then
		return 0.9
	end
	groundParams.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(V(x, 60, z), V(0, -90, 0), groundParams)
	return if hit then hit.Position.Y + 0.6 else 0.9
end

function Rain.start(self: any, mouth: CFrame, seconds: number)
	self.left, self.wait, self.mouth = seconds, 0, mouth
	for i, puff in self.puffs do
		puff.age = -i * 0.07
		puff.from = mouth.Position
		puff.vel = (mouth.LookVector + V(0, 0.7, 0) + rng:NextUnitVector() * 0.4) * rng:NextNumber(18, 32)
		puff.size = rng:NextNumber(7, 13)
	end
end

local function launch(self: any, d: Drop, fountain: boolean)
	if fountain then
		local a, out = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(12, 44)
		d.pos = self.mouth.Position
		d.vel = V(math.cos(a) * out, rng:NextNumber(40, 66), math.sin(a) * out) + self.mouth.LookVector * 8
	else
		-- The rest falls around the camera, so every player stands in the rain.
		local focus = workspace.CurrentCamera.CFrame
		local a, r = rng:NextNumber(0, 2 * math.pi), math.sqrt(rng:NextNumber(0, 1)) * 46
		local middle = focus.Position + focus.LookVector * 26
		d.pos = V(
			middle.X + math.cos(a) * r,
			math.max(focus.Position.Y, 0) + rng:NextNumber(38, 62),
			middle.Z + math.sin(a) * r
		)
		d.vel = V(rng:NextNumber(-3, 3), rng:NextNumber(-30, -14), rng:NextNumber(-3, 3))
	end
	local land = if fountain then 1.6 else 0
	d.ground = groundAt(d.pos.X + d.vel.X * land, d.pos.Z + d.vel.Z * land)
	d.bounced, d.live, d.turn = false, true, 0
	d.part.Size = d.size * (if fountain then 1.7 else 1)
	d.part.Parent = self.parent
end

-- Returns false when everything has landed and the pool is parked.
function Rain.step(self: any, dt: number): boolean
	local busy = self.left > 0
	self.left -= dt
	self.wait -= dt
	local early = self.left > config.rainSeconds - 2.4
	local parts, frames = self.parts, self.frames
	if not parts then
		parts, frames = {}, {}
		self.parts, self.frames = parts, frames
	end
	table.clear(parts)
	table.clear(frames)
	local allowed = Quality.scale(#self.drops)
	for i, d in self.drops do
		if not d.live then
			if busy and self.wait <= 0 and i <= allowed then
				launch(self, d, early or i % 4 == 0)
				self.wait = (if early then 0.02 else 0.03) * (if Quality.level == 1 then 2 else 1)
			end
			continue
		end
		d.vel -= V(0, GRAVITY * dt, 0)
		d.pos += d.vel * dt
		d.turn += dt * 7
		if d.pos.Y < d.ground and d.vel.Y < 0 then
			if d.bounced then
				d.live = false
				d.part.Parent = nil
				continue
			end
			d.bounced = true
			d.pos = V(d.pos.X, d.ground, d.pos.Z)
			d.vel = V(d.vel.X * 0.4, 17, d.vel.Z * 0.4)
		end
		busy = true
		table.insert(parts, d.part)
		table.insert(frames, CFrame.new(d.pos) * CFrame.fromAxisAngle(d.spin, d.turn))
	end
	for _, puff in self.puffs do
		if puff.age > 1.5 then
			continue
		end
		busy = true
		puff.age += dt
		local k = math.clamp(puff.age / 1.5, 0, 1)
		if k >= 1 then
			puff.part.Parent = nil
		elseif k > 0 then
			puff.part.Size = Vector3.one * puff.size * (0.2 + 0.8 * math.sqrt(k))
			puff.part.Transparency = 0.1 + 0.9 * k * k
			puff.part.Position = puff.from + puff.vel * (1 - (1 - k) ^ 2)
			puff.part.Parent = self.parent
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return busy
end

return Rain
