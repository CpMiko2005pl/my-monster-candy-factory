--!strict
-- Tower bell (docs/ZABAWKI.md): a bell on the castle tower with a rope down to the ground. Tapping the bell or
-- the rope, or walking into the rope, rings it: the bell swings, rings and every monster on the plot dances.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Toys"):WaitForChild("Config"))
local Logic = require(shared.Toys:WaitForChild("Logic"))
local Parts = require(script.Parent.Parts)
local Effects = require(script.Parent.Effects)
local Juice = require(script.Parent.Parent.Juice)

local C = Config.bell
local Bell = {}
local gold = Color3.fromHex("FFCA44")
local RADIUS = 2.5 -- the castle tower of FactoryArt is a drum of diameter 5

function Bell.build(ctx: any)
	local folder: Folder, pivot: CFrame, colors: Parts.Colors = ctx.folder, ctx.pivot, ctx.colors
	local front = C.tower.z + RADIUS
	local hang = pivot * CFrame.new(C.tower.x, C.height, front + 0.9)
	Parts.block(
		folder,
		"Yoke",
		pivot * CFrame.new(C.tower.x, C.height + 0.2, front + 0.55),
		Vector3.new(2.8, 0.5, 1.5),
		colors.ink
	)
	local bell = Parts.ball(folder, "Bell", hang.Position, 2, gold)
	local lip = Parts.drum(folder, "Lip", hang.Position, 0.35, 2.3, gold)
	local clapper = Parts.ball(folder, "Clapper", hang.Position, 0.6, colors.ink)
	local ropeTop = hang * CFrame.new(0, -1.6, 0)
	local ropeEnd = pivot * Vector3.new(C.rope.x, 1.4, C.rope.z)
	Parts.span(folder, "Rope", ropeTop.Position, ropeEnd, 0.22, 0.22, colors.light, pivot.LookVector)
	Parts.ball(folder, "Handle", ropeEnd, 0.9, colors.stripe)

	local function swing(a: number)
		local tilt = hang * CFrame.Angles(a, 0, 0)
		bell.CFrame = tilt * CFrame.new(0, -0.9, 0)
		lip.CFrame = tilt * CFrame.new(0, -1.75, 0) * CFrame.Angles(0, 0, math.pi / 2)
		clapper.CFrame = hang * CFrame.Angles(-a * 0.4, 0, 0) * CFrame.new(0, -2.05, 0)
	end
	swing(0)

	local handle = {}
	handle.hintAt = pivot * Vector3.new(C.rope.x, 5, C.rope.z + 0.5)
	local rangAt = -math.huge

	local function ring(now: number)
		if now - rangAt < C.cooldown then
			return
		end
		rangAt = now
		local at = bell.Position
		Effects.cheer(at + Vector3.yAxis * 2.5, "ding", gold)
		Effects.confetti(at, 16)
		Effects.sound("hello", 0.9, 1.5)
		task.delay(0.45, Effects.sound, "hello", 0.7, 1.2)
		if ctx.plot then
			Juice.cheer(ctx.plot)
			task.delay(1.2, Juice.cheer, ctx.plot)
		end
	end

	local wasNear = false
	local nextLook = 0
	function handle.step(_dt: number, now: number, root: BasePart?, _humanoid: Humanoid?)
		if not ctx.own then
			return
		end
		local t = now - rangAt
		if t < 3 then
			-- a damped swing, about one and a half times per second
			swing(0.6 * math.sin(t * 9.5) * math.exp(-t * 1.1))
		elseif t < 3.2 then
			swing(0)
		end
		if now < nextLook then
			return
		end
		nextLook = now + 0.2
		local here = root and pivot:PointToObjectSpace(root.Position)
		local near = here ~= nil and Logic.flat(here.X, here.Z, C.rope.x, C.rope.z) <= C.touch and here.Y < 8
		if near and not wasNear then
			ring(now)
		end
		wasNear = near
	end

	if ctx.own then
		function handle.tap(_part: BasePart, _at: Vector3, _root: BasePart?)
			ring(os.clock())
		end
	end

	function handle.destroy() end
	return handle
end

return Bell
