--!strict
-- Slide from the upper floor (docs/ZABAWKI.md): a trampoline by the coin pile throws the player onto the deck,
-- then a winding chute brings them down onto the pile. Only the local character rides; it is ours to move,
-- so the others see it through normal character replication. Just for fun, the server is not involved.
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Toys"):WaitForChild("Config"))
local Logic = require(shared.Toys:WaitForChild("Logic"))
local Parts = require(script.Parent.Parts)
local Effects = require(script.Parent.Effects)

local C = Config.slide
local Slide = {}

local function point(v: Vector3): Logic.Point
	return { x = v.X, y = v.Y, z = v.Z }
end

local function vector(p: Logic.Point): Vector3
	return Vector3.new(p.x, p.y, p.z)
end

local riding = false

function Slide.riding(): boolean
	return riding
end

-- ctx: folder, pivot, colors, own (full detail on the player's own plot).
function Slide.build(ctx: any)
	local folder: Folder, pivot: CFrame, colors: Parts.Colors = ctx.folder, ctx.pivot, ctx.colors
	local up = pivot.UpVector
	local world = {}
	for _, p in C.path do
		table.insert(world, point(pivot * Vector3.new(p.x, p.y, p.z)))
	end
	local samples = Logic.sample(world, C.segments)
	for i = 1, #samples - 1 do
		local a, b = vector(samples[i]), vector(samples[i + 1])
		local along = (b - a).Unit
		-- overlap the pieces a little so the bends show no gaps
		local a2, b2 = a - along * 0.25, b + along * 0.25
		Parts.span(
			folder,
			"Chute",
			a2 - up * 0.2,
			b2 - up * 0.2,
			C.width,
			0.4,
			if i % 2 == 0 then colors.light else colors.stripe,
			up
		)
		if ctx.own then
			local side = along:Cross(up).Unit * (C.width / 2)
			for _, s in { -1, 1 } do
				Parts.span(
					folder,
					"Rail",
					a2 + side * s + up * 0.3,
					b2 + side * s + up * 0.3,
					0.32,
					0.7,
					colors.glow,
					up
				)
			end
		end
	end
	local top = C.path[1]
	Parts.block(
		folder,
		"Deck",
		pivot * CFrame.new(top.x, top.y - 0.45, top.z - 1.6),
		Vector3.new(C.width + 1.2, 0.5, 3.4),
		colors.shell
	)
	local prop = C.path[4]
	Parts.drum(folder, "Prop", pivot * Vector3.new(prop.x, prop.y / 2, prop.z), prop.y - 0.3, 0.9, colors.ink)
	local t = C.trampoline
	Parts.drum(folder, "Frame", pivot * Vector3.new(t.x, t.y + 0.45, t.z), 0.9, 5.2, colors.ink)
	local pad = Parts.drum(folder, "Bounce", pivot * Vector3.new(t.x, t.y + 0.95, t.z), 0.2, 4.4, colors.stripe, true)
	local padSize = pad.Size

	local handle = {}
	handle.hintAt = pivot * Vector3.new(t.x, t.y + 5, t.z)

	local function squash(k: number)
		pad.Size = Vector3.new(padSize.X, padSize.Y * (1 - 0.25 * k), padSize.Z * (1 - 0.25 * k))
	end

	-- Runs the whole ride. Returns when the character has landed or the ride was cut short.
	local function ride(root: BasePart, humanoid: Humanoid)
		riding = true
		local start = point(root.Position)
		local deck = point(vector(world[1]) + up * C.seat)
		local chute = {}
		for _, p in world do
			table.insert(chute, point(vector(p) + up * C.seat))
		end
		local clock = 0
		local landed = false
		local cheered = false
		local last = root.Position
		humanoid.Sit = true
		Effects.launch(pivot * Vector3.new(t.x, t.y + 1, t.z), colors.glow)
		local connection: RBXScriptConnection? = nil
		local function finish()
			if connection then
				connection:Disconnect()
				connection = nil
			end
			pad.Size = padSize
			if humanoid.Parent then
				humanoid.Sit = false
			end
			riding = false
		end
		connection = RunService.RenderStepped:Connect(function(dt)
			clock += dt
			if not root.Parent or humanoid.Health <= 0 or not folder.Parent then
				finish()
				return
			end
			local at: Logic.Point
			if clock < C.flight then
				squash(math.max(0, 1 - clock / 0.25))
				at = Logic.arc(start, deck, C.apex, clock / C.flight)
			else
				pad.Size = padSize
				if not cheered then
					cheered = true
					Effects.cheer(root, "wheee")
				end
				local k = (clock - C.flight) / C.ride
				at = Logic.curve(chute, Logic.glide(k))
				if k >= 1 then
					landed = true
				end
			end
			local pos = vector(at)
			local move = pos - last
			local flat = Vector3.new(move.X, 0, move.Z)
			local look = if flat.Magnitude > 0.01 then flat.Unit else root.CFrame.LookVector
			root.CFrame = CFrame.lookAt(pos, pos + look)
			root.AssemblyLinearVelocity = if dt > 0 then move / dt else Vector3.zero
			last = pos
			if landed then
				root.AssemblyLinearVelocity = look * 12 + Vector3.yAxis * 4
				Effects.land(pos - up * C.seat, colors)
				finish()
			end
		end)
		while riding do
			task.wait()
		end
	end

	local restUntil = 0
	function handle.step(_dt: number, now: number, root: BasePart?, humanoid: Humanoid?)
		if riding or not root or not humanoid or humanoid.Health <= 0 or now < restUntil then
			return
		end
		local here = pivot:PointToObjectSpace(root.Position)
		if Logic.flat(here.X, here.Z, t.x, t.z) <= C.radius and here.Y > t.y - 1 and here.Y < t.y + 6 then
			restUntil = math.huge
			task.spawn(function()
				ride(root, humanoid)
				restUntil = os.clock() + C.rest
			end)
		end
	end

	function handle.destroy() end
	return handle
end

return Slide
