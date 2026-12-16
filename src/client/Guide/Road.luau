--!strict
-- The road to the Great Glutton: a big sign over him that can be read from far away and, while he waits for food
-- or the candy rain runs, glowing arrows from the player to the plaza. Light: one billboard, the pooled arrows of Lead.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lead = require(script.Parent.Lead)
local Show = require(script.Parent.Show)
local Layout = require(script.Parent.Parent.Ui.Layout)
local GuiService = game:GetService("GuiService")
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
	-- points at the plaza when it is off screen or behind the camera
	local arrow = label(board, 44, GOLD, 0, 60)
	arrow.Size = UDim2.fromOffset(44, 60)
	arrow.Visible = false

	local scale = Instance.new("UIScale")
	scale.Parent = board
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

	-- Once per session, right after the first machine is bought, the arrows lead to the plaza for a while.
	local tourUntil, toured, sawEmpty = 0, false, false
	local function ownFactory(): Model?
		for i = 1, 6 do
			local plot = workspace:FindFirstChild("Plot" .. i)
			if plot and plot:GetAttribute("Owner") == Players.LocalPlayer.UserId then
				local factory = plot:FindFirstChild("Factory")
				return if factory and factory:IsA("Model") then factory else nil
			end
		end
		return nil
	end
	local function ownCount(): number
		local player = Players.LocalPlayer
		for i = 1, 6 do
			local plot = workspace:FindFirstChild("Plot" .. i)
			if plot and plot:GetAttribute("Owner") == player.UserId then
				local factory = plot:FindFirstChild("Factory")
				local count = factory and factory:GetAttribute("Count")
				return if type(count) == "number" then count else 0
			end
		end
		return 0
	end

	local lead = Lead(function()
		local phase = getPhase()
		local r = rootPart()
		local stall = Players.LocalPlayer:GetAttribute("StarRoute")
		if r and typeof(stall) == "Vector3" then
			if (stall - r.Position).Magnitude > 7 then
				return stall, 0, 0
			end
			Players.LocalPlayer:SetAttribute("StarRoute", nil)
		end
		if (phase == "fill" and os.clock() > tourUntil) or not r then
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
			-- In front of the camera the sign always shows: the point is clamped into the free band between the HUD
			-- strip at the top and the thumbs at the bottom, so it also reads from far away and from low angles.
			local point = camera:WorldToViewportPoint(anchor.Position)
			local view = camera.ViewportSize
			local half = board.AbsoluteSize / 2
			local top = (if view.Y < 460 then 150 else 175) + half.Y
			local bottom = math.max(top, view.Y * 0.55)
			local x, y = point.X, point.Y
			local side = 0 -- -1 / 1 when the plaza is off to the left / right (or behind the camera)
			if point.Z <= 0 then
				side = if camera.CFrame:PointToObjectSpace(anchor.Position).X > 0 then 1 else -1
				x, y = if side > 0 then view.X else 0, view.Y * 0.45
			elseif x < half.X + 6 or x > view.X - half.X - 6 then
				side = if x < view.X / 2 then -1 else 1
			end
			local pad = half.X + 6 + (if side ~= 0 then 48 else 0) -- room for the arrow
			x = math.clamp(x, pad, math.max(pad, view.X - pad))
			board.Visible = Players.LocalPlayer:GetAttribute("StarRoute") == nil
			y = math.clamp(y, top, bottom)
			-- keep clear of the fixed HUD (menu, quests, left stack): slide sideways
			local inset = GuiService:GetGuiInset()
			local size = board.AbsoluteSize
			local map = Layout.compute(view.X, view.Y - inset.Y)
			local box = { x = x - size.X / 2 - 26, y = y - size.Y / 2 - inset.Y, w = size.X + 52, h = size.Y }
			if side == 0 then
				box = Layout.slide(map, box, view.X, "sign")
				x = box.x + box.w / 2
			else
				-- off to the side or behind: a small chip with an arrow in the event row, where nothing else lives
				local slot = map.event
				x, y = slot.x + slot.w / 2, slot.y + slot.h / 2 + inset.Y
				box = { x = slot.x, y = slot.y, w = slot.w, h = slot.h }
			end
			board.Position = UDim2.fromOffset(x, y)
			Layout.reserve("sign", box)
			arrow.Visible = side ~= 0
			if side ~= 0 then
				arrow.Text = if side < 0 then "◀" else "▶"
				arrow.Position = UDim2.new(if side < 0 then 0 else 1, if side < 0 then -4 else 4, 0.5, 0)
				arrow.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
			end
		end
		poll -= dt
		if poll <= 0 then
			poll = 0.25
			texts()
			local count = ownCount()
			sawEmpty = sawEmpty or count == 0
			if not toured and sawEmpty and count >= 1 then
				toured = true
				tourUntil = os.clock() + 14
				local factory = ownFactory()
				local first = factory and factory:FindFirstChild("strawberry_machine")
				if first and first:IsA("Model") then
					Show.play(first)
				end
			end
			-- Big in the middle of the plaza (next to the Glutton) or far away; small on the way, around the stall and the player's own factory,
			-- so on a phone it never covers the machines.
			local r = rootPart()
			local d = if r then Vector3.new(r.Position.X, 0, r.Position.Z).Magnitude else 999
			local mid = d > 20 and d < 125 -- also the ring of the plaza with the star stall, where the sign hung over the HUD
			local view = if camera then camera.ViewportSize else Vector2.new(1000, 700)
			scale.Scale = (if mid then 0.5 else 1) * (if view.Y < 460 then 0.75 else 1)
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
			Layout.reserve("sign", nil)
			lead.destroy()
			gui:Destroy()
			anchor:Destroy()
		end,
	}
end

return Road
