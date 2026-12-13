--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameInfo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameInfo"))

print(`[MCF] server start {GameInfo.Name} {GameInfo.Version}`)

-- Proof object for the tool trial: a monster head that only exists while the server script runs.
local function part(name: string, shape: Enum.PartType, size: Vector3, position: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Position = position
	p.Color = color
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = workspace
	return p
end

part("TrialHead", Enum.PartType.Ball, Vector3.one * 10, Vector3.new(0, 5, -24), Color3.fromRGB(150, 90, 235))
part("TrialEye", Enum.PartType.Ball, Vector3.one * 4, Vector3.new(0, 6.5, -20), Color3.fromRGB(255, 255, 255))
part("TrialPupil", Enum.PartType.Ball, Vector3.one * 1.8, Vector3.new(0, 6.6, -18.5), Color3.fromRGB(25, 20, 40))
