--!strict
-- Pet panel: eight tiles with a live portrait, the goal and the progress. Looks come from Ui.Art.
local Tween = game:GetService("TweenService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(shared:WaitForChild("PetConfig"))
local A = require(script.Parent.Parent.Ui.Art)
local Language = require(script.Parent.Parent.Language)
local Motion = require(script.Parent.Motion)
local Rig = require(script.Parent.Rig)

export type Options = {
	monsters: Rig.Provider,
	choose: (string) -> (),
	click: () -> (),
	button: boolean,
}
export type Data = { mask: number, chosen: string, purchases: number, rebirths: number, pages: number }
type Tile = {
	frame: TextButton,
	view: ViewportFrame,
	goal: TextLabel,
	bar: Frame,
	fill: Frame,
	amount: TextLabel,
}

local offset = UDim2.fromOffset
local Panel = {}

local function label(
	p: Instance,
	str: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = offset(x, y)
	l.Size = offset(w, h)
	l.Font = Enum.Font.BuilderSansBold
	l.TextColor3 = color
	l.Text = str
	l.TextScaled = true
	l.TextWrapped = true
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = l
	l.Parent = p
	return l
end

local function pressable(
	p: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.Position = offset(x, y)
	b.Size = offset(w, h)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	A.round(b, 15)
	A.paint(b)
	A.stroke(b, A.ink, 2)
	b.Parent = p
	return b
end

local function portrait(view: ViewportFrame, id: string, monsters: Rig.Provider)
	local rig = Rig.new(id, monsters)
	local pose = table.clone(Motion.pose(Motion.new(0, 0, 1)))
	pose.joy = 0.35
	Rig.place(rig, CFrame.identity, pose)
	rig.model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 20
	local height = math.max(rig.top, 2)
	local middle = Vector3.new(0, height * 0.5, 0)
	local away = (height + 0.5) * 0.5 / math.tan(math.rad(10))
	camera.CFrame = CFrame.lookAt(middle + Vector3.new(-0.42, 0.2, -1).Unit * away, middle)
	camera.Parent = view
	view.CurrentCamera = camera
end

function Panel.mount(playerGui: PlayerGui, options: Options)
	local t = Language.t
	local data: Data = { mask = 0, chosen = C.none, purchases = 0, rebirths = 0, pages = 0 }
	local tiles: { [string]: Tile } = {}
	local bonus: TextLabel? = nil
	local opened, built = false, false

	local function screen(name: string, order: number, insets: Enum.ScreenInsets): ScreenGui
		local g = Instance.new("ScreenGui")
		g.Name = name
		g.DisplayOrder = order
		g.ResetOnSpawn = false
		g.AutoLocalize = false
		g.ScreenInsets = insets
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		g.Parent = playerGui
		return g
	end
	-- The button lies under the backdrop of the main interface, the panel above everything in it.
	local entry = screen("PetButton", 18, Enum.ScreenInsets.CoreUISafeInsets)
	entry.Enabled = options.button
	local dim = screen("PetBackdrop", 21, Enum.ScreenInsets.None)
	dim.Enabled = false
	local shadow = A.box(dim, "Dim", 0, 0, 0, 0, A.ink)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.BackgroundTransparency = 0.38
	shadow.Active = true
	local gui = screen("PetPanel", 22, Enum.ScreenInsets.CoreUISafeInsets)
	-- Stays enabled: a disabled ScreenGui does not know the size of the screen.
	local root = A.box(gui, "Safe", 0, 0, 0, 0, nil)
	root.Size = UDim2.fromScale(1, 1)
	local stage = A.box(root, "Stage", 0, 0, 0, 0, nil)
	stage.Size = UDim2.fromScale(1, 1)
	stage.Visible = false

	local open = pressable(entry, "Pets", 10, 116, 56, 56, A.mint)
	A.icon(open, "monster", 9, 1, 38, 2)
	local openLabel = label(open, t("petTab"), 2, 37, 52, 17, 14, A.ink)
	local dot = A.box(open, "New", 43, -6, 19, 19, A.pink, 10)
	A.stroke(dot, A.ink, 2)
	dot.Visible = false

	local function refresh()
		if bonus then
			bonus.Text = string.format(
				t("petBonus"),
				math.floor(C.bonus * 100 + 0.5),
				math.floor(C.count(data.mask) * C.bonus * 100 + 0.5)
			)
		end
		for _, p in C.list do
			local tile = tiles[p.id]
			if not tile then
				continue
			end
			local owned, active = C.has(data.mask, p.id), data.chosen == p.id
			tile.frame.BackgroundColor3 = if active then A.gold elseif owned then A.white else A.pastel
			tile.view.ImageColor3 = if owned then A.white else Color3.fromRGB(64, 52, 104)
			tile.goal.Text = t((if owned then "petTag_" else "petGoal_") .. p.id)
			local have = C.progress(p, data.purchases, data.rebirths, data.pages)
			tile.fill.Size = UDim2.fromScale(if owned then 1 else have / p.need, 1)
			tile.fill.BackgroundColor3 = if active then A.purple else A.mint
			tile.amount.TextColor3 = if active then A.white else A.ink
			tile.amount.Text = if active
				then t("petWith") .. " ×"
				elseif owned then t("petChoose")
				else string.format("%d / %d", have, p.need)
		end
	end

	local function close()
		opened = false
		stage.Visible, dim.Enabled = false, false
	end

	local function build()
		stage:ClearAllChildren()
		table.clear(tiles)
		built = true
		local width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if width < 240 or height < 220 then
			built = false
			return
		end
		local columns = if width < 530 then 2 else 4
		local rows = #C.list / columns
		local pw = math.floor(math.min(width - 24, if columns == 4 then 720 else 440))
		local ph = math.floor(math.min(height - 12, 74 + rows * (if columns == 4 then 190 else 150)))
		local panel = A.box(stage, "Panel", width / 2, height / 2, pw, ph, A.cream, 24)
		panel.AnchorPoint = Vector2.new(0.5, 0.5)
		panel.Active = true
		A.stroke(panel, A.ink, 4)
		local head = A.box(panel, "Header", 0, 0, pw, 58, A.purple, 22)
		A.paint(head)
		A.icon(head, "monster", 10, 7, 44, 2)
		label(head, t("petTitle"), 64, 3, pw - 128, 32, 27, A.white, Enum.TextXAlignment.Left)
		bonus = label(head, "", 64, 34, pw - 128, 19, 16, A.cream, Enum.TextXAlignment.Left)
		local exit = pressable(head, "Close", pw - 52, 7, 44, 44, A.pink)
		A.icon(exit, "close", 4, 4, 36)
		exit.Activated:Connect(function()
			options.click()
			close()
		end)

		local gap = 8
		local cw = math.floor((pw - 24 + gap) / columns) - gap
		local ch = math.floor((ph - 78 + gap) / rows) - gap
		local tall = ch >= 150
		for i, p in C.list do
			local x = 12 + ((i - 1) % columns) * (cw + gap)
			local y = 67 + math.floor((i - 1) / columns) * (ch + gap)
			local frame = pressable(panel, p.id, x, y, cw, ch, A.white)
			local side = if tall then math.min(cw - 12, ch - 84) else math.min(ch - 34, cw * 0.46)
			local view = Instance.new("ViewportFrame")
			view.Name = "Portrait"
			view.BackgroundTransparency = 1
			view.Position = offset(if tall then (cw - side) / 2 else 4, 4)
			view.Size = offset(side, side)
			view.Ambient = Color3.fromRGB(190, 180, 205)
			view.LightColor = Color3.fromRGB(255, 244, 226)
			view.LightDirection = Vector3.new(0.5, -1, 0.8)
			view.Parent = frame
			portrait(view, p.id, options.monsters)

			local tx = if tall then 6 else side + 8
			local tw = cw - tx - 6
			local ty = if tall then side + 4 else 5
			local align = if tall then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			label(frame, t("m_" .. p.id), tx, ty, tw, 21, 19, A.ink, align)
			local goal = label(frame, "", tx, ty + 21, tw, ch - 29 - ty - 21, 15, A.dark, align)
			goal.TextYAlignment = if tall then Enum.TextYAlignment.Center else Enum.TextYAlignment.Top
			local bar = A.box(frame, "Progress", 7, ch - 28, cw - 14, 21, A.cream, 10)
			A.stroke(bar, A.ink, 2)
			local fill = A.box(bar, "Fill", 0, 0, 0, 0, A.mint, 10)
			local amount = label(bar, "", 4, 1, cw - 22, 19, 15, A.ink)
			tiles[p.id] = { frame = frame, view = view, goal = goal, bar = bar, fill = fill, amount = amount }
			frame.Activated:Connect(function()
				if C.has(data.mask, p.id) then
					options.click()
					options.choose(if data.chosen == p.id then C.none else p.id)
				end
			end)
		end
		refresh()
	end

	local function show()
		dot.Visible = false
		if not built then
			build()
		end
		opened = true
		stage.Visible, dim.Enabled = true, true
		local panel = stage:FindFirstChild("Panel")
		if panel then
			local scale = panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			scale.Scale = 0.93
			scale.Parent = panel
			Tween:Create(scale, TweenInfo.new(0.23, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end
	open.Activated:Connect(function()
		options.click()
		show()
	end)

	local function layout()
		-- Below the wallet, the rain sign and, on a narrow screen, the menu row.
		open.Position = offset(10, if root.AbsoluteSize.X < 530 then 142 else 116)
		built = false
		if opened then
			build()
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	return {
		open = show,
		close = close,
		update = function(new: Data)
			for key, value in new :: any do
				if (data :: any)[key] ~= value then
					data = new
					refresh()
					return
				end
			end
		end,
		unlocked = function(_: string)
			dot.Visible = not opened
		end,
		redraw = function()
			openLabel.Text = t("petTab")
			layout()
		end,
		destroy = function()
			entry:Destroy()
			dim:Destroy()
			gui:Destroy()
		end,
	}
end

return Panel
