--!strict
local Harness = require("./abuse_harness")
local C = require("../src/shared/Surprises/Config")
local Vector3 = require("@lune/roblox").Vector3
local valid = require("../src/server/Net/Requests").valid
assert(valid("Catch", 1) and not valid("Catch", 1, 2))
for _, id in { 0, -1, 0 / 0, math.huge, 1.2, "1", {}, false } do
	assert(not valid("Catch", id))
end
local function run(multi: boolean)
	local w = Harness.new()
	local start = w.clock
	local a = w.join(1)
	local b = if multi then w.join(2) else nil
	w.buy(a, 1)
	if b then
		w.buy(b, 1)
	end
	local function latest(p: any)
		local list = w.messages(p, "Surprise")
		return list[#list]
	end
	local function advance(t: number)
		w.tick(start + t - w.clock)
	end
	advance(59.99)
	assert(not latest(a))
	advance(60)
	local first = latest(a)
	assert(first and first[3].phase == "start")
	local function stand(p: any, m: any)
		local d = m[3]
		local u = (w.unix + w.clock - d.start) / C.duration
		local x = if m[1] == "Balloon"
			then d.side * 18 * (1 - 2 * u)
			elseif m[1] == "Gourmet" then d.side * 19 * math.cos(3 * math.pi * u)
			else 0
		p.root.Position = d.origin * Vector3.new(x, if m[1] == "Pinata" then 0 else 3, 0)
	end
	local function hit(p: any, m: any)
		stand(p, m)
		w.fire(p, "Catch", m[2])
	end
	advance(62)
	if b then
		hit(b, first)
		assert(latest(b)[3].phase == "start")
	end
	a.root.Position = Vector3.zero
	w.fire(a, "Catch", first[2])
	assert(latest(a)[3].phase == "start")
	advance(63)
	a.humanoid.Health = 0
	hit(a, first)
	assert(latest(a)[3].phase == "start")
	a.humanoid.Health = 100
	local paid = 0
	local partyCount = 0
	local last = 0
	for i = 64, 540 + 10 do
		advance(i)
		local m = latest(a)
		local d = m[3]
		if d.phase == "start" or d.phase == "hit" then
			if d.phase == "start" and m[2] ~= last then
				last = m[2]
				if m[1] == "Pinata" then
					partyCount += 1
					assert(i == 180 * partyCount and d.hits == C.partyHits + (if b then C.extraHits else 0))
					if b then
						hit(b, m)
					end
				end
			end
			local before = w.progress(a).coins
			hit(a, m)
			local after = latest(a)
			hit(a, m)
			assert(latest(a) == after)
			if after[3].phase == "burst" then
				local amount = after[3].coins
				assert(amount > 0 and w.progress(a).coins == before + amount)
				paid += amount
				assert(paid <= C.share * w.progress(a).pile + 0.001)
				if b and m[1] == "Pinata" then
					assert(latest(b)[3].coins == amount)
				end
				w.clock += 0.4
				hit(a, m)
				assert(w.progress(a).coins == before + amount)
			end
		end
	end
	assert(partyCount == 3 and paid > 0)
end
run(false)
run(true)
