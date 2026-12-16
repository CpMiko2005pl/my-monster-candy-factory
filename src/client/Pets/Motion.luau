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
export type Event = "wonder" | "pat" | "sleep" | "wake" | "stars" | "cheer" | "catch"
-- Small play routines while the player stands: 1 hops, 2 pirouette, 3 wiggle.
local PLAYS = { 1.5, 1.1, 1.3 }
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
	playKind: number,
	playT: number,
	playIn: number,
	seed: number,
	dance: number, -- 0 or 1, what is wanted
	danceAmt: number, -- eased
	catchT: number,
	wonderT: number,
	patT: number,
	asleep: boolean,
	event: Event?, -- one-shot, the owner reads and clears it
}

local Motion = {}

local SIDE, BACK = 3.2, 1.8
local TELEPORT = 45
local SIT_AFTER, NAP_AFTER = 1.3, 30
local PLAY_FIRST, PLAY_EVERY = 3.5, 6
local CATCH, WONDER, PAT, BEAT = 0.6, 1.1, 0.7, 2.2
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
		playKind = 0,
		playT = 0,
		playIn = PLAY_FIRST,
		seed = math.floor(math.abs(side) * 7919 + x * 13 + z * 7) % 2147483 + 1,
		dance = 0,
		danceAmt = 0,
		catchT = 0,
		wonderT = 0,
		patT = 0,
		asleep = false,
		event = nil,
	}
end

local function random(s: State): number
	s.seed = (s.seed * 16807) % 2147483647
	return s.seed / 2147483647
end

local function wake(s: State)
	s.still = 0
	if s.asleep then
		s.asleep = false
		s.event = "wake"
	end
end

-- Sugar Frenzy: dances for as long as it is on.
function Motion.dance(s: State, on: boolean)
	s.dance = if on then 1 else 0
	if on then
		wake(s)
	end
end

-- A coin flew past: one quick catching jump.
function Motion.catch(s: State)
	if s.catchT < CATCH * 0.5 then
		s.catchT = CATCH
		wake(s)
	end
end

function Motion.wonder(s: State)
	if s.wonderT < WONDER * 0.4 then
		s.wonderT = WONDER
		s.event = "wonder"
		wake(s)
	end
end

function Motion.pat(s: State)
	s.patT = PAT
	s.event = "pat"
	wake(s)
end

-- Anything but resting: no sitting, no nap.
local function busy(s: State): boolean
	return s.joy > 0 or s.catchT > 0 or s.wonderT > 0 or s.patT > 0 or s.danceAmt > 0.02
end

function Motion.cheer(s: State)
	s.joy = CHEER
	wake(s)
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
	p.blink = if s.asleep then 1 elseif blink < 0.16 then math.sin(blink / 0.16 * math.pi) else 0

	if s.playT > 0 and s.playKind > 0 then
		local k = 1 - s.playT / PLAYS[s.playKind]
		local fade = math.min(1, k * 8, (1 - k) * 8)
		if s.playKind == 1 then
			-- Three small hops in place.
			local bounce = math.abs(math.sin(k * math.pi * 3))
			p.lift = math.max(p.lift, bounce * 0.8 * fade)
			p.sy = p.sy + fade * (0.14 * bounce - 0.05)
			p.joy = 0.35 * fade
		elseif s.playKind == 2 then
			-- A pirouette with a hop.
			p.spin = k * TAU
			p.lift = math.max(p.lift, 4 * k * (1 - k) * 1.3)
			p.sy = p.sy + fade * 0.08
			p.joy = 0.5 * fade
		else
			-- A happy wiggle.
			p.roll += 0.42 * math.sin(k * math.pi * 6) * fade
			p.sy = p.sy - 0.06 * fade * (0.5 + 0.5 * math.sin(k * math.pi * 12))
			p.joy = 0.3 * fade
		end
		p.blink = 0
	end

	if s.danceAmt > 0.01 then
		-- The beat is the hop: roughly two a second, well under three.
		local a = s.danceAmt
		local beat = s.t * BEAT
		local bounce = math.abs(math.sin(beat * math.pi))
		p.lift = math.max(p.lift, bounce * 0.85 * a)
		p.sy = p.sy + a * (0.16 * bounce - 0.04)
		p.roll += a * 0.34 * math.sin(beat * math.pi)
		p.spin += a * 0.7 * math.sin(s.t * 1.1)
		p.joy = math.max(p.joy, 0.7 * a)
		p.blink = 0
	end

	if s.catchT > 0 then
		-- Up for the coin with both arms.
		local k = 1 - s.catchT / CATCH
		local height = 4 * k * (1 - k)
		p.lift = math.max(p.lift, height * 1.5)
		p.sy = p.sy + 0.2 * height
		p.pitch -= 0.18 * height
		p.joy = math.max(p.joy, math.min(1, height * 3))
		p.blink = 0
	end

	if s.wonderT > 0 then
		-- Startled: stretches tall, eyes wide, mouth round, then settles.
		local k = 1 - s.wonderT / WONDER
		local fade = math.min(1, (1 - k) * 4, k * 12)
		p.sy = p.sy + 0.26 * fade
		p.lift = math.max(p.lift, 0.7 * math.max(0, 1 - k * 5))
		p.pitch += 0.16 * fade
		p.roll *= 1 - fade
		p.joy = math.max(p.joy, 0.85 * fade)
		p.blink = 0
	end

	if s.patT > 0 then
		-- Squished with delight, eyes shut, a little wiggle.
		local k = 1 - s.patT / PAT
		local fade = math.min(1, k * 10, (1 - k) * 6)
		p.sy = p.sy - 0.1 * fade * (0.5 + 0.5 * math.sin(k * math.pi * 7))
		p.roll += 0.2 * math.sin(k * math.pi * 5) * fade
		p.lift = math.max(p.lift, 0.25 * math.abs(math.sin(k * math.pi * 3.5)) * fade)
		p.joy = math.max(p.joy, 0.45 * fade)
		p.blink = math.max(p.blink, fade)
	end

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
		s.asleep, s.playT, s.playKind = false, 0, 0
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
	s.catchT = math.max(0, s.catchT - dt)
	s.wonderT = math.max(0, s.wonderT - dt)
	s.patT = math.max(0, s.patT - dt)
	s.danceAmt += (s.dance - s.danceAmt) * (1 - math.exp(-6 * dt))
	if s.dance == 0 and s.danceAmt < 0.02 then
		s.danceAmt = 0
	end
	if speed > 1 then
		s.playT, s.playKind, s.playIn = 0, 0, PLAY_FIRST
	elseif not busy(s) then
		-- Standing about: after a few seconds a little game now and then, a nap after half a minute.
		if s.playT > 0 then
			s.playT -= dt
			if s.playT <= 0 then
				s.playT, s.playKind = 0, 0
				s.playIn = PLAY_EVERY * (0.7 + 0.8 * random(s))
			end
		elseif s.still > SIT_AFTER + PLAY_FIRST and s.still < NAP_AFTER - 3 then
			s.playIn -= dt
			if s.playIn <= 0 then
				s.playKind = 1 + math.floor(random(s) * 3) % 3
				s.playT = PLAYS[s.playKind]
			end
		end
		if s.still > NAP_AFTER and not s.asleep and s.playT == 0 then
			s.asleep = true
			s.event = "sleep"
		end
	else
		s.playT, s.playKind, s.still = 0, 0, 0
		s.playIn = PLAY_EVERY
	end
	if s.asleep and (speed > 1 or busy(s)) then
		wake(s)
	end
	local sitting = if s.still > SIT_AFTER and not busy(s) and s.playT == 0 then 1 else 0
	s.sit += (sitting - s.sit) * (1 - math.exp(-7 * dt))
	updatePose(s, speed)
	return false
end

return Motion
