--!strict
local config = require("../src/shared/PlaygroundConfig")
local Track = require("../src/server/Playground/Track")

local function dist(a: number, b: number, c: number, d: number): number
	return math.sqrt((a - c) ^ 2 + (b - d) ^ 2)
end

-- Yard coordinates go to the world and back.
for yard = 30, 330, 60 do
	local x, z = config.spot(yard, 7, 50)
	local u, r = config.yardOf(yard, x, z)
	assert(math.abs(u - 7) < 1e-6 and math.abs(r - 50) < 1e-6)
end

-- Footprints: inside the yard, off paths and plots, clear of lamps, the bear and the gingerbread houses.
local function clear(name: string, u: number, r: number, size: number, bear: boolean?)
	assert(dist(u, r, 0, config.centre) + size <= config.yardRadius + 1.6, name .. " leaves the yard")
	local side = math.abs(u)
	assert(r * 0.5 - side * 0.866 - size > 7.9, name .. " on a path")
	assert(r * 0.866 + side * 0.5 + size < 71.5, name .. " on a plot")
	assert(r - size > 38.6 or name == "start", name .. " on the plaza")
	for _, lamp in { -14, 14 } do
		assert(dist(u, r, lamp, 48.2) > size + 0.5, name .. " hits a lamp")
	end
	if not bear then
		assert(dist(u, r, 0, config.centre) > size + 3.5, name .. " hits the bear")
	end
end
local function ring(name: string, p: any, bear: boolean?)
	local a = math.rad(p.phi)
	clear(name, p.radius * math.sin(a), config.centre - p.radius * math.cos(a), p.size / 2, bear)
end
for i, p in config.jelly.spots do
	clear("jelly" .. i, p.u, p.r, config.jelly.radius + 1)
end
clear("cannon", config.cannon.pad.u, config.cannon.pad.r, config.cannon.padRadius + 1.2)
clear("landing", config.cannon.landing.u, config.cannon.landing.r, config.cannon.landingRadius)
ring("deck", config.slide.deck)
ring("lift", config.slide.lift)
ring("start", config.track.start)
for i, p in config.track.steps do
	ring("step" .. i, p, p.top > 10)
end
for k = 0, 1, 0.05 do
	local x, _, z = config.slidePoint(k)
	local u, r = config.yardOf(config.slide.yard, x, z)
	clear("chute", u, r, config.slide.width / 2 + 0.4)
end

-- Short jumps for small thumbs: a default jump rises 7.2 studs and carries about 11.
local steps = config.track.steps
local length = 0
for i, p in steps do
	local q = if i == 1 then config.track.start else steps[i - 1]
	local x1, z1 = config.around(0, p.phi, p.radius)
	local x2, z2 = config.around(0, q.phi, q.radius)
	local apart = dist(x1, z1, x2, z2)
	length += apart
	local gap = apart - (p.size + q.size) / 2
	assert(gap > -3 and gap < 4.6, "gap " .. i .. ": " .. gap)
	assert(p.top - q.top < 1.7, "rise " .. i)
	-- Nothing low above a platform.
	for j, o in steps do
		local x3, z3 = config.around(0, o.phi, o.radius)
		if j ~= i and o.top > p.top and dist(x1, z1, x3, z3) < (p.size + o.size) / 2 - 1 then
			assert(o.top - 1.9 - p.top > 5.2 or j == i + 1, "low ceiling over " .. i .. " from " .. j)
		end
	end
end

-- Chute: always downhill enough, found under the rider, not found on the ground below or beside it.
local highest = 1e9
for k = 0, 1, 0.01 do
	local x, y, z = config.slidePoint(k)
	assert(y < highest + 0.02, "the chute goes uphill at " .. k)
	highest = math.min(highest, y)
	local found = config.slideAt(x, y, z)
	assert(found and math.abs(found - k) < 1e-6)
	local phi = config.slide.from + (config.slide.to - config.slide.from) * k
	for _, off in { -3.5, 3.5 } do
		local x2, z2 = config.around(config.slide.yard, phi, config.slide.radius + off)
		assert(not config.slideAt(x2, y, z2))
	end
	if y > 3 then
		assert(not config.slideAt(x, 0, z), "ride from the ground at " .. k)
	end
end

-- Cannon: over the gingerbread roofs, below the sky clouds, clear of the Glutton's invisible wall.
local g = config.cannon
local x1, z1 = config.spot(g.yard, g.pad.u, g.pad.r)
local x2, z2 = config.spot(g.landingYard, g.landing.u, g.landing.r)
local seconds, lift = config.arc(196.2, g.apex, g.landingTop - g.top)
assert(math.abs(lift * seconds - 196.2 * seconds ^ 2 / 2 - (g.landingTop - g.top)) < 1e-6)
assert(seconds > 1 and seconds < 2.2 and g.apex < 80)
for t = 0, 1, 0.01 do
	local x, z = x1 + (x2 - x1) * t, z1 + (z2 - z1) * t
	local y = g.top + lift * seconds * t - 196.2 * (seconds * t) ^ 2 / 2
	assert(math.sqrt(x * x + z * z) > 25, "the flight touches the Glutton's wall")
	local u, r = config.yardOf(g.yard, x, z)
	if math.abs(u) < 7 and math.abs(r - 48) < 6 then
		assert(y > 14, "the flight hits a roof")
	end
end

-- Referee.
local function at(i: number): (number, number, number)
	local p = if i == 0 then config.track.start else steps[i]
	local a = math.rad(p.phi)
	return p.radius * math.sin(a), p.top, config.centre - p.radius * math.cos(a)
end
local function feed(t: any, i: number, now: number): string?
	local u, y, r = at(i)
	return Track.update(t, config, u, y, r, now)
end
local n = #steps
local function run(t: any, from: number, pace: number): string?
	feed(t, 0, from)
	local event
	for i = 1, n do
		event = feed(t, i, from + i * pace)
		assert(i > 1 or event == "start")
		if event == "cancel" then
			return event
		end
	end
	return event
end
local t = Track.new()
assert(run(t, 100, 1) == "finish" and t.last == n and t.best == n)
assert(run(t, 200, 0.8) == "finish" and t.best == math.floor(n * 80 + 0.5) / 100)
assert(run(t, 300, 2) == "finish" and t.last == 2 * n and t.best < n, "a slow run must keep the record")
local best = t.best
assert(run(t, 400, 0.4) == "cancel" and t.best == best, "too fast")
assert(run(t, 500, 0.1) == "cancel" and t.best == best)

-- Teleport to the end, entry from the side and a jump over checkpoints do not count.
feed(t, 0, 600)
assert(feed(t, 1, 601) == "start")
assert(feed(t, n, 620) == "cancel" and not t.started)
assert(feed(t, 3, 630) == nil and feed(t, n, 640) == nil and not t.started)
feed(t, 0, 700)
assert(feed(t, 1, 705) == nil and not t.started, "the start plate was left too long ago")

-- A fall ends the run once, walking on the grass later does nothing.
feed(t, 0, 800)
assert(feed(t, 1, 801) == "start" and feed(t, 2, 802) == nil)
local u, _, r = at(2)
assert(Track.update(t, config, u, 0, r, 803) == nil and t.started, "bent legs after a landing are not a fall")
assert(feed(t, 2, 803.1) == nil and Track.update(t, config, u, 0, r, 803.3) == nil)
assert(Track.update(t, config, u, 0, r, 803.5) == "fall")
assert(Track.update(t, config, u, 0, r, 804) == nil)
-- Dropping to a lower platform continues, leaving the yard cancels without a teleport.
feed(t, 0, 900)
feed(t, 1, 901)
feed(t, 2, 902)
assert(feed(t, 1, 903) == nil and t.started and feed(t, 3, 904) == nil and t.step == 3)
assert(Track.update(t, config, 60, 0, 57, 905) == "cancel")
feed(t, 0, 1000)
feed(t, 1, 1001)
assert(feed(t, 1, 1300) == "cancel", "a run has a time limit")
print(string.format("track %.0f studs, flight %.2f s, slide %.0f studs", length, seconds, config.slideLength()))
