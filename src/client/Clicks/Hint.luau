--!strict
-- A hand that taps above the first machine until a new player has tapped a few times.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Language = require(script.Parent.Parent.Language)
local Text = require(script.Parent.Text)

export type Hint = {
	step: (dt: number, machine: Model?) -> (),
	destroy: () -> (),
}

local NAVY = Color3.fromHex("2A1840")
local CREAM = Color3.fromHex("FFF1DC")
local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PER_SECOND = 1.6 -- taps of the hand per second, a gentle rhythm

local Hint = {}

local function anchorOf(machine: Model): BasePart?
	if machine.PrimaryPart then
		return machine.PrimaryPart
	end
	for _, d in machine:GetDescendants() do
		if d:IsA("BasePart") then
			return d
		end
	end
	return nil
end

function Hint.new(): Hint
	local board = Instance.new("BillboardGui")
	board.Name = "TapHint"
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.ResetOnSpawn = false
	board.Active = false
	board.Size = UDim2.fromOffset(if mobile then 150 else 190, if mobile then 110 else 130)
	board.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
	board.MaxDistance = 140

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
	caption.TextSize = if mobile then 18 else 22
	caption.TextColor3 = CREAM
	caption.Active = false
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = NAVY
	stroke.Parent = caption
	caption.Parent = board

	local age = 0
	local lastLanguage = ""
	local self = {} :: Hint
	function self.step(dt: number, machine: Model?)
		local part = if machine then anchorOf(machine) else nil
		if not machine or not part then
			board.Parent = nil
			board.Adornee = nil
			return
		end
		age += dt
		if board.Adornee ~= part then
			board.Adornee = part
			local _, size = machine:GetBoundingBox()
			board.StudsOffsetWorldSpace = Vector3.new(0, size.Y * 0.5 + 2.5, 0)
			board.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		end
		-- the hand lifts and presses down: |sin| gives a bounce with a soft top and a sharp tap
		local bounce = math.abs(math.sin(age * math.pi * PER_SECOND))
		hand.Position = UDim2.new(0.5, 0, 0, (1 - bounce) * -(if mobile then 16 else 22) + 6)
		hand.Rotation = -8 + bounce * 6
		local language = Language.get()
		if language ~= lastLanguage then
			lastLanguage = language
			local text = Text.get(language, "tap")
			caption.Text = text
			caption.Font = Language.font(text)
		end
	end
	function self.destroy()
		board:Destroy()
	end
	return self
end

return Hint
