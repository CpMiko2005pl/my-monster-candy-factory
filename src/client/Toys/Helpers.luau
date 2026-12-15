--!strict
-- Helper hugs (docs/ZABAWKI.md): the two helper monsters of the factory like being hugged. Walking up to one
-- or tapping it sends up hearts, it squeaks and the monsters in the queue cheer. No parts of its own.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Toys"):WaitForChild("Config"))
local Logic = require(shared.Toys:WaitForChild("Logic"))
local Effects = require(script.Parent.Effects)
local Juice = require(script.Parent.Parent.Juice)

local C = Config.helpers
local Helpers = {}
local pink = Color3.fromHex("FF6FB5")

function Helpers.build(ctx: any)
	local pivot: CFrame = ctx.pivot
	local item: Instance = ctx.item
	local handle = {}
	local spot = C.spots[2]
	handle.hintAt = pivot * Vector3.new(spot.x, 8.5, spot.z)
	local huggedAt = { -math.huge, -math.huge }

	local function hug(i: number, now: number)
		if now - huggedAt[i] < C.cooldown then
			return
		end
		huggedAt[i] = now
		local s = C.spots[i]
		local head = pivot * Vector3.new(s.x, 5.6, s.z)
		for k = 0, 2 do
			task.delay(k * 0.18, Juice.number, head + Vector3.new((k - 1) * 0.9, k * 0.4, 0), "♥", pink)
		end
		Effects.ring(pivot * Vector3.new(s.x, 0.5, s.z), 5, pink)
		Effects.confetti(head, 10)
		Effects.sound("pop", 0.8, 1.8)
		task.delay(0.15, Effects.sound, "pop", 0.6, 2.2)
		if ctx.plot then
			Juice.cheer(ctx.plot)
		end
	end

	local near = { false, false }
	local nextLook = 0
	function handle.step(_dt: number, now: number, root: BasePart?, _humanoid: Humanoid?)
		if not ctx.own or now < nextLook then
			return
		end
		nextLook = now + 0.2
		local here = root and pivot:PointToObjectSpace(root.Position)
		for i, s in C.spots do
			local close = here ~= nil and Logic.flat(here.X, here.Z, s.x, s.z) <= C.touch and here.Y < 10
			if close and not near[i] then
				hug(i, now)
			end
			near[i] = close
		end
	end

	if ctx.own then
		-- the helper statues belong to the factory model; our raycast includes them
		function handle.targets(): { Instance }
			return { item }
		end
		function handle.tap(_part: BasePart, at: Vector3, root: BasePart?)
			local here = pivot:PointToObjectSpace(at)
			local i = if here.X < 0 then 1 else 2
			local s = C.spots[i]
			local me = root and pivot:PointToObjectSpace(root.Position)
			if not me or Logic.flat(me.X, me.Z, s.x, s.z) > C.reach then
				return
			end
			hug(i, os.clock())
		end
	end

	function handle.destroy() end
	return handle
end

return Helpers
