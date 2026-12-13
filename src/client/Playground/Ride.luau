--!strict
-- Moves the local character on the attractions. The player owns their own character, so only their client can push it.
-- Arcs and the chute follow a fixed curve: the same launch always lands on the same spot.
local Players = game:GetService("Players")
local config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PlaygroundConfig"))
local V = Vector3.new

export type Ride = {
	kind: "cannon" | "lift" | "slide",
	time: number,
	step: (dt: number) -> boolean, -- true when finished
}
export type Callback = (event: string, position: Vector3, value: number) -> ()

local Ride = {}
local function silent(_event: string, _position: Vector3, _value: number) end
local report: Callback = silent
local ride: Ride? = nil
local rider: BasePart? = nil
local fuse, fuseFor = 0, ""
local combo, bouncedAt = 0, -1e9
local bouncing: Vector3? = nil -- middle of the yard while the player is in the air after a bounce
local pads: { [string]: Vector3 } = {}
local yards: { [string]: Vector3 } = {}

local function place()
	local function spot(yard: number, p: { u: number, r: number }, y: number): Vector3
		local x, z = config.spot(yard, p.u, p.r)
		return V(x, y, z)
	end
	local function ring(yard: number, p: { phi: number, radius: number, top: number }): Vector3
		local x, z = config.around(yard, p.phi, p.radius)
		return V(x, p.top, z)
	end
	for i, p in config.jelly.spots do
		pads["jelly" .. i] = spot(config.jelly.yard, p, config.jelly.top)
	end
	pads.cannon = spot(config.cannon.yard, config.cannon.pad, config.cannon.top)
	pads.landing = spot(config.cannon.landingYard, config.cannon.landing, config.cannon.landingTop)
	pads.lift = ring(config.slide.yard, config.slide.lift)
	pads.deck = ring(config.slide.yard, config.slide.deck)
	local used: { [string]: number } =
		{ jelly = config.jelly.yard, cannon = config.cannon.yard, slide = config.slide.yard }
	for name, yard in used do
		local x, z = config.spot(yard, 0, config.centre)
		yards[name] = V(x, 0, z)
	end
end

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

function Ride.legs(root: BasePart, humanoid: Humanoid): number
	return root.Size.Y / 2 + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight)
end

local function arc(
	kind: "cannon" | "lift",
	root: BasePart,
	humanoid: Humanoid,
	target: Vector3,
	rise: number,
	flips: number
): Ride
	local from, to = root.Position, target + V(0, Ride.legs(root, humanoid), 0)
	local gravity = workspace.Gravity
	local seconds, lift = config.arc(gravity, rise, to.Y - from.Y)
	local across = flat(to - from) / seconds
	local facing = CFrame.lookAlong(Vector3.zero, across)
	local self: Ride
	self = {
		kind = kind,
		time = 0,
		step = function(dt)
			self.time += dt
			local t = math.min(self.time, seconds)
			local at = from + across * t + V(0, lift * t - gravity * t * t / 2, 0)
			local k = math.clamp((t / seconds - 0.15) / 0.7, 0, 1)
			local spin = CFrame.Angles(-2 * math.pi * flips * k * k * (3 - 2 * k), 0, 0)
			root.CFrame = CFrame.new(at) * facing * spin
			root.AssemblyAngularVelocity = Vector3.zero
			root.AssemblyLinearVelocity = across + V(0, lift - gravity * t, 0)
			if t < seconds then
				return false
			end
			root.AssemblyLinearVelocity = across * 0.05
			report(if kind == "cannon" then "land" else "deck", target, 1)
			return true
		end,
	}
	return self
end

local function slide(root: BasePart, humanoid: Humanoid, from: number): Ride
	local s, length = config.slide, config.slideLength()
	local k, sat = from, false
	humanoid.Sit = true
	local self: Ride
	self = {
		kind = "slide",
		time = 0,
		step = function(dt)
			self.time += dt
			sat = sat or humanoid.Sit
			-- Jumping stands the player up and ends the ride early.
			if self.time > 0.3 and not humanoid.Sit then
				return true
			end
			local speed = s.slow + (s.fast - s.slow) * math.min(k * 1.5, 1)
			k = math.min(k + speed * dt / length, 1)
			local here = V(config.slidePoint(k))
			local ahead = V(config.slidePoint(math.min(k + 0.01, 1)))
			local behind = V(config.slidePoint(math.max(k - 0.01, 0)))
			local direction = (ahead - behind).Unit
			local blend = math.min(self.time / 0.15, 1)
			local seat = here + V(0, root.Size.Y / 2 + 0.75, 0)
			root.CFrame = CFrame.lookAlong(root.Position:Lerp(seat, blend), direction)
			root.AssemblyAngularVelocity = Vector3.zero
			root.AssemblyLinearVelocity = direction * speed
			if k < 1 then
				return false
			end
			humanoid.Sit = false
			local out = flat(direction).Unit
			root.CFrame = CFrame.lookAlong(here + out * 2.5 + V(0, Ride.legs(root, humanoid) + 0.3, 0), out)
			root.AssemblyLinearVelocity = out * 12 + V(0, 18, 0)
			report("slideEnd", here, 1)
			return true
		end,
	}
	return self
end

local function near(name: string, position: Vector3): boolean
	return flat(position - yards[name]).Magnitude < config.yardRadius + 4
end

local function on(pad: Vector3, radius: number, feet: Vector3): boolean
	return flat(feet - pad).Magnitude < radius and math.abs(feet.Y - pad.Y) < 0.8
end

-- Waits `seconds` on the pad, so stepping off in time cancels the launch.
local function burn(name: string, seconds: number, dt: number, at: Vector3): boolean
	if fuseFor ~= name then
		fuseFor, fuse = name, 0
		report("fuse", at, seconds)
	end
	fuse += dt
	if fuse < seconds then
		return false
	end
	fuseFor = ""
	return true
end

local function bounce(root: BasePart, pad: Vector3)
	local heights = config.jelly.heights
	local now = os.clock()
	combo = if now - bouncedAt < config.jelly.combo then math.min(combo + 1, #heights) else 1
	bouncedAt = now
	bouncing = yards.jelly
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = V(v.X, math.sqrt(2 * workspace.Gravity * heights[combo]), v.Z)
	report("bounce", pad, combo)
end

local function detect(root: BasePart, humanoid: Humanoid, dt: number)
	local position = root.Position
	local feet = position - V(0, Ride.legs(root, humanoid), 0)
	local rising = root.AssemblyLinearVelocity.Y

	local yard = bouncing
	if yard then
		-- Air steering never carries a bouncing player onto a plot or a path.
		local out = flat(position - yard)
		local velocity = root.AssemblyLinearVelocity
		local outward = if out.Magnitude > 0.1 then velocity:Dot(out.Unit) else 0
		if out.Magnitude > config.yardRadius - 1.5 and outward > 0 then
			root.AssemblyLinearVelocity = velocity - out.Unit * outward
		end
		if rising < 1 and humanoid.FloorMaterial ~= Enum.Material.Air then
			bouncing = nil
		end
	end

	if near("jelly", position) and rising < 2 then
		for i in config.jelly.spots do
			local pad = pads["jelly" .. i]
			if on(pad, config.jelly.radius + 0.3, feet) then
				bounce(root, pad)
				return
			end
		end
	end

	local burning = false
	if near("cannon", position) and on(pads.cannon, config.cannon.padRadius, feet) then
		burning = true
		if burn("cannon", config.cannon.fuse, dt, pads.cannon) then
			ride = arc("cannon", root, humanoid, pads.landing, config.cannon.apex, 1)
			report("cannon", pads.cannon, 1)
		end
	elseif near("slide", position) then
		local s = config.slide
		if on(pads.lift, s.lift.size / 2, feet) then
			burning = true
			if burn("lift", s.liftFuse, dt, pads.lift) then
				ride = arc("lift", root, humanoid, pads.deck, s.liftApex, 0)
				report("lift", pads.lift, 1)
			end
		else
			local k = config.slideAt(feet.X, feet.Y, feet.Z)
			if k and k < 0.93 and not humanoid.Sit then
				ride = slide(root, humanoid, k)
				report("slide", feet, 1)
			end
		end
	end
	if not burning then
		fuseFor = ""
	end
end

function Ride.step(dt: number)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or root.Anchored then
		ride, bouncing, fuseFor = nil, nil, ""
		return
	end
	if rider ~= root then
		rider, ride, bouncing, fuseFor = root, nil, nil, ""
	end
	local current = ride
	if current then
		if current.step(dt) then
			ride = nil
		end
	else
		detect(root, humanoid, dt)
	end
end

function Ride.current(): string?
	return if ride then ride.kind else nil
end

function Ride.init(callback: Callback)
	report = callback
	place()
end

function Ride.reset()
	ride, bouncing, fuseFor = nil, nil, ""
	report = silent
end

return Ride
