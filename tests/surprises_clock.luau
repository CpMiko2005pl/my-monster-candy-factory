--!strict
local Harness = require("./abuse_harness")

-- Studio can lose simulation time during spawn while the synchronized clock keeps ticking.
for _, delay in { 0, 102, 120, 121, 177 } do
	local world = Harness.new()
	world.tick(delay)
	local player = world.join(1)
	local joined = world.unix + world.clock
	world.unix += 2
	world.tick(57.99)
	assert(#world.messages(player, "Surprise") == 0)
	world.tick(0.01)
	local first = world.messages(player, "Surprise")[1]
	assert(first and first[3].phase == "start", "missing guide at 60 seconds")
	local data = first[3]
	assert(data.start >= joined + 60 and data.start < joined + 80)
	assert(data.start == joined + 60 or first[1] == "Pinata")
end
