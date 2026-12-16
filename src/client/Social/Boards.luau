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
local Language = require(script.Parent.Parent.Language)
local StarText = require(shared.Stars.Text)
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
local function rect(parent: Instance, x: number, y: number, w: number, h: number)
	local width, height = 720, 600
	if parent:IsA("Frame") then
		width, height = 656, 76
	end
	return UDim2.fromScale(x / width, y / height), UDim2.fromScale(w / width, h / height)
end
local function panel(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, r: number)
	local f = Instance.new("Frame")
	f.Position, f.Size = rect(parent, x, y, w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(r / math.min(w, h), 0)
	corner.Parent = f
	f.Parent = parent
	return f
end
local function label(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, value: string)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = rect(parent, x, y, w, h)
	l.TextScaled = true
	l.Font = Language.font(value)
	l.TextColor3 = color
	l.Text = value
	l.AutoLocalize = false
	l.Parent = parent
	return l
end

function Boards.create(stat: string)
	local income = stat == "Income"
	local stars = stat == "Feeders"
	local accent = if stars then gold elseif income then mint else pink
	local at = CFrame.Angles(0, math.rad(if stars then 90 else 30), 0)
		* CFrame.new(if income then 5.3 else -5.3, 5.5, if stars then -35 else -50)
		* CFrame.Angles(0, math.pi, 0)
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
	local face = solid(model, at, V(0.1, 0.1, 0.1), navy)
	face.Transparency = 1
	model.PrimaryPart = face
	model:ScaleTo(0.82)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(9.84, 8.2)
	gui.LightInfluence = 0
	gui.Adornee = face
	gui.Parent = face
	panel(gui, 3, 3, 714, 594, accent, 40)
	panel(gui, 14, 14, 692, 572, navy, 32)
	local title = label(gui, 45, 21, 630, 74, accent, "")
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
	local worldwide = false
	local function translate()
		title.Text = if stars
			then StarText(Language.get(), "board")
			else Language.t(if income then "boardPeak" else "boardRebirths")
		title.Font = Language.font(title.Text)
		source.Text = Language.t(if worldwide then "boardGlobal" else "boardServer")
		source.Font = Language.font(source.Text)
	end
	translate()
	local changed = Language.changed:Connect(translate)
	model.Destroying:Connect(function()
		changed:Disconnect()
	end)
	model.Parent = workspace
	return function(data: { Row }, global: boolean)
		worldwide = global
		translate()
		for i, row in rows do
			local item = data[i]
			row.name.Text = if item then item.name else "—"
			row.value.Text = if item then format(item.value) else ""
		end
	end
end
return Boards
