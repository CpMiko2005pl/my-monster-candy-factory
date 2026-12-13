--!strict
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Q = require("../src/client/Customers/Queue")
local items = serde.decode("json", fs.readFile("src/shared/Purchases.json")).purchases
local flavors = require("../src/shared/FeatureConfig").flavors
for i = 0, #items do
	local windows, menu = Q.offer(items, i)
	assert(windows == (if i >= 23 then 3 elseif i >= 8 then 2 elseif i >= 2 then 1 else 0))
	for j, flavor in menu do
		assert(flavor == flavors[j])
	end
	assert(
		#menu
			== (
				if i == 0
					then 0
					elseif i < 4 then 1
					elseif i < 7 then 2
					elseif i < 10 then 3
					elseif i < 12 then 4
					elseif i < 14 then 5
					elseif i < 17 then 6
					elseif i < 20 then 7
					else 8
			)
	)
end
local function run(machines, cap, dt)
	local q = Q.new(0)
	local now, arrivals, paid, peak, finished = 0, 0, 0, 0, 0
	local blocked = true
	local function event(id, action, slot)
		if action == "arrive" then
			arrivals += 1
			assert(id == arrivals)
		elseif action == "walk" then
			assert(slot >= 1 and slot <= 4)
			if blocked then
				return nil
			end
			return 0.6
		elseif action == "eat" then
			assert(id == paid + 1)
			return 2.7
		elseif action == "pay" then
			paid += 1
			assert(id == paid)
		elseif action == "leave" then
			finished += 1
			assert(id == finished)
		end
		return 0.4
	end
	while now < 180 do
		Q.step(q, now, machines, cap, event)
		assert(#q.line <= 4 and #q.line + #q.exits <= cap)
		peak = math.max(peak, #q.line)
		if now < 10 then
			assert(paid == 0)
		else
			blocked = false
		end
		now += dt
	end
	assert(finished > 10 and arrivals - finished <= cap)
	return arrivals, peak
end
local slow = run(1, 5, 1 / 30)
local fast, peak = run(8, 5, 1 / 30)
assert(fast > slow and peak == 4)
run(8, 1, 0.2)
for n = 1, 6 do
	local total = 1
	for rank = 1, n do
		total += Q.budget(rank, 30)
	end
	assert(total <= 30)
end
assert(Q.budget(1, 150) < Q.budget(1, 25))
print("Customers OK", slow, fast, peak)
local layout = require("../src/client/Customers/Layout")
for _, size in { { 320, 480 }, { 568, 260 }, { 844, 390 }, { 1450, 764 } } do
	local w, h = size[1], size[2]
	for x = 0, w, 10 do
		for y = 0, h, 10 do
			local bx, by, body = layout(w, h, x, y, y + 24)
			assert(bx >= 77 and bx <= w - 77 and by >= 64 and by <= h - 110)
			assert(not body or y + 24 + 34 <= h - 110 or math.abs(x - w / 2) < w * 0.25)
		end
	end
end
