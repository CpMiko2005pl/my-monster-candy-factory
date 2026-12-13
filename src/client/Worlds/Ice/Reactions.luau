--!strict
-- What a monster does after each ice candy. Same contract as Monsters/Reactions.luau: write the pose P for the time r.
-- Only poses, so the file is pure. `cues` are the moments when Monsters may add puffs and sounds it already has.
-- To plug in: copy `play` and `needs` into Reactions, add the timing from World.json to Flavors.
type Ctx = any
type Pose = any
local Reactions = {}
local TAU = math.pi * 2

local function smooth(a: number, b: number, x: number): number
	local k = math.clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

local function env(x: number, a: number, b: number, c: number, d: number): number
	return smooth(a, b, x) * (1 - smooth(c, d, x))
end

local function hop(x: number, a: number, b: number, h: number): number
	local k = (x - a) / (b - a)
	return if k <= 0 or k >= 1 then 0 else 4 * h * k * (1 - k)
end

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function arms(P: Pose, out: number, wave: number)
	P.armL, P.armR, P.waveL, P.waveR = out, out, wave, wave
end

local function stare(P: Pose, x: number, y: number)
	P.lookLock, P.lookX, P.lookY = true, x, y
end

local play: { [string]: (Ctx, number, Pose) -> () } = {}

-- Brain freeze: freezes in mid-smile, eyes cross, teeth chatter, then shakes it off.
function play.snowcone(_, r, P)
	local stop = env(r, 0, 0.06, 0.28, 0.34)
	local ache = env(r, 0.3, 0.42, 1.55, 1.8)
	local shake = env(r, 1.75, 1.85, 2.1, 2.25)
	P.eyeOpen = lerp(lerp(P.eyeOpen, 1.35, stop), 0.8, ache)
	P.cross = ache
	P.pupil = 1 - 0.35 * ache
	P.mouth = lerp(P.mouth, 0.35 + 0.3 * math.abs(math.sin(r * 38)), ache)
	P.mouthW = 1 + 0.5 * ache
	P.x = 0.07 * ache * math.sin(r * 80)
	P.roll = 0.22 * ache * math.sin(r * 5)
	P.sy = 1 + 0.12 * stop - 0.12 * ache
	P.tint, P.tintAmt = Color3.fromHex("A8E6FF"), 0.55 * ache
	P.yaw = 0.55 * shake * math.sin(r * 34)
	arms(P, 0.95 * ache, 0.1 * ache)
	stare(P, 0, 0.5 * ache)
end

-- Melts into a happy puddle and pops back up like a spring.
function play.cocoa(_, r, P)
	local melt = smooth(0.15, 0.95, r) * (1 - smooth(1.75, 1.95, r))
	local spring = if r > 1.9 then math.sin((r - 1.9) * 17) * math.exp(-(r - 1.9) * 4.5) else 0
	P.sy = 1 - 0.74 * melt + 0.4 * spring
	P.wide = 1 + 0.75 * melt - 0.2 * spring
	P.lift = hop(r, 1.85, 2.25, 1.5)
	P.eyeOpen = lerp(P.eyeOpen, 0.3, melt)
	P.mouth = lerp(P.mouth, 0.7, melt)
	P.mouthW = 1 + 0.6 * melt
	P.tongue = 0.6 * melt
	P.blush = melt
	P.roll = 0.05 * melt * math.sin(r * 6)
	P.tint, P.tintAmt = Color3.fromHex("A65E3A"), 0.35 * melt
	arms(P, 0.7 * melt, 0)
	stare(P, 0, 0.5 * melt)
end

-- Aaa... aaa... CHOO! The sneeze throws the monster backwards and it walks back.
function play.pepper(_, r, P)
	local tickle = env(r, 0, 0.15, 0.95, 1.02)
	local gasp = env(r, 0.2, 0.38, 0.45, 0.52) + 1.4 * env(r, 0.6, 0.88, 0.96, 1.02)
	local choo = env(r, 1.0, 1.04, 1.2, 1.4)
	local slide = smooth(1.02, 1.3, r) * (1 - smooth(1.75, 2.35, r))
	P.pitch = 0.32 * gasp - 0.55 * choo
	P.sy = 1 + 0.16 * gasp - 0.25 * choo
	P.inflate = 1 + 0.1 * gasp
	P.mouth = lerp(lerp(P.mouth, 0.35 + 0.75 * math.min(gasp, 1), tickle), 1.5, choo)
	P.eyeOpen = lerp(lerp(P.eyeOpen, 0.55, tickle), 0, choo)
	P.eyeTilt = -0.35 * tickle + 0.5 * choo
	P.z = 2.4 * slide
	P.lift = hop(r, 1.02, 1.3, 0.9)
	P.dizzy = env(r, 1.35, 1.45, 1.7, 1.95)
	local walk = env(r, 1.75, 1.8, 2.25, 2.35)
	P.stepL, P.stepR = 0.5 * walk * math.sin(r * 22), -0.5 * walk * math.sin(r * 22)
	arms(P, 0.25 * tickle + 0.8 * choo, 0.5 * choo)
	stare(P, 0, 0.6 * gasp)
end

-- Feet run on the spot, then flat on the belly and round and round like a curling stone.
function play.icicle(_, r, P)
	local run = env(r, 0, 0.08, 0.62, 0.72)
	local down = smooth(0.66, 0.82, r) * (1 - smooth(1.95, 2.2, r))
	local turn = smooth(0.7, 1.95, r)
	P.stepL, P.stepR = 1.1 * run * math.sin(r * 42), -1.1 * run * math.sin(r * 42)
	P.x = 0.25 * run * math.sin(r * 21)
	P.roll = 0.28 * run * math.sin(r * 21)
	P.pitch = -1.35 * down
	P.lift = hop(r, 0.6, 0.84, 1.3) + hop(r, 1.95, 2.2, 0.8)
	P.yaw = (TAU * 3 * turn) % TAU
	P.sy = 1 - 0.18 * down
	P.eyeOpen = 1.3
	P.pupil = 0.65
	P.mouth = lerp(0.8, 1.2, down)
	P.dizzy = env(r, 1.9, 2.0, 2.3, 2.55)
	arms(P, 0.9 * run + 1.1 * down, 0.6 * run)
	stare(P, 0, 0)
end

-- Waddles left and right with stiff arms, very proud, then a belly flop.
function play.penguin(_, r, P)
	local waddle = env(r, 0, 0.15, 1.55, 1.7)
	local flop = env(r, 1.75, 1.92, 2.25, 2.5)
	local beat = math.sin(r * 11)
	P.roll = 0.34 * waddle * beat
	P.x = 1.3 * waddle * math.sin(r * 4.05)
	P.lift = 0.3 * waddle * math.abs(beat) + hop(r, 1.62, 1.92, 1.6)
	P.yaw = 0.45 * waddle * math.cos(r * 4.05)
	P.stepL, P.stepR = 0.7 * waddle * math.max(beat, 0), 0.7 * waddle * math.max(-beat, 0)
	P.pitch = 0.12 * waddle - 1.3 * flop
	P.sy = 1 - 0.15 * flop
	P.mouth = lerp(P.mouth, 0.25, waddle)
	P.mouthW = lerp(1, 0.4, waddle)
	P.pucker = 0.8 * waddle
	P.eyeOpen = lerp(0.85, 1.15, flop)
	P.swingL, P.swingR = 0.5 * waddle, 0.5 * waddle
	arms(P, 0.55 * waddle + 1.1 * flop, 0)
	stare(P, 0, 0.25 * waddle)
end

-- Tucks in, somersaults backwards and rolls home again (the counter is in front).
function play.caramel(_, r, P)
	local tuck = env(r, 0.1, 0.28, 1.6, 1.8)
	local forth, home = smooth(0.25, 0.9, r), smooth(1.0, 1.65, r)
	P.pitch = TAU * (forth - home)
	P.z = 2.6 * (forth - home)
	P.lift = 0.9 * tuck + hop(r, 0.25, 0.9, 0.8) + hop(r, 1.0, 1.65, 0.8)
	P.sy = 1 - 0.16 * tuck + 0.18 * env(r, 1.8, 1.86, 1.9, 2.05)
	P.wide = 1 + 0.1 * tuck
	P.eyeOpen = lerp(1.2, 0.5, tuck)
	P.mouth = lerp(1.1, 0.5, tuck)
	P.dizzy = env(r, 1.7, 1.8, 2.0, 2.3)
	arms(P, 0.15 * tuck + 0.9 * env(r, 1.8, 1.9, 2.1, 2.3), 0.3 * env(r, 1.8, 1.9, 2.1, 2.3))
	stare(P, 0, 0)
end

-- Disco: the whole monster changes colours and dances on the beat.
function play.aurora(_, r, P)
	local on = env(r, 0, 0.2, 2.35, 2.65)
	local beat = r * 4
	local step = math.sin(beat * math.pi)
	P.tint, P.tintAmt = Color3.fromHSV((r * 0.55) % 1, 0.55, 1), 0.75 * on
	P.lift = 0.75 * on * math.abs(step)
	P.roll = 0.25 * on * math.sin(beat * math.pi / 2)
	P.x = 0.7 * on * math.sin(beat * math.pi / 2)
	P.sy = 1 + 0.12 * on * math.cos(beat * TAU)
	P.yaw = (TAU * smooth(1.3, 1.8, r)) % TAU
	P.armL, P.armR = on * (0.55 + 0.45 * step), on * (0.55 - 0.45 * step)
	P.waveL, P.waveR = 0.4 * on * step, 0.4 * on * -step
	P.stepL, P.stepR = 0.6 * on * math.max(step, 0), 0.6 * on * math.max(-step, 0)
	P.sparkle = on
	P.eyeOpen, P.mouth, P.mouthW = 1.15, lerp(P.mouth, 1, on), 1 + 0.2 * on
	stare(P, 0, 0.1)
end

-- Swells into a terrible yeti, draws a huge breath... and out comes a tiny squeak.
function play.truffle(_, r, P)
	local big = smooth(0, 0.6, r) * (1 - smooth(1.5, 1.75, r))
	local roar = env(r, 0.7, 0.85, 1.3, 1.45)
	local shy = env(r, 1.65, 1.85, 2.45, 2.75)
	P.inflate = 1 + 0.55 * big - 0.18 * shy
	P.fur = big
	P.eyeTilt = 0.55 * big
	P.pitch = 0.3 * env(r, 0.45, 0.7, 0.72, 0.85) - 0.18 * roar
	P.mouth = lerp(lerp(P.mouth, 1.55, roar), 0.12, shy)
	P.mouthW = lerp(1 + 0.35 * roar, 0.3, shy)
	P.x = 0.05 * roar * math.sin(r * 70)
	P.blush = 1.4 * shy
	P.pupil = 1 + 0.35 * shy
	P.roll = 0.12 * shy
	P.sy = 1 - 0.12 * shy
	arms(P, 1.05 * big + 0.2 * shy, 0.35 * roar)
	stare(P, 0.7 * shy, -0.5 * shy)
end

Reactions.play = play
Reactions.needs = {
	snowcone = {},
	cocoa = {},
	pepper = {},
	icicle = {},
	penguin = {},
	caramel = {},
	aurora = {},
	truffle = { "fur" },
} :: { [string]: { string } }
-- Seconds after the chew: {what, when}. The kinds are those of Monsters/Fx.blob.
Reactions.cues = {
	snowcone = { { "puff", 0.35 }, { "puff", 1.8 } },
	cocoa = { { "steam", 0.5 }, { "drop", 1.9 } },
	pepper = { { "puff", 1.02 }, { "puff", 1.08 } },
	icicle = { { "puff", 0.7 }, { "puff", 1.95 } },
	penguin = { { "puff", 1.92 } },
	caramel = { { "puff", 0.9 }, { "puff", 1.65 } },
	aurora = { { "star", 0.3 }, { "star", 0.9 }, { "star", 1.5 } },
	truffle = { { "steam", 0.75 }, { "bubble", 1.45 } },
} :: { [string]: { { any } } }

return Reactions
