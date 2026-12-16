--!strict
-- A hand that taps above the first machine until a new player has tapped a few times.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Language = require(script.Parent.Parent.Language)
local Text = require(script.Parent.Text)
local Layout = require(script.Parent.Parent.Ui.Layout)

export type Hint = {
	step: (dt: number, machine: Model?) -> (),
	nudge: () -> (), -- the child tapped beside: the hand shows the right place again, bigger for a moment
	destroy: () -> (),
}

local NAVY = Color3.fromHex("2A1840")
local CREAM = Color3.fromHex("FFF1DC")
local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PER_SECOND = 1.6 -- taps of the hand per second, a gentle rhythm

local Hint = {}

-- The body of the machine (its biggest part, not the belt that runs past it) and how high its top is above it.
local function anchorOf(machine: Model): (BasePart?, number)
	local body: BasePart? = nil
	local volume = 0
	local top = -math.huge
	for _, d in machine:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Belt" then
			local v = d.Size.X * d.Size.Y * d.Size.Z
			if v > volume then
				body, volume = d, v
			end
			top = math.max(top, d.Position.Y + d.Size.Y / 2)
		end
	end
	return body, if body then math.max(top - body.Position.Y, 0) else 0
end

function Hint.new(): Hint
	local gui = Instance.new("ScreenGui")
	gui.Name = "TapHint"
	gui.DisplayOrder = 11
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.AutoLocalize = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local board = Instance.new("Frame")
	board.AnchorPoint = Vector2.new(0.5, 1)
	board.Size = UDim2.fromOffset(if mobile then 236 else 300, if mobile then 110 else 130)
	board.BackgroundTransparency = 1
	board.Active = false
	board.Parent = gui

	local hand = Instance.new("TextLabel")
	hand.BackgroundTransparency = 1
	hand.AnchorPoint = Vector2.new(0.5, 0)
	hand.Position = UDim2.fromScale(0.5, 0)
	hand.Size = UDim2.fromOffset(if mobile then 64 else 80, if mobile then 64 else 80)
	hand.Text = "\u{1F446}"
	hand.TextSize = if mobile then 56 else 70
	hand.Active = false
	hand.Parent = board

	local caption = Instance.new("TextLabel")
	caption.BackgroundTransparency = 1
	caption.AnchorPoint = Vector2.new(0.5, 1)
	caption.Position = UDim2.fromScale(0.5, 1)
	caption.Size = UDim2.new(1, 0, 0, if mobile then 24 else 30)
	caption.TextScaled = true
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = if mobile then 18 else 22
	fit.Parent = caption
	caption.TextColor3 = CREAM
	caption.Active = false
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = NAVY
	stroke.Parent = caption
	caption.Parent = board

	local age = 0
	local cached: Model? = nil
	local part: BasePart? = nil
	local height = 0
	local lastLanguage = ""
	local lastSize = Vector2.zero
	local floor = 0
	local boost = 0
	local self = {} :: Hint
	function self.step(dt: number, machine: Model?)
		if machine ~= cached then
			cached = machine
			part, height = nil, 0
			if machine then
				part, height = anchorOf(machine)
			end
		end
		local camera = workspace.CurrentCamera
		if not part or not camera then
			gui.Enabled = false
			Layout.reserve("hint", nil)
			return
		end
		local point, onScreen = camera:WorldToViewportPoint(part.Position + Vector3.new(0, height + 1, 0))
		if not onScreen then
			gui.Enabled = false
			Layout.reserve("hint", nil)
			return
		end
		gui.Enabled = true
		age += dt * (if boost > 0 then 1.7 else 1)
		boost = math.max(0, boost - dt)
		-- the hand lifts and presses down: |sin| gives a bounce with a soft top and a sharp tap
		local bounce = math.abs(math.sin(age * math.pi * PER_SECOND))
		-- keep the whole hint below the mission card and event row (the board hangs above its anchor)
		local size = camera.ViewportSize
		if size ~= lastSize then
			lastSize = size
			local inset = GuiService:GetGuiInset()
			local map = Layout.compute(size.X, size.Y - inset.Y)
			floor = inset.Y + map.event.y + map.event.h + 6 + board.Size.Y.Offset
		end
		-- slide sideways off the fixed HUD (wallet, pets, stars, neighbors...) instead of covering it
		local inset = GuiService:GetGuiInset()
		local bw, bh = board.Size.X.Offset, board.Size.Y.Offset
		local py = math.max(point.Y, floor)
		local map = Layout.compute(size.X, size.Y - inset.Y)
		local box = Layout.slide(map, { x = point.X - bw / 2, y = py - inset.Y - bh, w = bw, h = bh }, size.X, "hint")
		board.Position = UDim2.fromOffset(box.x + bw / 2, py)
		Layout.reserve("hint", box)
		hand.Position = UDim2.new(0.5, 0, 0, (1 - bounce) * -(if mobile then 16 else 22) + 6)
		hand.Rotation = -8 + bounce * 6
		hand.TextSize = (if mobile then 56 else 70) * (if boost > 0 then 1.3 else 1)
		caption.TextColor3 = if boost > 0 then Color3.fromHex("FFCA44") else CREAM
		local language = Language.get()
		if language ~= lastLanguage then
			lastLanguage = language
			local text = Text.get(language, "tap")
			caption.Text = text
			caption.Font = Language.font(text)
		end
	end
	function self.nudge()
		boost = 2.5
	end
	function self.destroy()
		Layout.reserve("hint", nil)
		gui:Destroy()
	end
	return self
end

return Hint
