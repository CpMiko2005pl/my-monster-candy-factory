--!strict
-- Two sides of one passage: a giant freezer on the candy island, a giant kitchen oven on the ice island.
-- You walk in along -Z of `cframe`. The server watches the part called Threshold.
local Kit = require(game:GetService("ReplicatedStorage").Shared.Worlds.Ice.Kit)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local c = Kit.color
local glow, shadow, solid = Kit.glow, Kit.shadow, Kit.solid
local Door = {}

local function shell(pen: Kit.Pen, color: Color3, inside: Color3)
	for _, side in { -1, 1 } do
		shadow(solid(pen.block("Side", V(side * 5.2, 8, 0), V(1.6, 16, 8), color)))
	end
	shadow(solid(pen.block("Top", V(0, 14.6, 0), V(12, 2.8, 8), color)))
	solid(pen.block("Back", V(0, 7, -3.6), V(9, 14, 0.8), inside))
	glow(pen.block("Light", V(0, 6.9, -3), V(8.6, 12.6, 0.3), inside))
	solid(pen.block("Step", V(0, 0.2, 0.4), V(12.6, 0.4, 9.4), c.night))
end

local function sign(pen: Kit.Pen, text: string, color: Color3)
	local board = pen.block("Sign", V(0, 14.7, 4.15), V(9, 2, 0.3), c.night)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.CanvasSize = Vector2.new(360, 80)
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextColor3 = color
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
end

function Door.build(parent: Instance, cframe: CFrame, kind: string): Model
	local model = Instance.new("Model")
	model.Name = if kind == "freezer" then "Freezer" else "WarmDoor"
	model.WorldPivot = cframe
	local pen = Kit.pen(model, cframe)
	if kind == "freezer" then
		shell(pen, c.snow, c.ice)
		sign(pen, "BRRR!", c.ice)
		-- The open door, with candy magnets on it.
		local leaf = pen.at(CF(-6, 0, 4) * A(0, -2, 0))
		shadow(solid(leaf.block("Leaf", V(4.6, 7.2, 0), V(9.4, 13.4, 1), c.snow)))
		leaf.block("Handle", V(8.4, 8, -0.9), V(0.5, 4, 0.5), c.deep)
		for i, hue in { c.coral, c.mint, c.amber } do
			leaf.disc("Magnet", V(1 + i * 1.7, 5 + (i % 2) * 4, -0.6), 0.3, 1.5, hue, "z")
		end
		pen.blob("Snow", V(0, 16.2, 0), V(13, 2, 9), c.snow)
		pen.blob("Snow", V(3, 0.5, 4.6), V(6, 1.6, 3), c.snow)
		-- The client hides this sheet for players who may go in.
		local sheet = pen.block("Ice", V(0, 6.7, 3.2), V(9, 13, 0.8), c.ice)
		sheet.Transparency = 0.25
		sheet.Reflectance = 0.15
	else
		shell(pen, c.coral, c.amber)
		sign(pen, "HOT!", c.amber)
		for i = -1, 1 do
			pen.disc("Knob", V(i * 2.6, 12.9, 4.2), 0.6, 1, c.snow, "z")
		end
		for _, side in { -1, 1 } do
			pen.disc("Plate", V(side * 3, 16.15, 0), 0.4, 4, c.night)
			pen.blob("Snow", V(side * 7, 0.4, 1), V(4, 1.6, 7), c.snow)
		end
		pen.blob("Kettle", V(3, 17.6, 0), V(3.2, 2.8, 3.2), c.deep)
		Kit.motion(pen.ball("Steam", V(3, 20.2, 0), 1.6, c.snow), "Bubble")
	end
	local threshold = pen.block("Threshold", V(0, 5, -0.5), V(8, 10, 4), c.snow)
	threshold.Transparency = 1
	model.Parent = parent
	return model
end

return Door
