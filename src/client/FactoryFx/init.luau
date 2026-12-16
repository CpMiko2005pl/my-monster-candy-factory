--!strict
-- Brings factories to life on the client. One shared loop, pooled parts, distant factories redrawn less often.
-- local handle = FactoryFx.attach(plot.Factory) ... handle.destroy()
local RunService = game:GetService("RunService")
local settings = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Settings"))
local Quality = require(script.Parent.Quality)
local Batch = require(script.Batch)
local Belt = require(script.Belt)
local Line = require(script.Line)
local Pool = require(script.Pool)
local Pose = require(script.Pose)
local Rig = require(script.Rig)
local clicks =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Clicks"):WaitForChild("Config"))

export type Handle = { destroy: () -> () }
type Hooks = { poke: (id: string, power: number, candy: boolean) -> (), fever: (on: boolean) -> () }
type Unit = {
	update: (now: number, dt: number, interval: number) -> (),
	destroy: () -> (),
	centre: Vector3,
	wait: number,
	phase: number, -- keeps neighbouring factories from being redrawn in the same frame
	candies: () -> number,
}
type Bound = { rig: Rig.Rig?, gate: Belt.GateState?, machine: Line.Machine?, order: number }

local FactoryFx = {}
local settle = 1.1 -- a fresh purchase pops in for up to 0.8 s; measure it only after that
local maxStep = 0.25
local units: { [Unit]: Model } = {}
local hooks: { [Model]: Hooks } = {}
local connection: RBXScriptConnection? = nil
local now = 0
local frame = 0
local farther = { 1.8, 1.3, 1 } -- by quality level: weaker devices treat factories as more distant
local stats = { ms = 0, worst = 0, moved = 0, candies = 0, drawn = 0 }

local machineSpecs: { [string]: { spec: Line.Machine, order: number } } = {}
for i, spec in Line.machines do
	machineSpecs[spec.id] = { spec = spec, order = i }
end
local gateSpecs: { [string]: Line.Gate } = {}
for _, spec in Line.gates do
	gateSpecs[spec.id] = spec
end

local function step(dt: number)
	local began = os.clock()
	dt = math.min(dt, maxStep)
	now += dt
	frame += 1
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame
	stats.drawn, stats.candies = 0, 0
	for unit in units do
		local rel = eye:PointToObjectSpace(unit.centre)
		local interval = Pose.interval(rel.Magnitude * farther[Quality.level], -rel.Z, math.abs(rel.X), 45)
		if not interval then
			unit.wait = unit.phase
			continue
		end
		stats.drawn += 1
		stats.candies += unit.candies()
		unit.wait += dt
		if unit.wait >= interval then
			local passed = math.min(unit.wait, maxStep)
			unit.wait = 0
			unit.update(now, passed, interval)
		end
	end
	Pool.step(dt)
	Batch.flush()
	stats.moved = Batch.moved
	local ms = (os.clock() - began) * 1000
	stats.ms += (ms - stats.ms) * 0.05
	stats.worst = math.max(stats.worst, ms)
end

-- A second attach to the same factory takes over from the first one.
function FactoryFx.attach(factory: Model): Handle
	for other, model in units do
		if model == factory then
			other.destroy()
		end
	end
	local pivot = factory:GetPivot()
	local start, stop = settings.beltStart, settings.beltEnd
	local belt = Belt.new(pivot, start, stop)
	local bound: { [Instance]: Bound } = {}
	local pending: { [Instance]: number } = {} -- seconds until the model is measured
	local watched: { [Instance]: { RBXScriptConnection } } = {}
	local signals: { RBXScriptConnection } = {}
	local machines: { Bound } = {}
	local gates: { Belt.GateState } = {}
	local last: { [string]: number } = {}
	local tapAt: { [string]: number } = {} -- Clicks: when each machine was last pressed, and how hard
	local tapPower: { [string]: number } = {}
	local extras: { string } = {}
	local extraCount = 0
	local boost, boostTarget = 1, 1 -- belt speed factor, eased towards the target during a Sugar Frenzy
	local ribs: ((number) -> ())? = nil
	local distance = 0
	local window, turbo = false, false

	local function arrange()
		table.clear(machines)
		table.clear(gates)
		table.clear(last)
		window, turbo = false, false
		for model, b in bound do
			if b.machine then
				table.insert(machines, b)
			elseif b.gate then
				table.insert(gates, b.gate)
			elseif model.Name == "serving_window" then
				window = true
			elseif model.Name == "turbo_belts" then
				turbo = true
			end
		end
		table.sort(machines, function(a, b)
			return a.order < b.order
		end)
		table.sort(gates, function(a, b)
			return a.spec.x < b.spec.x
		end)
		belt.regate(distance, gates)
	end

	local function unbind(model: Instance, restore: boolean)
		local b = bound[model]
		if b then
			if b.rig and restore then
				b.rig.restore()
			end
			bound[model] = nil
			if model.Name == "strawberry_machine" then
				ribs = nil
			end
		end
	end

	local function bind(model: Instance)
		unbind(model, true)
		local id = model.Name
		local b: Bound = { order = 0 }
		local machine, gate = machineSpecs[id], gateSpecs[id]
		if machine then
			b.machine, b.order = machine.spec, machine.order
			b.rig = Rig.machine(model, pivot, machine.spec, machine.order)
			if id == "strawberry_machine" then
				ribs = Rig.belt(model, pivot, start, stop)
			end
		elseif gate then
			local barrel = model:FindFirstChild("Barrel")
			local color = if barrel and barrel:IsA("BasePart") then barrel.Color else Color3.new(1, 1, 1)
			b.gate = { spec = gate, color = color:Lerp(Color3.new(1, 1, 1), 0.35), passed = -9 }
			b.rig = Rig.gate(model, pivot, gate)
		elseif id == "helper_monsters" then
			b.rig = Rig.helpers(model, pivot)
		else
			b.rig = Rig.plain(model, pivot)
		end
		bound[model] = b
		arrange()
	end

	local function watch(model: Instance, delay: number)
		if not model:IsA("Model") or watched[model] then
			return
		end
		pending[model] = delay
		local function late()
			pending[model] = math.max(pending[model] or 0, 0.4)
		end
		watched[model] = {
			model.DescendantAdded:Connect(late),
			model.DescendantRemoving:Connect(late),
		}
	end
	local function forget(model: Instance)
		for _, c in watched[model] or {} do
			c:Disconnect()
		end
		watched[model] = nil
		pending[model] = nil
		if bound[model] then
			unbind(model, false)
			arrange()
		end
	end

	local unit: Unit
	unit = {
		centre = pivot * Vector3.new(0, 5, -5),
		wait = 0,
		phase = math.random() * 0.045,
		candies = function()
			return belt.count
		end,
		update = function(t, dt, interval)
			for model, left in pending do
				if left <= dt then
					pending[model] = nil
					bind(model)
				else
					pending[model] = left - dt
				end
			end
			boost += (boostTarget - boost) * math.min(1, dt * 3)
			local speed = settings.beltSpeed * (if turbo then Line.turbo else 1) * boost
			local lite = interval > Pose.NEAR
			local total = #machines
			local period = Line.period(total, speed)
			-- On a phone machines take turns, each redrawn every other frame.
			local turns = if Quality.level < 3 and interval <= Pose.NEAR then 2 else 1
			local view: Rig.View = { now = t, dt = dt * turns, interval = interval }
			if total > 0 then
				distance += speed * dt
			end
			-- Clicks: a pressed machine spits one more candy into a gap between the regular ones.
			for _, id in extras do
				for i, b in machines do
					local spec = b.machine :: Line.Machine
					local spit = last[id]
					if spec.id == id and spit then
						extraCount = extraCount % 4 + 1
						belt.spit(Line.slot(spit + 0.12 + extraCount * 0.21, i, total), spec, lite)
						if interval <= Pose.NEAR then
							Rig.spit(pivot, spec)
						end
					end
				end
			end
			table.clear(extras)
			for i, b in machines do
				local spec = b.machine :: Line.Machine
				local progress = Line.progress(spec, i, total, distance, start, speed)
				local spit = math.floor(progress)
				local since = (progress - spit) * period
				if last[spec.id] and last[spec.id] ~= spit then
					belt.spit(Line.slot(spit, i, total), spec, lite)
					if interval <= Pose.NEAR then
						Rig.spit(pivot, spec)
					end
				end
				last[spec.id] = spit
				if interval < 0.1 and b.rig and (i + frame) % turns == 0 then
					local pressed = tapAt[spec.id]
					view.press = if pressed then Pose.press(t - pressed) * (tapPower[spec.id] or 1) else nil
					b.rig.update(view, since, period - since)
				end
			end
			belt.update(t, dt, distance, speed, lite, gates, window)
			for _, b in bound do
				if b.rig and not b.machine and interval < 0.1 and frame % turns == 0 then
					b.rig.update(view, if b.gate then t - b.gate.passed else 0, 0)
				end
			end
			if ribs and interval < 0.06 and total > 0 then
				ribs(distance)
			end
		end,
		destroy = function()
			if not units[unit] then
				return
			end
			units[unit] = nil
			for _, c in signals do
				c:Disconnect()
			end
			for model in watched do
				for _, c in watched[model] do
					c:Disconnect()
				end
			end
			for _, b in bound do
				if b.rig then
					b.rig.restore()
				end
			end
			hooks[factory] = nil
			table.clear(bound)
			table.clear(watched)
			table.clear(pending)
			belt.destroy()
			Batch.flush()
			if next(units) == nil then
				if connection then
					connection:Disconnect()
					connection = nil
				end
				Pool.clear()
			end
		end,
	}

	for _, child in factory:GetChildren() do
		watch(child, 0)
	end
	table.insert(
		signals,
		factory.ChildAdded:Connect(function(child)
			watch(child, settle)
		end)
	)
	table.insert(signals, factory.ChildRemoved:Connect(forget))
	table.insert(signals, factory.Destroying:Connect(unit.destroy))
	units[unit] = factory
	hooks[factory] = {
		poke = function(id, power, candy)
			tapAt[id], tapPower[id] = now, power
			if candy and #extras < 3 then
				table.insert(extras, id)
			end
		end,
		fever = function(on)
			boostTarget = if on then clicks.feverBelt else 1
		end,
	}
	if not connection then
		connection = RunService.PreRender:Connect(step)
	end
	return { destroy = unit.destroy }
end

-- Clicks: presses a machine (id is the model name, power 1 is a normal tap) and may add one extra candy.
function FactoryFx.poke(factory: Model, id: string, power: number, candy: boolean)
	local hook = hooks[factory]
	if hook then
		hook.poke(id, power, candy)
	end
end

-- Clicks: the belt of this factory races during a Sugar Frenzy and eases back afterwards.
function FactoryFx.fever(factory: Model, on: boolean)
	local hook = hooks[factory]
	if hook then
		hook.fever(on)
	end
end

-- ms: smoothed cost of one frame, worst: highest since the previous call, moved: parts moved in the last frame.
function FactoryFx.stats()
	local out = table.clone(stats)
	out.parts = Pool.parts
	stats.worst = 0
	return out
end

return FactoryFx
