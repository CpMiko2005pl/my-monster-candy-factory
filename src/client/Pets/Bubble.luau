--!strict
-- Little signs over a pet's head: Z z z while it sleeps, "!" when it is startled, hearts when it is stroked.
-- Four labels per pet, created on first use, reused and only touched while one is floating.
local Bubble = {}

type Sign = { label: TextLabel, stroke: UIStroke, age: number, life: number, dx: number, rise: number, size: number }
export type Bubble = { gui: BillboardGui, signs: { Sign }, next: number, active: number, zzz: number }

local SIGNS = 4
local V = Vector3.new
local INK = Color3.fromHex("2A2350")
local CREAM = Color3.fromHex("FFF1DC")

function Bubble.new(model: Model, lift: number): Bubble
	local gui = Instance.new("BillboardGui")
	gui.Name = "Bubble"
	gui.Size = UDim2.fromOffset(120, 120)
	gui.StudsOffsetWorldSpace = V(0, lift, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 55
	gui.AutoLocalize = false
	gui.Active = false
	gui.Enabled = false
	local signs: { Sign } = {}
	for _ = 1, SIGNS do
		local label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Size = UDim2.fromOffset(40, 40)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.BuilderSansBold
		label.TextSize = 28
		label.TextColor3 = CREAM
		label.Visible = false
		label.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = 2
		stroke.Parent = label
		table.insert(signs, { label = label, stroke = stroke, age = 0, life = 1, dx = 0, rise = 40, size = 28 })
	end
	if model.PrimaryPart then
		gui.Adornee = model.PrimaryPart
	end
	gui.Parent = model
	return { gui = gui, signs = signs, next = 1, active = 0, zzz = 0 }
end

-- A sign floats up from the middle of the gui. rise and dx are pixels.
function Bubble.emit(b: Bubble, text: string, life: number, dx: number, size: number, color: Color3?)
	local sign = b.signs[b.next]
	b.next = b.next % SIGNS + 1
	if sign.label.Visible then
		b.active -= 1
	end
	sign.age, sign.life, sign.dx, sign.size = 0, life, dx, size
	sign.rise = 34 + size * 0.5
	sign.label.Text = text
	sign.label.TextSize = size
	sign.stroke.Enabled = #text < 3 -- emoji bring their own colours
	sign.label.TextColor3 = color or CREAM
	sign.label.Position = UDim2.new(0.5, dx, 0.5, 0)
	sign.label.TextTransparency = 1
	sign.label.Visible = true
	b.active += 1
	b.gui.Enabled = true
end

-- Sleeping: a "z" every 1.2 s, growing as it rises.
function Bubble.zzz(b: Bubble, dt: number)
	b.zzz -= dt
	if b.zzz <= 0 then
		b.zzz = 1.2
		Bubble.emit(b, "z", 1.8, 14, 22)
	end
end

function Bubble.update(b: Bubble, dt: number)
	if b.active == 0 then
		return
	end
	for _, sign in b.signs do
		local label = sign.label
		if label.Visible then
			sign.age += dt
			local k = sign.age / sign.life
			if k >= 1 then
				label.Visible = false
				b.active -= 1
				if b.active == 0 then
					b.gui.Enabled = false
				end
			else
				local fade = math.clamp(math.min(k * 8, (1 - k) * 3), 0, 1)
				label.TextTransparency = 1 - fade
				label.Position = UDim2.new(0.5, sign.dx + 8 * math.sin(sign.age * 3), 0.5, -k * sign.rise)
			end
		end
	end
end

function Bubble.clear(b: Bubble)
	for _, sign in b.signs do
		sign.label.Visible = false
	end
	b.active, b.zzz = 0, 0
	b.gui.Enabled = false
end

return Bubble
