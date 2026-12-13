--!strict
local Events = require("../src/server/Analytics/Events")
local Queue = require("../src/server/Analytics/Queue")

local enums = {
	AnalyticsEconomyFlowType = { Source = "Source", Sink = "Sink" },
	AnalyticsCustomFieldKeys = {
		CustomField01 = { Name = "F1" },
		CustomField02 = { Name = "F2" },
		CustomField03 = { Name = "F3" },
	},
}

local now = 0
local players = 1
local broken = false
local sent: { { any } } = {}
local service = setmetatable({}, {
	__index = function(_, method)
		return function(_, player, ...)
			if broken then
				error("service down")
			end
			table.insert(sent, { method, player, ... })
		end
	end,
})

local function make()
	now, players, broken = 0, 1, false
	table.clear(sent)
	return Events.new({
		service = service,
		enums = enums,
		clock = function()
			return now
		end,
		players = function()
			return players
		end,
	})
end

local function of(method: string): { { any } }
	local result = {}
	for _, call in sent do
		if call[1] == method then
			table.insert(result, call)
		end
	end
	return result
end

-- Funnel of a new player: seven steps in order, each once.
local a = make()
local p = { Name = "secret" }
a.join(p, { count = 0, rebirths = 0 })
a.purchase(p, 1, "strawberry_machine", 0, 0)
a.earn(p, "collect", 20, 20)
a.earn(p, "collect", 5, 25)
for count = 2, 24 do
	a.purchase(p, count, "item_" .. count, 10, 100)
end
a.rebirth(p, 1, 500)
a.rebirth(p, 2, 500)
a.purchase(p, 2, "item_2", 10, 100)
a.flush()
local funnel = of("LogOnboardingFunnelStepEvent")
assert(#funnel == 7, `funnel steps {#funnel}`)
for i, call in funnel do
	assert(call[3] == i)
end
assert(funnel[2][4] == "free_machine" and funnel[7][4] == "first_rebirth")
assert(funnel[1][5].F1 == "min_0-1")

-- Returning players do not repeat the funnel.
a = make()
a.join(p, { count = 7, rebirths = 0 })
a.join({}, { count = 3, rebirths = 2 })
a.purchase(p, 8, "second_window", 10, 0)
a.flush()
assert(#of("LogOnboardingFunnelStepEvent") == 0)

-- Economy: collections are summed, the free machine is not a sink, free text is rejected.
a = make()
a.join(p, { count = 0, rebirths = 0 })
a.purchase(p, 1, "strawberry_machine", 0, 0)
for i = 1, 100 do
	a.earn(p, "collect", 2, i * 2)
end
a.earn(p, "stolen", 2, 2)
a.purchase(p, 2, "Bad Name!", 20, 0)
a.flush()
assert(#of("LogEconomyEvent") == 0, "batched events wait for the window")
now = 61
a.flush()
local economy = of("LogEconomyEvent")
assert(#economy == 1)
local e = economy[1]
assert(e[3] == "Source" and e[4] == "Coins" and e[5] == 200 and e[6] == 200)
assert(e[7] == "Gameplay" and e[8] == "collect")

-- Gourmet, shop and save errors are counters; unknown words are ignored.
a = make()
a.join(p, { count = 4, rebirths = 0 })
for _ = 1, 3 do
	a.order(p, "served")
	a.shopOpen(p)
	a.saveError(p, "autosave")
end
a.saveError(p, "DataStore error for key 12345")
a.order(p, "whatever")
assert(a.pending() == 3)
now = 100
a.leave(p)
local custom = of("LogCustomEvent")
assert(#custom == 4 and a.pending() == 0)
for _, call in custom do
	if call[3] == "session_end" then
		assert(call[4] == 100 and call[5].F1 == "buys_04" and call[5].F2 == "rebirth_0" and call[5].F3 == "min_1-2")
	else
		assert(call[4] == 3)
	end
end

-- No name or id of the player is ever part of the arguments.
local function scan(value: any)
	if type(value) == "table" then
		for _, inner in value do
			scan(inner)
		end
	else
		assert(value ~= "secret")
	end
end
for _, call in sent do
	for i = 3, #call do
		scan(call[i])
	end
end

-- Rate limit: over ten minutes a flood stays under 18 a minute per player plus one burst.
a = make()
players = 6
local seats: { any } = {}
for i = 1, 6 do
	seats[i] = {}
	a.join(seats[i], { count = 0, rebirths = 0 })
end
for second = 1, 600 do
	now = second
	for _, seat in seats do
		a.purchase(seat, 3, "sugar_glazer", 45, 0)
	end
	a.flush()
end
assert(#sent <= Queue.burst + 10 * Queue.perPlayerMinute * players, `sent {#sent}`)
assert(#sent >= 10 * Queue.perPlayerMinute * players - 1)
assert(a.pending() <= Queue.limit and a.dropped() > 0)

-- A broken service never raises; events are retried, then given up.
a = make()
a.join(p, { count = 0, rebirths = 0 })
broken = true
a.flush()
assert(#sent == 0 and a.pending() == 1)
broken = false
a.flush()
assert(#sent == 1 and a.pending() == 0)
a.purchase(p, 1, "strawberry_machine", 0, 0)
broken = true
for _ = 1, Queue.tries do
	a.flush()
end
assert(a.pending() == 0 and a.dropped() == 1)
a.shopOpen(p)
a.leave(p)
assert(a.pending() == 0)

print("analytics ok")
