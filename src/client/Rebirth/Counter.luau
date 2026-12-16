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

-- "Income x%s forever" -> the factor with its sign ("x%s") shown huge, the rest ("Income forever") as a small caption.
local function split(template: string): (string, string)
	local before, after = string.match(template, "^(.-)%%s(.*)$")
	before, after = before or "", after or ""
	local trimmed = (string.gsub(before, " +$", ""))
	local sign = ""
	for _, mark in { "×", "x" } do -- "×" is two bytes, so no character class here
		if string.sub(trimmed, -#mark) == mark then
			sign = mark
			before = string.sub(trimmed, 1, #trimmed - #mark)
			break
		end
	end
	local caption = (string.gsub(before .. " " .. after, "%s+", " "))
	return sign, (string.gsub(string.gsub(caption, "^ +", ""), " +$", ""))
end

local function build(parent: ScreenGui, mobile: boolean): (Frame, TextLabel, TextLabel, TextLabel, UIScale, UIScale)
	local frame = Instance.new("Frame")
	frame.Name = "RebirthCounter"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, if mobile then 0.5 else 0.21)
	frame.Size = UDim2.fromOffset(if mobile then 300 else 480, if mobile then 96 else 176)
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
	top.Size = UDim2.fromScale(0.92, 0.2)
	top.TextScaled = true
	top.TextColor3 = gold
	top.Active = false
	top.Parent = frame
	local big = Instance.new("TextLabel")
	big.Name = "Income"
	big.BackgroundTransparency = 1
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.Position = UDim2.fromScale(0.5, 0.52)
	big.Size = UDim2.fromScale(0.92, 0.5)
	big.TextScaled = true
	big.TextColor3 = cream
	big.Active = false
	big.Parent = frame
	local grow = Instance.new("UIScale") -- the digits swell while they count up
	grow.Parent = big
	local note = Instance.new("TextLabel")
	note.Name = "Caption"
	note.BackgroundTransparency = 1
	note.Position = UDim2.fromScale(0.04, 0.78)
	note.Size = UDim2.fromScale(0.92, 0.17)
	note.TextScaled = true
	note.TextColor3 = gold
	note.Active = false
	note.Parent = frame
	frame.Parent = parent
	return frame, top, big, note, scale, grow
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
	local frame, top, big, note, scale, grow = build(parent, o.mobile)
	local sign, caption = split(o.template)
	plate = frame
	top.Text = o.title
	top.Font = Language.font(o.title)
	big.Font = Language.font(sign .. "0")
	note.Text = caption
	note.Font = Language.font(caption)
	local mine = token
	local age = 0
	local function line(value: number): string
		return sign .. Plan.format(value, language)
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
			local outro = if u > 0.88 then 1 - (u - 0.88) / 0.12 * 0.1 else 1
			scale.Scale = intro * outro
			-- the number runs for 1.6 s once the plate is up, then stands still
			local k = math.clamp((age - 0.3) / 1.6, 0, 1)
			big.Text = line(Plan.counted(o.from, o.to, k))
			grow.Scale = 0.8 + 0.3 * (1 - (1 - k) ^ 3)
			local fade = if u > 0.88 then (u - 0.88) / 0.12 else 0
			frame.BackgroundTransparency = 0.1 + 0.9 * fade
			top.TextTransparency = fade
			big.TextTransparency = fade
			note.TextTransparency = fade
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
