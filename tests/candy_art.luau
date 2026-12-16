--!strict
-- Candy recipes plus the pure belt schedule of FactoryFx.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Recipes = require("../src/client/CandyArt/Recipes")
local Line = require("../src/client/FactoryFx/Line")
local Pose = require("../src/client/FactoryFx/Pose")
local settings = require("../src/shared/Settings")
local items = serde.decode("json", fs.readFile("src/shared/Purchases.json")).purchases

-- Recipes: every flavour differs, stays small and shows every upgrade.
local shapes = {}
assert(#Recipes.flavors == 8)
for i, flavor in require("../src/shared/FeatureConfig").flavors do
	assert(flavor == Recipes.flavors[i] and Recipes.flavor(flavor .. "_machine") == flavor)
	local base = Recipes.layer(flavor, "base")
	assert(#base >= 3 and #base <= 4, flavor .. ": too many solids")
	local print = ""
	for _, s in base do
		print ..= s.shape .. table.concat(s.size, ",") .. ";"
		assert(#s.size == 3 and #s.at == 3 and #s.color == 6)
		assert(s.at[2] + s.size[2] * 0.3 < 2, flavor .. ": would hit the gates")
		assert(s.shape ~= "ball" or s.size[1] == s.size[2])
	end
	assert(not shapes[print], flavor .. ": repeated shape")
	shapes[print] = true
	local all = #base
	for _, upgrade in Recipes.upgrades do
		local full, lite = Recipes.layer(flavor, upgrade), Recipes.layer(flavor, upgrade, true)
		assert(#full >= 1 and #full <= 4 and #lite >= 1 and #lite <= #full)
		all += #full
	end
	assert(all <= 17, flavor .. ": fully upgraded candy is too heavy")
end
assert(Recipes.flavor("coal") == nil and Recipes.upgrade("coal") == nil)

-- Ids match the purchase list and gates turn into upgrades.
local known = {}
for _, item in items do
	known[item.id] = item.kind
end
for i, m in Line.machines do
	assert(known[m.id] == "machine" and m.flavor == Recipes.flavors[i])
	assert(m.land >= settings.beltStart and m.land < settings.beltEnd)
end
for _, g in Line.gates do
	assert(known[g.id] == "boost" and Recipes.upgrade(g.id) == g.upgrade)
end
for _, m in Line.machines do
	local met = 0
	for _, g in Line.gates do
		met += if g.x >= m.land - 0.5 then 1 else 0
	end
	assert(met >= 1, m.id .. ": candy never meets an upgrade")
end

-- Schedule: no slot is used twice, landing is exact, at most 20 candies at once, regardless of the frame time.
local function run(machines: number, speed: number, dt: number): number
	local distance, most, spits = 0, 0, 0
	local last, live = {}, {}
	for _ = 1, math.floor(40 / dt) do
		distance += speed * dt
		for i = 1, machines do
			local m = Line.machines[i]
			local p = Line.progress(m, i, machines, distance, settings.beltStart, speed)
			local n = math.floor(p)
			if last[i] and n ~= last[i] then
				assert(n == last[i] + 1)
				local slot = Line.slot(n, i, machines)
				assert(not live[slot], "two candies in one slot")
				live[slot] = true
				spits += 1
				local early = (p - n) * Line.period(machines, speed)
				local x = Line.slotX(slot, distance + speed * (m.flight - early), settings.beltStart)
				assert(math.abs(x - m.land) < 1e-6, "candy misses its landing point")
			end
			last[i] = n
		end
		local count = 0
		for slot in live do
			if Line.slotX(slot, distance, settings.beltStart) > settings.beltEnd + speed * Line.exit then
				live[slot] = nil
			else
				count += 1
			end
		end
		most = math.max(most, count)
	end
	assert(spits > 40 / Line.period(machines, speed) * machines - 2 * machines)
	return most
end
for machines = 1, 8 do
	for _, speed in { settings.beltSpeed, settings.beltSpeed * Line.turbo } do
		for _, dt in { 1 / 60, 1 / 22, 1 / 9 } do
			local most = run(machines, speed, dt)
			assert(most >= 3 and most <= 20, `{machines} machines: {most} candies`)
		end
	end
end

-- Curves stay small and end at rest.
for i = 0, 300 do
	local t = i / 100
	local s = Pose.squash(t, 3 - t)
	assert(math.abs(s) <= 0.25)
	assert(math.abs(Pose.bump(t)) <= 1 and Pose.flash(t) >= 0 and Pose.flash(t) <= 1)
end
assert(Pose.squash(1, 1) == 0 and Pose.bump(1) == 0 and Pose.flash(1) == 0 and Pose.recoil(1) == 0)
assert(Pose.arc(1, 5, 2, 0) == 1 and Pose.arc(1, 5, 2, 1) == 5)
for seed = 1, 22 do
	local shut = 0
	for i = 1, 1000 do
		shut += if Pose.shut(i / 50, seed) then 1 else 0
	end
	assert(shut > 10 and shut < 200, "blinking too rarely or too often")
end
assert(Pose.interval(20, 20, 0, 45) == Pose.NEAR and Pose.interval(100, 100, 0, 45) > Pose.NEAR)
assert(Pose.interval(90, -90, 0, 45) == nil and Pose.interval(400, 400, 0, 45) == nil)
print("candy art ok")
