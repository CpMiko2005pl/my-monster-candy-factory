--!strict
-- Tapping your own machines: the machine squashes, spits an extra candy, a number pops up, the sound climbs with the
-- combo. Works with mouse, finger, gamepad and holding. The server decides about money (src/server/Clicks).
-- The combo bar (Meter), the hand for new players (Hint) and the look of Sugar Frenzy live here too.
-- Clicks.start(send) returns the function that stops everything.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Clicks"):WaitForChild("Config"))
local Logic = require(shared:WaitForChild("Clicks"):WaitForChild("Logic"))
local S = require(shared:WaitForChild("Settings"))
local short = require(shared:WaitForChild("Format"))
local Purchases = require(shared:WaitForChild("Purchases"))
local Fx = require(script.Parent.Fx)
local FactoryFx = require(script.Parent.FactoryFx)
local Juice = require(script.Parent.Juice)
local Language = require(script.Parent.Language)
local Hint = require(script.Hint)
local Meter = require(script.Meter)
local Slab = require(script.Slab)
local Text = require(script.Text)

local Clicks = {}
local player = Players.LocalPlayer
local gold = Color3.fromHex("FFCA44")
local hot = Color3.fromHex("FF6FB5")
local minGap = 1 / 12 -- a real finger cannot do more, an auto clicker only wastes its own effects
local cheerEvery = 2.2 -- seconds between the dances of the monsters during a Frenzy
local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function ownFactory(): Model?
	for i = 1, S.plots do
		local plot = workspace:FindFirstChild("Plot" .. i)
		if plot and plot:GetAttribute("Owner") == player.UserId then
			local factory = plot:FindFirstChild("Factory")
			if factory and factory:IsA("Model") then
				return factory
			end
		end
	end
	return nil
end

local function isMachine(inst: Instance?): boolean
	return inst ~= nil and inst:IsA("Model") and string.sub(inst.Name, -8) == "_machine"
end

local function nearest(factory: Model, point: Vector3): Model?
	local best: Model? = nil
	local far = math.huge
	for _, child in factory:GetChildren() do
		if isMachine(child) then
			local d = ((child :: Model):GetPivot().Position - point).Magnitude
			if d < far then
				best, far = child :: Model, d
			end
		end
	end
	return best
end

-- The machine bought first (the one a new player should tap).
local function firstMachine(factory: Model): Model?
	for _, item in Purchases.purchases do
		local m = factory:FindFirstChild(item.id)
		if isMachine(m) then
			return m :: Model
		end
	end
	return nearest(factory, factory:GetPivot().Position)
end

-- Many parts of a machine are not hit by rays (CanQuery is off for the moving rig), so a tap on the body of a machine
-- would miss. This asks the screen instead: is the point inside the outline of a machine, seen from the camera?
local PAD = 10 -- pixels of slack around the outline, a finger is not a needle
local function pickOnScreen(factory: Model, camera: Camera, x: number, y: number): (Model?, Vector3?)
	local best: Model? = nil
	local bestAt: Vector3? = nil
	local near = math.huge
	for _, child in factory:GetChildren() do
		if not isMachine(child) then
			continue
		end
		local machine = child :: Model
		local box, size = machine:GetBoundingBox()
		local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
		local visible = true
		for ix = -1, 1, 2 do
			for iy = -1, 1, 2 do
				for iz = -1, 1, 2 do
					local corner = box * Vector3.new(ix * size.X / 2, iy * size.Y / 2, iz * size.Z / 2)
					local point = camera:WorldToScreenPoint(corner)
					if point.Z <= 0 then
						visible = false
					end
					minX, maxX = math.min(minX, point.X), math.max(maxX, point.X)
					minY, maxY = math.min(minY, point.Y), math.max(maxY, point.Y)
				end
			end
		end
		if visible and x >= minX - PAD and x <= maxX + PAD and y >= minY - PAD and y <= maxY + PAD then
			local distance = (box.Position - camera.CFrame.Position).Magnitude
			if distance < near then
				best, bestAt, near = machine, box.Position + Vector3.new(0, size.Y / 2, 0), distance
			end
		end
	end
	return best, bestAt
end

-- The belt is a tap target as well (the text says "belt and machines"). Its parts cannot be hit by a ray, so the
-- ray is tested against each belt box by hand. Returns the point on the belt.
local function pickBelt(factory: Model, camera: Camera, x: number, y: number): Vector3?
	local ray = camera:ScreenPointToRay(x, y)
	local best: number? = nil
	for _, d in factory:GetDescendants() do
		if d.Name == "Belt" and d:IsA("BasePart") then
			local o = d.CFrame:PointToObjectSpace(ray.Origin)
			local v = d.CFrame:VectorToObjectSpace(ray.Direction)
			local s = d.Size / 2
			local t = Slab.hit(o.X, o.Y, o.Z, v.X, v.Y, v.Z, s.X, s.Y + 0.4, s.Z)
			if t and (not best or t < best) then
				best = t
			end
		end
	end
	return if best then ray.Origin + ray.Direction * best else nil
end

-- The machine under a screen point of your own factory. Pad and pile are not machines.
local function pick(factory: Model, input: InputObject): (Model?, Vector3?)
	local camera = workspace.CurrentCamera
	if not camera then
		return nil, nil
	end
	local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { factory }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	if hit and (hit.Instance.Name == "Pad" or hit.Instance.Name == "Pile") then
		return nil, nil
	end
	local outlined, at = pickOnScreen(factory, camera, input.Position.X, input.Position.Y)
	if outlined then
		return outlined, if hit then hit.Position else at
	end
	local onBelt = pickBelt(factory, camera, input.Position.X, input.Position.Y)
	if onBelt then
		return nearest(factory, onBelt), onBelt
	end
	if not hit then
		return nil, nil
	end
	local node: Instance? = hit.Instance
	while node and node.Parent ~= factory do
		node = node.Parent
	end
	if isMachine(node) then
		return node :: Model, hit.Position
	end
	local machine = nearest(factory, hit.Position)
	return machine, hit.Position
end

-- The music is the AudioPlayer "music" that Fx creates in SoundService.FxAudio: it plays faster during a Frenzy.
local function setMusicSpeed(speed: number)
	local folder = game:GetService("SoundService"):FindFirstChild("FxAudio")
	local music = folder and folder:FindFirstChild("music")
	if music and music:IsA("AudioPlayer") then
		music.PlaybackSpeed = speed
	end
end

function Clicks.start(send: (string, ...any) -> ()): () -> ()
	local state = Logic.new(os.clock())
	local pending = 0
	local lastSend = 0
	local lastTap = -1e9
	local taps = 0
	local connections: { RBXScriptConnection } = {}
	local held: { input: InputObject, since: number, nextTap: number, start: Vector2? }? = nil
	local feverFactory: Model? = nil
	local meter = Meter.new()
	local hint = Hint.new()
	local factoryCache: Model? = nil
	local factoryAt = -1e9
	local wasFever = false
	local nextCheer = 0
	local newbie = false

	local function serverNow(): number
		return workspace:GetServerTimeNow()
	end

	-- The server owns the bar and the Frenzy: take its word whenever it differs from our guess.
	local function syncFever()
		local untilServer = player:GetAttribute("FeverUntil")
		local now = os.clock()
		if type(untilServer) == "number" and untilServer > serverNow() then
			if now >= state.feverUntil then
				state.fevers += 1
			end
			state.feverUntil = now + (untilServer - serverNow())
			state.cooldownUntil = state.feverUntil + Config.cooldown
		elseif now < state.feverUntil then
			state.feverUntil = now
		end
	end
	local function syncCombo()
		local value = player:GetAttribute("Combo")
		local now = os.clock()
		if type(value) == "number" and now >= state.feverUntil then
			Logic.settle(state, now)
			if now - lastTap > 1.5 or math.abs(value - state.combo) > 20 then
				state.combo = value
			end
		end
	end
	table.insert(connections, player:GetAttributeChangedSignal("FeverUntil"):Connect(syncFever))
	table.insert(connections, player:GetAttributeChangedSignal("Combo"):Connect(syncCombo))

	local function income(): number
		local value = player:GetAttribute("Income")
		return if type(value) == "number" then value else 0
	end

	local function tap(factory: Model, machine: Model, at: Vector3)
		local now = os.clock()
		if now - lastTap < minGap then
			return
		end
		lastTap = now
		taps += 1
		if Logic.tap(state, now, 1) then
			-- Only the server starts a Frenzy: keep the bar full until its word arrives.
			state.feverUntil, state.cooldownUntil = 0, 0
			state.fevers -= 1
			state.combo = Config.comboMax
		end
		meter.bump(0.45)
		local fever = now < state.feverUntil
		local step = if fever then #Config.scale - math.random(0, 2) else Logic.step(state.combo)
		Fx.tap(Logic.pitch(step))
		local power = 1 + 0.5 * state.combo / Config.comboMax + (if fever then 0.3 else 0)
		FactoryFx.poke(factory, machine.Name, power, true)
		local value = Logic.value(income(), fever)
		if value > 0 then
			Juice.number(
				at + Vector3.new(0, 1.5, 0),
				"+" .. short(if value >= 1 then math.round(value) else value),
				if fever then hot else gold
			)
		end
		if taps % 4 == 0 then
			Juice.coins(at, 1)
		end
		pending = math.min(pending + 1, 20)
	end

	local function fromInput(input: InputObject)
		local factory = ownFactory()
		if not factory then
			return
		end
		local machine, at = pick(factory, input)
		if machine and at then
			tap(factory, machine, at)
		elseif newbie then
			hint.nudge()
		end
	end

	-- Gamepad has no pointer: it presses the machine closest to the character.
	local function fromPad()
		local factory = ownFactory()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if factory and root and root:IsA("BasePart") then
			local machine = nearest(factory, root.Position)
			if machine then
				local box, size = machine:GetBoundingBox()
				tap(factory, machine, box.Position + Vector3.new(0, size.Y / 2, 0))
			end
		end
	end

	local function isPointer(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	local function isPad(input: InputObject): boolean
		return input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonX
	end

	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input, processed)
			-- A button of the interface (such as a level up button on a machine) takes the touch for itself.
			if processed then
				return
			end
			if isPointer(input) then
				fromInput(input)
				held = {
					input = input,
					since = os.clock(),
					nextTap = os.clock() + Config.holdDelay,
					start = Vector2.new(input.Position.X, input.Position.Y),
				}
			elseif isPad(input) then
				fromPad()
				held = { input = input, since = os.clock(), nextTap = os.clock() + Config.holdDelay }
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input)
			if held and held.input == input then
				held = nil
			end
		end)
	)

	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt)
			local now = os.clock()
			local h = held
			if h and now >= h.nextTap then
				h.nextTap = now + 1 / Config.holdPerSecond
				local origin = h.start
				if origin then
					-- A finger that has travelled is rotating the camera, not holding a machine.
					local here = Vector2.new(h.input.Position.X, h.input.Position.Y)
					if (here - origin).Magnitude > 40 then
						held = nil
					else
						fromInput(h.input)
					end
				else
					fromPad()
				end
			end
			if pending > 0 and now - lastSend >= 1 / Config.sendPerSecond then
				lastSend = now
				local count = math.min(pending, Config.maxPerPacket)
				pending -= count
				send("Tap", count)
			end
			-- The belt races, the music speeds up and the monsters dance for as long as the server says the Frenzy lasts.
			if now - factoryAt > 0.5 then
				factoryAt = now
				factoryCache = ownFactory()
			end
			local factory = factoryCache
			local fever = now < state.feverUntil
			if feverFactory and feverFactory ~= factory then
				FactoryFx.fever(feverFactory, false)
				feverFactory = nil
			end
			if factory and (feverFactory ~= nil) ~= fever then
				FactoryFx.fever(factory, fever)
				feverFactory = if fever then factory else nil
			end
			if fever and not wasFever then
				local line = Text.get(Language.get(), "fever")
				Juice.banner(line, hot)
				Juice.shake(0.3)
				meter.bump(1)
				Fx.fever(true)
				nextCheer = now + 0.4
			elseif wasFever and not fever then
				Fx.fever(false)
			end
			wasFever = fever
			if fever and factory and now >= nextCheer then
				nextCheer = now + cheerEvery * (if mobile then 1.4 else 1)
				Juice.cheer(factory.Parent :: Instance)
			end
			Logic.settle(state, now)
			meter.step(dt, {
				combo = state.combo,
				fever = fever,
				left = math.max(0, state.feverUntil - now),
				waiting = Logic.waiting(state, now),
				active = now - lastTap < 4,
			})
			newbie = taps < Config.hintTaps and (player:GetAttribute("Rebirths") or 0) == 0 and income() > 0
			-- the hand only shows while the child is at the factory (not on the plaza, far away)
			local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local atFactory = factory ~= nil
				and body ~= nil
				and body:IsA("BasePart")
				and (body.Position - factory:GetPivot().Position).Magnitude < 90
			hint.step(dt, if newbie and factory and atFactory then firstMachine(factory) else nil)
		end)
	)

	return function()
		for _, c in connections do
			c:Disconnect()
		end
		if feverFactory then
			FactoryFx.fever(feverFactory, false)
		end
		if wasFever then
			setMusicSpeed(1)
		end
		meter.destroy()
		hint.destroy()
	end
end

return Clicks
