--!strict
-- What a monster does after each flavor. Every reaction writes a pose for its time r;
-- the rig turns the pose into parts. Times are tuned against Flavors.duration.

local Fx = require(script.Parent.Fx)

export type Pose = {
	lift: number,
	sy: number,
	wide: number,
	inflate: number,
	pitch: number,
	roll: number,
	yaw: number,
	x: number,
	z: number,
	mouth: number,
	mouthW: number,
	tongue: number,
	eyeOpen: number,
	eyeTilt: number,
	pupil: number,
	lookX: number,
	lookY: number,
	cross: number,
	dizzy: number,
	sparkle: number,
	pucker: number,
	blush: number,
	armL: number,
	armR: number,
	swingL: number,
	swingR: number,
	waveL: number,
	waveR: number,
	stepL: number,
	stepR: number,
	footL: number,
	footR: number,
	tintAmt: number,
	alpha: number,
	fur: number,
	stars: number,
	ice: number,
	iceShake: number,
	bolt: number,
	light: number,
	candy: number,
	candyK: number,
	love: number,
	tint: Color3,
	lookLock: boolean,
	blink: boolean,
	frozen: boolean,
	neon: boolean,
}

export type Ctx = {
	r: number,
	prev: number,
	mouth: CFrame,
	top: Vector3,
	center: CFrame,
	ground: Vector3,
	front: Vector3,
	right: Vector3,
	ext: Vector3,
	color: Color3,
}

type Reaction = (c: Ctx, r: number, P: Pose) -> ()

local Reactions = {}

Reactions.CHEW = 0.75
Reactions.CHOMP = 0.42

-- Pooled parts a flavor borrows for the whole reaction.
Reactions.needs = {
	strawberry = {},
	lime = {},
	chili = { "light" },
	fizzy = {},
	mint = { "ice" },
	jelly = {},
	thunder = { "fur", "bolt", "light" },
	galaxy = { "stars", "light" },
} :: { [string]: { string } }

Reactions.lights = {
	chili = Color3.fromHex("FF7A2A"),
	thunder = Color3.fromHex("FFF3A0"),
	galaxy = Color3.fromHex("B58CFF"),
} :: { [string]: Color3 }

local WHITE = Color3.new(1, 1, 1)
local LIME = Color3.fromHex("C8F03C")
local RED = Color3.fromHex("FF2A1F")
local ICE = Color3.fromHex("A8E6FF")
local ZAP = Color3.fromHex("FFF6A8")
local NAVY = Color3.fromHex("2A2350")
local CHAR = Color3.fromHex("3B3450")
local SPACE = Color3.fromHex("2C2163")
local TAU = math.pi * 2

local numeric = {
	"lift",
	"sy",
	"wide",
	"inflate",
	"pitch",
	"roll",
	"yaw",
	"x",
	"z",
	"mouth",
	"mouthW",
	"tongue",
	"eyeOpen",
	"eyeTilt",
	"pupil",
	"lookX",
	"lookY",
	"cross",
	"dizzy",
	"sparkle",
	"pucker",
	"blush",
	"armL",
	"armR",
	"swingL",
	"swingR",
	"waveL",
	"waveR",
	"stepL",
	"stepR",
	"footL",
	"footR",
	"tintAmt",
	"alpha",
	"fur",
	"stars",
	"ice",
	"iceShake",
	"bolt",
	"light",
	"candy",
	"candyK",
	"love",
}

function Reactions.newPose(): Pose
	local P = {} :: any
	Reactions.reset(P)
	return P
end

function Reactions.reset(P: Pose)
	for _, k in numeric do
		(P :: any)[k] = 0
	end
	P.sy, P.wide, P.inflate = 1, 1, 1
	P.mouth, P.mouthW, P.eyeOpen, P.pupil = 0.5, 1, 1, 1
	P.tint = WHITE
	P.lookLock, P.blink, P.frozen, P.neon = false, true, false, false
end

function Reactions.copy(dst: Pose, src: Pose)
	for _, k in numeric do
		(dst :: any)[k] = (src :: any)[k]
	end
	dst.tint, dst.lookLock, dst.blink, dst.frozen, dst.neon = src.tint, src.lookLock, src.blink, src.frozen, src.neon
end

local function angle(a: number): number
	return (a + math.pi) % TAU - math.pi
end

-- Moves P toward the idle pose Q by w (0 keeps P, 1 gives Q).
function Reactions.blend(P: Pose, Q: Pose, w: number)
	if w <= 0 then
		return
	end
	local p, q = P :: any, Q :: any
	for _, k in numeric do
		if k == "yaw" then
			p.yaw = q.yaw + angle(p.yaw - q.yaw) * (1 - w)
		else
			p[k] = p[k] + (q[k] - p[k]) * w
		end
	end
	if w > 0.5 then
		P.frozen, P.neon = false, false
	end
end

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function smooth(a: number, b: number, x: number): number
	local k = clamp01((x - a) / (b - a))
	return k * k * (3 - 2 * k)
end

-- Rises over a..b, holds, falls over c..d.
local function env(x: number, a: number, b: number, c: number, d: number): number
	return smooth(a, b, x) * (1 - smooth(c, d, x))
end

local function hop(x: number, a: number, b: number, h: number): number
	if x <= a or x >= b then
		return 0
	end
	local k = (x - a) / (b - a)
	return 4 * h * k * (1 - k)
end

local function back(k: number): number
	k = clamp01(k) - 1
	return k * k * (3.2 * k + 2.2) + 1
end

local function wob(x: number, a: number, freq: number, rate: number): number
	if x < a then
		return 0
	end
	local d = x - a
	return math.sin(d * freq) * math.exp(-d * rate)
end

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function at(c: Ctx, x: number): boolean
	return c.prev < x and c.r >= x
end

local function ticks(c: Ctx, period: number): number
	return math.floor(c.r / period) - math.floor(c.prev / period)
end

local rng = Fx.random()

local function spread(n: number): number
	return (rng:NextNumber() * 2 - 1) * n
end

local function up(n: number): Vector3
	return Vector3.new(0, n, 0)
end

local function hearts(c: Ctx, n: number)
	for _ = 1, n do
		local pos = c.top + c.front * 1.2 + c.right * spread(1.5) - up(0.3)
		Fx.heart(
			pos,
			c.right * spread(3.5) + c.front * 1.5 + up(3 + rng:NextNumber() * 2),
			1.1 + rng:NextNumber() * 0.6
		)
	end
end

local function mouthPoint(c: Ctx): Vector3
	return c.mouth.Position + c.mouth.LookVector * 0.25
end

-- Shared start: the candy flies in, the mouth chomps, the monster chews.
function Reactions.prefix(t: number, P: Pose)
	local open = smooth(0.02, 0.32, t) * (1 - smooth(0.38, 0.43, t))
	local chomp = env(t, 0.4, 0.43, 0.47, 0.6)
	local chew = smooth(0.42, 0.48, t)
	P.mouth = lerp(lerp(P.mouth, 1.4, open), 0.1 + 0.34 * math.max(0, math.sin((t - 0.45) * 26)), chew)
	P.eyeOpen = lerp(lerp(1, 1.22, open), 0.5, chew)
	P.cross = smooth(0.12, 0.36, t) * (1 - smooth(0.39, 0.44, t))
	P.lookLock, P.lookX = true, 0
	P.lookY = -0.4 * open + 0.4 * chew
	P.pitch = 0.15 * open - 0.12 * chomp
	P.sy = 1 + 0.09 * open - 0.2 * chomp + 0.04 * math.sin(t * 26) * chew
	P.armL, P.armR = 0.3 * open, 0.3 * open
	P.candyK = clamp01(t / Reactions.CHOMP)
	P.candy = if t < Reactions.CHOMP then back(t / 0.1) else 0
end

local reactions: { [string]: Reaction } = {}

function reactions.strawberry(c, r, P)
	local joy = env(r, 0, 0.1, 1.15, 1.45)
	P.blush = joy
	P.eyeOpen = lerp(P.eyeOpen, 1.18, joy)
	P.love, P.sparkle, P.pupil = joy, 0.9 * joy, 1 + 0.25 * joy
	P.lookLock, P.lookX, P.lookY = true, 0, 0.15 * joy
	P.mouth = lerp(P.mouth, 1.1, joy)
	P.mouthW = lerp(1, 1.25, joy)
	P.lift = hop(r, 0.14, 0.6, 2.4) + hop(r, 0.7, 1.05, 1.1)
	local crouch = env(r, 0, 0.08, 0.1, 0.15) + env(r, 0.6, 0.63, 0.66, 0.72)
	local air = env(r, 0.15, 0.22, 0.5, 0.58) + env(r, 0.71, 0.76, 0.98, 1.04)
	P.sy = 1 - 0.28 * crouch + 0.16 * air
	P.yaw = (TAU * smooth(0.72, 1.03, r)) % TAU
	local arms = env(r, 0.1, 0.2, 0.55, 0.7) + 0.7 * env(r, 0.7, 0.78, 1.0, 1.1)
	P.armL, P.armR = arms, arms
	P.waveL, P.waveR = 0.35 * arms, 0.35 * arms
	P.roll = 0.16 * wob(r, 1.05, 10, 3.5)
	if at(c, 0.2) then
		hearts(c, 3)
		Fx.emit("glitter", CFrame.new(c.top), 16)
	end
	if at(c, 0.45) or at(c, 0.9) then
		hearts(c, 2)
	end
end

function reactions.lime(c, r, P)
	local snap = back(smooth(0.1, 0.2, r)) * (1 - smooth(0.95, 1.08, r))
	local s1 = math.min(snap, 1)
	local still = env(r, 0, 0.03, 0.1, 0.14)
	P.eyeOpen = lerp(lerp(P.eyeOpen, 1.15, still), 0, s1)
	P.eyeTilt = 0.62 * s1
	P.pucker = snap
	P.mouth = lerp(lerp(P.mouth, 0.15, still), 0.35, s1)
	P.mouthW = lerp(1, 0.32, s1)
	P.wide = 1 - 0.22 * snap
	P.sy = 1 + 0.12 * snap + 0.2 * wob(r, 0.95, 20, 5)
	P.tint, P.tintAmt = LIME, 0.45 * s1
	local shake = s1 * (0.55 + 0.45 * smooth(0.2, 0.9, r))
	P.x = 0.1 * shake * math.sin(r * 75)
	P.roll = 0.06 * shake * math.sin(r * 61 + 1)
	P.pitch = -0.06 * s1
	P.armL, P.armR = 0.35 * s1, 0.35 * s1
	P.waveL, P.waveR = 0.12 * s1, 0.12 * s1
	P.lookLock, P.lookX, P.lookY = true, 0, 0
	if at(c, 0.3) or at(c, 0.55) or at(c, 0.8) then
		for _, side in { -1, 1 } do
			Fx.blob("sweat", c.top - up(0.4) + c.right * side * 1.1, c.right * side * 3.5 + up(4))
		end
	end
	local bleh = env(r, 0.95, 1.02, 1.28, 1.5)
	if bleh > 0 then
		P.mouth = math.max(P.mouth, 1.25 * bleh)
		P.mouthW = lerp(P.mouthW, 1.1, bleh)
		P.tongue = bleh
		P.eyeOpen = lerp(P.eyeOpen, 1.2, bleh)
		P.dizzy = bleh
	end
	P.yaw = 0.32 * wob(r, 0.97, 32, 4.5)
end

function reactions.chili(c, r, P)
	local heat = smooth(0, 0.45, r) * (1 - smooth(1.3, 1.85, r))
	local build = env(r, 0, 0.42, 0.42, 0.5)
	local fire = env(r, 0.45, 0.5, 1.1, 1.22)
	local after = env(r, 1.15, 1.25, 1.6, 1.85)
	P.tint, P.tintAmt = RED, 0.8 * heat
	P.inflate = 1 + 0.1 * build
	P.sy = 1 + 0.1 * build - 0.08 * fire + 0.05 * math.sin(r * 28) * after
	P.pitch = 0.32 * build - 0.2 * fire
	P.z = 0.4 * fire
	P.mouth = lerp(lerp(P.mouth, 0.06, build), 1.55, fire)
	P.mouth = lerp(P.mouth, 0.8 + 0.25 * math.sin(r * 28), after)
	P.mouthW = lerp(1, 1.2, fire)
	P.tongue = 0.75 * after
	P.blush = 1.3 * build
	P.eyeOpen = lerp(1 + 0.4 * (build + fire), 0.7, after)
	P.pupil = 1 - 0.55 * math.max(build, fire)
	P.lookLock, P.lookX, P.lookY = true, 0, 0
	P.x = (0.06 * build + 0.05 * fire) * math.sin(r * 70)
	P.armL, P.armR = 0.65 * fire, 0.65 * fire
	P.waveL, P.waveR = 0.45 * fire, 0.45 * fire
	P.light = 3 * fire * (0.8 + 0.2 * math.sin(r * 50))
	if at(c, 0.15) or at(c, 0.3) then
		for _ = 1, 3 do
			Fx.blob("steam", c.top + c.right * spread(0.8), up(5) + c.right * spread(2))
		end
	end
	if fire > 0.3 then
		local dir = (c.mouth.LookVector + up(0.12)).Unit
		local from = mouthPoint(c)
		for _ = 1, ticks(c, 0.04) do
			Fx.blob("fireball", from, dir * (19 + rng:NextNumber() * 5) + rng:NextUnitVector() * 2.5)
		end
		if ticks(c, 0.02) > 0 then
			Fx.emit("fire", CFrame.lookAt(from, from + dir), 2)
		end
	end
	if at(c, 1.25) or at(c, 1.42) then
		Fx.blob("smoke", mouthPoint(c), c.mouth.LookVector * 2 + up(2))
	end
end

function reactions.fizzy(c, r, P)
	local puff = smooth(0, 0.5, r)
	local zr = smooth(1.4, 1.9, r)
	local lin = clamp01((r - 1.4) / 0.5)
	local hic = env(r, 0.12, 0.15, 0.17, 0.24) + env(r, 0.32, 0.35, 0.37, 0.44)
	local float = smooth(0.45, 1.3, r)
	P.inflate = 1 + 0.8 * puff * (1 - zr) + 0.08 * hic
	P.lift = 6 * float * (1 - lin * lin) + 0.25 * math.sin(r * 5) * float * (1 - lin) + 0.35 * hic
	P.eyeOpen = 1.2
	P.mouth = 0.4 + 0.3 * hic
	P.mouthW = 0.45 + 0.3 * hic
	P.armL, P.armR = 0.45 * puff * (1 - zr), 0.45 * puff * (1 - zr)
	P.roll = 0.12 * math.sin(r * 4) * float * (1 - zr)
	P.lookLock, P.lookX, P.lookY = true, 0, -0.7 * float * (1 - zr)
	if at(c, 0.15) or at(c, 0.35) then
		for _ = 1, 4 do
			Fx.blob("bubble", mouthPoint(c), c.mouth.LookVector * 3 + rng:NextUnitVector() * 2 + up(2))
		end
	end
	if r > 0.5 and r < 1.4 then
		for _ = 1, ticks(c, 0.1) do
			local d = rng:NextUnitVector()
			Fx.blob(
				"bubble",
				c.center.Position + Vector3.new(d.X * c.ext.X, d.Y * c.ext.Y, d.Z * c.ext.Z),
				up(3),
				nil,
				1.4
			)
		end
	end
	if lin > 0 and lin < 1 then
		local k = lin
		P.x = 1.6 * math.sin(k * 2 * TAU) * (1 - k)
		P.z = 1.6 * (math.cos(k * 2 * TAU) - 1) * (1 - k)
		P.yaw = (k * 2 * TAU) % TAU
		P.mouth, P.mouthW, P.eyeOpen = 1.2, 0.6, 1.35
		for _ = 1, ticks(c, 0.035) do
			Fx.blob("puff", mouthPoint(c), c.mouth.LookVector * 7 + rng:NextUnitVector())
		end
	end
	local splat = env(r, 1.9, 1.93, 1.95, 2.12)
	P.sy = 1 - 0.42 * splat
	P.wide = 1 + 0.25 * splat
	P.dizzy = env(r, 1.92, 2.0, 2.1, 2.25)
	if at(c, 1.9) then
		Fx.burst("puff", c.ground + up(0.3), 7, 5, 0.5, nil, 0.8)
	end
end

function reactions.mint(c, r, P)
	local chill = smooth(0, 0.35, r) * (1 - smooth(1.5, 2.05, r))
	local frozen = r >= 0.35 and r < 1.3
	local pre = env(r, 0, 0.1, 0.3, 0.36)
	local after = env(r, 1.3, 1.34, 1.75, 2.05)
	P.tint, P.tintAmt = ICE, 0.6 * chill
	if frozen then
		P.ice = back(smooth(0.35, 0.47, r))
		P.iceShake = smooth(1.0, 1.3, r)
		P.frozen, P.blink, P.lookLock = true, false, true
		P.eyeOpen, P.pupil, P.mouth, P.mouthW = 1.3, 0.55, 0.75, 0.45
		P.armL, P.armR = 0.75, 0.75
		P.sy, P.roll, P.x = 1.04, 0, 0
		local dart = smooth(0.5, 0.6, r)
		P.lookX = 0.85 * dart * (if math.sin((r - 0.5) * 14) > 0 then 1 else -1)
		P.lookY = 0
	else
		P.x = 0.05 * pre * math.sin(r * 90) + 0.12 * after * math.sin(r * 85)
		P.mouth = lerp(P.mouth, 0.15 + 0.3 * math.abs(math.sin(r * 45)), math.max(pre, after))
		P.swingL, P.swingR = -0.9 * after, -0.9 * after
		P.armL, P.armR = 0.25 * after, 0.25 * after
		P.sy = 1 - 0.08 * after
		P.eyeOpen = lerp(P.eyeOpen, 0.85, after)
	end
	if at(c, 0.08) then
		for _ = 1, 4 do
			Fx.blob("puff", mouthPoint(c), c.mouth.LookVector * 4 + rng:NextUnitVector(), ICE, 0.7)
		end
	end
	if at(c, 0.36) then
		Fx.emit("frost", c.center, 24)
	end
	if at(c, 1.3) then
		Fx.burst("shard", c.center.Position, 12, 10, 6)
		Fx.emit("frost", c.center, 30)
	end
end

function reactions.jelly(c, r, P)
	local jel = env(r, 0, 0.15, 1.3, 1.55)
	local w = math.sin(r * 26) * 0.2 * (1 - smooth(0.2, 1.5, r))
	local air = env(r, 0.16, 0.22, 0.45, 0.52)
		+ 0.7 * env(r, 0.63, 0.68, 0.85, 0.91)
		+ 0.4 * env(r, 0.99, 1.02, 1.1, 1.15)
	local splat = env(r, 0.53, 0.56, 0.57, 0.64)
		+ 0.7 * env(r, 0.92, 0.94, 0.95, 1.0)
		+ 0.4 * env(r, 1.16, 1.18, 1.19, 1.25)
	local pre = env(r, 0, 0.08, 0.1, 0.16)
	P.alpha = 0.42 * jel
	P.lift = hop(r, 0.15, 0.53, 2.6) + hop(r, 0.62, 0.92, 1.5) + hop(r, 0.98, 1.16, 0.6)
	P.sy = 1 + w + 0.3 * air - 0.52 * splat - 0.25 * pre
	P.wide = 1 - 0.6 * w + 0.35 * splat
	P.roll = 0.2 * math.sin(r * 19) * (1 - smooth(0.9, 1.5, r))
	P.lookLock = true
	P.lookX = 0.85 * math.sin(r * 17) * jel
	P.lookY = 0.7 * math.cos(r * 13) * jel
	P.eyeOpen = 1.15
	P.mouth = 0.9 + 0.3 * math.sin(r * 20)
	P.mouthW = 1.1
	P.armL, P.armR = 0.5 * jel + 0.3 * air, 0.5 * jel + 0.3 * air
	P.waveL, P.waveR = 0.5 * jel, 0.5 * jel
	local drops = if at(c, 0.54) then 6 elseif at(c, 0.93) then 4 elseif at(c, 1.17) then 3 else 0
	if drops > 0 then
		Fx.burst("drop", c.ground + up(0.4), drops, 7, 5, c.color)
	end
end

function reactions.thunder(c, r, P)
	local zap = env(r, 0.1, 0.13, 0.72, 0.8)
	local on = (r * 14) % 1 < 0.7
	local char = env(r, 0.72, 0.85, 1.3, 1.7)
	P.bolt = env(r, 0.06, 0.08, 0.5, 0.56)
	if zap > 0.5 then
		P.tint, P.tintAmt, P.neon = if on then ZAP else NAVY, 0.9, on
	else
		P.tint, P.tintAmt = CHAR, 0.6 * char
	end
	P.fur = back(smooth(0.1, 0.24, r)) * (1 - smooth(1.25, 1.65, r))
	P.x = 0.13 * zap * math.sin(r * 95)
	P.roll = 0.1 * zap * math.sin(r * 77)
	P.sy = 1 + 0.12 * zap
	P.eyeOpen = lerp(lerp(P.eyeOpen, 1.4, zap), 0.55, char)
	P.pupil = 1 - 0.65 * zap
	P.mouth = lerp(lerp(P.mouth, 0.7, zap), 0.45, char)
	P.mouthW = lerp(lerp(1, 1.4, zap), 0.55, char)
	P.armL, P.armR = zap, zap
	P.waveL, P.waveR = 0.25 * zap, 0.25 * zap
	P.light = 3 * zap * (if on then 1 else 0.3)
	P.lookLock, P.lookX, P.lookY = true, 0, 0.3 * zap
	P.dizzy = 0.6 * char
	P.yaw = 0.25 * wob(r, 1.3, 30, 5)
	if at(c, 0.12) then
		Fx.burst("spark", c.center.Position, 14, 16, 4)
	end
	if zap > 0.3 then
		for _ = 1, ticks(c, 0.05) do
			Fx.emit("sparks", c.center, 3)
			Fx.blob("spark", c.center.Position + rng:NextUnitVector() * 1.5, rng:NextUnitVector() * 14 + up(3))
		end
	end
	if at(c, 0.85) or at(c, 1.05) then
		Fx.blob("smoke", c.top, up(3) + c.right * spread(1.5))
	end
	if at(c, 1.15) then
		Fx.blob("smoke", mouthPoint(c), c.mouth.LookVector * 3, nil, 0.6)
	end
end

function reactions.galaxy(c, r, P)
	local cosmic = smooth(0.05, 0.4, r) * (1 - smooth(1.7, 2.1, r))
	P.tint, P.tintAmt = SPACE, 0.93 * cosmic
	P.stars = cosmic
	P.eyeOpen = 1 + 0.3 * cosmic
	P.pupil = 1 + 0.45 * cosmic
	P.sparkle = cosmic
	P.mouth = lerp(P.mouth, 0.6, cosmic)
	P.mouthW = lerp(1, 0.55, cosmic)
	P.lift = 2.2 * smooth(0.3, 0.9, r) * (1 - smooth(1.55, 2.0, r)) + 0.15 * math.sin(r * 4) * cosmic
	P.yaw = (TAU * smooth(0.35, 1.1, r)) % TAU
	P.armL, P.armR = 0.55 * cosmic, 0.55 * cosmic
	P.waveL, P.waveR = 0.1 * cosmic, 0.1 * cosmic
	P.light = 4 * cosmic
	P.lookLock, P.lookX, P.lookY = true, 0, 0.35 * cosmic
	if at(c, 0.4) then
		Fx.emit("stars", c.center, 25)
	end
	if cosmic > 0.3 then
		if ticks(c, 0.12) > 0 then
			Fx.emit("stars", c.center, 3)
		end
		for _ = 1, ticks(c, 0.06) do
			local d = rng:NextUnitVector()
			local pos = c.center.Position + Vector3.new(d.X * c.ext.X, d.Y * c.ext.Y, d.Z * c.ext.Z) * 1.4
			Fx.blob("star", pos, up(0.8) + d * 0.5)
		end
	end
end

Reactions.play = reactions

return Reactions
