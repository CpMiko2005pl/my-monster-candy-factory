--!strict
-- Small helpers to build toy parts: anchored, no collisions, no shadows, never hit by other raycasts but ours.
local Parts = {}

export type Colors = { ink: Color3, shell: Color3, stripe: Color3, light: Color3, glow: Color3, trim: Color3 }

local themes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ThemeConfig"))

function Parts.colors(themeId: any): Colors
	local theme = themes[if type(themeId) == "string" then themeId else "default"] or themes.default
	local c = theme.colors
	return {
		ink = Color3.fromHex(c.ink),
		shell = Color3.fromHex(c.shell),
		stripe = Color3.fromHex(c.stripe),
		light = Color3.fromHex(c.light),
		glow = Color3.fromHex(c.glow),
		trim = Color3.fromHex(c.trim),
	}
end

function Parts.block(parent: Instance, name: string, cframe: CFrame, size: Vector3, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true -- only our own raycasts include the toy folder
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cframe
	p.Parent = parent
	return p
end

function Parts.ball(parent: Instance, name: string, at: Vector3, d: number, color: Color3, neon: boolean?): Part
	local p = Parts.block(parent, name, CFrame.new(at), Vector3.new(d, d, d), color, neon)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Upright cylinder of height `h` and diameter `d` standing centred on `at`.
function Parts.drum(
	parent: Instance,
	name: string,
	at: Vector3,
	h: number,
	d: number,
	color: Color3,
	neon: boolean?
): Part
	local p =
		Parts.block(parent, name, CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(h, d, d), color, neon)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- A beam-like block from `a` to `b` (its length along Z), turned so its top faces `up`.
function Parts.span(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	width: number,
	thick: number,
	color: Color3,
	up: Vector3?
): Part
	local length = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b, up or Vector3.yAxis)
	return Parts.block(parent, name, cf, Vector3.new(width, thick, length), color)
end

return Parts
