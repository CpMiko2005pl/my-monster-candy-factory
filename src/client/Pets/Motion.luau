--!strict
-- How a pet moves: plain numbers, no instances, so it can be tested outside Roblox.

export type Target = { x: number, z: number, lookX: number, lookZ: number, speed: number }
export type Pose = {
	lift: number,
	sy: number,
	pitch: number,
	roll: number,
	spin: number,
	sit: number,
	joy: number,
	blink: number,
	step: number,
}
export type State = {
	x: number,
	z: number,
	vx: number,
	vz: number,
	yaw: number,
	goalX: number,
	goalZ: number,
	side: number,
	phase: number,
	still: number,
	sit: number,
	joy: number,
	t: number,
	placed: boolean,
	pose: Pose,
}

local Motion = {}

local SIDE, BACK = 3.2, 1.8
local TELEPORT = 45
local SIT_AFTER, NAP_AFTER = 1.3, 40
local CHEER = 1.9
local TAU = math.pi * 2

function Motion.new(x: number, z: number, side: number): State
	return {
		x = x,
		z = z,
		vx = 0,
		vz = 0,
		yaw = 0,
		goalX = x,
		goalZ = z,
		side = side,
		phase = 0,
		still = 0,
		sit = 0,
		joy = 0,
		t = side * 3.7,
		placed = false,
		pose = { lift = 0, sy = 1, pitch = 0, roll = 0, spin = 0, sit = 0, joy = 0, blink = 0, step = 0 },
	}
end

function Motion.cheer(s: State)
	s.joy = CHEER
	s.still = 0
end

function Motion.pose(s: State): Pose
	return s.pose
end

local function updatePose(s: State, speed: number)
	local p = s.pose
	local hop = math.abs(math.sin(s.phase * math.pi))
	p.lift = hop * (0.45 + math.min(speed, 26) * 0.022)
	p.sy = 0.88 + 0.2 * hop
	p.roll = 0.1 * math.sin(s.phase * math.pi)
	p.step = math.sin(s.phase * math.pi) * math.min(speed / 8, 1)
	p.pitch = -math.min(speed * 0.012, 0.2)
	p.spin, p.joy = 0, 0
	p.sit = s.sit

	-- Breathing, and a curious tilt of the head every few seconds.
	local calm = 1 - math.min(speed / 4, 1)
	local tilt = math.clamp(math.sin(s.t * 0.9) * 4 - 3, 0, 1)
	p.sy += calm * (0.12 * (1 - hop) + 0.025 * math.sin(s.t * 2.6))
	p.roll += calm * 0.22 * tilt * (if math.sin(s.t * 0.45) > 0 then 1 else -1)

	local blink = s.t % 3.1
	p.blink = if s.still > NAP_AFTER then 1 elseif blink < 0.16 then math.sin(blink / 0.16 * math.pi) else 0

	if s.joy > 0 then
		-- Three jumps, a full turn during the first one.
		local k = 1 - s.joy / CHEER
		local jump = k * 3 % 1
		local height = 4 * jump * (1 - jump)
		local fade = math.min(1, s.joy / 0.25, (CHEER - s.joy) / 0.08)
		p.lift = math.max(p.lift, height * (if k < 1 / 3 then 1.9 else 1.2))
		p.sy = 1 + fade * (0.22 * height - 0.14)
		p.spin = if k < 1 / 3 then k * 3 * TAU else 0
		p.joy = math.max(fade, 0)
		p.blink = 0
	end
end

-- Returns true when the pet had to jump straight to its player.
function Motion.step(s: State, dt: number, to: Target): boolean
	s.t += dt
	local slotX = to.x - to.lookZ * SIDE * s.side - to.lookX * BACK
	local slotZ = to.z + to.lookX * SIDE * s.side - to.lookZ * BACK
	local goalGap = math.sqrt((s.goalX - to.x) ^ 2 + (s.goalZ - to.z) ^ 2)
	if to.speed > 1 or goalGap > 6 or goalGap < 2 then
		s.goalX, s.goalZ = slotX, slotZ
	end
	local dx, dz = s.goalX - s.x, s.goalZ - s.z
	local gap = math.sqrt(dx * dx + dz * dz)
	if gap > TELEPORT or not s.placed then
		s.placed = true
		s.x, s.z, s.goalX, s.goalZ = slotX, slotZ, slotX, slotZ
		s.vx, s.vz, s.phase, s.still, s.sit = 0, 0, 0, 0, 0
		s.yaw = math.atan2(-to.lookX, -to.lookZ)
		updatePose(s, 0)
		return true
	end

	local want = if gap < 0.15 then 0 else math.min(gap * 3.6, 14 + to.speed * 1.3)
	local k = 1 - math.exp(-9 * dt)
	local wx, wz = 0, 0
	if want > 0 then
		wx, wz = dx / gap * want, dz / gap * want
	end
	s.vx += (wx - s.vx) * k
	s.vz += (wz - s.vz) * k
	s.x += s.vx * dt
	s.z += s.vz * dt
	local speed = math.sqrt(s.vx * s.vx + s.vz * s.vz)

	if speed > 1 then
		s.phase += dt * (2.3 + speed * 0.07)
		s.still = 0
	else
		-- Finish the hop in the air instead of stopping there.
		local left = 1 - s.phase % 1
		if left < 1 then
			s.phase = if left <= dt * 2.6 then 0 else s.phase + dt * 2.6
		end
		s.still += dt
	end
	local faceX, faceZ = s.vx, s.vz
	if speed <= 1 then
		faceX, faceZ = to.x - s.x, to.z - s.z
	end
	local turn = (math.atan2(-faceX, -faceZ) - s.yaw + math.pi) % TAU - math.pi
	s.yaw += turn * (1 - math.exp(-(if speed > 1 then 10 else 5) * dt))

	s.joy = math.max(0, s.joy - dt)
	local sitting = if s.still > SIT_AFTER and s.joy == 0 then 1 else 0
	s.sit += (sitting - s.sit) * (1 - math.exp(-7 * dt))
	updatePose(s, speed)
	return false
end

return Motion
