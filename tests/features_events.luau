--!strict
local G = require("../src/shared/Features/Gobbler")
local M = require("../src/shared/Features/Gourmet")
local C = require("../src/shared/FeatureConfig")
local g = G.new()
assert(G.valid(g))
assert(G.feed(g, 0, 0, 50) == g and G.feed(g, 0, 50, 0) == g)
local half = G.feed(g, 300, 300 * 10, 10)
assert(half.fill == 300 and g.fill == 0)
local full, triggered = G.feed(half, 600, 300 * 10000, 10000)
assert(triggered and full.fill == 0 and full.rainEnd == 720)
assert(G.income(full, 719.9, 10, 1.05, 2) == 42 and G.income(full, 720, 10, 1.05, 2) == 21)
local paid = G.rain(full, 650)
assert(G.valid(paid) and paid.rainEnd == 840 and G.income(paid, 800, 1, 1, 1) == 2)
local early = G.rain(half, 550)
assert(early.fill == 300 and early.rainEnd == 670)
assert(G.feed(early, 600, 300, 1).rainEnd == 790)
assert(G.rain(paid, 900).rainEnd == 1020)
assert(not G.valid({ fill = 600, rainEnd = 0 }) and not G.valid({ fill = 0, rainEnd = -1 }))
local start = M.new()
assert(M.valid(start))
local scheduled = M.tick(start, 0, 0, 0, 1)
assert(scheduled.nextAt == 40 and M.valid(scheduled))
assert(M.tick(scheduled, 39, 0, 0, 1) == scheduled)
local order = M.tick(scheduled, 40, 0.999, 0.999, #C.flavors)
assert(M.valid(order) and order.nextAt == 90 and order.flavor == "galaxy" and order.expires == 60)
for _, bad in { "1", false, 0, 2, 1.5, 0 / 0 } do
	local same, tip = M.serve(order, 41, bad, 10)
	assert(same == order and tip == 0)
end
for _, t in { 39, 60, 61 } do
	local _, tip = M.serve(order, t, order.id, 10)
	assert(tip == 0)
end
local used, tip = M.serve(order, 59.99, order.id, 10.25)
assert(M.valid(used) and tip == math.floor(10.25 * C.tipSeconds))
local _, twice = M.serve(used, 59.99, order.id, 10)
assert(twice == 0)
local expired = M.tick(order, 60, 0, 0, 1)
assert(M.valid(expired) and expired.flavor == "")
local nextOrder = M.tick(expired, 90, 0.5, 0.999, 1)
assert(nextOrder.flavor == "strawberry" and nextOrder.id ~= order.id and nextOrder.nextAt == 135)
local _, stale = M.serve(nextOrder, 91, order.id, 10)
assert(stale == 0)
for _, bad in { false, {}, { fill = 0 / 0, rainEnd = 1 } } do
	assert(not M.valid(bad) and not G.valid(bad))
end
local invalid = table.clone(order)
invalid.flavor = "unknown"
assert(not M.valid(invalid))
invalid.flavor = "lime"
invalid.id = 0
assert(not M.valid(invalid))
