--!strict
-- Tapping your own machines: the machine squashes, spits an extra candy, a number pops up, the sound climbs with the
-- combo. Works with mouse, finger, gamepad and holding. The server decides about money (src/server/Clicks).
-- Clicks.start(send) returns the function that stops everything.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(shared:WaitForChild("Clicks"):WaitForChild("Config"))
local Logic = require(shared:WaitForChild("Clicks"):WaitForChild("Logic"))
local S = require(shared:WaitForChild("Settings"))
local short = require(shared:WaitForChild("Format"))
local Fx = require(script.Parent.Fx)
local FactoryFx = require(script.Parent.FactoryFx)
local Juice = require(script.Parent.Juice)

local Clicks = {}
local player = Players.LocalPlayer
local gold = Color3.fromHex("FFCA44")
local hot = Color3.fromHex("FF6FB5")
local minGap = 1 / 12 -- a real finger cannot do more, an auto clicker only wastes its own effects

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
	if not hit or hit.Instance.Name == "Pad" or hit.Instance.Name == "Pile" then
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

function Clicks.start(send: (string, ...any) -> ()): () -> ()
	local state = Logic.new(os.clock())
	local pending = 0
	local lastSend = 0
	local lastTap = -1e9
	local taps = 0
	local connections: { RBXScriptConnection } = {}
	local held: { input: InputObject, since: number, nextTap: number, start: Vector2? }? = nil
	local feverFactory: Model? = nil

	local function serverNow(): number
		return workspace:GetServerTimeNow()
	end

	-- The server owns the bar and the Frenzy: take its word whenever it differs from our guess.
	local function syncFever()
		local untilServer = player:GetAttribute("FeverUntil")
		local now = os.clock()
		if type(untilServer) == "number" and untilServer > serverNow() then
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
		Logic.tap(state, now, 1)
		local fever = now < state.feverUntil
		local step = if fever then #Config.scale - math.random(0, 2) else Logic.step(state.combo)
		Fx.tap(Logic.pitch(step))
		local power = 1 + 0.5 * state.combo / Config.comboMax + (if fever then 0.3 else 0)
		FactoryFx.poke(factory, machine.Name, power, true)
		local value = Logic.value(income(), fever)
		if value > 0 then
			Juice.number(at + Vector3.new(0, 1.5, 0), "+" .. short(value), if fever then hot else gold)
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
		RunService.Heartbeat:Connect(function()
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
			-- The belt races for as long as the server says the Frenzy lasts.
			local factory = ownFactory()
			local fever = now < state.feverUntil
			if feverFactory and feverFactory ~= factory then
				FactoryFx.fever(feverFactory, false)
				feverFactory = nil
			end
			if factory and (feverFactory ~= nil) ~= fever then
				FactoryFx.fever(factory, fever)
				feverFactory = if fever then factory else nil
			end
		end)
	)

	return function()
		for _, c in connections do
			c:Disconnect()
		end
		if feverFactory then
			FactoryFx.fever(feverFactory, false)
		end
	end
end

return Clicks
