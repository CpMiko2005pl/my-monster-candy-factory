--!strict
-- Turbo lever (docs/ZABAWKI.md): a big lever in front of the belt. Pulling it when the gauge is full gives
-- 10 s of turbo (the belt races) and a small reward the server pays; then the gauge fills up again.
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Toys"):WaitForChild("Config"))
local Logic = require(shared.Toys:WaitForChild("Logic"))
local Parts = require(script.Parent.Parts)
local Effects = require(script.Parent.Effects)
local FactoryFx = require(script.Parent.Parent.FactoryFx)

local C = Config.lever
local Lever = {}
local GAUGE = 3.2 -- height of the charge gauge in studs
local REST, PULLED = math.rad(-38), math.rad(42)

function Lever.build(ctx: any)
	local folder: Folder, pivot: CFrame, colors: Parts.Colors = ctx.folder, ctx.pivot, ctx.colors
	local base = pivot * CFrame.new(C.at.x, 0, C.at.z)
	Parts.block(folder, "Base", base * CFrame.new(0, 0.6, 0), Vector3.new(2.6, 1.2, 1.8), colors.ink)
	Parts.block(folder, "Slot", base * CFrame.new(0, 1.24, 0), Vector3.new(0.5, 0.1, 1.5), colors.glow, true)
	local hinge = base * CFrame.new(0, 1.2, 0)
	local arm = Parts.drum(folder, "Arm", hinge.Position, 4, 0.42, colors.light)
	local knob = Parts.ball(folder, "Knob", hinge.Position, 1.25, colors.stripe)
	-- the gauge stands beside the lever: a dark tube and a coloured fill that rises while charging
	local tubeAt = base * CFrame.new(1.9, 0, 0)
	Parts.block(
		folder,
		"Tube",
		tubeAt * CFrame.new(0, GAUGE / 2 + 0.1, 0),
		Vector3.new(0.7, GAUGE + 0.2, 0.7),
		colors.ink
	)
	local fill = Parts.block(folder, "Fill", tubeAt, Vector3.new(0.5, GAUGE, 0.5), colors.glow, true)

	local angle = REST
	local function pose(a: number)
		angle = a
		local tilt = hinge * CFrame.Angles(a, 0, 0)
		arm.CFrame = tilt * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		knob.CFrame = tilt * CFrame.new(0, 4.1, 0)
	end
	pose(REST)

	local usedAt: number? = nil
	local pullAt = -math.huge
	local turboUntil = 0
	local turboOn = false
	local charged = true

	local function gauge(now: number)
		local k = Logic.grown(usedAt, C.cooldown, now)
		local h = math.max(0.05, GAUGE * k)
		fill.Size = Vector3.new(0.5, h, 0.5)
		fill.CFrame = tubeAt * CFrame.new(0, 0.1 + h / 2, 0)
		local full = k >= 1
		knob.Material = if full then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if full and not charged and ctx.own then
			Effects.ring(knob.Position, 3, colors.glow)
		end
		charged = full
	end
	gauge(os.clock())

	local function turbo(on: boolean)
		if turboOn == on or not ctx.factory then
			return
		end
		turboOn = on
		if not on then
			-- a running Sugar Frenzy keeps the belt racing; Clicks ends it on its own
			local fever = Players.LocalPlayer:GetAttribute("FeverUntil")
			if type(fever) == "number" and fever > workspace:GetServerTimeNow() then
				return
			end
		end
		FactoryFx.fever(ctx.factory, on)
	end

	local handle = {}
	handle.hintAt = pivot * Vector3.new(C.at.x, 7, C.at.z)

	local function pull(now: number)
		if not charged then
			Effects.note(knob.Position + Vector3.yAxis, math.ceil(Logic.left(usedAt, C.cooldown, now)) .. " s")
			return
		end
		usedAt = now
		pullAt = now
		turboUntil = now + C.turbo
		gauge(now)
		local player = Players.LocalPlayer
		local income = player and player:GetAttribute("Income")
		Effects.reward(
			knob.Position + Vector3.yAxis,
			Logic.coins(if type(income) == "number" then income else 0, C.seconds, Config.maxCoins)
		)
		Effects.cheer(knob.Position + Vector3.yAxis * 2.5, "turbo", colors.glow)
		Effects.sound("whoosh", 0.8, 0.8)
		turbo(true)
		ctx.send("Toy", "lever", 1)
	end

	local nextLook = 0
	local wasNear = false
	function handle.step(_dt: number, now: number, root: BasePart?, _humanoid: Humanoid?)
		if not ctx.own then
			return
		end
		-- the arm swings forward in 0.25 s and comes back over 0.8 s
		local since = now - pullAt
		if since < 1.05 then
			local k = if since < 0.25 then since / 0.25 else 1 - (since - 0.25) / 0.8
			pose(REST + (PULLED - REST) * math.clamp(k, 0, 1))
		elseif angle ~= REST then
			pose(REST)
		end
		if turboOn and now >= turboUntil then
			turbo(false)
		end
		if now < nextLook then
			return
		end
		nextLook = now + 0.2
		gauge(now)
		local here = root and pivot:PointToObjectSpace(root.Position)
		local near = here ~= nil and Logic.flat(here.X, here.Z, C.at.x, C.at.z) <= C.touch and here.Y < 8
		if near and not wasNear and charged then
			pull(now)
		end
		wasNear = near
	end

	if ctx.own then
		function handle.tap(_part: BasePart, _at: Vector3, root: BasePart?)
			local here = root and pivot:PointToObjectSpace(root.Position)
			if not here or Logic.flat(here.X, here.Z, C.at.x, C.at.z) > C.reach then
				Effects.denied(knob.Position)
				return
			end
			pull(os.clock())
		end
	end

	function handle.destroy()
		turbo(false)
	end
	return handle
end

return Lever
