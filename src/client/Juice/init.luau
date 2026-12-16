--!strict
-- Juice: the answer to everything the player does. Floating numbers, coins that fly to the wallet, banners,
-- camera shake and cheering monsters, plus small things that happen in the background. See docs/SOK.md.
-- Others only call number, coins, banner, shake and cheer. Nothing here covers a button, a pad or the character,
-- nothing flashes the whole screen, nothing blinks more than 3 times a second.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local short = require(shared:WaitForChild("Format"))
local catalog = require(shared:WaitForChild("SoundCatalog"))
local Language = require(script.Parent.Language)
local Quality = require(script.Parent.Quality)
local Loop = require(script.Parent.Fx.Loop)
local Ambient = require(script.Ambient)
local Motion = require(script.Motion)
local Layout = require(script.Layout)
local Pace = require(script.Pace)
local Pool = require(script.Pool)
local Text = require(script.Text)
local Plan = require(script.Parent.Rebirth.Plan)
local Counter = require(script.Parent.Rebirth.Counter)
local RebirthText = require(script.Parent.Rebirth.Text)
local purchases = require(shared:WaitForChild("Purchases"))
local settings = require(shared:WaitForChild("Settings"))

local Juice = {}
local player = Players.LocalPlayer
local rng = Random.new()
local mobile = UserInputService.TouchEnabled
local limits = catalog.limits[if mobile then "mobile" else "desktop"]
local gold = Color3.fromHex("FFCA44")
local palette =
	{ Color3.fromHex("FF6FB5"), Color3.fromHex("5FE3B4"), Color3.fromHex("FFCA44"), Color3.fromHex("965AEB") }

local effectsOn = true
local gui: ScreenGui? = nil
local labelPool: Pool.Pool<TextLabel>? = nil
local dotPool: Pool.Pool<Frame>? = nil
local bannerBox: Frame? = nil
local bannerLabel: TextLabel? = nil
local bannerScale: UIScale? = nil
local bannerToken = 0
local bumpScale: UIScale? = nil
local bumpAge = 1
local started = false
local generation = 0
local lastBanner = -1e9
local lastShake = -1e9
local allowEncourage = Pace.gap(8)
local purchaseStreak = Pace.streak(20)
local allowFlicker = Pace.flicker(3)
local lastStreakLine = 0

local function now(): number
	return os.clock()
end

-- How many particles and coins a moment may use: the device level and the Effects switch.
local function share(): number
	local level = if Quality.level >= 3 then 1 elseif Quality.level == 2 then 0.7 else 0.4
	return if effectsOn then level else level * 0.4
end

local function ensure(): ScreenGui
	local existing = gui
	if existing and existing.Parent then
		return existing
	end
	local g = Instance.new("ScreenGui")
	g.Name = "JuiceGui"
	g.DisplayOrder = 12 -- below CandyUI (20): buttons stay on top
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.AutoLocalize = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	gui = g
	labelPool = labelPool
		or Pool.new(function()
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.Size = UDim2.fromOffset(160, 40)
			l.TextSize = if mobile then 24 else 30
			l.Active = false
			l.Visible = false
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 3
			stroke.Color = Color3.fromHex("2A1840")
			stroke.Parent = l
			local scale = Instance.new("UIScale")
			scale.Parent = l
			return l
		end, function(l)
			l.Visible = false
			l.Parent = nil
		end, if mobile then 6 else 12)
	dotPool = dotPool
		or Pool.new(function()
			local f = Instance.new("Frame")
			f.Name = "FlyingCoin"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Size = UDim2.fromOffset(if mobile then 18 else 22, if mobile then 18 else 22)
			f.BackgroundColor3 = gold
			f.BorderSizePixel = 0
			f.Active = false
			f.Visible = false
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = f
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 2
			stroke.Color = Color3.fromHex("B97A16")
			stroke.Parent = f
			local stamp = Instance.new("Frame")
			stamp.AnchorPoint = Vector2.new(0.5, 0.5)
			stamp.Position = UDim2.fromScale(0.5, 0.5)
			stamp.Size = UDim2.fromScale(0.4, 0.4)
			stamp.BackgroundColor3 = Color3.fromHex("FFF1DC")
			stamp.BorderSizePixel = 0
			stamp.Rotation = 45
			stamp.Parent = f
			return f
		end, function(f)
			f.Visible = false
			f.Parent = nil
		end, limits.coins)
	return g
end

local function labels(): Pool.Pool<TextLabel>
	ensure()
	return labelPool :: Pool.Pool<TextLabel>
end

local function dots(): Pool.Pool<Frame>
	ensure()
	return dotPool :: Pool.Pool<Frame>
end

-- Screen point for a world position (Vector3) or a point already on the screen (Vector2). nil when off screen.
local function toScreen(at: any): Vector2?
	if typeof(at) == "Vector2" then
		return at
	elseif typeof(at) == "Vector3" then
		local camera = workspace.CurrentCamera
		if not camera then
			return nil
		end
		local v, on = camera:WorldToViewportPoint(at)
		if on and v.Z > 0 then
			return Vector2.new(v.X, v.Y)
		end
	end
	return nil
end

local function walletFrame(): Frame?
	local ui = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("CandyUI")
	local wallet = ui and ui:FindFirstChild("Wallet", true)
	return if wallet and wallet:IsA("Frame") then wallet else nil
end

-- Where the wallet icon is, in the same pixels as JuiceGui.
local function walletPoint(): Vector2
	local wallet = walletFrame()
	local g = ensure()
	if wallet then
		local icon = wallet:FindFirstChild("Icon")
		local goal = if icon and icon:IsA("GuiObject") then icon else wallet
		return goal.AbsolutePosition + goal.AbsoluteSize * 0.5 - g.AbsolutePosition
	end
	return Vector2.new(60, 40)
end

local function bump()
	local wallet = walletFrame()
	if not wallet or not allowFlicker(now()) then
		return
	end
	local scale = bumpScale
	if not scale or scale.Parent ~= wallet then
		scale = wallet:FindFirstChild("JuiceBump") :: UIScale?
		if not scale then
			scale = Instance.new("UIScale")
			scale.Name = "JuiceBump"
			scale.Parent = wallet
		end
		bumpScale = scale
	end
	if bumpAge < 1 then
		bumpAge = 0
		return
	end
	bumpAge = 0
	Loop.add({
		step = function(dt)
			bumpAge += dt / 0.28
			local sc = bumpScale
			if not sc or not sc.Parent then
				return true
			end
			if bumpAge >= 1 then
				sc.Scale = 1
				bumpAge = 1
				return true
			end
			sc.Scale = 1 + 0.16 * math.sin(math.pi * bumpAge) * (1 - bumpAge * 0.4)
			return false
		end,
		cancel = function()
			local sc = bumpScale
			if sc then
				sc.Scale = 1
			end
			bumpAge = 1
		end,
	})
end

-- A number that pops up where something happened and floats up. `at` is a world or a screen point.
function Juice.number(at: any, text: string, color: Color3?)
	if type(text) ~= "string" then
		return
	end
	local g = ensure()
	local p = toScreen(at)
	if not p then
		return
	end
	local label = labels().acquire()
	if not label then
		return
	end
	label.Text = text
	label.Font = Language.font(text)
	label.TextColor3 = color or gold
	local x, y = Layout.label(g.AbsoluteSize.X, g.AbsoluteSize.Y, p.X, p.Y, mobile)
	label.Position = UDim2.fromOffset(x, y)
	label.Parent = g
	label.Visible = true
	local scale = label:FindFirstChildOfClass("UIScale") :: UIScale
	local stroke = label:FindFirstChildOfClass("UIStroke") :: UIStroke
	local life = 1.05
	local age = 0
	label.TextTransparency = 0
	stroke.Transparency = 0
	scale.Scale = 0.05
	local base = label.Position
	local drift = rng:NextNumber(-16, 16)
	Loop.add({
		step = function(dt)
			age += dt
			local u = math.min(age / life, 1)
			scale.Scale = (1 - math.exp(-10 * u) * math.cos(16 * u)) * (if u < 0.15 then 1.25 else 1)
			label.Position = base + UDim2.fromOffset(drift * u, (if mobile then -32 else -70) * (1 - (1 - u) ^ 2))
			local fade = if u > 0.65 then (u - 0.65) / 0.35 else 0
			label.TextTransparency = fade
			stroke.Transparency = fade
			if u >= 1 then
				labels().release(label)
				return true
			end
			return false
		end,
		cancel = function()
			labels().release(label)
		end,
	})
end

-- Coins fly in an arc from a world or screen point to the wallet; the wallet bumps when they land.
-- `count` is how many to draw (the device and the Effects switch trim it).
function Juice.coins(from: any, count: number?, onArrive: ((number) -> ())?)
	local g = ensure()
	local p = toScreen(from) or Vector2.new(g.AbsoluteSize.X * 0.5, g.AbsoluteSize.Y * 0.62)
	local wanted = math.max(1, math.floor(((count or 5) :: number) * share() + 0.5))
	local arrived = 0
	local target = walletPoint()
	local flying = {}
	for i = 1, math.min(wanted, limits.coins) do
		local dot = dots().acquire()
		if not dot then
			break
		end
		dot.Parent = g
		local side = rng:NextNumber(-1, 1)
		table.insert(flying, {
			dot = dot,
			start = p + Vector2.new(rng:NextNumber(-18, 18), rng:NextNumber(-12, 12)),
			ctrl = Vector2.new(
				math.clamp((p.X + target.X) * 0.5 + side * 120, 12, math.max(12, g.AbsoluteSize.X - 12)),
				Layout.arc(p.Y, target.Y, rng:NextNumber(80, 170), if mobile then g.AbsoluteSize.Y else nil)
			),
			delay = (i - 1) * 0.05,
			duration = rng:NextNumber(0.55, 0.8),
		})
	end
	if #flying == 0 then
		return
	end
	local age = 0
	local function release()
		for _, c in flying do
			dots().release(c.dot)
		end
		table.clear(flying)
	end
	Loop.add({
		step = function(dt)
			age += dt
			target = walletPoint()
			for i = #flying, 1, -1 do
				local c = flying[i]
				local u = (age - c.delay) / c.duration
				if u >= 1 then
					dots().release(c.dot)
					table.remove(flying, i)
					arrived += 1
					if onArrive then
						onArrive(arrived)
					end
					bump()
				elseif u >= 0 then
					local v = u * u * (3 - 2 * u)
					local a, b = c.start:Lerp(c.ctrl, v), c.ctrl:Lerp(target, v)
					local pos = a:Lerp(b, v)
					c.dot.Position = UDim2.fromOffset(pos.X, pos.Y)
					c.dot.Visible = true
					c.dot.Rotation = u * 360
					local size = (if mobile then 18 else 22) * (1 - 0.35 * u)
					c.dot.Size = UDim2.fromOffset(size, size)
				end
			end
			return #flying == 0
		end,
		cancel = release,
	})
end

-- A short message in a rounded pill low on the screen (never in the middle, never over the HUD).
function Juice.banner(text: string, color: Color3?)
	if type(text) ~= "string" or text == "" then
		return
	end
	local t = now()
	if t - lastBanner < 1.5 then
		return
	end
	lastBanner = t
	local g = ensure()
	local box = bannerBox
	if not box or not box.Parent then
		box = Instance.new("Frame")
		local b = box :: Frame
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Name = "Banner"
		b.Size = UDim2.fromOffset(280, if mobile then 36 else 46)
		b.BackgroundColor3 = Color3.fromHex("2A1840")
		b.BackgroundTransparency = 0.12
		b.BorderSizePixel = 0
		b.Active = false
		b.Visible = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = b
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = gold
		stroke.Parent = b
		local scale = Instance.new("UIScale")
		scale.Parent = b
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.TextScaled = true
		label.Active = false
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 14)
		pad.PaddingRight = UDim.new(0, 14)
		pad.PaddingTop = UDim.new(0, 4)
		pad.PaddingBottom = UDim.new(0, 4)
		pad.Parent = label
		label.Parent = b
		b.Parent = g
		bannerBox, bannerLabel, bannerScale = b, label, scale
	end
	local b = box :: Frame
	local label = bannerLabel :: TextLabel
	local scale = bannerScale :: UIScale
	label.Text = text
	label.Font = Language.font(text)
	label.TextColor3 = color or Color3.fromHex("FFF1DC")
	local wide, height, bottom = Layout.banner(g.AbsoluteSize.X, g.AbsoluteSize.Y, utf8.len(text) or #text, mobile)
	local function place()
		local clicks = player.PlayerGui:FindFirstChild("ClicksGui")
		local meter = clicks and clicks:FindFirstChild("Meter")
		local gap = bottom
		if meter and meter:IsA("GuiObject") and meter.Visible then
			gap = math.max(gap, g.AbsoluteSize.Y + g.AbsolutePosition.Y - meter.AbsolutePosition.Y + height * 0.6 + 8)
		end
		b.Position = UDim2.new(0.5, 0, 1, -gap)
	end
	place()
	b.Size = UDim2.fromOffset(wide, height)
	scale.Scale = 0.05
	label.TextTransparency = 0
	b.Visible = true
	bannerToken += 1
	local token = bannerToken
	local age = 0
	local life = 2.1
	local function hide()
		if token == bannerToken then
			b.Visible = false
		end
	end
	Loop.add({
		step = function(dt)
			if token ~= bannerToken then
				return true -- a newer banner took over
			end
			age += dt
			local u = math.min(age / life, 1)
			place()
			local pop = if u < 0.18 then u / 0.18 else 1
			scale.Scale = math.max(1 - math.exp(-9 * pop) * math.cos(13 * pop), 0.05)
				* (if u > 0.82 then 1 - (u - 0.82) / 0.18 * 0.2 else 1)
			local fade = if u > 0.82 then (u - 0.82) / 0.18 else 0
			b.BackgroundTransparency = 0.12 + 0.88 * fade
			label.TextTransparency = fade
			if u >= 1 then
				hide()
				return true
			end
			return false
		end,
		cancel = hide,
	})
end

-- Small camera shake, 0 to 1. Silent when the Effects switch is off. Never more than about twice a second.
function Juice.shake(strength: number)
	if not effectsOn or type(strength) ~= "number" or strength ~= strength then
		return
	end
	local t = now()
	if t - lastShake < 0.45 then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	lastShake = t
	local amp = math.clamp(strength, 0, 1) * (if mobile then 0.25 else 0.4)
	local age = 0
	local life = 0.2 + 0.35 * math.clamp(strength, 0, 1)
	local seed = rng:NextNumber(0, 100)
	local function rest()
		humanoid.CameraOffset = Vector3.zero
	end
	Loop.add({
		step = function(dt)
			age += dt
			local u = math.min(age / life, 1)
			local k = amp * (1 - u) ^ 2
			humanoid.CameraOffset = Vector3.new(math.noise(age * 11, seed) * k, math.noise(age * 13, seed + 7) * k, 0)
			if u >= 1 then
				rest()
				return true
			end
			return false
		end,
		cancel = rest,
	})
end

local function fx(): any
	return require(script.Parent.Fx).stage
end

local function monstersOf(plot: Instance): { Model }
	local list = {}
	local factory = plot:FindFirstChild("Factory")
	local customers = factory and factory:FindFirstChild("Customers")
	if not customers then
		return list
	end
	for _, d in customers:GetDescendants() do
		if d:IsA("Model") and string.sub(d.Name, 1, 8) == "Monster_" then
			table.insert(list, d)
		end
	end
	local camera = workspace.CurrentCamera
	if camera and #list > 1 then
		local from = camera.CFrame.Position
		table.sort(list, function(a, b)
			return (a:GetPivot().Position - from).Magnitude < (b:GetPivot().Position - from).Magnitude
		end)
	end
	return list
end

-- The monsters standing on a plot cheer: confetti above their heads, a ring at their feet and an exclamation mark.
function Juice.cheer(plot: Instance)
	if typeof(plot) ~= "Instance" then
		return
	end
	local stage = fx()
	local limit = if mobile then 2 else 4
	for i, monster in monstersOf(plot) do
		if i > limit then
			break
		end
		local box, extent = monster:GetBoundingBox()
		local head = box.Position + Vector3.new(0, extent.Y / 2 + 0.5, 0)
		local feet = box.Position - Vector3.new(0, extent.Y / 2 - 0.2, 0)
		task.delay((i - 1) * 0.12, function()
			if not monster:IsDescendantOf(workspace) then
				return
			end
			stage.confetti(head, math.max(2, math.floor(8 * share())), 16, palette, 0.9)
			stage.ring(feet, 1, 4.5, 0.55, palette[(i - 1) % #palette + 1])
			Juice.number(head + Vector3.new(0, 1.5, 0), "!", palette[(i - 1) % #palette + 1])
		end)
	end
end

-- The monsters on a plot jump for joy, one after another (the pose is made by Monsters, this only asks for it).
function Juice.hop(plot: Instance)
	if typeof(plot) ~= "Instance" then
		return
	end
	local ok, Monsters = pcall(require, script.Parent.Monsters)
	if not ok or type((Monsters :: any).hop) ~= "function" then
		return
	end
	local limit = if mobile then 3 else 6
	for i, monster in monstersOf(plot) do
		if i > limit then
			break
		end
		task.delay((i - 1) * 0.1, function()
			if monster:IsDescendantOf(workspace) then
				(Monsters :: any).hop(monster)
			end
		end)
	end
end

local function ownPlot(): Model?
	for _, item in workspace:GetChildren() do
		if item:IsA("Model") and item:GetAttribute("Owner") == player.UserId and item:FindFirstChild("Factory") then
			return item
		end
	end
	return nil
end

-- Hooks called from Fx -----------------------------------------------------------------------------------

-- Fx.collect: coins fly from the pile to the wallet.
function Juice.collected(position: Vector3, tier: number, amount: number?, onArrive: (number) -> ())
	if amount and amount > 0 then
		Juice.number(position + Vector3.yAxis * 2, "+" .. short(amount), gold)
	end
	Juice.coins(position, catalog.coinsPerTier[tier], onArrive)
end

-- Fx.purchase: a streak of purchases earns a short cheer, a small shake and monsters that celebrate.
function Juice.purchased(model: Model)
	local count = purchaseStreak(now())
	local plot = model:FindFirstAncestorWhichIsA("Model")
	while plot and plot.Parent ~= workspace do
		plot = plot:FindFirstAncestorWhichIsA("Model")
	end
	if plot then
		Juice.cheer(plot)
	end
	Juice.shake(0.25)
	if count >= 3 and allowEncourage(now()) then
		lastStreakLine += 1
		Juice.banner(Text.cheer(Language.get(), lastStreakLine), gold)
	end
end

-- Fx.rebirth: a six second party over the plot (timetable in Rebirth/Plan): banner, cheering monsters, confetti bursts,
-- a counter with the new permanent income factor and a candy fountain. Never a flash of the whole screen.
function Juice.reborn(plot: Model)
	local stage = fx()
	local language = Language.get()
	local rebirths = player:GetAttribute("Rebirths")
	local count = if type(rebirths) == "number" then rebirths else 1
	local texts = RebirthText[language] or RebirthText.en
	local from = Plan.multiplier(count - 1, purchases.rebirth.incomeBonus, purchases.rebirth.rebirthCap)
	local to = Plan.multiplier(count, purchases.rebirth.incomeBonus, purchases.rebirth.rebirthCap)
	local look = Plan.hasNewLook(count, settings.styleMilestones)
	local center = plot:GetPivot().Position
	-- the pools (SoundCatalog limits: 90 confetti on desktop, 36 on a phone) stay the hard ceiling for parts
	local cap = if mobile then 20 else 48
	local offsets = {
		Vector3.new(-18, 8, 0),
		Vector3.new(18, 10, 0),
		Vector3.new(0, 14, -10),
		Vector3.new(-10, 12, 9),
		Vector3.new(10, 9, 9),
	}
	local function perform(step: Plan.Step)
		local kind = step.kind
		if kind == "banner" then
			lastBanner = -1e9
			Juice.banner(Text.rebirthLine(language), gold)
			allowEncourage(now()) -- the encouragement gap starts now
		elseif kind == "shake" then
			Juice.shake(step.n or 0.5)
		elseif kind == "cheer" then
			Juice.cheer(plot)
		elseif kind == "burst" then
			local n = step.n or 1
			stage.confetti(
				center + offsets[(n - 1) % #offsets + 1],
				math.min(cap, math.floor(46 * share())),
				36,
				palette,
				1.1
			)
			stage.ring(center + Vector3.new(0, 1, 0), 3, 10 + n * 2, 1, palette[(n - 1) % #palette + 1])
		elseif kind == "hop" then
			Juice.hop(plot)
		elseif kind == "counter" then
			Counter.play(ensure(), {
				title = string.format(texts.number, count),
				template = texts.income,
				from = from,
				to = to,
				life = Plan.counterEnd - Plan.counterStart,
				mobile = mobile,
			})
		elseif kind == "caption" then
			lastBanner = -1e9
			Juice.banner(texts.look, palette[2])
		elseif kind == "fountain" then
			-- the factory "collapses" into a column of sweets rising from its middle
			local n = step.n or 1
			stage.confetti(
				center + Vector3.new((n - 3) * 3, 2, 0),
				math.min(cap, math.floor(30 * share())),
				30 + n * 3,
				palette,
				1.2
			)
		end
	end
	local steps = Plan.steps(look)
	local age, index = 0, 1
	Loop.add({
		step = function(dt)
			age += dt
			while index <= #steps and steps[index].at <= age do
				perform(steps[index])
				index += 1
			end
			return index > #steps
		end,
		cancel = function() end,
	})
end

-- Background life: every 20 to 40 seconds something happens that the player did not cause ----------------

local function lively(plot: Model)
	local factory = plot:FindFirstChild("Factory")
	local camera = workspace.CurrentCamera
	if not factory or not factory:IsA("Model") or not camera then
		return
	end
	local stage = fx()
	local pivot = factory:GetPivot()
	local pick = rng:NextInteger(1, 4)
	if pick == 1 then
		-- a machine burps a soap-bubble puff
		local at = pivot * Vector3.new(rng:NextInteger(-5, 5) * 4, 4, 0)
		if Quality.interval(camera, at, 12) == nil then
			return
		end
		for i = 0, 2 do
			task.delay(i * 0.2, function()
				stage.puff(at + Vector3.new(0, i * 1.4, 0), 0.8, 3.2, 0.9, palette[i + 1])
			end)
		end
	elseif pick == 2 then
		-- sweets rain on the belt
		local at = pivot * Vector3.new(rng:NextInteger(-3, 3) * 5, 14, 0)
		if Quality.interval(camera, at, 20) == nil then
			return
		end
		stage.confetti(at, math.max(4, math.floor(14 * share())), 6, palette, 1.3)
	elseif pick == 3 then
		Juice.cheer(plot)
	else
		-- the sign glows for a moment (slowly: well under three times a second)
		local sign = factory:FindFirstChild("Sign", true)
		if sign and sign:IsA("BasePart") and allowFlicker(now()) then
			local was = sign.Color
			local age = 0
			Loop.add({
				step = function(dt)
					age += dt
					local u = math.min(age / 1.4, 1)
					sign.Color = was:Lerp(Color3.new(1, 1, 1), 0.3 * math.sin(math.pi * u))
					if u >= 1 then
						sign.Color = was
						return true
					end
					return false
				end,
				cancel = function()
					sign.Color = was
				end,
			})
		end
	end
end

function Juice.setEffects(on: boolean)
	effectsOn = on == true
end

local function background(id: number)
	local plot: Model? = nil
	local beat = 0
	local nextGum = now() + 4
	local nextSurprise = now() + rng:NextNumber(8, 14)
	while generation == id do
		task.wait(Motion.gap(Quality.level))
		if generation ~= id or not effectsOn then
			continue
		end
		if not plot or not plot.Parent or plot:GetAttribute("Owner") ~= player.UserId then
			plot = ownPlot()
		end
		local factory = plot and plot:FindFirstChild("Factory")
		local camera = workspace.CurrentCamera
		if not plot or not factory or not camera then
			continue
		end
		beat += 1
		Ambient.boil(factory, camera, beat)
		local t = now()
		if t >= nextGum then
			nextGum = t + (if Ambient.blow(factory, camera) then rng:NextNumber(4, 6) else 1)
		end
		if t >= nextSurprise and Quality.level > 1 then
			lively(plot)
			nextSurprise = t + rng:NextNumber(20, 40)
		end
	end
end

function Juice.start(): () -> ()
	if started then
		return Juice.stop
	end
	started = true
	generation += 1
	ensure()
	task.spawn(background, generation)
	return Juice.stop
end

function Juice.stop()
	if not started then
		return
	end
	started = false
	generation += 1
	Loop.cancelAll()
	if labelPool then
		labelPool.drain()
	end
	if dotPool then
		dotPool.drain()
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
	bannerBox, bannerLabel, bannerScale = nil, nil, nil
end

-- Counts for tests: how many labels and coin dots exist, how many are idle, how many objects the screen holds.
function Juice.stats(): { [string]: number }
	return {
		labels = if labelPool then labelPool.total() else 0,
		labelsFree = if labelPool then labelPool.free() else 0,
		dots = if dotPool then dotPool.total() else 0,
		dotsFree = if dotPool then dotPool.free() else 0,
		objects = if gui then #gui:GetDescendants() else 0,
	}
end

return Juice
