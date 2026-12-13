--!strict
local Scope = require("../src/client/App/Scope")
local function signal()
	local functions = {}
	return {
		Connect = function(_, fn)
			functions[fn] = true
			return {
				Disconnect = function()
					functions[fn] = nil
				end,
			}
		end,
		fire = function(...)
			for fn in functions do
				fn(...)
			end
		end,
		empty = function()
			return next(functions) == nil
		end,
	}
end
local first = { Name = "Factory" }
local nextFactory = { Name = "Factory" }
local plot: any = {
	ChildAdded = signal(),
	ChildRemoved = signal(),
	GetChildren = function()
		return { first }
	end,
}
local scope = Scope.new()
local live = {}
local mounts = 0
scope.observe(plot, "Factory", function(factory)
	assert(not live[factory])
	live[factory] = true
	mounts += 1
	return function()
		assert(live[factory])
		live[factory] = nil
	end
end)
assert(live[first])
plot.ChildAdded.fire(first)
plot.ChildAdded.fire({ Name = "Other" })
plot.ChildAdded.fire(nextFactory)
plot.ChildRemoved.fire(first)
plot.ChildRemoved.fire(first)
assert(mounts == 2 and live[nextFactory] and not live[first])
scope.destroy()
scope.destroy()
assert(not next(live) and plot.ChildAdded.empty() and plot.ChildRemoved.empty())
plot.ChildAdded.fire(first)
assert(mounts == 2)
