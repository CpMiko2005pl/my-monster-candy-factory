--!strict
-- Second world: data, snowball, save and travel. Nothing here touches the first world's files.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local E = require("../src/shared/Economy")
local Snow = require("../src/shared/Worlds/Ice/Snow")
local Progress = require("../src/shared/Worlds/Ice/Progress")
local old = require("../src/shared/MonsterSpecies")
local function read(path: string): any
	return serde.decode("json", fs.readFile(path))
end
local c, w = read("src/shared/Worlds/Ice/Purchases.json"), read("src/shared/Worlds/Ice/World.json")
local candy = read("src/shared/Purchases.json")

-- Purchases: same rules as the first world, no id used twice in the game.
local ids, last, machines = {}, -1, {}
for _, item in candy.purchases do
	ids[item.id] = true
end
assert(#c.purchases == 24 and c.purchases[1].price == 0)
for i, item in c.purchases do
	assert(item.order == i and not ids[item.id], item.id)
	assert(item.price > last and item.price % 1 == 0, item.id .. ": price")
	assert(item.kind == "machine" or (item.kind == "boost" and item.value > 1), item.id)
	if item.kind == "machine" then
		table.insert(machines, item.id)
	end
	ids[item.id], last = true, item.price
end
assert(#machines == 8 and #w.flavors == 8)
local oldFlavors = require("../src/shared/FeatureConfig").flavors
for i, f in w.flavors do
	assert(f.machine == machines[i] and not table.find(oldFlavors, f.id), f.id)
	assert(f.duration >= 1.5 and f.duration <= 3 and f.peak < f.duration and #f.color == 6)
end

-- Album: built from shapes the monster module already knows, but never a copy of an old monster.
local details, looks, names = {}, {}, {}
for _, s in old.list do
	details[s.detail], looks[s.body .. s.detail], names[s.id] = true, true, true
end
assert(#w.album.species == #w.album.pages * w.album.pageSize)
for _, s in w.album.species do
	assert(details[s.detail] and not looks[s.body .. s.detail] and not names[s.id], s.id)
	looks[s.body .. s.detail], names[s.id] = true, true
	for _, key in { "bodyColor", "bellyColor", "accentColor" } do
		assert(string.match(s[key], "^#%x%x%x%x%x%x$"), s.id)
	end
end
for _, pet in w.pets do
	assert(names[pet.id], pet.id)
end
local golden = read("src/shared/Recipes/Config.json")
for _, u in w.recipes do
	assert(#u.shown == #u.costs and #u.effects[1].values == #u.costs)
	for _, taken in golden.upgrades do
		assert(taken.id ~= u.id)
	end
end
local previous, known = 0, {}
for _, man in w.snowmen do
	assert(man.balls >= previous and man.balls <= 20 and not known[man.id], man.id)
	previous, known[man.id] = man.balls, true
end

-- Snowball: an honest walk makes one full ball, standing still and teleporting make nothing more.
local r = w.snow
local function walk(speed: number, seconds: number): (Snow.State, number)
	local s, x, way, eaten = Snow.new(), 0, 1, 0
	for _ = 1, seconds * 10 do
		x += way * speed / 10
		if math.abs(x) > 15 then
			way = -way
		end
		eaten += Snow.step(r, s, 0.1, x, r.yard.z)
	end
	return s, eaten
end
local ball = walk(16, 6)
assert(ball.size == 1, "six seconds of walking make a full ball")
assert(walk(0, 20).size == 0, "standing makes no ball")
assert(walk(10000, 1).size <= r.start + r.topSpeed / r.full + 0.01, "speed is capped")
local rolled = 0
do -- The yard gives at most one ball at once and then one per `regrow`.
	local s = Snow.new()
	for i = 1, 6000 do
		Snow.step(r, s, 0.1, if i % 2 == 0 then 4 else 0, r.yard.z)
		if s.size >= 1 then
			assert(Snow.step(r, s, 0.1, r.oven.x, r.oven.z) == 1)
			rolled += 1
		end
	end
end
assert(rolled >= 15 and rolled <= 600 / r.regrow * 1.2 + 2, "balls in ten minutes: " .. rolled)
assert(Snow.step(r, ball, 0.1, 500, 500) == 0 and ball.size == 0, "the ball stays at home")
assert(Snow.step(r, ball, 0.1, nil, nil) == 0 and Snow.step(r, ball, 0.1, 0 / 0, 1) == 0)
ball.size = r.smallest / 2
assert(Snow.step(r, ball, 0.1, r.oven.x, r.oven.z) == 0 and ball.size > 0, "a crumb is not food")
assert(not Snow.inYard(r, r.oven.x, r.oven.z) and Snow.diameter(1) == 7 and Snow.diameter(0) == 0)

-- Save: old profiles stay valid, damaged ones are refused, Economy works on the new state.
assert(Progress.valid(c, w, nil))
local p: any = E.new()
p.worlds = Progress.new()
assert(Progress.valid(c, w, p.worlds) and E.valid(candy, p))
assert(Progress.valid(c, w, serde.decode("json", serde.encode("json", p.worlds))))
for key, value in
	{ seen = 4096, snowmen = 21, balls = -1, count = 25, coins = 0.5, version = 2, left = 0 / 0 } :: { [string]: number }
do
	local bad: any = Progress.new()
	bad.ice[key] = value
	assert(not Progress.valid(c, w, bad), key)
end
assert(not Progress.valid(c, w, { at = "moon", candyLeft = 0, ice = p.worlds.ice }) and not Progress.valid(c, w, 5))

-- Travel: locked before the fifth rebirth, pays a quarter for at most two hours, never twice.
assert(not Progress.travel(w, p, "ice", 1000, 0))
p.rebirths = w.unlock
assert(Progress.travel(w, p, "ice", 1000, 0) and p.worlds.at == "ice")
assert(not Progress.travel(w, p, "ice", 1001, 9) and not Progress.travel(w, p, "moon", 1001, 9))
local ok, coins = Progress.travel(w, p, "candy", 1100, 10)
assert(ok and coins == 250 and p.coins == 250 and p.worlds.ice.coins == 0)
ok, coins = Progress.travel(w, p, "ice", 1100 + 90000, 4)
assert(ok and coins == w.away.limit and p.worlds.ice.coins == w.away.limit)
ok, coins = Progress.travel(w, p, "candy", 500, 10)
assert(ok and coins == 0, "a clock going backwards pays nothing")

-- A whole run: brought bonuses sleep first, Economy buys in order, the rebirth keeps snowmen and album.
local s = p.worlds.ice
s.coins = 2 ^ 52
for _, item in c.purchases do
	assert(E.buy(c, s, item.id))
end
assert(Progress.rate(c, w, s, 2, 1) == E.rate(c, s))
assert(Progress.visitors(w, s) == 6 and not Progress.serve(w, s, 7))
for i = 1, 6 do
	assert(Progress.serve(w, s, i) and not Progress.serve(w, s, i))
end
assert(Progress.pages(w, s) == 1)
local balls = 0
while s.snowmen < #w.snowmen do
	local paid, man = Progress.feed(w, s, 1, 100)
	balls += 1
	assert(paid == 1000 and (man == nil or man == s.snowmen) and balls < 1000)
end
assert(select(2, Progress.feed(w, s, 1, 0)) == nil)
local old1 = p.rebirths
assert(E.rebirth(c, s) and s.count == 0 and s.snowmen == #w.snowmen and p.rebirths == old1)
assert(Progress.recipeRuns(p) == old1 + 1 and Progress.visitors(w, s) == 12)
E.buy(c, s, c.purchases[1].id)
local men, page = 1 + w.snowmanBonus * #w.snowmen, 1 + w.album.pageBonus
assert(math.abs(Progress.rate(c, w, s, 2, 1) - 2 * (1 + c.rebirth.incomeBonus) * men * page * 2) < 1e-9)
assert(Progress.hasPet(w.pets[1], s) and Progress.hasPet(w.pets[2], s) and not Progress.hasPet(w.pets[4], s))
-- Each world counts and caps its own rebirths, only the recipes are paid for the sum.
assert(
	w.album.pageBonus == require("../src/shared/FeatureConfig").pageBonus,
	"an ice page is worth as much as an old one"
)
local cap = c.rebirth.rebirthCap
s.rebirths, p.rebirths = cap + 5, cap + 9
assert(E.effective(c, s.rebirths) == cap and Progress.recipeRuns(p) == 2 * cap + 14)
local atCap = table.clone(s)
atCap.rebirths = cap
assert(E.price(c, s) == E.price(c, atCap) and E.rate(c, s) == E.rate(c, atCap))
assert(Progress.valid(c, w, p.worlds))
print(`ice world ok, {balls} balls for all snowmen`)
