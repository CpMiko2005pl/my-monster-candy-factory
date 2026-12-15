--!strict
-- The combo bar on the screen: fills while you tap, turns into a rainbow countdown during a Sugar Frenzy and
-- tells how long the next one takes. Nothing here flashes: colours and size change smoothly, at most twice a second.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Clicks"):WaitForChild("Config"))
local Language = require(script.Parent.Parent.Language)
local Layout = require(script.Parent.Parent.Ui.Layout)
local Text = require(script.Parent.Text)

export type View = {
	combo: number, -- 0..comboMax
	fever: boolean,
	left: number, -- seconds of the Frenzy left
	waiting: number, -- seconds until the bar charges again
	active: boolean, -- tapped lately: the bar may be shown
}

export type Meter = {
	step: (dt: number, view: View) -> (),
	bump: (strength: number) -> (),
	destroy: () -> (),
}

local NAVY = Color3.fromHex("2A1840")
local CREAM = Color3.fromHex("FFF1DC")
local PINK = Color3.fromHex("FF6FB5")
local GOLD = Color3.fromHex("FFCA44")
local MINT = Color3.fromHex("5FE3B4")
local PURPLE = Color3.fromHex("965AEB")

local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(radius, 0)
	c.Parent = parent
end

local Meter = {}

function Meter.new(): Meter
	local gui = Instance.new("ScreenGui")
	gui.Name = "ClicksGui"
	gui.DisplayOrder = 11
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.AutoLocalize = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local box = Instance.new("Frame")
	box.Name = "Meter"
	box.AnchorPoint = Vector2.new(0.5, 1)
	local function resize()
		local r = Layout.compute(gui.AbsoluteSize.X, gui.AbsoluteSize.Y).combo
		box.Position = UDim2.fromOffset(r.x + r.w / 2, r.y + r.h)
		-- Reserve room for the fever pulse (up to 1.19).
		box.Size = UDim2.fromOffset(math.floor(r.w / 1.2), math.floor(r.h / 1.2))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	box.BackgroundTransparency = 1
	box.Active = false
	box.Visible = false
	box.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = box

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromScale(0.5, 0)
	label.Size = UDim2.new(1, 0, 0, if mobile then 22 else 28)
	label.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = if mobile then 18 else 24
	limit.Parent = label
	label.TextColor3 = CREAM
	label.Active = false
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = NAVY
	stroke.Parent = label
	label.Parent = box

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0.5, 1)
	track.Position = UDim2.fromScale(0.5, 1)
	track.Size = UDim2.new(1, 0, 0, if mobile then 16 else 20)
	track.BackgroundColor3 = NAVY
	track.BackgroundTransparency = 0.15
	track.BorderSizePixel = 0
	track.Active = false
	corner(track, 0.5)
	local rim = Instance.new("UIStroke")
	rim.Thickness = 2.5
	rim.Color = GOLD
	rim.Parent = track
	track.Parent = box

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = CREAM
	fill.BorderSizePixel = 0
	fill.Active = false
	corner(fill, 0.5)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PINK),
		ColorSequenceKeypoint.new(1, GOLD),
	})
	gradient.Parent = fill
	fill.Parent = track

	local shown = 0 -- smoothed fill 0..1
	local pulse = 0
	local age = 0
	local lastText = ""
	local alive = true

	local self = {} :: Meter
	function self.bump(strength: number)
		pulse = math.max(pulse, math.clamp(strength, 0, 1))
	end

	function self.step(dt: number, view: View)
		if not alive then
			return
		end
		age += dt
		local show = view.fever or view.combo > 0.5 or (view.active and view.waiting > 0)
		box.Visible = show
		if not show then
			shown = 0
			return
		end
		local target = if view.fever then view.left / Config.feverSeconds else view.combo / Config.comboMax
		shown += (target - shown) * math.min(1, dt * 14)
		fill.Size = UDim2.fromScale(math.clamp(shown, 0, 1), 1)
		pulse = math.max(0, pulse - dt * 5)
		local base = if view.fever then 1.06 + 0.03 * math.sin(age * math.pi * 2 * 1.5) else 1
		scale.Scale = base + 0.1 * pulse
		local language = Language.get()
		local text: string
		if view.fever then
			text = Text.get(language, "fever") .. " " .. math.ceil(view.left) .. "s"
		elseif view.combo <= 0.5 and view.waiting > 0 then
			text = Text.rest(language, view.waiting)
		else
			text = Text.get(language, "combo") .. " " .. math.floor(view.combo) .. "%"
		end
		if text ~= lastText then
			lastText = text
			label.Text = text
			label.Font = Language.font(text)
		end
		if view.fever then
			-- a slow rainbow slides along the bar (a full turn every 3 s)
			gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, PINK),
				ColorSequenceKeypoint.new(0.33, GOLD),
				ColorSequenceKeypoint.new(0.66, MINT),
				ColorSequenceKeypoint.new(1, PURPLE),
			})
			gradient.Offset = Vector2.new(math.sin(age * 2.1) * 0.35, 0)
			rim.Color = PINK
		else
			local hot = math.clamp(view.combo / Config.comboMax, 0, 1)
			gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, PINK),
				ColorSequenceKeypoint.new(1, GOLD:Lerp(MINT, hot * 0.6)),
			})
			gradient.Offset = Vector2.zero
			rim.Color = GOLD
		end
	end

	function self.destroy()
		alive = false
		gui:Destroy()
	end
	return self
end

return Meter
