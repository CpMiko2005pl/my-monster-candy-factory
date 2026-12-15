--!strict
-- Plot dressing stays inside its part budget, off every purchase footprint, and walkable.
local Layout = require("../src/client/Plot/Layout")

-- budget: static pieces + helpers + trail + ghost, worst case per plot
for level = 1, 3 do
	assert(Layout.partCount(level) <= Layout.budget, "part budget at level " .. level)
end
assert(Layout.partCount(3) > 100, "the plot is actually dressed")
assert(Layout.helperCount(3) == 3 and Layout.helperCount(1) == 2)

-- every static piece centre sits on the base and outside every purchase footprint;
-- fence pieces follow the plot edge, where the second pad spot already reaches, so they are exempt
local kinds: { [string]: number } = {}
for _, p in Layout.pieces() do
	kinds[p.name] = (kinds[p.name] or 0) + 1
	assert(math.abs(p.x) <= 31 and math.abs(p.z) <= 22, "piece on the base: " .. p.name)
	assert(p.y >= 0 and p.y <= 8, "piece height sane: " .. p.name)
	if not string.find(p.name, "Fence") then
		assert(Layout.isClear(p.x, p.z), "piece clear of purchases: " .. p.name)
	end
end
assert((kinds.FencePost or 0) >= 20, "fence posts")
assert((kinds.Path or 0) >= 10, "path discs")
assert((kinds.LanternGlobe or 0) == 4, "lanterns")
assert((kinds.Bush or 0) == 4, "candy bushes")
assert((kinds.SignBoard or 0) == 1, "one name sign")

-- the name sign stands beside the gate, clear of the pad label in the spawn view
for _, p in Layout.pieces() do
	if p.name == "SignBoard" then
		assert(math.abs(p.x - Layout.gate.x) >= Layout.gate.halfWidth + p.sx / 2, "sign clear of the gate view")
	end
end

-- the gate really is open: no front fence post inside the gap a spawning player walks through
for _, p in Layout.pieces() do
	if p.name == "FencePost" and p.z > 0 then
		assert(math.abs(p.x - Layout.gate.x) >= Layout.gate.halfWidth - 0.01, "gate gap is free")
	end
end

-- routes: sampled every 0.1 s over two full loops, always on the plot, never inside a footprint,
-- never teleporting, and answering busy only while standing at a waypoint
for r, route in Layout.routes do
	assert(#route >= 3, "route " .. r .. " has stops")
	local period = Layout.routeSeconds(route)
	assert(period > 5 and period < 120, "route " .. r .. " period sane")
	local stops = 0
	for _, p in route do
		assert(Layout.isClear(p.x, p.z), "route " .. r .. " waypoint clear")
		if (p.dwell or 0) > 0 then
			stops += 1
		end
	end
	assert(stops >= 2, "route " .. r .. " has busy stops")
	local px, pz = Layout.onRoute(route, 0)
	assert(px == route[1].x and pz == route[1].z, "route " .. r .. " starts at its first stop")
	local sawBusy, sawWalk = false, false
	local t = 0
	while t < period * 2 do
		local x, z, _, busy = Layout.onRoute(route, t)
		assert(math.abs(x) <= 30 and math.abs(z) <= 21, "route " .. r .. " stays on the plot")
		assert(Layout.isClear(x, z), "route " .. r .. " clear at t=" .. string.format("%.1f", t))
		local step = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
		assert(step <= Layout.walkSpeed * 0.1 + 0.01, "route " .. r .. " never teleports")
		if busy then
			sawBusy = true
			local atStop = false
			for _, p in route do
				if math.abs(x - p.x) < 0.01 and math.abs(z - p.z) < 0.01 and (p.dwell or 0) > 0 then
					atStop = true
				end
			end
			assert(atStop, "route " .. r .. " is busy only at a stop")
		else
			sawWalk = true
		end
		px, pz = x, z
		t += 0.1
	end
	assert(sawBusy and sawWalk, "route " .. r .. " both walks and works")
	local fx, fz = Layout.onRoute(route, period)
	assert(math.abs(fx - route[1].x) < 0.01 and math.abs(fz - route[1].z) < 0.01, "route " .. r .. " loops")
end

-- trail: starts at the first machine, rides the belt left to right, ends on the pile
local sx, sy, sz = Layout.onTrail(0)
assert(sx == -21 and sz == -2 and sy > 2, "trail starts at the strawberry machine")
local ex, _, ez = Layout.onTrail(1)
assert(math.abs(ex - 20.5) < 0.01 and math.abs(ez - 10) < 0.01, "trail ends at the coin pile")
local lastBeltX = -21
for i = 0, 20 do
	local x, y, z = Layout.onTrail(i / 20)
	assert(y >= 1 and y <= 4.5, "trail height sane")
	if z == 0 then
		assert(x >= lastBeltX - 0.01, "belt leg never goes backwards")
		lastBeltX = x
	end
end
assert(Layout.trailLength() > 45 and Layout.trailLength() < 60, "trail spans the plot")
for orb = 1, 8 do
	local k = Layout.trailAt(orb, 8, 3.7)
	assert(k >= 0 and k < 1, "orb fraction wraps")
end
assert(Layout.trailAt(1, 8, 0) == 0 and Layout.trailAt(2, 8, 0) == 0.125, "orbs evenly spaced")

-- bob stays small and slow (well under the 3 Hz flashing limit in docs/AKCJA.md)
for i = 0, 100 do
	assert(math.abs(Layout.bob(i / 10, false)) <= 0.2, "walk bob small")
	assert(math.abs(Layout.bob(i / 10, true)) <= 0.2, "busy dip small")
end

-- sign text: player names fit the board, blanks fall back, whitespace collapses
assert(Layout.signText("Ada") == "Ada")
assert(Layout.signText(nil) == "Candy Factory")
assert(Layout.signText("   ") == "Candy Factory")
assert(Layout.signText("  Ala   ma  kota ") == "Ala ma kota")
assert(#Layout.signText(string.rep("x", 40)) == 20, "long names are cut to the board")

print("plot layout ok, parts per plot:", Layout.partCount(3))
