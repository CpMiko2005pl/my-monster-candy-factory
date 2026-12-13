--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local config = require(game:GetService("ReplicatedStorage").Shared.WorldConfig)
local Glutton = require(script.Glutton)
local Rain = require(script.Rain)
local Quality = require(script.Parent.Quality)

local WorldFx = {}

local STEP = 1 / 30
local CALM = { 1 / 12, 1 / 20, STEP } -- seconds between two poses of the resting giant, by quality level
local MIDDLE = Vector3.new(0, 26, 0)
local BREATH_IN = 1
local giant: any, rain: any
local connection: RBXScriptConnection?
local clock, pending = 0, 0
local shown, target = 0, 0
local yaw: number? = nil
local burpTime: number? = nil
local burpFrom = 0
local raining = false
local nextBlink, blink = 2, 1

local function bump(x: number): number
	return if x <= 0 or x >= 1 then 0 else math.sin(math.pi * x)
end

local function bubble(parent: Instance): BillboardGui
	local spot = Instance.new("Part")
	spot.Name = "Shout"
	spot.Anchored = true
	spot.CanCollide, spot.CanTouch, spot.CanQuery, spot.CastShadow = false, false, false, false
	spot.Transparency = 1
	spot.Size = Vector3.one
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(26, 8)
	gui.LightInfluence = 0
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = "BUUURP!"
	label.TextScaled = true
	label.TextColor3 = config.color.gold
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = config.color.navy
	stroke.Thickness = 4
	stroke.Parent = label
	gui.Parent = spot
	spot.Parent = parent
	return gui
end
local shout: BillboardGui
local home: Folder

local function animate(dt: number)
	clock += dt
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local seen = if root then root.Position else camera.CFrame.Position

	-- Every player sees the giant facing them.
	local wanted = math.atan2(-seen.X, -seen.Z)
	local current = yaw or wanted
	local off = (wanted - current + math.pi) % (2 * math.pi) - math.pi
	if math.abs(off) > math.rad(4) or yaw == nil then
		current += off * math.min(1, dt * 1.8)
	end
	yaw = current

	local mouth, puff, lids, lean = 0.35 + 0.4 * shown, 0, 0, 0
	nextBlink -= dt
	if nextBlink <= 0 then
		nextBlink, blink = 2 + math.random() * 3.5, 0
	end
	blink = math.min(1, blink + dt / 0.22)
	lids = bump(blink)

	local t = burpTime
	if t then
		t += dt
		local out = t - BREATH_IN
		if out < 0 then
			puff = (t / BREATH_IN) ^ 0.6
			mouth = 0.02
			lean = math.rad(-7) * puff
			lids = 0.15
		else
			if out - dt < 0 then
				raining = true
				-- The giant faces the player, so its left is the free side, away from the lollipop.
				local spot = shout.Parent :: BasePart
				spot.Position = giant.mouthFrame * Vector3.new(-25, 10, -12)
				rain:start(giant.mouthFrame, config.rainSeconds)
			end
			local open = math.clamp(out / 0.12, 0, 1) * (1 - math.clamp((out - 1.9) / 0.5, 0, 1))
			mouth = 0.5 + 1.25 * open
			lean = math.rad(15) * open
			lids = math.max(0.55 * open, if out > 2.1 then 0.96 else 0)
			shown = burpFrom * (1 - math.clamp(out / 2.4, 0, 1))
		end
		shout.Enabled = out > 0 and out < 2
		burpTime = if t < config.burpSeconds then t else nil
	else
		shown += (target - shown) * math.min(1, dt * 2.5)
	end

	giant:pose({
		yaw = current,
		level = shown,
		mouth = mouth,
		puff = puff,
		lids = lids,
		lean = lean,
		look = seen + Vector3.new(0, 3, 0),
		time = clock,
	})
end

-- Builds the giant on this client and keeps it alive. Safe to call twice.
function WorldFx.start()
	if connection then
		return
	end
	local folder = Instance.new("Folder")
	home = folder
	folder.Name = "WorldFx"
	folder.Parent = workspace
	giant = Glutton.new(folder)
	rain = Rain.new(folder)
	shout = bubble(folder)
	connection = RunService.Heartbeat:Connect(function(dt)
		pending += dt
		local camera = workspace.CurrentCamera
		local due = burpTime ~= nil or (camera and Quality.interval(camera, MIDDLE, 34) ~= nil)
		if due and pending >= (if burpTime then STEP else CALM[Quality.level]) then
			animate(math.min(pending, 0.1))
			pending = 0
		end
		if raining then
			raining = rain:step(math.min(dt, 0.05))
		end
	end)
end

function WorldFx.destroy()
	if not connection then
		return
	end
	connection:Disconnect()
	connection = nil
	home:Destroy()
	burpTime, raining, shown, target, yaw = nil, false, 0, 0, nil
end

-- 0 is starving, 1 is full. The belly follows smoothly.
function WorldFx.setHunger(level: number)
	if level == level then
		target = math.clamp(level, 0, 1)
	end
end

-- Burp and candy rain. Empties the belly, the next setHunger fills it again.
function WorldFx.burp()
	if not connection or burpTime then
		return
	end
	burpTime, burpFrom, target = 0, shown, 0
end

return WorldFx
