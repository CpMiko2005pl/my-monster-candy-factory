--!strict
-- The big "Income x1,27 forever" plate of the rebirth party: it pops in once, the factor counts up to its new value,
-- then it shrinks away. One slow pop and a fade, so it never blinks. It does not take clicks.
local Language = require(script.Parent.Parent.Language)
local Loop = require(script.Parent.Parent.Fx.Loop)
local Plan = require(script.Parent.Plan)

local Counter = {}
local token = 0
local plate: Frame? = nil

export type Options = {
	title: string, -- "Recipe no. 3"
	template: string, -- "Income x%s forever"
	from: number,
	to: number,
	life: number, -- seconds on screen
	mobile: boolean,
}

local ink = Color3.fromHex("2A1840")
local gold = Color3.fromHex("FFCA44")
local cream = Color3.fromHex("FFF1DC")

local function build(parent: ScreenGui, mobile: boolean): (Frame, TextLabel, TextLabel, UIScale)
	local frame = Instance.new("Frame")
	frame.Name = "RebirthCounter"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, if mobile then 0.3 else 0.32)
	frame.Size = UDim2.fromOffset(if mobile then 300 else 400, if mobile then 78 else 100)
	frame.BackgroundColor3 = ink
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = gold
	stroke.Parent = frame
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local top = Instance.new("TextLabel")
	top.Name = "Title"
	top.BackgroundTransparency = 1
	top.Position = UDim2.fromScale(0.04, 0.06)
	top.Size = UDim2.fromScale(0.92, 0.3)
	top.TextScaled = true
	top.TextColor3 = gold
	top.Active = false
	top.Parent = frame
	local big = Instance.new("TextLabel")
	big.Name = "Income"
	big.BackgroundTransparency = 1
	big.Position = UDim2.fromScale(0.04, 0.38)
	big.Size = UDim2.fromScale(0.92, 0.54)
	big.TextScaled = true
	big.TextColor3 = cream
	big.Active = false
	big.Parent = frame
	frame.Parent = parent
	return frame, top, big, scale
end

function Counter.stop()
	token += 1
	if plate then
		plate:Destroy()
		plate = nil
	end
end

function Counter.play(parent: ScreenGui, o: Options)
	Counter.stop()
	local language = Language.get()
	local frame, top, big, scale = build(parent, o.mobile)
	plate = frame
	top.Text = o.title
	top.Font = Language.font(o.title)
	big.Font = Language.font(o.template)
	local mine = token
	local age = 0
	local function line(value: number): string
		return (string.format(o.template, Plan.format(value, language)))
	end
	big.Text = line(o.from)
	frame.Visible = true
	scale.Scale = 0.05
	Loop.add({
		step = function(dt)
			if mine ~= token then
				return true
			end
			age += dt
			local u = math.min(age / o.life, 1)
			local pop = math.min(age / 0.3, 1)
			local intro = math.max(1 - math.exp(-9 * pop) * math.cos(13 * pop), 0.05)
			local outro = if u > 0.88 then 1 - (u - 0.88) / 0.12 * 0.35 else 1
			scale.Scale = intro * outro
			-- the number runs for 1.6 s once the plate is up, then stands still
			big.Text = line(Plan.counted(o.from, o.to, (age - 0.3) / 1.6))
			local fade = if u > 0.88 then (u - 0.88) / 0.12 else 0
			frame.BackgroundTransparency = 0.1 + 0.9 * fade
			top.TextTransparency = fade
			big.TextTransparency = fade
			if u >= 1 then
				Counter.stop()
				return true
			end
			return false
		end,
		cancel = function()
			if mine == token then
				Counter.stop()
			end
		end,
	})
end

return Counter
