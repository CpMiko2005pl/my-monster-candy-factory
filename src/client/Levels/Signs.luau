--!strict
local client = script.Parent.Parent
local shared = game:GetService("ReplicatedStorage").Shared
local L = require(shared.Levels)
local A = require(client.Ui.Art)
local Line = require(client.FactoryFx.Line)
local FactoryFx = require(client.FactoryFx)
local Quality = require(client.Quality)
local W = require(script.Parent.Widgets)
local Layout = require(script.Parent.Layout)
local Language = require(client.Language)
local t = Language.t
local T = require(script.Parent.Text)
local short = require(shared.Format)
local offset = UDim2.fromOffset
local V = Vector3.new
local function tag(gui: ScreenGui, id: string, actions: any)
	local board = A.box(gui, id, 0, 0, 158, 72, nil)
	board.AnchorPoint = Vector2.new(0.5, 0.5)
	board.Visible = false
	local line = A.box(board, "Pointer", 0, 0, 0, 2, A.gold, 2)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.ZIndex = 0
	local base = A.box(board, "Sign", 4, 2, 150, 68, A.ink, 14)
	A.stroke(base, A.cream, 2)
	local levelText = W.text(base, 14)
	levelText.Position = offset(6, 3)
	levelText.Size = offset(138, 14)
	levelText.TextColor3 = A.cream
	-- one big button: the sign never asks the child to choose 1, 10 or MAX
	local buy, text = W.button(base, "Buy", A.mint, 22, function()
		actions.buyOne(id)
	end, true)
	buy.Size = offset(138, 44)
	buy.Position = offset(6, 18)
	local track, fill = W.bar(base)
	track.Position = offset(8, 63)
	track.Size = offset(134, 4)
	local function update(row: any)
		buy.BackgroundColor3 = if row.ready then A.mint else W.grey
		buy.Interactable = row.ready
		base.UIStroke.Color = if row.ready then A.gold else W.grey
		W.set(levelText, T.get(Language.get(), "level") .. " " .. row.level)
		if row.n > 0 then
			W.set(text, "⬆ " .. T.get(Language.get(), "up") .. " " .. short(row.price))
		else
			W.set(text, if row.fraction == 1 then "MAX" else t("lvLocked"))
		end
		fill.Size = UDim2.fromScale(row.fraction, 1)
	end
	return board, update
end

-- Keep decoration outside the animated rig and the click raycast.
local function decorate(parent: Instance, at: CFrame, stage: number, gate: boolean)
	local function piece(size: Vector3, y: number, color: Color3, shape: Enum.PartType)
		local p = Instance.new("Part")
		p.Name = "LevelCandy"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Shape = shape
		p.Material = Enum.Material.SmoothPlastic
		p.Size = size
		p.CFrame = at * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2)
		p.Color = color
		p.Parent = parent
		return p
	end
	local diameter = if gate then 1.65 else 4.65
	local ring = piece(V(0.5, diameter, diameter), 0, if stage >= 2 then A.gold else A.mint, Enum.PartType.Cylinder)
	if stage >= 3 then
		for i = -1, 1 do
			local jewel = piece(V(0.72, 0.72, 0.72), 0, if i == 0 then A.pink else A.gold, Enum.PartType.Block)
			jewel.CFrame = at
				* CFrame.new(i * 0.68, 0.47 + 0.32 * (1 - math.abs(i)), diameter * 0.39)
				* CFrame.Angles(0, 0, math.pi / 4)
		end
	end
	if stage >= 4 then
		ring.Material = Enum.Material.Neon
		local sweet = piece(V(1, 1, 1), 0, A.mint, Enum.PartType.Ball)
		sweet.CFrame = at * CFrame.new(0, 1.66, diameter * 0.39)
	end
end

return function(layer: ScreenGui, m: Model, c: any, scope: any, actions: any)
	local signs = {}
	local nextCandy = 0
	local cursor = 0
	for _, specs in { Line.machines, Line.gates } do
		for _, spec in specs do
			local gate = specs == Line.gates
			local at = m:GetPivot() * CFrame.new(spec.x, if gate then 4.96 else 5.94, if gate then 2.61 else -6)
			local pos = at.Position + V(0, if gate then 2.65 else 3.2, 0)
			local board, update = tag(layer, spec.id, actions)
			local decor = Instance.new("Folder")
			decor.Name = "LevelTrim"
			decor.Parent = m
			scope.add(function()
				board:Destroy()
				decor:Destroy()
			end)
			table.insert(signs, {
				id = spec.id,
				gate = gate,
				pos = pos,
				board = board,
				update = update,
				at = at,
				decor = decor,
				stage = 0,
			})
		end
	end
	local function draw(rows: any)
		for _, s in signs do
			local row = rows[s.id]
			s.row = row
			if row then
				s.update(row)
			end
			local stage = if row then L.marks(c, row.level) else 0
			if s.stage ~= stage then
				s.stage = stage
				s.decor:ClearAllChildren()
				if stage > 0 then
					decorate(s.decor, s.at, stage, s.gate)
				end
			end
		end
	end
	local function step(camera: Camera, used: any, hidden: boolean)
		local now = os.clock()
		local hint = layer.Parent and layer.Parent:FindFirstChild("TapHint")
		if hint and hint:IsA("ScreenGui") and hint.Enabled then
			local hand = hint:FindFirstChildOfClass("Frame")
			if hand then
				local size = hand.AbsoluteSize
				local center = hand.AbsolutePosition - layer.AbsolutePosition + size / 2
				table.insert(used, { x = center.X, y = center.Y, w = size.X, h = size.Y + 12 })
			end
		end
		local view = camera.ViewportSize
		local small = view.Y < 550 or view.X < 800
		for _, s in signs do
			local d = (s.pos - camera.CFrame.Position).Magnitude
			s.distance = d
		end
		table.sort(signs, function(a, b)
			return a.distance < b.distance
		end)
		local shown = 0 -- the nearest few only: a full factory must not turn into a wall of buttons
		for _, s in signs do
			local board = s.board
			local item = s.row and m:FindFirstChild(s.id)
			local enabled = false
			if item and not hidden and shown < (if small then 3 else 4) and s.distance < (if small then 32 else 42) then
				local point, on = camera:WorldToViewportPoint(s.pos)
				local x = point.X
				local y = math.max(point.Y, if small then 157 else 150)
				local r = { x = x, y = y, w = 154, h = 80 }
				if
					on
					and x > 30
					and x < view.X - 30
					and y < view.Y - 30
					and Layout.place(used, r, view.Y, view.X, if small then 175 else 190)
				then
					if math.abs(r.y - y) > 70 then
						table.remove(used)
					else
						local hop = if s.row.ready then math.abs(math.sin(now * 3.5)) * 5 else 0
						board.Position = offset(r.x, r.y - hop)
						local delta = Vector2.new(x - r.x, point.Y - r.y + hop)
						local line = board.Pointer
						line.Visible = delta.Magnitude > 45
						line.Size = offset(delta.Magnitude, 2)
						line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
						line.Position = UDim2.new(0.5, delta.X / 2, 0.5, delta.Y / 2)
						enabled = true
						shown += 1
					end
				end
			end
			board.Visible = enabled
		end
		if now >= nextCandy and Quality.level > 1 and not hidden then
			nextCandy = now + 1.5
			for _ = 1, #signs do
				cursor = cursor % #signs + 1
				local s = signs[cursor]
				if s.stage >= 4 and not s.gate and s.distance < 48 then
					FactoryFx.poke(m, s.id, 0.5, true)
					break
				end
			end
		end
	end
	return draw, step
end
