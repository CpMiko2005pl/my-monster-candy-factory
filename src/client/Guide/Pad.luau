--!strict
-- Buy pad dress-up: glowing plate, mini shape of the item, big name and price.
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Parent.Ui.Layout)
local Logic = require(script.Parent.Logic)
local Language = require(script.Parent.Parent.Language)
local format = require(game:GetService("ReplicatedStorage").Shared.Format)

export type Info = {
	name: string,
	price: number,
	id: string?,
	kind: string?,
	color: Color3?,
	caption: string?, -- shown instead of the price when price is 0 (free item, rebirth)
}
export type Handle = {
	update: (coins: number, info: Info?) -> (),
	destroy: () -> (),
}

local V = Vector3.new
local ball, disc = Enum.PartType.Ball, Enum.PartType.Cylinder
local FLAVORS: { [string]: string } = {
	strawberry = "FF6FB5",
	lime = "B7EA50",
	chili = "FF504B",
	fizzy = "55CDFF",
	mint = "5FE3B4",
	jelly = "FF8F46",
	thunder = "FFCA44",
	galaxy = "965AEB",
}

type IconPart = { part: Part, offset: CFrame, color: Color3, material: Enum.Material }
local SILHOUETTE = Color3.fromHex("171233")

local function flavor(info: Info): Color3
	if info.color then
		return info.color
	end
	local id = info.id or ""
	for key, hex in FLAVORS do
		if string.find(id, key) then
			return Color3.fromHex(hex)
		end
	end
	return Kit.pink
end

local function add(
	list: { IconPart },
	parent: Instance,
	name: string,
	offset: CFrame,
	size: Vector3,
	color: Color3,
	shape: Enum.PartType?,
	glow: boolean?
)
	local p = Kit.part(parent, name, size, color, shape, glow)
	table.insert(list, { part = p, offset = offset, color = color, material = p.Material })
end

-- Mini picture of the purchase, from plain shapes, about 3 studs wide.
local function buildIcon(parent: Instance, info: Info): { IconPart }
	local list: { IconPart } = {}
	local c = flavor(info)
	local id = info.id or ""
	local function has(word: string): boolean
		return string.find(id, word) ~= nil
	end
	if info.kind == "machine" or has("machine") then
		add(list, parent, "Drum", Kit.flat(CFrame.new(0, 0.2, 0)), V(1.8, 2.6, 2.6), c, disc)
		add(list, parent, "Dome", CFrame.new(0, 1.5, 0), V(2.2, 2.2, 2.2), c, ball)
		add(list, parent, "Spout", CFrame.new(0, -0.2, 1.5), V(1.4, 1, 1), Kit.cream)
		add(list, parent, "Base", CFrame.new(0, -1.2, 0), V(2.8, 0.7, 2.8), Kit.navy)
	elseif has("window") then
		add(list, parent, "Counter", CFrame.new(0, -0.8, 0), V(3, 1.4, 1.2), c)
		add(list, parent, "Shelf", CFrame.new(0, 0.1, 0), V(3.6, 0.4, 1.6), Kit.cream)
		for i = -1, 1 do
			add(list, parent, "Awning", CFrame.new(i * 1.2, 1.5, 0), V(1.2, 0.7, 1.8), if i == 0 then Kit.cream else c)
		end
	elseif has("tower") or has("chimney") then
		add(list, parent, "Shaft", Kit.flat(CFrame.new(0, 0, 0)), V(3.4, 1.9, 1.9), c, disc)
		add(list, parent, "Crown", CFrame.new(0, 2.1, 0), V(2.4, 2.4, 2.4), c, ball)
		add(list, parent, "Ring", Kit.flat(CFrame.new(0, 0.6, 0)), V(0.4, 2.2, 2.2), Kit.cream, disc)
	elseif has("wall") or has("roof") or has("floor") then
		for i = -1, 1 do
			add(list, parent, "Stripe", CFrame.new(i * 1.1, 0, 0), V(1.1, 3, 0.7), if i == 0 then Kit.cream else c)
		end
		add(list, parent, "Top", CFrame.new(0, 1.8, 0), V(3.8, 0.6, 1), Kit.navy)
	elseif has("garden") then
		add(list, parent, "Stick", CFrame.new(0, -0.9, 0), V(0.4, 2.2, 0.4), Kit.cream)
		add(list, parent, "Pop", CFrame.new(0, 1, 0), V(2.4, 2.4, 2.4), c, ball, true)
	elseif has("helper") then
		add(list, parent, "Body", CFrame.new(0, 0, 0), V(2.6, 2.6, 2.6), Kit.mint, ball)
		for _, dx in { -0.6, 0.6 } do
			add(list, parent, "Eye", CFrame.new(dx, 0.5, 1.2), V(0.6, 0.6, 0.6), Kit.navy, ball)
		end
	elseif has("belt") then
		add(list, parent, "Belt", CFrame.new(0, 0, 0), V(3.8, 0.8, 1.8), Kit.navy)
		add(list, parent, "Stripe", CFrame.new(0, 0.5, 0), V(3.8, 0.25, 0.4), Kit.mint, nil, true)
		add(list, parent, "Candy", CFrame.new(-1, 0.9, 0), V(1, 1, 1), c, ball)
	else -- glazer, shaker, wrapper, waterfall: a candy arch
		for _, dz in { -1.4, 1.4 } do
			add(list, parent, "Post", CFrame.new(0, -0.4, dz), V(0.7, 2.6, 0.7), c)
		end
		add(list, parent, "Bar", CFrame.new(0, 1.2, 0), V(1, 0.8, 3.6), Kit.cream)
		for i = -1, 1 do
			add(list, parent, "Drop", CFrame.new(0, 0.5, i * 1.1), V(0.7, 0.7, 0.7), c, ball, true)
		end
	end
	return list
end

local function textLabel(parent: Instance, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.TextColor3 = color
	t.TextScaled = true
	t.Text = ""
	t.Parent = parent
	return t
end

local function watchSurprise()
	local active: Model? = nil
	local offset = CFrame.identity
	local radius = 0
	local function track(node: Instance)
		if node:IsA("Model") and string.sub(node.Name, 1, 8) == "Surprise" then
			active = node
			local bounds, extent = node:GetBoundingBox()
			offset = node:GetPivot():ToObjectSpace(bounds)
			radius = extent.Magnitude / 2
		end
	end
	for _, node in workspace:GetChildren() do
		track(node)
	end
	local connection = workspace.ChildAdded:Connect(track)
	local function avoid(camera: Camera, rect: Layout.Rect): boolean
		local node = active
		if not node or not node.Parent then
			return false
		end
		local center = (node:GetPivot() * offset).Position
		local point = camera:WorldToScreenPoint(center)
		if point.Z <= 0 then
			return false
		end
		local edge = camera:WorldToScreenPoint(center + camera.CFrame.RightVector * radius)
		local r = math.abs(edge.X - point.X) + 4
		return math.abs(point.X - rect.x - rect.w / 2) < r + rect.w / 2
			and math.abs(point.Y - rect.y - rect.h / 2) < r + rect.h / 2
	end
	return avoid, connection
end

return function(anchor: BasePart, info: Info): Handle
	local model = Kit.model(workspace, "GuidePad")
	local skirt = Kit.disc(model, "Skirt", 8.75, 0.2, Kit.cream)
	local rim = Kit.disc(model, "Rim", 8.2, 0.16, Kit.cream)
	local plate = Kit.disc(model, "Plate", 7.8, 0.3, Kit.navy)
	local fillPart = Kit.disc(model, "Fill", 0.2, 0.26, Kit.purple)
	local ring = Kit.disc(model, "Ring", 9.2, 0.1, Kit.mint, true)
	local dots: { Part } = {}
	for i = 1, 8 do
		dots[i] = Kit.part(model, "Dot", V(0.85, 0.85, 0.85), Kit.cream, ball)
	end
	local overlapsSurprise, watcher = watchSurprise()
	local board = Instance.new("ScreenGui")
	board.Name = "GuideOffer"
	board.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	board.ResetOnSpawn = false
	board.AutoLocalize = false
	board.Parent = game:GetService("Players").LocalPlayer.PlayerGui
	local size = Vector2.zero
	local map = Layout.compute(0, 0)
	local panel = Instance.new("Frame")
	panel.Visible = false
	panel.BackgroundColor3 = Kit.navy
	panel.BorderSizePixel = 0
	panel.Parent = board
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Color = Kit.cream
	stroke.Thickness = 2
	stroke.Parent = panel
	local padUi = Instance.new("UIPadding")
	padUi.PaddingTop = UDim.new(0.08, 0)
	padUi.PaddingBottom = UDim.new(0.08, 0)
	padUi.PaddingLeft = UDim.new(0.04, 0)
	padUi.PaddingRight = UDim.new(0.04, 0)
	padUi.Parent = panel
	local nameLabel = textLabel(panel, Kit.cream)
	nameLabel.Size = UDim2.fromScale(1, 0.52)
	local priceLabel = textLabel(panel, Kit.gold)
	priceLabel.Position = UDim2.fromScale(0, 0.52)
	priceLabel.Size = UDim2.fromScale(1, 0.48)

	local current = info
	local icon = buildIcon(model, current)
	local coins = 0
	local shownFill = 0
	local faded = 0
	local wasAffordable = false
	local pop = 0

	local function refreshText()
		nameLabel.Text = current.name
		nameLabel.Font = Language.font(nameLabel.Text)
		priceLabel.Text = if current.price <= 0 then (current.caption or Language.t("free")) else format(current.price)
		priceLabel.Font = Language.font(priceLabel.Text)
	end
	refreshText()

	local function step(dt: number, now: number)
		if not anchor.Parent then
			panel.Visible = false
			model.Parent = nil
			return
		end
		local fill = Logic.fill(coins, current.price)
		local affordable = Logic.affordable(coins, current.price)
		if affordable and not wasAffordable then
			pop = 0.4
		end
		wasAffordable = affordable
		pop = math.max(0, pop - dt)
		shownFill = Kit.damp(shownFill, fill, 8, dt)

		local base = CFrame.new(anchor.Position)
		skirt.CFrame = Kit.flat(base * CFrame.new(0, 0.06, 0))
		rim.CFrame = Kit.flat(base * CFrame.new(0, 0.2, 0))
		plate.CFrame = Kit.flat(base * CFrame.new(0, 0.36, 0))
		local diameter = math.max(0.2, 7.0 * math.sqrt(shownFill))
		fillPart.Size = V(0.26, diameter, diameter)
		fillPart.CFrame = Kit.flat(base * CFrame.new(0, 0.52, 0))
		-- Smooth plastic only: when affordable, just the thin outline glows, never the whole plate.
		fillPart.Color = if affordable then Kit.mint else Kit.purple
		fillPart.Material = Enum.Material.SmoothPlastic
		local pulse = 0.5 + 0.5 * math.sin(now * 5)
		ring.CFrame = Kit.flat(base * CFrame.new(0, 0.02, 0))
		ring.Transparency = if affordable then 0.25 + 0.3 * pulse else 1
		plate.Color = Kit.navy
		for i, dot in dots do
			local angle = (i - 1) / #dots * math.pi * 2
			dot.CFrame = base * CFrame.new(math.cos(angle) * 4.05, 0.35, math.sin(angle) * 4.05)
			local lit = shownFill >= i / #dots - 0.001
			dot.Color = if lit then (if affordable then Kit.mint else Kit.gold) else Kit.cream
			dot.Material = Enum.Material.SmoothPlastic
		end
		local popLift = 0.7 * math.sin(math.clamp(pop / 0.4, 0, 1) * math.pi)
		local bob = 0.25 * math.sin(now * 2.2) + (if affordable then 0.15 * math.sin(now * 6) else 0)
		local pivot = base * CFrame.new(0, 3 + bob + popLift, 0) * CFrame.Angles(0, now * 0.7 % (math.pi * 2), 0)
		-- whoever stands on the pad is inside the icon, so it fades away and the player stays visible
		local character = game:GetService("Players").LocalPlayer.Character
		local away = if character then (character:GetPivot().Position - anchor.Position) * V(1, 0, 1) else V(99, 0, 0)
		-- the same for a camera close to the icon (it is a dark silhouette when unaffordable and filled the lower
		-- corner of the first view, hiding the machine): fully solid from 26 studs, nearly gone at 12
		local view = workspace.CurrentCamera
		local near = if view then math.clamp((26 - (view.CFrame.Position - pivot.Position).Magnitude) / 14, 0, 1) else 0
		faded = Kit.damp(faded, math.max(if away.Magnitude < 5 then 0.88 else 0, 0.92 * near), 10, dt)
		for _, item in icon do
			item.part.CFrame = pivot * item.offset
			item.part.Transparency = faded
			if affordable then
				item.part.Color = item.color
				item.part.Material = item.material
			else
				item.part.Color = SILHOUETTE
				item.part.Material = Enum.Material.SmoothPlastic
			end
		end
		-- When the player can pay, the label hops and the price swells (about one hop per second).
		local hop = if affordable then math.abs(math.sin(now * 3.6)) else 0
		local origin = anchor.Position + V(0, 7.0 + 0.2 * math.sin(now * 2.2) + 0.3 * hop, 0)
		local camera = workspace.CurrentCamera
		-- Levels/Pads owns all captions whenever more than one offer is available.
		if
			camera
			and not anchor.Parent:FindFirstChild("PadA1")
			and (camera.CFrame.Position - origin).Magnitude <= 55
		then
			local safe = board.AbsoluteSize
			if safe ~= size then
				size = safe
				map = Layout.compute(size.X, size.Y)
			end
			local point = camera:WorldToScreenPoint(origin)
			local r = if point.Z > 0 then Layout.offer(map, point.X, point.Y) else nil
			if r and overlapsSurprise(camera, r) then
				-- Near the centre both shoulders are close enough to the same pad.
				local other = if math.abs(point.X - size.X / 2) < r.w
					then Layout.offer(map, size.X - point.X, point.Y)
					else nil
				r = if other and not overlapsSurprise(camera, other) then other else nil
			end
			panel.Visible = r ~= nil
			if r then
				panel.Size = UDim2.fromOffset(r.w, r.h)
				panel.Position = UDim2.fromOffset(r.x, r.y)
			end
		else
			panel.Visible = false
		end
		priceLabel.Position = UDim2.fromScale(0, 0.52 - 0.025 * hop)
		priceLabel.Size = UDim2.fromScale(1, 0.48 + 0.05 * hop)
		priceLabel.TextColor3 = if affordable then Kit.mint else Kit.gold
		stroke.Color = if affordable then Kit.mint else Kit.cream
	end
	Kit.add(step)

	return {
		update = function(newCoins: number, newInfo: Info?)
			coins = newCoins
			if
				newInfo
				and (newInfo.id ~= current.id or newInfo.kind ~= current.kind or newInfo.color ~= current.color)
			then
				for _, item in icon do
					item.part:Destroy()
				end
				current = newInfo
				icon = buildIcon(model, current)
				refreshText()
			elseif newInfo then
				current = newInfo
				refreshText()
			end
		end,
		destroy = function()
			watcher:Disconnect()
			board:Destroy()
			Kit.remove(step)
			model:Destroy()
		end,
	}
end
