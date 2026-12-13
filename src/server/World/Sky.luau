--!strict
-- Evening light and a painted sky. The gradient is drawn with beams, so no uploaded skybox is needed.
local Lighting = game:GetService("Lighting")
local hex = Color3.fromHex
local SIDES, RADIUS, BOTTOM, TOP, APEX = 16, 900, -70, 900, 1250

local wall = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("FFD9A0")),
	ColorSequenceKeypoint.new(0.1, hex("FFC08F")),
	ColorSequenceKeypoint.new(0.24, hex("FF8DBB")),
	ColorSequenceKeypoint.new(0.45, hex("B565DC")),
	ColorSequenceKeypoint.new(0.75, hex("6A45C4")),
	ColorSequenceKeypoint.new(1, hex("42309A")),
})
local roof = ColorSequence.new(hex("42309A"), hex("30246B"))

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

local function scenic(name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	return p
end

local function dome(parent: Instance)
	local p = scenic("Sky")
	p.Transparency = 1
	p.Size = Vector3.one
	local function strip(turn: CFrame, from: Vector3, to: Vector3, width: number, narrow: number, color: ColorSequence)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		-- A beam is flat along the Z axis of its attachments: keep that axis sideways.
		local along, side = (to - from).Unit, Vector3.xAxis
		a.CFrame = turn * CFrame.fromMatrix(from, along, side:Cross(along), side)
		b.CFrame = a.CFrame.Rotation + turn * to
		a.Parent, b.Parent = p, p
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Width0, beam.Width1 = width, narrow
		beam.CurveSize0, beam.CurveSize1 = 0, 0
		beam.Segments = 12
		beam.Color = color
		beam.Transparency = NumberSequence.new(0)
		beam.LightInfluence = 0
		beam.LightEmission = 0
		beam.FaceCamera = false
		beam.Parent = p
	end
	local width = 2 * RADIUS * math.tan(math.pi / SIDES) + 8
	for i = 1, SIDES do
		local turn = CFrame.Angles(0, 2 * math.pi * i / SIDES, 0)
		strip(turn, Vector3.new(0, BOTTOM, -RADIUS), Vector3.new(0, TOP, -RADIUS), width, width, wall)
		strip(turn, Vector3.new(0, TOP - 4, -RADIUS), Vector3.new(0, APEX, 0), width, 8, roof)
	end
	p.Parent = parent
end

return function(parent: Instance)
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
	-- Classic fog: an Atmosphere would wash out the painted sky.
	Lighting.FogColor = hex("FFA9B8")
	Lighting.FogStart = 220
	Lighting.FogEnd = 2600
	effect("Sky", { CelestialBodiesShown = false, StarCount = 0 })
	effect("BloomEffect", { Intensity = 0.35, Size = 20, Threshold = 1.5 })
	effect("ColorCorrectionEffect", { Saturation = 0.04, Contrast = 0.05, TintColor = hex("FFF6F0") })
	dome(parent)

	local towardsSun = Lighting:GetSunDirection() * Vector3.new(1, 0, 1)
	local caramel = scenic("Sun")
	caramel.Shape = Enum.PartType.Ball
	caramel.Material = Enum.Material.Neon
	caramel.Color = hex("FFC98A")
	caramel.Size = Vector3.one * 170
	caramel.Position = towardsSun.Unit * 780 + Vector3.new(0, 90, 0)
	caramel.Parent = parent
end
