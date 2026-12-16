--!strict
-- The road to the Great Glutton: a big sign over him that can be read from far away and, while he waits for food
-- or the candy rain runs, glowing arrows from the player to the plaza. Light: one billboard, the pooled arrows of Lead.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lead = require(script.Parent.Lead)
local Text = require(script.Parent.Text)
local Language = require(script.Parent.Parent.Language)

export type Road = {
	poke: () -> (),
	destroy: () -> (),
}

local NAVY = Color3.fromHex("2A2350")
local CREAM = Color3.fromHex("FFF1DC")
local GOLD = Color3.fromHex("FFCA44")
local PINK = Color3.fromHex("FF6FB5")
local SIGN_HEIGHT = 46 -- above the plaza centre, over the hat of the giant
local ARRIVE = 28 -- the goal of the arrows lies this far from the centre, inside the feeding reach

local Road = {}

local function label(parent: Instance, size: number, color: Color3, y: number, h: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(0, y)
	t.Size = UDim2.new(1, 0, 0, h)
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = color
	t.Active = false
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = t
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = NAVY
	stroke.Parent = t
	t.Parent = parent
	return t
end

-- `getPhase` returns the feeding phase: "fill", "feed" or "catch".
function Road.new(getPhase: () -> string): Road
	local anchor = Instance.new("Part")
	anchor.Name = "GluttonSign"
	anchor.Anchored = true
	anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = Vector3.new(0, SIGN_HEIGHT, 0)
	anchor.Parent = workspace

	-- A ScreenGui placed by hand each frame (a BillboardGui was not drawn in the Studio captures): one frame, cheap.
	local gui = Instance.new("ScreenGui")
	gui.Name = "GluttonSign"
	gui.DisplayOrder = 2
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.AutoLocalize = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local board = Instance.new("Frame")
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Size = UDim2.fromOffset(340, 92)
	board.BackgroundTransparency = 1
	board.Active = false
	board.Parent = gui
	local title = label(board, 52, GOLD, 0, 54)
	local sub = label(board, 24, CREAM, 56, 32)
	title.Font = Enum.Font.FredokaOne

	local lastLanguage, lastPhase = "", ""
	local function texts()
		local language = Language.get()
		local phase = getPhase()
		if language == lastLanguage and phase == lastPhase then
			return
		end
		lastLanguage, lastPhase = language, phase
		title.Text = Text.get(language, "title")
		sub.Text = Text.get(language, if phase == "feed" then "feed" elseif phase == "catch" then "catch" else "fill")
		sub.TextColor3 = if phase == "fill" then CREAM else PINK
		title.Font = Language.font(title.Text)
		sub.Font = Language.font(sub.Text)
	end

	local function rootPart(): BasePart?
		local char = Players.LocalPlayer.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		return if r and r:IsA("BasePart") then r else nil
	end

	local lead = Lead(function()
		local phase = getPhase()
		local r = rootPart()
		if phase == "fill" or not r then
			return nil
		end
		local flat = Vector3.new(r.Position.X, 0, r.Position.Z)
		local distance = flat.Magnitude
		if distance < ARRIVE + 5 then
			return nil
		end
		local at = flat.Unit * ARRIVE
		return Vector3.new(at.X, r.Position.Y - 2.5, at.Z), 0, 0
	end, { always = true, farTrail = true })

	local poll = 0
	local connection = RunService.PreRender:Connect(function(dt)
		local camera = workspace.CurrentCamera
		if camera then
			local point, onScreen = camera:WorldToViewportPoint(anchor.Position)
			board.Visible = onScreen and point.Z > 0
			if board.Visible then
				board.Position = UDim2.fromOffset(point.X, math.max(point.Y, 250))
			end
		end
		poll -= dt
		if poll <= 0 then
			poll = 0.25
			texts()
			-- the sign grows a little with the phase so it reads from the farthest plot
			local waiting = getPhase() ~= "fill"
			board.Size = if waiting then UDim2.fromOffset(380, 100) else UDim2.fromOffset(300, 84)
		end
	end)
	texts()

	return {
		poke = function()
			lead.poke()
		end,
		destroy = function()
			connection:Disconnect()
			lead.destroy()
			gui:Destroy()
			anchor:Destroy()
		end,
	}
end

return Road
