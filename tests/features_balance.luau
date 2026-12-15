--!strict
local E = require("../src/shared/Economy")
local G = require("../src/shared/Features/Gobbler")
local M = require("../src/shared/Features/Gourmet")
local C = require("../src/shared/FeatureConfig")
local settings = require("../src/shared/Settings")
local data = require("@lune/serde").decode("json", require("@lune/fs").readFile("src/shared/Purchases.json"))
-- Gobbler and Gourmet timing on a fixed run without machine levels: the price list from before the levels,
-- so this test keeps measuring the features and not the current price list (tools/fullbalance.py does that).
data.levels = nil
for i, price in
	{
		0,
		20,
		45,
		99,
		450,
		690,
		1200,
		4900,
		7600,
		10000,
		36000,
		65000,
		250000,
		320000,
		1200000,
		1900000,
		3000000,
		12000000,
		16000000,
		27000000,
		130000000,
		200000000,
		270000000,
		360000000,
	}
do
	data.purchases[i].price = price
end
local walk = 5 -- tools/balance.py
local step = settings.step

local function simulate(count: number, tips: boolean, rain: boolean): number
	math.randomseed(12345)
	local players = {}
	for i = 1, count do
		players[i] = { progress = E.new(), order = M.new(), base = 0, unlocked = 0, ready = walk, finish = 0 }
	end
	local g = G.new()
	local fills: { number } = {}
	for tick = 1, math.round(3600 / step) do
		local now = tick * step
		local total, sales = 0, 0
		for _, p in players do
			local rate = G.income(g, now - step, p.base, 1, 1)
			total += rate
			sales += rate * step
			E.accrue(p.progress, rate, step)
			E.collect(p.progress)
			if now >= p.order.nextAt and p.unlocked > 0 then
				p.order = M.tick(p.order, now, math.random(), math.random(), p.unlocked)
				assert(M.valid(p.order))
				if tips and p.order.flavor ~= "" then
					local served, tip = M.serve(p.order, now, p.order.id, rate)
					assert(tip > 0)
					p.order = served
					p.progress.coins += tip
				end
			end
			if now >= p.ready and p.finish == 0 then
				local item = data.purchases[p.progress.count + 1]
				if E.buy(data, p.progress, item.id) then
					p.ready = now + walk
					p.base = E.rate(data, p.progress)
					if item.kind == "machine" then
						p.unlocked += 1
					end
					if p.progress.count == #data.purchases then
						p.finish = now
					end
				end
			end
		end
		if rain then
			local nextState, triggered = G.feed(g, now, sales, total)
			g = nextState
			if triggered then
				local interval = now - (fills[#fills] or 0)
				assert(interval >= 480 and interval <= 720)
				table.insert(fills, now)
			end
		end
	end
	if rain then
		assert(#fills == math.floor((3600 - walk) / C.fillSeconds))
		print(`players={count} tips={tips} full at {table.concat(fills, ", ")} s`)
	end
	local sum = 0
	for _, p in players do
		assert(p.finish > 0)
		sum += p.finish
	end
	return sum / count
end

-- Continuous first run from tools/balance.py, independent of the server tick.
local function reference(): number
	local p = E.new()
	local elapsed, cash = 0, 0
	for _, item in data.purchases do
		local rate = E.rate(data, p)
		local gap = if rate == 0 then walk else math.max(walk, (item.price - cash) / rate)
		elapsed += gap
		cash += rate * gap - item.price
		p.count += 1
	end
	return elapsed
end

for _, count in { 1, 6 } do
	local base = simulate(count, false, false)
	local tips = simulate(count, true, false)
	local rain = simulate(count, false, true)
	local both = simulate(count, true, true)
	assert(math.abs(base - reference()) <= step * #data.purchases)
	assert(tips < base and rain < base and both < math.min(tips, rain))
	print(
		string.format(
			"players=%d base=%.2f tips=%.2f rain=%.2f both=%.2f saved=%.1f%%",
			count,
			base,
			tips,
			rain,
			both,
			100 * (1 - both / base)
		)
	)
end
