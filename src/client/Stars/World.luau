--!strict
local players = game:GetService("Players")
local client = script.Parent.Parent
local Scope = require(client.App.Scope)
local A = require(client.Ui.Art)
local Layout = require(client.Ui.Layout)
local run = game:GetService("RunService")
local guiService = game:GetService("GuiService")
local Language = require(client.Language)
local text = require(game:GetService("ReplicatedStorage").Shared.Stars.Text)
local World = { stall = Vector3.new(-33, 0, -6.5) }
local SIGN_LIFT, SIGN_LIFT_MIN = 5.8, 3.4 -- studs above the counter: normal height and the lowest it slides to
local V = Vector3.new
local function part(parent: Instance, cf: CFrame, size: Vector3, color: Color3, ball: boolean?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanQuery = false
	p.CanTouch = false
	p.CanCollide = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.Color = color
	p.CFrame = cf
	if ball then
		p.Shape = Enum.PartType.Ball
	end
	p.Parent = parent
	return p
end
local function badge(parent: Instance, anchor: BasePart, value: string, height: number, size: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "StarBadge"
	gui.Adornee = anchor
	gui.Size = UDim2.fromScale(size, size)
	gui.MaxDistance = 80
	gui.StudsOffsetWorldSpace = V(0, height, 0)
	gui.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Text = value
	l.AutoLocalize = false
	l.Parent = gui
	gui.Parent = parent
	return gui
end

local function decorate(folder: Instance, belt: BasePart, owner: Player)
	local function has(id: string)
		return (owner:GetAttribute("Star_" .. id) or 0) > 0
	end
	local cf = belt.CFrame
	local half = belt.Size.X / 2
	for _, side in { -1, 1 } do
		local edge = cf * CFrame.new(0, 0, side * (belt.Size.Z / 2 + 0.13))
		if has("mint") or has("berry") then
			-- Candy stripes that stand out from the purple belt: two bright colors take turns, a glossy gleam on
			-- every segment and a round bead on top. Mint is bright and deep green, berry is pink-cream, both together mix.
			local mint, berry = Color3.fromHex("38F2B0"), Color3.fromHex("FF2E8A")
			local light = Color3.fromHex("FFFFFF")
			local pair = if has("mint") and has("berry")
				then { mint, berry }
				elseif has("mint") then { mint, Color3.fromHex("0E8A78") }
				else { berry, Color3.fromHex("FFD6EA") }
			local bead = if has("mint") and has("berry") then light elseif has("mint") then A.gold else light
			local count = 10
			local step = belt.Size.X / count
			for i = 1, count do
				local at = edge * CFrame.new(-half + step * (i - 0.5), 0.55, 0)
				local bar = part(folder, at, V(step - 0.1, 1.9, 0.55), pair[1 + i % 2])
				bar.Reflectance = 0.12
				local ball = part(folder, at * CFrame.new(0, 1.15, 0), Vector3.one * 0.85, bead, true)
				ball.Reflectance = 0.2
			end
		end
		local endPost = cf * CFrame.new(half - 1, 0, side * 3)
		if has("lamp") then
			part(folder, endPost * CFrame.new(0, 2, 0), V(0.35, 5, 0.35), A.purple)
			part(folder, endPost * CFrame.new(0, 4.7, 0), V(2.3, 2.3, 2.3), A.gold, true).Material = Enum.Material.Neon
			part(folder, endPost * CFrame.new(0, 5.9, 0), V(1, 1, 1), A.pink, true)
		end
		local id = if side == 1 then "crown" else "bow"
		if has(id) then
			local globe = part(folder, cf * CFrame.new(-half, 2, 3 * side), V(2, 2, 2), A.purple, true)
			badge(folder, globe, if side == 1 then "👑" else "🎀", 1.3, 2.6)
		end
	end
end

function World.preview(card: Frame, id: string, middle: number)
	local view = Instance.new("ViewportFrame")
	view.Name = "Preview"
	view.Size = UDim2.fromOffset(40, 40)
	view.Position = UDim2.fromOffset(0, middle - 20)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(193, 189, 213)
	view.LightDirection = V(-1, -2, -2)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	camera.CFrame = CFrame.lookAt(V(0, 0, 9), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	if id == "lamp" then
		part(view, CFrame.new(0, -1, 0), V(0.7, 3, 0.7), A.purple)
		part(view, CFrame.new(0, 0.6, 0), Vector3.one * 3, A.gold, true)
		part(view, CFrame.new(0, 2, 0), Vector3.one, A.pink, true)
	elseif id == "crown" then
		part(view, CFrame.new(0, -0.8, 0), V(4, 1.3, 1), A.gold)
		for i = -1, 1 do
			part(view, CFrame.new(i * 1.6, 0.5, 0) * CFrame.Angles(0, 0, -i * 0.25), V(0.85, 2.4, 1), A.gold)
		end
		part(view, CFrame.new(0, -0.6, 0.5), Vector3.one, A.pink, true)
	elseif id == "bow" then
		for i = -1, 1, 2 do
			part(view, CFrame.new(1.3 * i, 0.35, 0), Vector3.one * 2.35, A.pink, true)
			part(view, CFrame.new(0.77 * i, -0.98, 0) * CFrame.Angles(0, 0, i * 0.45), V(0.88, 2, 0.48), A.purple)
		end
		part(view, CFrame.new(0, 0, 0.7), Vector3.one * 1.5, A.gold, true)
	else
		camera.CFrame = CFrame.lookAt(V(3, 6, 6), Vector3.zero)
		part(view, CFrame.identity, V(4, 0.65, 2.4), A.ink)
		for i = -1, 1, 2 do
			part(view, CFrame.new(0, 0.2, 1.2 * i), V(4, 1, 0.48), if id == "mint" then A.mint else A.pink)
		end
		part(view, CFrame.new(0, 1, 0), Vector3.one * 1.5, if id == "mint" then A.blue else A.purple, true)
	end
	view.Parent = card
end

function World.start(gui: PlayerGui, open: () -> ())
	local scope = Scope.new()
	local booth = Instance.new("Model")
	booth.Name = "StarStall"
	local at = CFrame.new(World.stall) * CFrame.Angles(0, -math.pi / 2, 0)
	local base = part(booth, at * CFrame.new(0, 1.6, 0), V(8, 3.2, 4), A.purple)
	part(booth, at * CFrame.new(0, 3.3, 0), V(8.6, 0.4, 4.5), A.gold)
	local counter = part(booth, at * CFrame.new(0, 4.85, -0.75), V(3.2, 3.2, 3.2), A.mint, true)
	for _, s in { -1, 1 } do
		part(booth, at * CFrame.new(3.6 * s, 5.5, 0), V(0.4, 5, 0.4), A.mint)
		part(booth, at * CFrame.new(0.92 * s, 6.12, -0.75) * CFrame.Angles(0, 0, -0.45 * s), V(0.52, 1.15, 0.6), A.gold)
		part(booth, at * CFrame.new(0.59 * s, 5.18, -2.16), Vector3.one * 0.52, A.ink, true)
	end
	part(booth, at * CFrame.new(0, 4.55, -2.25), Vector3.one * 0.64, A.pink, true)
	for i = -2, 2 do
		local color = if i % 2 == 0 then A.pink else A.cream
		part(booth, at * CFrame.new(1.75 * i, 8, 0) * CFrame.Angles(-0.2, 0, 0), V(1.75, 0.55, 5.5), color)
		part(booth, at * CFrame.new(1.75 * i, 7.3, -2.52), Vector3.one * 1.75, color, true)
	end
	local jewel = part(booth, at * CFrame.new(0, 1.65, -2), Vector3.one * 1.85, A.gold, true)
	jewel.Material = Enum.Material.Neon
	local star = badge(booth, jewel, "★", 0, 3.8)
	star.StudsOffsetWorldSpace = V(1.05, 0, 0)
	local glyph = star:FindFirstChildOfClass("TextLabel")
	if glyph then
		glyph.Font = Enum.Font.BuilderSansExtraBold
		glyph.TextColor3 = A.gold
		glyph.TextStrokeColor3 = A.ink
		glyph.TextStrokeTransparency = 0
	end
	-- a child taps the green vendor, not only the little sign above it
	for _, tappable in { base, counter } do
		tappable.CanQuery = true
		local detector = Instance.new("ClickDetector")
		detector.MaxActivationDistance = 60
		detector.Parent = tappable
		scope.listen(detector.MouseClick, open)
	end
	booth.Parent = workspace
	local sign = Instance.new("BillboardGui")
	sign.Name = "StarStore"
	sign.Adornee = counter
	sign.StudsOffsetWorldSpace = V(0, SIGN_LIFT, 0)
	sign.Size = UDim2.fromOffset(168, 48)
	sign.MaxDistance = 42
	sign.AlwaysOnTop = true
	sign.Active = true
	sign.ResetOnSpawn = false
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = A.ink
	button.TextColor3 = A.gold
	button.TextScaled = true
	button.AutoLocalize = false
	A.round(button, 16)
	A.stroke(button, A.gold, 2)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 7)
	pad.PaddingRight = UDim.new(0, 7)
	pad.Parent = button
	button.Parent = sign
	sign.Parent = gui
	local function translate()
		button.Text = "⭐ " .. text(Language.get(), "shop")
		button.Font = Language.font(button.Text)
	end
	translate()
	scope.listen(Language.changed, translate)
	scope.listen(button.Activated, open)
	-- On a phone the sign stays smaller and slides down the booth while it would cover the mission card.
	local lift = SIGN_LIFT
	scope.listen(run.PreRender, function(dt: number)
		local camera = workspace.CurrentCamera
		if not camera or (counter.Position - camera.CFrame.Position).Magnitude > sign.MaxDistance + 6 then
			return
		end
		local view = camera.ViewportSize
		local inset = guiService:GetGuiInset()
		local map = Layout.compute(view.X, view.Y - inset.Y)
		local w, h = if map.phone then 150 else 168, if map.phone then 44 else 48
		if sign.Size.X.Offset ~= w then
			sign.Size = UDim2.fromOffset(w, h)
		end
		local card = map.mission
		local want = SIGN_LIFT
		while want > SIGN_LIFT_MIN do
			local point, on = camera:WorldToViewportPoint(counter.Position + V(0, want, 0))
			if
				not on
				or not Layout.overlaps(
					{ x = point.X - w / 2, y = point.Y - h / 2, w = w, h = h },
					{ x = card.x, y = card.y + inset.Y - 4, w = card.w, h = card.h + 8 }
				)
			then
				break
			end
			want -= 0.3
		end
		lift += math.clamp(want - lift, -dt * 12, dt * 12)
		sign.StudsOffsetWorldSpace = V(0, lift, 0)
	end)
	scope.add(function()
		booth:Destroy()
		sign:Destroy()
	end)

	local function watch(owner: Player)
		local sub = Scope.new()
		local folder = Instance.new("Folder")
		folder.Name = "StarDecor"
		local function refresh()
			folder:ClearAllChildren()
			folder.Parent = nil
			for _, plot in workspace:GetChildren() do
				if
					plot:IsA("Model")
					and plot:GetAttribute("Owner") == owner.UserId
					and string.match(plot.Name, "^Plot%d+$")
				then
					local belt = plot:FindFirstChild("Belt", true)
					if belt and belt:IsA("BasePart") then
						decorate(folder, belt, owner)
						folder.Parent = workspace
					end
				end
			end
		end
		for _, id in { "mint", "berry", "lamp", "bow", "crown" } do
			sub.listen(owner:GetAttributeChangedSignal("Star_" .. id), refresh)
		end
		for _, plot in workspace:GetChildren() do
			if plot:IsA("Model") and string.match(plot.Name, "^Plot%d+$") then
				sub.listen(plot:GetAttributeChangedSignal("Owner"), refresh)
				sub.listen(plot.DescendantAdded, function(o)
					if o.Name == "Belt" and plot:GetAttribute("Owner") == owner.UserId then
						refresh()
					end
				end)
				sub.listen(plot.DescendantRemoving, function(o)
					if o.Name == "Belt" and plot:GetAttribute("Owner") == owner.UserId then
						folder:ClearAllChildren()
					end
				end)
			end
		end
		refresh()
		sub.add(function()
			folder:Destroy()
		end)
		return sub.destroy
	end
	local owners: { [Player]: () -> () } = {}
	local function join(owner: Player)
		owners[owner] = watch(owner)
	end
	for _, owner in players:GetPlayers() do
		join(owner)
	end
	scope.listen(players.PlayerAdded, join)
	scope.listen(players.PlayerRemoving, function(owner)
		if owners[owner] then
			owners[owner]()
			owners[owner] = nil
		end
	end)
	scope.add(function()
		for _, remove in owners do
			remove()
		end
	end)

	-- The bow and the crown on pets are real pieces of the pet (client/Pets/Decor), nothing to add here.
	return scope.destroy
end
return World
