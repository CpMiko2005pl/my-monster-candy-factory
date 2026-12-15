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
local t = require(client.Language).t
local short = require(shared.Format)
local offset = UDim2.fromOffset
local V = Vector3.new
local function tag(gui: PlayerGui, id: string, actions: any)
	local board = Instance.new("BillboardGui")
	board.Name = "LevelTag"
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.Active = true
	board.ResetOnSpawn = false
	board.Enabled = false
	board.Size = offset(158, 70)
	board.Parent = gui
	local base = A.box(board, "Sign", 4, 6, 150, 60, A.ink, 14)
	A.stroke(base, A.cream, 2)
	local buy, text = W.button(base, "Buy", A.mint, 17, function()
		actions.buy(id)
	end, true)
	buy.Size = offset(94, 48)
	buy.Position = offset(4, 4)
	local mode, amount = W.button(base, "Mode", A.gold, 16, actions.cycle)
	mode.Size = offset(44, 48)
	mode.Position = offset(102, 4)
	local track, fill = W.bar(base)
	track.Position = offset(8, 54)
	track.Size = offset(134, 4)
	local function update(row: any, n: number)
		mode.BackgroundColor3 = if row.ready then A.gold else W.grey
		buy.BackgroundColor3 = if row.ready then A.mint else W.grey
		buy.Interactable = row.ready
		base.UIStroke.Color = if row.ready then A.gold else W.grey
		W.set(amount, if n == -1 then "MAX" else "+" .. n)
		local cost = if row.n > 0
			then "+" .. row.n .. " • " .. short(row.price)
			elseif row.fraction == 1 then "MAX"
			else t("lvLocked")
		W.set(text, t("lvShort") .. " " .. row.level .. "\n" .. cost)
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

return function(gui: PlayerGui, m: Model, c: any, scope: any, actions: any)
	local signs = {}

	local nextCandy = 0
	local cursor = 0
	for _, specs in { Line.machines, Line.gates } do
		for _, spec in specs do
			local gate = specs == Line.gates
			local at = m:GetPivot() * CFrame.new(spec.x, if gate then 4.96 else 5.94, if gate then 2.61 else -6)
			local pos = at.Position + V(0, if gate then 2.65 else 3.2, 0)
			local board, update = tag(gui, spec.id, actions)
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
	local function draw(rows: any, mode: number)
		for _, s in signs do
			local row = rows[s.id]
			s.row = row
			if row then
				s.update(row, mode)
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
		local view = camera.ViewportSize
		local small = view.Y < 550 or view.X < 800
		for _, s in signs do
			local d = (s.pos - camera.CFrame.Position).Magnitude
			s.distance = d
		end
		table.sort(signs, function(a, b)
			return a.distance < b.distance
		end)
		for _, s in signs do
			local board = s.board
			local item = s.row and m:FindFirstChild(s.id)
			local enabled = false
			if item and not hidden and s.distance < (if small then 26 else 38) then
				local point, on = camera:WorldToViewportPoint(s.pos)
				local r = { x = point.X, y = point.Y, w = 156, h = 72 }
				if
					on
					and r.x > 78
					and r.x < view.X - 78
					and r.y > 98
					and r.y < view.Y - 40
					and Layout.free(used, r)
				then
					local anchor = item:FindFirstChild(if s.gate then "Arm" else "Boot")
					if anchor and anchor:IsA("BasePart") then
						table.insert(used, r)
						board.Adornee = anchor
						local hop = if s.row.ready then math.abs(math.sin(now * 3.5)) * 0.26 else 0
						board.StudsOffsetWorldSpace = s.pos - anchor.Position + V(0, hop, 0)
						enabled = true
					end
				end
			end
			board.Enabled = enabled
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
