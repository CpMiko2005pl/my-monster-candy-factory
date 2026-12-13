--!strict
-- Layout and numbers of the playground. No Roblox APIs, so tests/playground.luau can read it.
-- A yard is the meadow between two paths: `degrees` around the island (as in World/Scenery), `u` studs sideways,
-- `r` studs from the middle. `phi` walks around the gummy bear, 0 faces the Glutton.
local rad, sin, cos = math.rad, math.sin, math.cos

export type Spot = { u: number, r: number }
export type Step = { phi: number, radius: number, top: number, size: number }

local config = {
	centre = 57,
	yardRadius = 21,

	jelly = {
		yard = 90,
		spots = { { u = -15.5, r = 58 }, { u = 0, r = 68.5 }, { u = 15.5, r = 58 } } :: { Spot },
		radius = 4.5,
		top = 1.3,
		-- Every bounce in a row goes higher.
		heights = { 12, 16, 20 },
		combo = 2.4,
	},

	cannon = {
		yard = 210,
		pad = { u = 14, r = 60 } :: Spot,
		padRadius = 2.7,
		top = 0.6,
		fuse = 0.8,
		apex = 56,
		landingYard = 330,
		landing = { u = 14.5, r = 59 } :: Spot,
		landingRadius = 6.5,
		landingTop = 1,
	},

	slide = {
		yard = 270,
		radius = 12.5,
		width = 5,
		from = -50,
		to = -325,
		top = 12,
		bottom = 0.9,
		wave = 0.6,
		waves = 3,
		slow = 15,
		fast = 34,
		deck = { phi = -38, radius = 12.5, top = 12, size = 7 } :: Step,
		lift = { phi = -6, radius = 13.6, top = 0.8, size = 5 } :: Step,
		liftApex = 17.5,
		liftFuse = 0.25,
	},

	track = {
		yard = 150,
		start = { phi = 0, radius = 14.2, top = 0.6, size = 7 } :: Step,
		steps = {} :: { Step },
		board = { u = -9.5, r = 43.4 } :: Spot,
		-- Feet below this height during a run mean a fall.
		ground = 1.4,
		fallSeconds = 0.2,
		armSeconds = 4,
		minStep = 0.25,
		-- 14 jumps of 0.49 s each are needed even at infinite running speed.
		minRun = 6.5,
		maxRun = 180,
		-- How many platforms one jump may skip.
		reach = 2,
	},

	text = {
		en = { title = "MARSHMALLOW RUN", best = "YOUR BEST", last = "LAST RUN", record = "NEW RECORD!", none = "--" },
		pl = {
			title = "BIEG PO PIANKACH",
			best = "TWÓJ REKORD",
			last = "OSTATNI BIEG",
			record = "NOWY REKORD!",
			none = "--",
		},
	} :: { [string]: { [string]: string } },
}

-- Outer ring, inner ring, then the cloud above the gummy bear.
for i = 0, 7 do
	local size = if i % 2 == 0 then 6.2 else 5.8
	table.insert(config.track.steps, { phi = 45 + 40 * i, radius = 12.8, top = 2.1 + 1.1 * i, size = size })
end
for i = 0, 4 do
	table.insert(config.track.steps, { phi = 370 + 62 * i, radius = 7.5, top = 10.9 + 1.1 * i, size = 5.4 })
end
table.insert(config.track.steps, { phi = 0, radius = 0, top = 16.4, size = 8 })

function config.spot(yard: number, u: number, r: number): (number, number)
	local s, c = sin(rad(yard)), cos(rad(yard))
	return u * c - r * s, -u * s - r * c
end

function config.around(yard: number, phi: number, radius: number): (number, number)
	return config.spot(yard, radius * sin(rad(phi)), config.centre - radius * cos(rad(phi)))
end

-- Back from the world to (u, r) of a yard.
function config.yardOf(yard: number, x: number, z: number): (number, number)
	local s, c = sin(rad(yard)), cos(rad(yard))
	return x * c - z * s, -(x * s + z * c)
end

function config.slideHeight(k: number): number
	local s = config.slide
	return s.top + (s.bottom - s.top) * k - s.wave * sin(2 * math.pi * s.waves * k)
end

function config.slidePoint(k: number): (number, number, number)
	local s = config.slide
	local x, z = config.around(s.yard, s.from + (s.to - s.from) * k, s.radius)
	return x, config.slideHeight(k), z
end

function config.slideLength(): number
	return math.abs(rad(config.slide.to - config.slide.from)) * config.slide.radius
end

-- Where on the chute a point is (0 top, 1 bottom), or nil beside, above or below it.
function config.slideAt(x: number, feet: number, z: number): number?
	local s = config.slide
	local u, r = config.yardOf(s.yard, x, z)
	local dz = config.centre - r
	if math.abs(math.sqrt(u * u + dz * dz) - s.radius) > s.width / 2 then
		return nil
	end
	local phi = math.deg(math.atan2(u, dz))
	-- The added degree keeps the very top from wrapping around to 360.
	local k = ((s.from - phi + 1) % 360 - 1) / math.abs(s.to - s.from)
	if k > 1.01 then
		return nil
	end
	k = math.clamp(k, 0, 1)
	return if math.abs(feet - config.slideHeight(k) - 0.5) < 1.6 then k else nil
end

-- Flight time and upward speed of a jump that rises `rise` studs and ends `up` studs above its start.
function config.arc(gravity: number, rise: number, up: number): (number, number)
	local speed = math.sqrt(2 * gravity * rise)
	return (speed + math.sqrt(2 * gravity * (rise - up))) / gravity, speed
end

return table.freeze(config)
