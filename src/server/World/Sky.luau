--!strict
-- Warm evening. Only built-in sky and atmosphere: at low graphics quality Roblox hides
-- everything further than about 600 studs, so a painted dome would show holes.
local Lighting = game:GetService("Lighting")
local hex = Color3.fromHex

local function effect(class: string, properties: { [string]: any })
	local old = Lighting:FindFirstChildOfClass(class)
	if old then
		old:Destroy()
	end
	local e = Instance.new(class) :: any
	for key, value in properties do
		e[key] = value
	end
	e.Parent = Lighting
end

return function()
	Lighting.ClockTime = 16.9
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2
	Lighting.Ambient = hex("6E5690")
	Lighting.OutdoorAmbient = hex("8C72AE")
	Lighting.ColorShift_Top = hex("D98A50")
	Lighting.EnvironmentDiffuseScale = 0.2
	Lighting.EnvironmentSpecularScale = 0.2
	Lighting.ExposureCompensation = 0
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.4
	effect("Sky", { SunAngularSize = 18, MoonAngularSize = 0, StarCount = 1500 })
	effect("Atmosphere", {
		Density = 0.33,
		Offset = 0.2,
		Haze = 2.7,
		Glare = 1,
		Color = hex("FFAE9E"),
		Decay = hex("9A48D6"),
	})
	effect("BloomEffect", { Intensity = 0.35, Size = 20, Threshold = 1.5 })
	effect("ColorCorrectionEffect", { Saturation = 0.04, Contrast = 0.05, TintColor = hex("FFF6F0") })
end
