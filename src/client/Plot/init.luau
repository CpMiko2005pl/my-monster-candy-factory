--!strict
-- Plot dressing, client side only: fence, path, lanterns, candy bushes, the owner's name sign,
-- walking helper monsters and a first-machine preview (ghost machine + candy trail to the pile).
-- Nothing here touches money or progress. Budget and layout: Layout.luau, tests/plot_layout.luau, docs/START.md.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Settings = require(shared:WaitForChild("Settings"))
local Quality = require(script.Parent:WaitForChild("Quality"))
local Language = require(script.Parent:WaitForChild("Language"))
local Layout = require(script.Layout)
local Helpers = require(script.Helpers)

local V = Vector3.new
local CREAM = Color3.fromHex("FFF1DC")
local GHOST_ALPHA = 0.45

type GhostPiece = { part: Part, offset: CFrame }
type Site = {
	plot: Model,
	pivot: CFrame,
	model: Model,
	helpers: { Helpers.Helper },
	trail: { Part },
	ghostModel: Model,
	ghost: { GhostPiece },
	signLabels: { TextLabel },
	gateLights: { PointLight },
	count: number?, -- factory purchases; nil while the plot has no factory
	trailShown: boolean,
	ghostShown: boolean,
	wait: number,
	cleanup: { () -> () },
}

local sites: { [Model]: Site } = {}
local connection: RBXScriptConnection? = nil
local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}
local stats = { ms = 0, moved = 0, parts = 0 }

local function basePart(parent: Instance, name: string, size: Vector3, color: Color3, glow: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function listen(site: Site, signal: RBXScriptSignal, fn: (...any) -> ())
	local c = signal:Connect(fn)
	table.insert(site.cleanup, function()
		c:Disconnect()
	end)
end

local function refreshSign(site: Site)
	local owner = site.plot:GetAttribute("Owner")
	local player = if typeof(owner) == "number" then Players:GetPlayerByUserId(owner) else nil
	local text = Layout.signText(if player then player.DisplayName else nil)
	for _, label in site.signLabels do
		label.Text = text
		label.Font = Language.font(text)
	end
	local own = player ~= nil and player == Players.LocalPlayer
	for _, light in site.gateLights do
		light.Enabled = own and Quality.level > 1
	end
end

local function refreshPreview(site: Site)
	local count = site.count
	site.ghostShown = count ~= nil and count == 0
	site.trailShown = count ~= nil and count <= 1
	site.ghostModel.Parent = if site.ghostShown then site.model else nil
	local target = if site.trailShown then 0.15 else 1
	for _, orb in site.trail do
		if orb.Transparency ~= target then
			orb.Transparency = target
		end
	end
end

local function buildGhost(site: Site)
	local model = Instance.new("Model")
	model.Name = "FirstMachinePreview"
	local at = { x = Layout.ghost.x, z = Layout.ghost.z }
	local pink = Color3.fromHex("FF4075")
	local leaf = Color3.fromHex("50C85D")
	local parts: { GhostPiece } = {}
	local function add(name: string, size: Vector3, color: Color3, pos: Vector3, shape: Enum.PartType?)
		local p = basePart(model, name, size, color)
		p.Shape = shape or Enum.PartType.Block
		p.Transparency = GHOST_ALPHA
		local flat = if shape == Enum.PartType.Cylinder then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity
		table.insert(parts, { part = p, offset = CFrame.new(at.x + pos.X, pos.Y, at.z + pos.Z) * flat })
	end
	local drum = Enum.PartType.Cylinder
	local ball = Enum.PartType.Ball
	add("Base", V(1, 4.4, 4.4), Color3.fromHex("2A2350"), V(0, 0.95, 0), drum)
	add("Vat", V(3.6, 4, 4), pink, V(0, 3.4, 0), drum)
	add("Cap", V(0.35, 4.3, 4.3), CREAM, V(0, 5.4, 0), drum)
	add("Berry", V(3.2, 3.2, 3.2), pink, V(0, 7.2, 0), ball)
	add("Leaf", V(0.35, 1.6, 1.6), leaf, V(0, 8.9, 0), drum)
	add("Chute", V(1.7, 1.7, 2.2), CREAM, V(0, 2.8, 2.9))
	add("Eye", V(0.95, 0.95, 0.95), CREAM, V(-0.75, 4.5, 1.75), ball)
	add("Eye", V(0.95, 0.95, 0.95), CREAM, V(0.75, 4.5, 1.75), ball)
	site.ghostModel = model
	site.ghost = parts
end

local function buildSign(site: Site, board: Part)
	for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do -- readable arriving and from inside
		local gui = Instance.new("SurfaceGui")
		gui.Name = "OwnerName"
		gui.Face = face
		gui.PixelsPerStud = 60
		gui.LightInfluence = 0
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = CREAM
		label.TextScaled = true
		label.Parent = gui
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 90
		limit.MinTextSize = 10
		limit.Parent = label
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.12, 0)
		pad.PaddingBottom = UDim.new(0.12, 0)
		pad.PaddingLeft = UDim.new(0.05, 0)
		pad.PaddingRight = UDim.new(0.05, 0)
		pad.Parent = label
		table.insert(site.signLabels, label)
	end
end

local TRAIL_COLORS = { "FF6FB5", "5FE3B4", "FFCA44" }

local function attach(plot: Model, slot: number): Site
	local pivot = plot:GetPivot()
	local model = Instance.new("Model")
	model.Name = "PlotDressing"
	model.Parent = plot
	local site: Site = {
		plot = plot,
		pivot = pivot,
		model = model,
		helpers = {},
		trail = {},
		ghostModel = Instance.new("Model"),
		ghost = {},
		signLabels = {},
		gateLights = {},
		count = nil,
		trailShown = false,
		ghostShown = false,
		wait = slot * 0.01, -- stagger plots so they do not all redraw in one frame
		cleanup = {},
	}
	local globes: { Part } = {}
	for _, spec in Layout.pieces() do
		local p = basePart(model, spec.name, V(spec.sx, spec.sy, spec.sz), Color3.fromHex(spec.color), spec.glow)
		if spec.shape == "ball" then
			p.Shape = Enum.PartType.Ball
			p.CFrame = pivot * CFrame.new(spec.x, spec.y, spec.z)
		elseif spec.shape == "disc" then
			p.Shape = Enum.PartType.Cylinder
			p.CFrame = pivot * CFrame.new(spec.x, spec.y, spec.z) * CFrame.Angles(0, 0, math.pi / 2)
		else
			p.CFrame = pivot * CFrame.new(spec.x, spec.y, spec.z)
		end
		if spec.name == "SignBoard" then
			buildSign(site, p)
		elseif spec.name == "LanternGlobe" then
			table.insert(globes, p)
		end
	end
	for i = 1, 2 do -- warm light at the gate, own plot only (lit in refreshSign)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("FFCA44")
		light.Range = 13
		light.Brightness = 1.1
		light.Enabled = false
		light.Parent = globes[i]
		table.insert(site.gateLights, light)
	end
	for i = 1, #Layout.routes do
		table.insert(site.helpers, Helpers.create(model, i, slot))
	end
	for i = 1, Layout.trailCount(3) do
		local orb =
			basePart(model, "TrailCandy", V(0.85, 0.85, 0.85), Color3.fromHex(TRAIL_COLORS[(i - 1) % 3 + 1]), true)
		orb.Shape = Enum.PartType.Ball
		orb.Transparency = 1
		orb.CFrame = pivot * CFrame.new(Layout.trail[1].x, Layout.trail[1].y, Layout.trail[1].z)
		table.insert(site.trail, orb)
	end
	buildGhost(site)
	-- Factory and Count decide whether the first-machine preview shows.
	local function bindFactory(factory: Instance?)
		site.count = if factory then (factory:GetAttribute("Count") or 0) else nil
		refreshPreview(site)
	end
	listen(site, plot.ChildAdded, function(child: Instance)
		if child.Name == "Factory" then
			bindFactory(child)
			listen(site, child:GetAttributeChangedSignal("Count"), function()
				bindFactory(child)
			end)
		end
	end)
	listen(site, plot.ChildRemoved, function(child: Instance)
		if child.Name == "Factory" then
			bindFactory(nil)
		end
	end)
	local factory = plot:FindFirstChild("Factory")
	if factory then
		bindFactory(factory)
		listen(site, factory:GetAttributeChangedSignal("Count"), function()
			bindFactory(factory)
		end)
	end
	listen(site, plot:GetAttributeChangedSignal("Owner"), function()
		refreshSign(site)
	end)
	refreshSign(site)
	sites[plot] = site
	return site
end

local function detach(site: Site)
	for i = #site.cleanup, 1, -1 do
		site.cleanup[i]()
	end
	site.model:Destroy()
	site.ghostModel:Destroy()
	sites[site.plot] = nil
end

local function step(dt: number)
	local began = os.clock()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	table.clear(movedParts)
	table.clear(movedFrames)
	local helpersShown = Layout.helperCount(Quality.level)
	local orbsShown = Layout.trailCount(Quality.level)
	for _, site in sites do
		local interval = Quality.interval(camera, site.pivot.Position, 34)
		if interval == nil then
			continue -- off screen: helpers simply wait
		end
		site.wait += dt
		if site.wait < interval then
			continue
		end
		site.wait = 0
		for i, helper in site.helpers do
			if i <= helpersShown then
				Helpers.setVisible(helper, true)
				Helpers.pose(helper, site.pivot, now, movedParts, movedFrames)
			else
				Helpers.setVisible(helper, false)
			end
		end
		if site.trailShown then
			for i, orb in site.trail do
				if i <= orbsShown then
					local x, y, z = Layout.onTrail(Layout.trailAt(i, orbsShown, now))
					table.insert(movedParts, orb)
					table.insert(movedFrames, site.pivot * CFrame.new(x, y, z))
				elseif orb.Transparency ~= 1 then
					orb.Transparency = 1
				end
			end
		end
		if site.ghostShown then
			local bob = 0.16 * math.sin(now * 1.8)
			local alpha = GHOST_ALPHA + 0.09 * math.sin(now * 2.3)
			for _, piece in site.ghost do
				piece.part.Transparency = alpha
				table.insert(movedParts, piece.part)
				table.insert(movedFrames, site.pivot * CFrame.new(0, bob, 0) * piece.offset)
			end
		end
	end
	if #movedParts > 0 then
		workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	stats.moved = #movedParts
	local ms = (os.clock() - began) * 1000
	stats.ms += (ms - stats.ms) * 0.05
end

local Plot = {}

function Plot.stats(): { ms: number, moved: number, parts: number }
	local parts = 0
	for _ in sites do
		parts += Layout.partCount(Quality.level)
	end
	stats.parts = parts
	return stats
end

-- Safe to call once; returns a destroy function that is safe to call twice.
function Plot.start(): () -> ()
	if connection then
		return function() end
	end
	local cleanup: { () -> () } = {}
	for i = 1, Settings.plots do
		local found = workspace:FindFirstChild("Plot" .. i)
		if found and found:IsA("Model") then
			attach(found, i)
		end
	end
	local added = workspace.ChildAdded:Connect(function(child: Instance)
		local n = tonumber(string.match(child.Name, "^Plot(%d+)$") or "")
		if n and child:IsA("Model") and not sites[child :: Model] then
			attach(child :: Model, n)
		end
	end)
	table.insert(cleanup, function()
		added:Disconnect()
	end)
	local removed = workspace.ChildRemoved:Connect(function(child: Instance)
		local site = sites[child :: Model]
		if site then
			detach(site)
		end
	end)
	table.insert(cleanup, function()
		removed:Disconnect()
	end)
	table.insert(
		cleanup,
		Quality.onChange(function()
			for _, site in sites do
				refreshSign(site) -- gate lights follow the level
			end
		end)
	)
	connection = RunService.PreRender:Connect(step)
	local dead = false
	return function()
		if dead then
			return
		end
		dead = true
		if connection then
			connection:Disconnect()
			connection = nil
		end
		for i = #cleanup, 1, -1 do
			cleanup[i]()
		end
		local list: { Site } = {}
		for _, site in sites do
			table.insert(list, site)
		end
		for _, site in list do
			detach(site)
		end
	end
end

return Plot
