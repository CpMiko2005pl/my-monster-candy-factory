--!strict
local shared = game:GetService("ReplicatedStorage").Shared
local format = require(shared.Format)
local C = require(shared.SocialConfig)
local V = Vector3.new
local navy, pink, mint, cream, purple, gold =
	Color3.fromHex("2A2350"),
	Color3.fromHex("FF6FB5"),
	Color3.fromHex("5FE3B4"),
	Color3.fromHex("FFF1DC"),
	Color3.fromHex("965AEB"),
	Color3.fromHex("FFCA44")
local Boards = {}
type Row = { name: string, value: number }

local function solid(parent: Instance, cf: CFrame, size: Vector3, color: Color3, round: boolean?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.CFrame = cf
	if round then
		p.Shape = Enum.PartType.Ball
	end
	p.Parent = parent
	return p
end
local function panel(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, r: number)
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, r)
	corner.Parent = f
	f.Parent = parent
	return f
end
local function label(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, value: string)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = color
	l.Text = value
	l.AutoLocalize = false
	l.Parent = parent
	return l
end

function Boards.create(stat: string, pl: boolean)
	local income = stat == "Income"
	local accent = if income then mint else pink
	local title = if income
		then (if pl then "Rekord / s" else "Peak coins / s")
		else (if pl then "Nowe receptury" else "Rebirths")
	local at = CFrame.lookAt(V(-18.5, 6.5, -32), V(0, 6.5, 0)) * CFrame.new(if income then -6.55 else 6.55, 0, 0)
	local model = Instance.new("Model")
	model.Name = stat .. "Board"
	for _, side in { -1, 1 } do
		solid(model, at * CFrame.new(4 * side, -5, 0), V(0.7, 3, 0.7), purple)
		solid(model, at * CFrame.new(4 * side, -6, 0), V(1.7, 1.7, 1.7), accent, true)
		local eye = at * CFrame.new(0.91 * side, 5, 0)
		solid(model, eye, V(2, 2, 2), accent, true)
		solid(model, eye * CFrame.new(0, 0, -0.23), V(1.65, 1.65, 1.65), cream, true)
		solid(model, eye * CFrame.new(-0.09 * side, 0, -0.76), V(0.92, 0.92, 0.92), navy, true)
		solid(model, eye * CFrame.new(0.06, 0.19, -1.13), V(0.26, 0.26, 0.26), cream, true)
	end
	solid(model, at, V(12.1, 10.1, 0.75), purple)
	local face = solid(model, at * CFrame.new(0, 0, -0.4), V(12, 10, 0.2), navy)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(720, 600)
	gui.LightInfluence = 0
	gui.Adornee = face
	gui.Parent = face
	panel(gui, 3, 3, 714, 594, accent, 40)
	panel(gui, 14, 14, 692, 572, navy, 32)
	label(gui, 45, 21, 630, 74, accent, title)
	local rows = {}
	for i = 1, C.rows do
		local y = 105 + (i - 1) * 86
		local color = if i == 1 then gold else cream
		local line = panel(gui, 32, y, 656, 76, color, 25)
		panel(line, 10, 8, 66, 60, navy, 20)
		label(line, 13, 11, 60, 50, color, tostring(i))
		local name = label(line, 93, 13, 350, 48, navy, "")
		name.TextXAlignment = Enum.TextXAlignment.Left
		local value = label(line, 450, 12, 187, 49, navy, "")
		value.TextXAlignment = Enum.TextXAlignment.Right
		rows[i] = { name = name, value = value }
	end
	local source = label(gui, 40, 536, 640, 38, cream, "")
	if pl then
		source.Font = Enum.Font.BuilderSansBold
	end
	model.Parent = workspace
	return function(data: { Row }, global: boolean)
		source.Text = if global
			then (if pl then "ŚWIAT" else "GLOBAL")
			else (if pl then "TEN SERWER" else "THIS SERVER")
		for i, row in rows do
			local item = data[i]
			row.name.Text = if item then item.name else "—"
			row.value.Text = if item then format(item.value) else ""
		end
	end
end
return Boards
