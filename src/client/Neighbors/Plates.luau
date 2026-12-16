--!strict
-- The town from far away, client side only: a big plate over every occupied factory
-- (owner name, rebirths and factory size, ⭐ when the player has any, ♥ from Social),
-- a friendly board and light balloons on free plots, and pooled fireworks when a
-- neighbor starts a Sugar Fever or buys a machine. Nothing here touches money.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local client = script.Parent.Parent
local Scope = require(client.App.Scope)
local Language = require(client.Language)
local Quality = require(client.Quality)
local A = require(client.Ui.Art)
local Config = require(shared.Neighbors.Config)
local Logic = require(shared.Neighbors.Logic)
local Text = require(shared.Neighbors.Text)
local Purchases = require(shared.Purchases)
local Settings = require(shared.Settings)

local Plates = {}
local TOTAL = #Purchases.purchases
local PALETTE =
	{ Color3.fromHex("FF6FB5"), Color3.fromHex("5FE3B4"), Color3.fromHex("FFCA44"), Color3.fromHex("965AEB") }

type Site = {
	plot: Model,
	plate: BillboardGui,
	name: TextLabel,
	sub: TextLabel,
	free: BillboardGui,
	freeText: TextLabel,
	decor: { BasePart },
	ownerConns: { RBXScriptConnection },
}

local function anchor(parent: Instance, at: CFrame): Part
	local p = Instance.new("Part")
	p.Name = "NeighborAnchor"
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = at
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Transparency = 1
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function label(parent: Instance, y: number, h: number, color: Color3, maxSize: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Text = ""
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(0, y)
	l.Size = UDim2.fromScale(1, h)
	l.TextColor3 = color
	l.TextScaled = true
	l.AutoLocalize = false
	l.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.MinTextSize = 8
	limit.Parent = l
	return l
end

function Plates.start()
	local scope = Scope.new()
	local sites: { [Model]: Site } = {}
	local rng = Random.new()

	-- A fixed pool of firework balls: a burst never creates a part, it borrows some.
	local fxFolder = Instance.new("Folder")
	fxFolder.Name = "NeighborFx"
	fxFolder.Parent = workspace
	scope.add(function()
		fxFolder:Destroy()
	end)
	type Ball = { part: Part, vel: Vector3, life: number, span: number }
	local balls: { Ball } = {}
	for i = 1, Config.fireworkParts * 2 do
		local p = Instance.new("Part")
		p.Name = "Firework"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(1.05, 1.05, 1.05)
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Transparency = 1
		p.Color = PALETTE[(i - 1) % #PALETTE + 1]
		p.Parent = fxFolder
		balls[i] = { part = p, vel = Vector3.zero, life = 0, span = 1 }
	end
	local fxConn: RBXScriptConnection? = nil
	local function fxStop()
		if fxConn then
			fxConn:Disconnect()
			fxConn = nil
		end
	end
	scope.add(fxStop)
	local function fxStart()
		if fxConn then
			return
		end
		fxConn = RunService.RenderStepped:Connect(function(dt: number)
			local alive = false
			local step = math.min(dt, 1 / 20)
			for _, b in balls do
				if b.life > 0 then
					alive = true
					b.life -= step
					b.vel = Vector3.new(b.vel.X, b.vel.Y - 16 * step, b.vel.Z)
					local part = b.part
					part.CFrame = part.CFrame + b.vel * step
					part.Transparency = if b.life > 0 then 1 - math.max(b.life / b.span, 0) else 1
				end
			end
			if not alive then
				fxStop()
			end
		end)
	end

	local api = {}

	function api.celebrate(index: number)
		local plot = workspace:FindFirstChild("Plot" .. index)
		if not plot or not plot:IsA("Model") then
			return
		end
		local at = plot:GetPivot() * CFrame.new(0, Config.fireworkHeight, 0)
		local want = if Quality.level >= 3
			then Config.fireworkParts
			elseif Quality.level == 2 then math.floor(Config.fireworkParts * 0.65)
			else math.floor(Config.fireworkParts * 0.35)
		local used = 0
		for _, b in balls do
			if used >= want then
				break
			end
			if b.life <= 0 then
				used += 1
				local angle = rng:NextNumber(0, math.pi * 2)
				local flat = rng:NextNumber(2, 8)
				b.vel = Vector3.new(math.cos(angle) * flat, rng:NextNumber(6, 12), math.sin(angle) * flat)
				b.span = rng:NextNumber(0.9, 1.4)
				b.life = b.span
				b.part.CFrame = at
				b.part.Transparency = 0
			end
		end
		if used > 0 then
			fxStart()
		end
	end

	local function refresh(site: Site)
		for _, c in site.ownerConns do
			c:Disconnect()
		end
		table.clear(site.ownerConns)
		local owner = site.plot:GetAttribute("Owner")
		local who = if type(owner) == "number" then Players:GetPlayerByUserId(owner) else nil
		site.plate.Enabled = who ~= nil
		site.free.Enabled = who == nil
		for _, part in site.decor do
			part.Transparency = if who == nil then 0 else 1
		end
		if not who then
			site.freeText.Text = Text(Language.get(), "freePlot")
			site.freeText.Font = Language.font(site.freeText.Text)
			return
		end
		local function draw()
			local factory = site.plot:FindFirstChild("Factory")
			local name = Logic.shortName(who.DisplayName)
			site.name.Text = if name ~= "" then name else who.Name
			site.name.Font = Language.font(site.name.Text)
			site.sub.Text = Logic.plateSub(
				who:GetAttribute("Rebirths"),
				if factory then factory:GetAttribute("Count") else 0,
				TOTAL,
				who:GetAttribute("Stars"),
				site.plot:GetAttribute("Likes")
			)
			site.sub.Font = Language.font(site.sub.Text)
		end
		draw()
		for _, attr in { "Rebirths", "Stars" } do
			table.insert(site.ownerConns, who:GetAttributeChangedSignal(attr):Connect(draw))
		end
		table.insert(site.ownerConns, site.plot:GetAttributeChangedSignal("Likes"):Connect(draw))
		local function bindFactory(factory: Instance?)
			if factory then
				table.insert(site.ownerConns, factory:GetAttributeChangedSignal("Count"):Connect(draw))
			end
			draw()
		end
		bindFactory(site.plot:FindFirstChild("Factory"))
		table.insert(
			site.ownerConns,
			site.plot.ChildAdded:Connect(function(child: Instance)
				if child.Name == "Factory" then
					bindFactory(child)
				end
			end)
		)
		table.insert(
			site.ownerConns,
			site.plot.ChildRemoved:Connect(function(child: Instance)
				if child.Name == "Factory" then
					draw()
				end
			end)
		)
	end

	local function attach(plot: Model)
		if sites[plot] then
			return
		end
		local model = Instance.new("Model")
		model.Name = "NeighborPlate"
		model.Parent = plot
		local pivot = plot:GetPivot()

		local plateAnchor = anchor(model, pivot * CFrame.new(0, Config.plateHeight, 0))
		local plate = Instance.new("BillboardGui")
		plate.Name = "Plate"
		plate.Adornee = plateAnchor
		plate.Size = UDim2.fromOffset(250, 64)
		plate.MaxDistance = Config.plateDistance
		plate.LightInfluence = 0
		plate.AlwaysOnTop = false
		plate.Parent = plateAnchor
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = A.ink
		back.BackgroundTransparency = 0.22
		back.BorderSizePixel = 0
		back.Parent = plate
		A.round(back, 14)
		A.stroke(back, A.pink, 2)
		local name = label(back, 0.04, 0.52, A.cream, 22)
		local sub = label(back, 0.56, 0.4, A.gold, 16)

		local freeAnchor = anchor(model, pivot * CFrame.new(-14, Config.freeHeight, 20.4))
		local free = Instance.new("BillboardGui")
		free.Name = "FreePlot"
		free.Adornee = freeAnchor
		free.Size = UDim2.fromOffset(240, 46)
		free.MaxDistance = Config.plateDistance
		free.LightInfluence = 0
		free.AlwaysOnTop = false
		free.Parent = freeAnchor
		local freeBack = Instance.new("Frame")
		freeBack.Size = UDim2.fromScale(1, 1)
		freeBack.BackgroundColor3 = A.ink
		freeBack.BackgroundTransparency = 0.22
		freeBack.BorderSizePixel = 0
		freeBack.Parent = free
		A.round(freeBack, 14)
		A.stroke(freeBack, A.mint, 2)
		local freeText = label(freeBack, 0.08, 0.84, A.mint, 17)

		-- Three candy balloons by the gate of a free plot, hidden the moment someone moves in.
		local decor: { BasePart } = {}
		for i, dx in { -7, -2, 3 } do
			local pole = anchor(model, pivot * CFrame.new(dx, 2.2, 24.5))
			pole.Name = "BalloonPole"
			pole.Size = Vector3.new(0.18, 4.4, 0.18)
			pole.Color = A.cream
			pole.Transparency = 0
			table.insert(decor, pole)
			local ball = anchor(model, pivot * CFrame.new(dx, 5.2 + (i % 2) * 0.7, 24.5))
			ball.Name = "Balloon"
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.new(1.7, 1.9, 1.7)
			ball.Material = Enum.Material.Neon
			ball.Color = PALETTE[(i - 1) % #PALETTE + 1]
			ball.Transparency = 0
			table.insert(decor, ball)
		end

		local site: Site = {
			plot = plot,
			plate = plate,
			name = name,
			sub = sub,
			free = free,
			freeText = freeText,
			decor = decor,
			ownerConns = {},
		}
		sites[plot] = site
		scope.listen(plot:GetAttributeChangedSignal("Owner"), function()
			refresh(site)
		end)
		scope.add(function()
			for _, c in site.ownerConns do
				c:Disconnect()
			end
			model:Destroy()
			sites[plot] = nil
		end)
		refresh(site)
	end

	for i = 1, Settings.plots do
		local plot = workspace:FindFirstChild("Plot" .. i)
		if plot and plot:IsA("Model") then
			attach(plot)
		end
	end
	scope.listen(workspace.ChildAdded, function(child: Instance)
		if child:IsA("Model") and string.match(child.Name, "^Plot%d+$") then
			attach(child)
		end
	end)
	scope.listen(Language.changed, function()
		for _, site in sites do
			refresh(site)
		end
	end)
	-- A player may be registered after the Owner attribute: redraw that plot when they appear.
	scope.listen(Players.PlayerAdded, function(who: Player)
		for _, site in sites do
			if site.plot:GetAttribute("Owner") == who.UserId then
				refresh(site)
			end
		end
	end)

	api.destroy = scope.destroy
	return api
end

return Plates
