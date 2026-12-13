--!strict
-- Visual effects built from pooled parts. Every effect is a Loop task that gives its parts back when finished or cancelled.
local Players = game:GetService("Players")
local Loop = require(script.Parent.Loop)
local Parts = require(script.Parent.Parts)

local Effects = {}
local GRAVITY = Vector3.new(0, -46, 0)
local rng = Random.new()

local function ease(t: number): number
	return 1 - (1 - t) ^ 3
end

-- Where coins fly to: the local player's chest, or a point in front of the camera when there is no character.
function Effects.playerPoint(): Vector3
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position + Vector3.new(0, 1.5, 0)
	end
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position + camera.CFrame.LookVector * 12 else Vector3.zero
end

function Effects.confetti(origin: Vector3, count: number, power: number, colors: { Color3 }, scale: number?)
	local size = scale or 1
	local items = {}
	for _ = 1, count do
		local part = Parts.acquire("block")
		if not part then
			break
		end
		part.Material = Enum.Material.SmoothPlastic
		part.Color = colors[rng:NextInteger(1, #colors)]
		part.Size = Vector3.new(0.8, 0.1, 0.5) * size
		local angle = rng:NextNumber(0, math.pi * 2)
		local lift = rng:NextNumber(0.55, 1)
		local speed = power * rng:NextNumber(0.45, 1)
		table.insert(items, {
			part = part,
			pos = origin,
			vel = Vector3.new(math.cos(angle) * (1 - lift * 0.5), lift * 1.4, math.sin(angle) * (1 - lift * 0.5))
				* speed,
			axis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit,
			spin = rng:NextNumber(5, 14),
			life = rng:NextNumber(0.9, 1.5),
			size = part.Size,
		})
	end
	if #items == 0 then
		return
	end
	local age = 0
	local function release()
		for _, it in items do
			Parts.release("block", it.part)
		end
		table.clear(items)
	end
	Loop.add({
		step = function(dt)
			age += dt
			local moving, frames = {}, {}
			for i = #items, 1, -1 do
				local it = items[i]
				if age >= it.life then
					Parts.release("block", it.part)
					table.remove(items, i)
				else
					it.vel = (it.vel + GRAVITY * dt) * math.max(0, 1 - 1.4 * dt)
					it.pos += it.vel * dt
					table.insert(moving, it.part)
					table.insert(frames, CFrame.new(it.pos) * CFrame.fromAxisAngle(it.axis, age * it.spin))
					local left = (it.life - age) / (it.life * 0.3)
					if left < 1 then
						it.part.Size = it.size * math.max(left, 0.02)
					end
				end
			end
			if #moving > 0 then
				workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
			end
			return #items == 0
		end,
		cancel = release,
	})
end

-- Expanding flat ring (shockwave). delay lets one call stack several rings.
function Effects.ring(
	center: Vector3,
	radius0: number,
	radius1: number,
	duration: number,
	color: Color3,
	delay: number?
)
	local part = Parts.acquire("disc")
	if not part then
		return
	end
	part.Color = color
	part.Transparency = 1
	local age = -(delay or 0)
	local base = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2)
	Loop.add({
		step = function(dt)
			age += dt
			if age < 0 then
				return false
			end
			local u = math.min(age / duration, 1)
			local d = (radius0 + (radius1 - radius0) * ease(u)) * 2
			part.Size = Vector3.new(0.35, d, d)
			part.CFrame = base
			part.Transparency = 0.5 + 0.5 * u
			if u >= 1 then
				Parts.release("disc", part)
				return true
			end
			return false
		end,
		cancel = function()
			Parts.release("disc", part)
		end,
	})
end

-- Soft translucent ball that grows and fades; the two sizes are diameters.
function Effects.puff(center: Vector3, radius0: number, radius1: number, duration: number, color: Color3)
	local part = Parts.acquire("ball")
	if not part then
		return
	end
	part.Color = color
	part.CFrame = CFrame.new(center)
	local age = 0
	Loop.add({
		step = function(dt)
			age += dt
			local u = math.min(age / duration, 1)
			local d = radius0 + (radius1 - radius0) * ease(u)
			part.Size = Vector3.one * d
			part.Transparency = 0.7 + 0.3 * u
			if u >= 1 then
				Parts.release("ball", part)
				return true
			end
			return false
		end,
		cancel = function()
			Parts.release("ball", part)
		end,
	})
end

-- Coins arc from a point to the player. onArrive(n) is called for each coin that lands.
function Effects.coins(from: Vector3, count: number, onArrive: (number) -> ())
	local gold = Color3.fromHex("FFCA44")
	local coins = {}
	for i = 1, count do
		local part = Parts.acquire("disc")
		if not part then
			break
		end
		part.Color = gold
		part.Size = Vector3.new(0.25, 1.8, 1.8)
		part.CFrame = CFrame.new(from)
		table.insert(coins, {
			part = part,
			start = from + Vector3.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(0, 1.5), rng:NextNumber(-1.5, 1.5)),
			lift = rng:NextNumber(4, 9),
			delay = (i - 1) * 0.045,
			duration = rng:NextNumber(0.5, 0.75),
			spin = rng:NextNumber(8, 16),
			axis = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit,
		})
	end
	if #coins == 0 then
		return
	end
	local age, arrived = 0, 0
	local function release()
		for _, c in coins do
			Parts.release("disc", c.part)
		end
		table.clear(coins)
	end
	Loop.add({
		step = function(dt)
			age += dt
			local goal = Effects.playerPoint()
			local moving, frames = {}, {}
			for i = #coins, 1, -1 do
				local c = coins[i]
				local u = (age - c.delay) / c.duration
				if u >= 1 then
					Parts.release("disc", c.part)
					table.remove(coins, i)
					arrived += 1
					onArrive(arrived)
				elseif u >= 0 then
					local v = u * u * (3 - 2 * u) -- slow start, fast finish
					local mid = (c.start + goal) / 2 + Vector3.new(0, c.lift, 0)
					local a, b = c.start:Lerp(mid, v), mid:Lerp(goal, v)
					table.insert(moving, c.part)
					table.insert(frames, CFrame.new(a:Lerp(b, v)) * CFrame.fromAxisAngle(c.axis, age * c.spin))
				end
			end
			if #moving > 0 then
				workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
			end
			return #coins == 0
		end,
		cancel = release,
	})
end

-- Springy pop-in of a whole model around the centre of its base. The exact original CFrames and sizes are restored at
-- the end, on cancel and when a second pop starts on the same model.
local popping: { [Model]: () -> () } = {}

function Effects.pop(model: Model, duration: number)
	local previous = popping[model]
	if previous then
		previous()
	end
	local box, extent = model:GetBoundingBox()
	local pivot = box * CFrame.new(0, -extent.Y / 2, 0)
	local snaps = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(d.CFrame)
			table.insert(
				snaps,
				{ part = d, cf = d.CFrame, size = d.Size, offset = rel.Position, turn = rel - rel.Position }
			)
		end
	end
	local age, finished = 0, false
	local function restore()
		if finished then
			return
		end
		finished = true
		popping[model] = nil
		for _, s in snaps do
			s.part.Size = s.size
			s.part.CFrame = s.cf
		end
	end
	popping[model] = restore
	local function apply(scale: number)
		local moving, frames = {}, {}
		for _, s in snaps do
			s.part.Size = s.size * scale
			table.insert(moving, s.part)
			table.insert(frames, pivot * CFrame.new(s.offset * scale) * s.turn)
		end
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	apply(0.001)
	Loop.add({
		step = function(dt)
			if finished then
				return true
			end
			age += dt
			local u = age / duration
			if u >= 1 or not model:IsDescendantOf(game) then
				restore()
				return true
			end
			apply(math.max(1 - math.exp(-8 * u) * math.cos(14 * u), 0.001))
			return false
		end,
		cancel = restore,
	})
end

function Effects.isPopping(model: Model): boolean
	return popping[model] ~= nil
end

return Effects
