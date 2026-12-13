--!strict
-- Polar evening for this client only. enter() returns the function that brings the old sky back.
local Lighting = game:GetService("Lighting")
local Kit = require(game:GetService("ReplicatedStorage").Shared.Worlds.Ice.Kit)
local hex = Color3.fromHex

local wanted: { { class: string?, values: { [string]: any } } } = {
	{
		values = {
			ClockTime = 17.75,
			Brightness = 1.7,
			Ambient = hex("7585C9"),
			OutdoorAmbient = hex("8FA3E6"),
			ColorShift_Top = hex("6FA8FF"),
			ExposureCompensation = 0.05,
		},
	},
	{
		class = "Atmosphere",
		values = {
			Density = 0.27,
			Offset = 0.1,
			Haze = 1.4,
			Glare = 0,
			Color = hex("A9C4FF"),
			Decay = hex("4E5FC4"),
		},
	},
	{ class = "ColorCorrectionEffect", values = { Saturation = 0.1, Contrast = 0.06, TintColor = hex("F3F8FF") } },
}
local Sky = {}

function Sky.enter(): () -> ()
	local undo: { () -> () } = {}
	for _, change in wanted do
		local target: any = if change.class then Lighting:FindFirstChildOfClass(change.class) else Lighting
		if target then
			for key, value in change.values do
				local old = target[key]
				target[key] = value
				table.insert(undo, function()
					target[key] = old
				end)
			end
		end
	end

	-- One slow emitter above the camera is the whole snowfall.
	local cloud = Instance.new("Part")
	cloud.Name = "Snowfall"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanTouch = false
	cloud.CanQuery = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(90, 1, 90)
	local flakes = Instance.new("ParticleEmitter")
	flakes.Color = ColorSequence.new(Kit.color.snow)
	flakes.Size = NumberSequence.new(0.32)
	flakes.Transparency = NumberSequence.new(0.15)
	flakes.LightEmission = 0.3
	flakes.Rate = 45
	flakes.Lifetime = NumberRange.new(7)
	flakes.Speed = NumberRange.new(5, 8)
	flakes.SpreadAngle = Vector2.new(12, 12)
	flakes.EmissionDirection = Enum.NormalId.Bottom
	flakes.Parent = cloud
	cloud.Parent = workspace
	local running = true
	task.spawn(function()
		while running do
			local camera = workspace.CurrentCamera
			if camera then
				cloud.CFrame =
					CFrame.new(camera.CFrame.Position + camera.CFrame.LookVector * 30 + Vector3.new(0, 32, 0))
			end
			task.wait(0.3)
		end
	end)

	return function()
		running = false
		cloud:Destroy()
		for i = #undo, 1, -1 do
			undo[i]()
		end
		table.clear(undo)
	end
end

return Sky
