--!strict
-- One answer to "how much can this device take". See docs/WYDAJNOSC.md.
-- Starts by device type, then follows the measured frame time.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Judge = require(script.Judge)
local Pace = require(script.Pace)

local Quality = {}
Quality.level = if UserInputService.TouchEnabled then 2 else 3

local WARMUP = 10 -- loading and the first purchases are slow everywhere
local listeners: { [(number) -> ()]: boolean } = {}
local connections: { RBXScriptConnection } = {}
local undo: { () -> () } = {}

-- Emitters keep their base settings here, so a level change can put them back exactly.
-- Emitters born after the start are dressed the moment they enter the workspace.
local emitters: { [ParticleEmitter]: { enabled: boolean, rate: number } } = {}

local function dressEmitter(item: ParticleEmitter, level: number)
	local base = emitters[item]
	if not base then
		base = { enabled = item.Enabled, rate = item.Rate }
		emitters[item] = base
	end
	local enabled, rate = Pace.emitter(level, base.rate)
	item.Enabled = base.enabled and enabled
	item.Rate = rate
end

local function undressEmitters()
	for item, base in emitters do
		if item.Parent then
			item.Enabled = base.enabled
			item.Rate = base.rate
		end
	end
end

-- What lower levels take away from the picture. Put back as soon as the level rises.
local function dress(level: number)
	for _, restore in undo do
		restore()
	end
	table.clear(undo)
	undressEmitters()
	if level >= 3 then
		return
	end
	local function set(item: any, property: string, value: any)
		local was = item[property]
		if was ~= value then
			item[property] = value
			table.insert(undo, function()
				item[property] = was
			end)
		end
	end
	for _, item in workspace:GetDescendants() do
		if item:IsA("ParticleEmitter") then
			dressEmitter(item, level)
		end
	end
	if level > 1 then
		return
	end
	set(Lighting, "GlobalShadows", false)
	for _, effect in Lighting:GetChildren() do
		if effect:IsA("BloomEffect") then
			set(effect, "Enabled", false)
		end
	end
	local world = workspace:FindFirstChild("World")
	for _, item in if world then world:GetDescendants() else {} do
		if item:IsA("Light") then
			set(item, "Enabled", false)
		end
	end
end

local function apply(level: number)
	if level == Quality.level then
		return
	end
	Quality.level = level
	dress(level)
	for fn in listeners do
		task.spawn(fn, level)
	end
end

-- fn(level) runs after every change. Returns a function that stops it.
function Quality.onChange(fn: (number) -> ()): () -> ()
	listeners[fn] = true
	return function()
		listeners[fn] = nil
	end
end

-- Seconds between two moves of something at `pos`, 0 for every frame, nil when it is off screen.
function Quality.interval(camera: Camera, pos: Vector3, radius: number): number?
	local rel = camera.CFrame:PointToObjectSpace(pos)
	local view = camera.ViewportSize
	local slope = math.tan(math.rad(camera.FieldOfView) / 2) * view.X / math.max(view.Y, 1)
	return Pace.interval(Quality.level, rel.Magnitude, -rel.Z, math.abs(rel.X), slope, radius)
end

function Quality.guests(quota: number): number
	return Pace.guests(Quality.level, quota)
end

function Quality.scale(count: number): number
	return Pace.scale(Quality.level, count)
end

function Quality.particles(): number
	return Pace.particles(Quality.level)
end

-- Safe to call twice. Set the local attribute workspace.QualityLevel (1 to 3) to pin a level in tests.
function Quality.start()
	if #connections > 0 then
		return
	end
	local judge = Judge.new(Quality.level)
	local focused = true
	local warm = 0
	local function pin()
		local wanted = workspace:GetAttribute("QualityLevel")
		if wanted == 1 or wanted == 2 or wanted == 3 then
			apply(wanted)
		end
	end
	local function listen(signal: RBXScriptSignal, fn: (...any) -> ())
		table.insert(connections, signal:Connect(fn))
	end
	listen(workspace:GetAttributeChangedSignal("QualityLevel"), pin)
	pin()
	dress(Quality.level)
	listen(workspace.DescendantAdded, function(item: Instance)
		if item:IsA("ParticleEmitter") and Quality.level < 3 then
			dressEmitter(item, Quality.level)
		end
	end)
	listen(workspace.DescendantRemoving, function(item: Instance)
		if item:IsA("ParticleEmitter") then
			emitters[item] = nil
		end
	end)
	-- Studio holds a window without focus at 15 frames per second, so it must not judge.
	if RunService:IsStudio() then
		return
	end
	listen(UserInputService.WindowFocusReleased, function()
		focused = false
	end)
	listen(UserInputService.WindowFocused, function()
		focused = true
	end)
	listen(RunService.Heartbeat, function(dt)
		if warm < WARMUP then
			warm += dt
		elseif focused and judge.feed(dt) then
			apply(judge.level)
		end
	end)
end

function Quality.destroy()
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	dress(3)
end

return Quality
