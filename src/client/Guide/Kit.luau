--!strict
-- Shared building blocks: palette, part factory, one loop for every guide element.
local RunService = game:GetService("RunService")

local Kit = {}
Kit.navy = Color3.fromHex("2A2350")
Kit.pink = Color3.fromHex("FF6FB5")
Kit.mint = Color3.fromHex("5FE3B4")
Kit.cream = Color3.fromHex("FFF1DC")
Kit.purple = Color3.fromHex("965AEB")
Kit.gold = Color3.fromHex("FFCA44")
Kit.goldWarm = Color3.fromHex("F0A12E")
Kit.goldDeep = Color3.fromHex("D9821F")
Kit.goldFace = Color3.fromHex("FFD98A")

export type Step = (dt: number, now: number) -> ()

local steps: { [Step]: boolean } = {}
local connection: RBXScriptConnection? = nil
local moved: { BasePart } = {}
local frames: { CFrame } = {}

-- Queued here, all guides together reach the engine in one call at the end of the frame.
function Kit.move(p: BasePart, cframe: CFrame)
	table.insert(moved, p)
	table.insert(frames, cframe)
end

function Kit.add(step: Step)
	steps[step] = true
	if not connection then
		connection = RunService.PreRender:Connect(function(dt: number)
			local now = os.clock()
			for fn in steps do
				fn(dt, now)
			end
			if #moved > 0 then
				workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged)
				table.clear(moved)
				table.clear(frames)
			end
		end)
	end
end

function Kit.remove(step: Step)
	steps[step] = nil
	if next(steps) == nil and connection then
		connection:Disconnect()
		connection = nil
	end
end

function Kit.part(
	parent: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	shape: Enum.PartType?,
	glow: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = parent
	return p
end

-- Flat disc lying on the ground (cylinder axis turned upright).
function Kit.disc(parent: Instance, name: string, diameter: number, height: number, color: Color3, glow: boolean?): Part
	return Kit.part(parent, name, Vector3.new(height, diameter, diameter), color, Enum.PartType.Cylinder, glow)
end

function Kit.flat(cframe: CFrame): CFrame
	return cframe * CFrame.Angles(0, 0, math.pi / 2)
end

function Kit.model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Smooth approach that never overshoots, frame-rate independent.
function Kit.damp(current: number, target: number, rate: number, dt: number): number
	return current + (target - current) * (1 - math.exp(-rate * dt))
end

return Kit
